Name:           omdrop
Version:        1.0.1
Release:        1%{?dist}
Summary:        Send and receive files with nearby Apple devices
License:        MIT
URL:            https://github.com/netmojo-systems/omdrop-plugin
Source0:        %{name}-%{version}.tar.gz
BuildRequires:  cargo >= 1.88
BuildRequires:  rust >= 1.88
BuildRequires:  cmake
BuildRequires:  gcc-c++
BuildRequires:  openssl-devel
BuildRequires:  pkgconfig
BuildRequires:  qt6-qtbase-devel
BuildRequires:  qt6-qtdeclarative-devel
Requires:       polkit
Requires:       systemd
Requires:       xdg-utils
Requires:       qt6-qtbase-gui
Requires:       qt6-qtdeclarative
Recommends:     libnotify

%description
Omdrop provides a desktop application, command line tools, and a receiver for
Apple AirDrop transfers. A compatible radio backend and supported Wi-Fi
hardware are required and are installed separately.

%prep
%autosetup -n omdrop-plugin-%{version}

%build
cargo build --locked --release --workspace --manifest-path core/Cargo.toml
cmake -S desktop -B build-desktop -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=%{_prefix}
cmake --build build-desktop --parallel

%install
DESTDIR=%{buildroot} cmake --install build-desktop
install -Dm755 core/target/release/omdrop %{buildroot}%{_bindir}/omdrop
install -Dm755 core/target/release/omdrop-radio core/target/release/omdrop-receiver \
    core/target/release/omdrop-adv core/target/release/airdrop-send \
    core/target/release/send-to-peer -t %{buildroot}%{_libdir}/omdrop-core
install -Dm644 share/airdrop-receiver.service %{buildroot}%{_datadir}/omdrop/share/airdrop-receiver.service
install -Dm644 core/packaging/org.omarchy.omdrop.radio.policy \
    %{buildroot}%{_datadir}/polkit-1/actions/org.omarchy.omdrop.radio.policy
install -Dm644 desktop/omdrop.desktop %{buildroot}%{_datadir}/applications/omdrop.desktop
install -Dm644 desktop/omdrop.svg %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/omdrop.svg
install -Dm644 LICENSE %{buildroot}%{_datadir}/licenses/omdrop/LICENSE
install -Dm644 manifest.json Panel.qml Radar.qml OmdropIcon.qml EveryBar.js preview.png README.md \
    %{buildroot}%{_datadir}/omdrop/
cp -a share/sounds %{buildroot}%{_datadir}/omdrop/share/
cp -a skills docs %{buildroot}%{_datadir}/omdrop/

%check
cargo test --locked --workspace --manifest-path core/Cargo.toml

%files
%{_bindir}/omdrop
%{_bindir}/omdrop-desktop
%{_libdir}/omdrop-core/
%{_datadir}/omdrop/
%{_datadir}/applications/omdrop.desktop
%{_datadir}/icons/hicolor/scalable/apps/omdrop.svg
%{_datadir}/polkit-1/actions/org.omarchy.omdrop.radio.policy
%{_datadir}/licenses/omdrop/LICENSE
