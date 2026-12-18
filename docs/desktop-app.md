# Standalone Linux desktop app

The standalone app uses Qt Quick and the same `/usr/bin/omdrop` commands as the Omarchy panel. It opens as a regular window, provides a system tray entry when the desktop has a tray host, and includes controls for receiving, sending, nearby-device discovery, known senders, recent transfers, and settings. If no tray host is available, closing the window exits the app.

## Requirements

- Qt 6.4 or newer, including Qt Quick Controls, Qt Quick Dialogs, and Qt Widgets.
- The Omdrop Rust runtime and a systemd user session.
- A separate version 1 radio backend that supports the computer's Wi-Fi hardware. The app does not replace or install the radio backend.
- `notify-send` (`libnotify`) for generic desktop notifications and receive-request action buttons. Without it, Ask to receive cannot show a prompt.

## Setup

Install the distro package, launch **Omdrop**, and choose **Set up Omdrop for this desktop**. From a terminal, the same setup is:

```sh
omdrop setup --desktop
```

This creates the per-user receiving service and received-link handler without linking or enabling the Omarchy bar widget. `omdrop setup` keeps the Omarchy integration when Omarchy's plugin tools are present; on other desktops it performs generic setup.

Generic completion notifications display the received filename but do not open it. Open a received item from the app only when you choose to; received links remain restricted to `http` and `https`, and the receiver's existing size, member-count, and disk-space limits are unchanged.

## Build

Build and install the frontend:

```sh
cmake -S desktop -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
cmake --build build
sudo cmake --install build
```

The standalone frontend still requires the packaged Omdrop runtime and the radio backend. The desktop executable uses `omdrop` from `PATH`, or `/usr/bin/omdrop` if it is not on `PATH`.

## Native package recipes

- Arch: `omarchy-pkgs/pkgbuilds/omdrop/PKGBUILD`
- Debian/Ubuntu: `debian/`
- Fedora: `packaging/fedora/omdrop.spec`

Debian builds use `dpkg-buildpackage -us -uc` from the repository root. Fedora builds use the spec after placing the versioned source archive in the RPM build tree's `SOURCES` directory. These recipes build local packages; publishing distro repository packages is a separate release/distribution step.
