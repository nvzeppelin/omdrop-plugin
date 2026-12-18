#include "backend.h"

#include <QAction>
#include <QApplication>
#include <QFileInfo>
#include <QIcon>
#include <QMenu>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QSystemTrayIcon>
#include <QWindow>
#include <QUrl>

int main(int argc, char *argv[])
{
    QApplication app(argc, argv);
    QQuickStyle::setStyle(QStringLiteral("Material"));
    QCoreApplication::setApplicationName(QStringLiteral("Omdrop"));
    QCoreApplication::setApplicationVersion(QStringLiteral("1.0.1"));
    QCoreApplication::setOrganizationName(QStringLiteral("Netmojo Systems"));
    QApplication::setQuitOnLastWindowClosed(false);

    OmdropBackend backend;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("backend"), &backend);
    engine.load(QUrl(QStringLiteral("qrc:/qt/qml/Omdrop/Desktop/Main.qml")));
    if (engine.rootObjects().isEmpty())
        return 1;

    auto *window = qobject_cast<QWindow *>(engine.rootObjects().constFirst());
    if (!window)
        return 1;

    QSystemTrayIcon tray;
    QMenu menu;
    QAction *showAction = menu.addAction(QObject::tr("Open Omdrop"));
    QAction *toggleAction = menu.addAction(QObject::tr("Turn receiving on"));
    menu.addSeparator();
    QAction *quitAction = menu.addAction(QObject::tr("Quit"));
    tray.setContextMenu(&menu);

    const QString iconPath = QStringLiteral("/usr/share/icons/hicolor/scalable/apps/omdrop.svg");
    QIcon icon = QFileInfo::exists(iconPath) ? QIcon(iconPath) : QIcon::fromTheme("network-wireless");
    app.setWindowIcon(icon);
    tray.setIcon(icon);
    tray.setToolTip(QObject::tr("Omdrop"));
    backend.setTrayAvailable(QSystemTrayIcon::isSystemTrayAvailable());
    if (backend.trayAvailable())
        tray.show();
    else
        QApplication::setQuitOnLastWindowClosed(true);

    QObject::connect(showAction, &QAction::triggered, window, [window] {
        window->show();
        window->raise();
        window->requestActivate();
    });
    QObject::connect(toggleAction, &QAction::triggered, &backend, [&backend] {
        backend.setReceiving(!backend.status().value(QStringLiteral("receiving")).toBool());
    });
    QObject::connect(quitAction, &QAction::triggered, &app, &QApplication::quit);
    QObject::connect(&tray, &QSystemTrayIcon::activated, window,
                     [window](QSystemTrayIcon::ActivationReason reason) {
                         if (reason != QSystemTrayIcon::Trigger)
                             return;
                         if (window->isVisible())
                             window->hide();
                         else {
                             window->show();
                             window->raise();
                             window->requestActivate();
                         }
                     });
    QObject::connect(&backend, &OmdropBackend::statusChanged, &app,
                     [&toggleAction](const QVariantMap &status) {
                         toggleAction->setText(status.value(QStringLiteral("receiving")).toBool()
                                                   ? QObject::tr("Turn receiving off")
                                                   : QObject::tr("Turn receiving on"));
                     });

    window->show();
    backend.refresh();
    return app.exec();
}
