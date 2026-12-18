#!/usr/bin/env bash
set -euo pipefail

PACKAGING_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "$PACKAGING_DIR/.." && pwd)

omdrop_version() {
    local version
    version=$(awk -F '"' '/"version"[[:space:]]*:/ { print $4; exit }' "$REPO_ROOT/manifest.json")
    [[ "$version" =~ ^[0-9][A-Za-z0-9.+~]*$ ]] || {
        printf 'error: invalid or missing version in manifest.json: %s\n' "$version" >&2
        return 1
    }
    printf '%s\n' "$version"
}

require_unprivileged() {
    if (( EUID == 0 )); then
        printf 'error: package builds must run as an ordinary user, not root\n' >&2
        return 1
    fi
}

resolve_output_dir() {
    local output_dir=${1:-"$REPO_ROOT/dist"}
    mkdir -p -- "$output_dir"
    cd -- "$output_dir" && pwd
}

create_source_archive() {
    local version=$1
    local archive=$2
    local path

    command -v git >/dev/null || {
        printf 'error: git is required to package the current working tree\n' >&2
        return 1
    }
    command -v tar >/dev/null || {
        printf 'error: tar is required\n' >&2
        return 1
    }

    git -C "$REPO_ROOT" ls-files --cached --others --exclude-standard -z |
        while IFS= read -r -d '' path; do
            case "$path" in
                .vscode/*|build/*|build-desktop/*|dist/*|core/target/*|target/*)
                    continue
                    ;;
            esac
            if [[ -e "$REPO_ROOT/$path" || -L "$REPO_ROOT/$path" ]]; then
                printf '%s\0' "$path"
            fi
        done |
        tar -C "$REPO_ROOT" --create --gzip --file="$archive" \
            --transform="s,^,omdrop-plugin-${version}/," --null --files-from=-
}

assert_version() {
    local expected=$1
    local actual=$2
    local source=$3

    if [[ "$actual" != "$expected" ]]; then
        printf 'error: manifest version %s does not match %s version %s\n' \
            "$expected" "$source" "$actual" >&2
        return 1
    fi
}

copy_packages() {
    local output_dir=$1
    shift
    local package

    if (( $# == 0 )); then
        printf 'error: package build produced no packages\n' >&2
        return 1
    fi

    for package in "$@"; do
        cp -- "$package" "$output_dir/"
        (
            cd -- "$output_dir"
            sha256sum "$(basename -- "$package")"
        ) > "$output_dir/$(basename -- "$package").sha256"
    done
}
