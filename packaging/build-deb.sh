#!/usr/bin/env bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/build-common.sh"
require_unprivileged

command -v dpkg-buildpackage >/dev/null || {
    printf 'error: dpkg-buildpackage is required (install dpkg-dev and debhelper)\n' >&2
    exit 1
}
command -v tar >/dev/null || {
    printf 'error: tar is required\n' >&2
    exit 1
}

version=$(omdrop_version)
debian_version=$(sed -n '1s/^[^(]*(\([^)]*\)).*/\1/p' "$REPO_ROOT/debian/changelog")
debian_version=${debian_version%%-*}
assert_version "$version" "$debian_version" "debian/changelog"

output_dir=$(resolve_output_dir "${1:-}")
tmp_dir=$(mktemp -d)
trap 'rm -rf -- "$tmp_dir"' EXIT

source_archive="$tmp_dir/omdrop-${version}.tar.gz"
create_source_archive "$version" "$source_archive"
mkdir -p "$tmp_dir/source"
tar -xzf "$source_archive" -C "$tmp_dir/source"

source_dir="$tmp_dir/source/omdrop-plugin-${version}"
(cd "$source_dir" && dpkg-buildpackage -us -uc -b)

shopt -s nullglob
packages=("$tmp_dir/source"/omdrop_*.deb)
copy_packages "$output_dir" "${packages[@]}"
