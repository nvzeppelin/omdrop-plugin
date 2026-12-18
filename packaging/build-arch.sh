#!/usr/bin/env bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/build-common.sh"
require_unprivileged

command -v makepkg >/dev/null || {
    printf 'error: makepkg is required (install base-devel)\n' >&2
    exit 1
}
command -v sha256sum >/dev/null || {
    printf 'error: sha256sum is required\n' >&2
    exit 1
}

version=$(omdrop_version)
pkgbuild="$REPO_ROOT/omarchy-pkgs/pkgbuilds/omdrop/PKGBUILD"
pkgver=$(sed -n 's/^pkgver=//p' "$pkgbuild")
assert_version "$version" "$pkgver" "PKGBUILD"

output_dir=$(resolve_output_dir "${1:-}")
tmp_dir=$(mktemp -d)
trap 'rm -rf -- "$tmp_dir"' EXIT

build_dir="$tmp_dir/build"
package_dir="$tmp_dir/packages"
mkdir -p "$build_dir" "$package_dir"
cp -- "$pkgbuild" "$REPO_ROOT/omarchy-pkgs/pkgbuilds/omdrop/omdrop.install" "$build_dir/"

source_archive="$build_dir/omdrop-${version}.tar.gz"
create_source_archive "$version" "$source_archive"
source_sha=$(sha256sum "$source_archive" | awk '{print $1}')
sed -i "s/^sha256sums=.*/sha256sums=('${source_sha}')/" "$build_dir/PKGBUILD"

(cd "$build_dir" && PKGDEST="$package_dir" makepkg --cleanbuild --force --noconfirm)

shopt -s nullglob
packages=("$package_dir"/*.pkg.tar.zst)
copy_packages "$output_dir" "${packages[@]}"
