#include "backend.h"

#include <QFileDialog>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>
#include <QTimer>

#include <functional>
#include <memory>
#include <utility>

OmdropBackend::OmdropBackend(QObject *parent)
    : QObject(parent)
{
    updateSetupState();
}

QVariantMap OmdropBackend::status() const { return m_status; }
QVariantList OmdropBackend::peers() const { return m_peers; }
QVariantList OmdropBackend::received() const { return m_received; }
QStringList OmdropBackend::senders() const { return m_senders; }
QString OmdropBackend::error() const { return m_error; }
bool OmdropBackend::trayAvailable() const { return m_trayAvailable; }
bool OmdropBackend::busy() const { return m_busy; }
bool OmdropBackend::sending() const { return m_sendRunning; }
bool OmdropBackend::setup() const { return m_setup; }

void OmdropBackend::setTrayAvailable(bool available)
{
    if (m_trayAvailable == available)
        return;
    m_trayAvailable = available;
    emit trayAvailableChanged();
}

QString OmdropBackend::executable() const
{
    const QString overridePath = qEnvironmentVariable("OMDROP_CLI");
    if (!overridePath.isEmpty())
        return overridePath;
    const QString path = QStandardPaths::findExecutable(QStringLiteral("omdrop"));
    return path.isEmpty() ? QStringLiteral("/usr/bin/omdrop") : path;
}

QProcess *OmdropBackend::start(
    const QStringList &arguments,
    std::function<void(int, const QByteArray &, const QByteArray &)> finished)
{
    auto *process = new QProcess(this);
    process->setProgram(executable());
    process->setArguments(arguments);
    auto completion = std::make_shared<
        std::function<void(int, const QByteArray &, const QByteArray &)>>(std::move(finished));
    connect(process, &QProcess::errorOccurred, this,
            [this, process, completion](QProcess::ProcessError error) {
                if (error != QProcess::FailedToStart)
                    return;
                const QString message = tr("Could not run omdrop: %1").arg(process->errorString());
                setError(message);
                if (*completion) {
                    auto callback = std::move(*completion);
                    callback(-1, {}, message.toLocal8Bit());
                }
                process->deleteLater();
            });
    connect(process, qOverload<int, QProcess::ExitStatus>(&QProcess::finished), this,
            [this, process, completion](int code, QProcess::ExitStatus) {
                const QByteArray out = process->readAllStandardOutput();
                const QByteArray err = process->readAllStandardError();
                if (*completion) {
                    auto callback = std::move(*completion);
                    callback(code, out, err);
                }
                else if (code != 0)
                    setError(QString::fromLocal8Bit(err).trimmed().isEmpty()
                                 ? tr("omdrop exited with status %1").arg(code)
                                 : QString::fromLocal8Bit(err).trimmed());
                process->deleteLater();
            });
    process->start();
    return process;
}

void OmdropBackend::setError(const QString &message)
{
    if (message == m_error)
        return;
    m_error = message;
    emit errorChanged(m_error);
}

void OmdropBackend::dismissError()
{
    setError(QString());
}

void OmdropBackend::setBusy(bool busy)
{
    if (m_busy == busy)
        return;
    m_busy = busy;
    emit busyChanged();
}

void OmdropBackend::updateSetupState()
{
    const QString unit = QStandardPaths::writableLocation(QStandardPaths::ConfigLocation)
        + QStringLiteral("/systemd/user/airdrop-receiver.service");
    const bool setup = QFileInfo(unit).isFile();
    if (m_setup == setup)
        return;
    m_setup = setup;
    emit setupChanged();
}

void OmdropBackend::refresh()
{
    updateSetupState();
    start({QStringLiteral("status"), QStringLiteral("--json")},
          [this](int code, const QByteArray &out, const QByteArray &err) {
              if (code != 0) {
                  setError(QString::fromLocal8Bit(err).trimmed());
                  return;
              }
              QJsonParseError parseError;
              const auto doc = QJsonDocument::fromJson(out, &parseError);
              if (parseError.error != QJsonParseError::NoError || !doc.isObject()) {
                  setError(tr("omdrop returned invalid status data."));
                  return;
              }
              m_status = doc.object().toVariantMap();
              emit statusChanged(m_status);
              setError(QString());
          });
    loadReceived();
    loadSenders();
}

void OmdropBackend::loadReceived()
{
    start({QStringLiteral("received"), QStringLiteral("--json")},
          [this](int code, const QByteArray &out, const QByteArray &err) {
              if (code != 0) {
                  setError(QString::fromLocal8Bit(err).trimmed());
                  return;
              }
              const auto doc = QJsonDocument::fromJson(out);
              if (!doc.isArray()) {
                  setError(tr("omdrop returned invalid received-file data."));
                  return;
              }
              m_received = doc.array().toVariantList();
              emit receivedChanged(m_received);
          });
}

void OmdropBackend::loadSenders()
{
    start({QStringLiteral("senders"), QStringLiteral("list"), QStringLiteral("--json")},
          [this](int code, const QByteArray &out, const QByteArray &err) {
              if (code != 0) {
                  setError(QString::fromLocal8Bit(err).trimmed());
                  return;
              }
              const auto doc = QJsonDocument::fromJson(out);
              if (!doc.isArray()) {
                  setError(tr("omdrop returned invalid contacts data."));
                  return;
              }
              QStringList senders;
              for (const auto &entry : doc.array())
                  if (entry.isString())
                      senders.append(entry.toString());
              m_senders = senders;
              emit sendersChanged(m_senders);
          });
}

void OmdropBackend::refreshPeers(bool resolveNames)
{
    if (m_peerQueryRunning)
        return;
    m_peerQueryRunning = true;
    QStringList args{QStringLiteral("peers"), QStringLiteral("--json")};
    if (resolveNames)
        args << QStringLiteral("-n");
    m_activePeerQuery = start(args, [this](int code, const QByteArray &out, const QByteArray &err) {
        m_peerQueryRunning = false;
        m_activePeerQuery = nullptr;
        if (code != 0) {
            const bool cancelled = m_cancellingPeerQuery;
            m_cancellingPeerQuery = false;
            if (!cancelled && !QString::fromLocal8Bit(err).trimmed().isEmpty())
                setError(QString::fromLocal8Bit(err).trimmed());
            return;
        }
        m_cancellingPeerQuery = false;
        const auto doc = QJsonDocument::fromJson(out);
        if (!doc.isArray()) {
            setError(tr("omdrop returned invalid nearby-device data."));
            return;
        }
        m_peers = doc.array().toVariantList();
        emit peersChanged(m_peers);
        setError(QString());
    });
}

void OmdropBackend::cancelPeerScan()
{
    if (!m_activePeerQuery || m_activePeerQuery->state() == QProcess::NotRunning)
        return;
    m_cancellingPeerQuery = true;
    QPointer<QProcess> process = m_activePeerQuery;
    process->terminate();
    QTimer::singleShot(2000, this, [process] {
        if (process && process->state() != QProcess::NotRunning)
            process->kill();
    });
}

void OmdropBackend::runSetting(const QStringList &arguments)
{
    start(arguments, [this](int code, const QByteArray &, const QByteArray &err) {
        if (code == 0) {
            setError(QString());
            refresh();
            return;
        }
        setError(QString::fromLocal8Bit(err).trimmed());
    });
}

void OmdropBackend::setReceiving(bool enabled, const QString &window)
{
    runSetting(enabled ? QStringList{QStringLiteral("on"), window}
                       : QStringList{QStringLiteral("off")});
}

void OmdropBackend::setVisibility(const QString &mode)
{
    runSetting({QStringLiteral("visibility"), mode});
}

void OmdropBackend::setReceiveMode(const QString &mode)
{
    runSetting({QStringLiteral("receive-mode"), mode});
}

void OmdropBackend::setOpenLinks(const QString &mode)
{
    runSetting({QStringLiteral("open-links"), mode});
}

void OmdropBackend::setSound(bool enabled)
{
    runSetting({QStringLiteral("sound"), enabled ? QStringLiteral("on") : QStringLiteral("off")});
}

void OmdropBackend::setName(const QString &name)
{
    runSetting({QStringLiteral("name"), name});
}

void OmdropBackend::setDirectory(const QString &path)
{
    runSetting({QStringLiteral("dir"), path});
}

void OmdropBackend::addSender(const QString &identifier)
{
    runSetting({QStringLiteral("senders"), QStringLiteral("add"), identifier});
}

void OmdropBackend::removeSender(const QString &identifier)
{
    runSetting({QStringLiteral("senders"), QStringLiteral("remove"), identifier});
}

void OmdropBackend::openReceived(const QString &path)
{
    start({QStringLiteral("act"), QStringLiteral("open"), path});
}

void OmdropBackend::sendTo(const QString &mac)
{
    if (m_sendRunning)
        return;
    const QStringList files = QFileDialog::getOpenFileNames(
        nullptr, tr("Choose files to send"));
    if (files.isEmpty())
        return;
    m_sendRunning = true;
    emit sendingChanged();
    setBusy(true);
    QStringList args{QStringLiteral("send"), QStringLiteral("--to"), mac};
    args.append(files);
    m_activeSend = start(args, [this](int code, const QByteArray &, const QByteArray &err) {
        m_sendRunning = false;
        m_activeSend = nullptr;
        emit sendingChanged();
        setBusy(false);
        if (code != 0)
            setError(QString::fromLocal8Bit(err).trimmed().isEmpty()
                         ? tr("The transfer did not complete.")
                         : QString::fromLocal8Bit(err).trimmed());
        else
            setError(QString());
        refresh();
    });
}

void OmdropBackend::cancelSend()
{
    if (!m_activeSend || m_activeSend->state() == QProcess::NotRunning)
        return;
    QPointer<QProcess> process = m_activeSend;
    process->terminate();
    QTimer::singleShot(2000, this, [process] {
        if (process && process->state() != QProcess::NotRunning)
            process->kill();
    });
}

void OmdropBackend::setupDesktop()
{
    setBusy(true);
    start({QStringLiteral("setup"), QStringLiteral("--desktop")},
          [this](int code, const QByteArray &, const QByteArray &err) {
              setBusy(false);
              if (code != 0)
                  setError(QString::fromLocal8Bit(err).trimmed());
              else {
                  setError(QString());
                  refresh();
              }
          });
}
