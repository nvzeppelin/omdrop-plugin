#!/usr/bin/env bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/build-common.sh"
require_unprivileged

command -v rpmbuild >/dev/null || {
    printf 'error: rpmbuild is required (install rpm-build)\n' >&2
    exit 1
}
command -v tar >/dev/null || {
    printf 'error: tar is required\n' >&2
    exit 1
}

version=$(omdrop_version)
spec_version=$(sed -n 's/^Version:[[:space:]]*//p' "$REPO_ROOT/packaging/fedora/omdrop.spec")
assert_version "$version" "$spec_version" "packaging/fedora/omdrop.spec"

output_dir=$(resolve_output_dir "${1:-}")
tmp_dir=$(mktemp -d)
trap 'rm -rf -- "$tmp_dir"' EXIT

top_dir="$tmp_dir/rpmbuild"
mkdir -p "$top_dir"/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS}
create_source_archive "$version" "$top_dir/SOURCES/omdrop-${version}.tar.gz"
cp -- "$REPO_ROOT/packaging/fedora/omdrop.spec" "$top_dir/SPECS/"

rpmbuild -ba --define "_topdir $top_dir" "$top_dir/SPECS/omdrop.spec"

mapfile -d '' -t packages < <(find "$top_dir/RPMS" -type f -name 'omdrop-*.rpm' -print0)
copy_packages "$output_dir" "${packages[@]}"
