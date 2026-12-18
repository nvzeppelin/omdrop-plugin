#pragma once

#include <QObject>
#include <QProcess>
#include <QPointer>
#include <QStringList>
#include <QVariantList>
#include <QVariantMap>

#include <functional>

class OmdropBackend final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap status READ status NOTIFY statusChanged)
    Q_PROPERTY(QVariantList peers READ peers NOTIFY peersChanged)
    Q_PROPERTY(QVariantList received READ received NOTIFY receivedChanged)
    Q_PROPERTY(QStringList senders READ senders NOTIFY sendersChanged)
    Q_PROPERTY(QString error READ error NOTIFY errorChanged)
    Q_PROPERTY(bool trayAvailable READ trayAvailable NOTIFY trayAvailableChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(bool sending READ sending NOTIFY sendingChanged)
    Q_PROPERTY(bool setup READ setup NOTIFY setupChanged)

public:
    explicit OmdropBackend(QObject *parent = nullptr);

    QVariantMap status() const;
    QVariantList peers() const;
    QVariantList received() const;
    QStringList senders() const;
    QString error() const;
    bool trayAvailable() const;
    bool busy() const;
    bool sending() const;
    bool setup() const;

    void setTrayAvailable(bool available);

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void refreshPeers(bool resolveNames = false);
    Q_INVOKABLE void cancelPeerScan();
    Q_INVOKABLE void setReceiving(bool enabled, const QString &window = QStringLiteral("10m"));
    Q_INVOKABLE void setVisibility(const QString &mode);
    Q_INVOKABLE void setReceiveMode(const QString &mode);
    Q_INVOKABLE void setOpenLinks(const QString &mode);
    Q_INVOKABLE void setSound(bool enabled);
    Q_INVOKABLE void setName(const QString &name);
    Q_INVOKABLE void setDirectory(const QString &path);
    Q_INVOKABLE void addSender(const QString &identifier);
    Q_INVOKABLE void removeSender(const QString &identifier);
    Q_INVOKABLE void openReceived(const QString &path);
    Q_INVOKABLE void sendTo(const QString &mac);
    Q_INVOKABLE void cancelSend();
    Q_INVOKABLE void setupDesktop();
    Q_INVOKABLE void dismissError();

signals:
    void statusChanged(const QVariantMap &status);
    void peersChanged(const QVariantList &peers);
    void receivedChanged(const QVariantList &received);
    void sendersChanged(const QStringList &senders);
    void errorChanged(const QString &error);
    void trayAvailableChanged();
    void busyChanged();
    void sendingChanged();
    void setupChanged();

private:
    QString executable() const;
    QProcess *start(const QStringList &arguments, std::function<void(int, const QByteArray &, const QByteArray &)> finished = {});
    void runSetting(const QStringList &arguments);
    void loadReceived();
    void loadSenders();
    void updateSetupState();
    void setError(const QString &message);
    void setBusy(bool busy);

    QVariantMap m_status;
    QVariantList m_peers;
    QVariantList m_received;
    QStringList m_senders;
    QString m_error;
    bool m_trayAvailable = false;
    bool m_busy = false;
    bool m_peerQueryRunning = false;
    bool m_cancellingPeerQuery = false;
    bool m_sendRunning = false;
    bool m_setup = false;
    QPointer<QProcess> m_activePeerQuery;
    QPointer<QProcess> m_activeSend;
};
