# Handoff: Standalone Linux Desktop App

## Current state

- Repository: `nvzeppelin/omdrop-plugin`
- Working branch: `copilot/standalone-linux-desktop-app`
- Base branch: `main` (the local and `origin/main` refs were both `bdacf3b6e72efd113de63b3b0f8077483c3b6fde` when verified)
- Latest commit before this handoff: `4954ebb` (`Add standalone Linux desktop app`)
- Draft pull request: [#1](https://github.com/nvzeppelin/omdrop-plugin/pull/1)
- The desktop-app implementation is committed and pushed. This handoff file is the only intended follow-up change.

## Original goal and design

Create a standalone application for general Linux distributions using Omdrop's existing UI workflows and behavior, without breaking the Omarchy plugin. The chosen design is a Qt Quick desktop window with a system tray entry. The existing `/usr/bin/omdrop` CLI remains the app's behavior/state interface; its panel command arguments, JSON responses, settings, and exit codes must remain compatible.

## Implementation summary

- `desktop/` contains the Qt Quick UI, C++ `QProcess` backend, startup/tray integration, desktop entry, icon, and CMake build/install configuration.
- The UI covers receiving, duration and visibility controls, contacts/settings, received files, nearby discovery, file selection, sending, and send cancellation.
- `omdrop setup --desktop` supports generic desktop setup. Existing Omarchy plugin setup is preserved and only used when the Omarchy shell tools are present.
- Generic desktop opener and notification fallbacks use `xdg-open` and `notify-send`.
- Native package recipes were added for Arch (`omarchy-pkgs/pkgbuilds/omdrop/PKGBUILD`), Debian/Ubuntu (`debian/`), and Fedora (`packaging/fedora/omdrop.spec`).
- Documentation was updated in `README.md`, `core/README.md`, `CONTRIBUTING.md`, and `docs/desktop-app.md`.
- The version-1 radio backend contract and hardware requirements remain unchanged.

## Validation and known limitations

- Passed: Rust workspace check, Clippy, formatting, installer unittest suite (15 tests), packaging syntax checks, Debian changelog parsing, and SVG parsing.
- The Rust CLI integration test binary compiled, but test execution was refused because this environment runs as root. The test guard is intentional; do not bypass it. Run runtime tests as an ordinary user.
- The Qt/CMake app build and native package builds were not verified because the required Qt/CMake toolchain was unavailable. An attempt to obtain system dependencies was denied.
- No live-radio testing was performed; tests must not transmit or depend on the machine's radio hardware.

For the repository's required commands and contribution evidence, read `CONTRIBUTING.md`. In particular, it documents ordinary-user Rust tests, the Qt build commands, and the requirement to include real-hardware evidence when protocol behavior changes.

## Picking up the work

1. Start from `copilot/standalone-linux-desktop-app`; do not recreate or overwrite the existing implementation.
2. Read `CONTRIBUTING.md` and this handoff before making changes. Preserve unrelated work and avoid destructive Git operations.
3. If continuing UI/build work, install or use an authorized Qt 6.4+ and CMake toolchain, then run:

   ```bash
   cmake -S desktop -B build-desktop -DCMAKE_BUILD_TYPE=Release
   cmake --build build-desktop
   ```

4. Run required Rust and installer checks as an ordinary user, following `CONTRIBUTING.md`. Do not run the checkout as root or point polkit/systemd at the checkout.
5. The existing draft PR is already open. Update it only if further branch changes require an updated summary; do not open a duplicate.
