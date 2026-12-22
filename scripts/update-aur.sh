#!/usr/bin/env bash
# Updates the slintlu and lunadash-shell AUR packages.
#
# Usage: scripts/update-aur.sh [REF] [--push]
#
# lunadash-shell is built from REF of this repository (default: HEAD), slintlu
# from SlintLu's current main. The PKGBUILD templates come from packaging/aur/
# at REF. Without --push the resulting AUR commits are only shown. Needs git,
# makepkg and updpkgsums (pacman-contrib); makepkg does not run as root.
# Nothing is compiled.
set -euo pipefail

project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
ref=HEAD
push=false
for argument in "$@"; do
    case $argument in
        --push) push=true ;;
        -*) echo "Unknown option: $argument" >&2; exit 2 ;;
        *) ref=$argument ;;
    esac
done

work=$(mktemp -d "${TMPDIR:-/tmp}/lunadash-shell-aur.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT

commit=$(git -C "$project_dir" rev-parse --verify "$ref^{commit}")
show() { git -C "$project_dir" show "$commit:$1"; }
srcinfo_value() { sed -n "s/^\t$2 = //p" "$1/.SRCINFO" 2>/dev/null | head -n 1; }

# update_package <name> <commit> <pkgver>
update_package() {
    local name=$1 pin=$2 version=$3 repo=$work/aur-$1 old_version old_release release
    git clone --quiet "https://aur.archlinux.org/$name.git" "$repo"
    git -C "$repo" remote set-url --push origin "ssh://aur@aur.archlinux.org/$name.git"
    old_version=$(srcinfo_value "$repo" pkgver)
    old_release=$(srcinfo_value "$repo" pkgrel)
    if [[ -n $old_version ]] && (($(vercmp "$version" "$old_version") < 0)); then
        echo "$name: $version is older than the published $old_version; not downgrading" >&2
        exit 1
    fi

    show "packaging/aur/$name/PKGBUILD" > "$repo/PKGBUILD.new"
    write_pkgbuild() {
        sed -e "s/^_commit=.*/_commit=$pin/" -e "s/^pkgver=.*/pkgver=$version/" \
            -e "s/^pkgrel=.*/pkgrel=$1/" "$repo/PKGBUILD.new" > "$repo/PKGBUILD"
        (cd "$repo" && updpkgsums >/dev/null)
    }
    # A new version starts at pkgrel 1; a changed template for the same version bumps pkgrel.
    release=1
    if [[ $old_version == "$version" ]]; then
        release=$old_release
        write_pkgbuild "$release"
        git -C "$repo" diff --quiet -- PKGBUILD || release=$((old_release + 1))
    fi
    write_pkgbuild "$release"
    rm -f "$repo/PKGBUILD.new"
    (cd "$repo" && makepkg --printsrcinfo > .SRCINFO)
    printf '*\n!PKGBUILD\n!.SRCINFO\n!.gitignore\n' > "$repo/.gitignore"

    git -C "$repo" add -f PKGBUILD .SRCINFO .gitignore
    if git -C "$repo" diff --cached --quiet; then
        echo "$name: already at $version-$release"
        return
    fi
    git -C "$repo" commit --quiet -m "Update to $version-$release"
    echo "$name: $old_version-$old_release -> $version-$release"
    if $push; then
        git -C "$repo" push --quiet origin HEAD:master
    else
        git -C "$repo" --no-pager show --stat --format='%s' HEAD
    fi
}

slintlu=$work/SlintLu
git clone --quiet https://github.com/LunaDashWM/SlintLu.git "$slintlu"
slintlu_commit=$(git -C "$slintlu" rev-parse HEAD)
slintlu_version=$(sed -n 's/^version = "\(.*\)"$/\1/p' "$slintlu/Cargo.toml" | head -n 1)
update_package slintlu "$slintlu_commit" \
    "${slintlu_version:-0}.r$(git -C "$slintlu" rev-list --count HEAD).g$(git -C "$slintlu" rev-parse --short=7 HEAD)"

update_package lunadash-shell "$commit" \
    "0.r$(git -C "$project_dir" rev-list --count "$commit").g$(git -C "$project_dir" rev-parse --short=7 "$commit")"
