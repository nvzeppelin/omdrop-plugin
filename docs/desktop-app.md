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

The frontend requires CMake 3.21 or newer, a C++17 compiler, and Qt 6.4 or newer with Qt Quick, Qt Quick Controls 2, Qt Quick Dialogs, and Qt Widgets. Install the build dependencies for your distribution:

```sh
# Debian or Ubuntu
sudo apt install cmake g++ qt6-base-dev qt6-declarative-dev

# Fedora
sudo dnf install cmake gcc-c++ qt6-qtbase-devel qt6-qtdeclarative-devel

# Arch Linux
sudo pacman -S --needed cmake gcc qt6-base qt6-declarative
```

Configure, build, and install the frontend:

```sh
cmake -S desktop -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
cmake --build build --parallel
sudo cmake --install build
```

The standalone frontend still requires the packaged Omdrop runtime and the radio backend. The desktop executable uses `omdrop` from `PATH`, or `/usr/bin/omdrop` if it is not on `PATH`.

## Native package recipes

- Arch: `omarchy-pkgs/pkgbuilds/omdrop/PKGBUILD`
- Debian/Ubuntu: `debian/`
- Fedora: `packaging/fedora/omdrop.spec`

Install the recipe's build dependencies, then run the matching script as an ordinary user:

```sh
packaging/build-arch.sh
packaging/build-deb.sh
packaging/build-rpm.sh
```

Each script packages the current working tree and writes the package and SHA-256 file to `dist/`. Pass an output directory as the first argument to write elsewhere. GitHub Actions also builds Arch packages for x86_64 and aarch64, Debian packages for amd64, and Fedora packages for x86_64 on pull requests and version tags. Version tags publish the built packages as GitHub Release assets; publishing to distro repositories is a separate release/distribution step.

The local scripts require Git and GNU tar in addition to the dependencies declared by each distro's package recipe.
