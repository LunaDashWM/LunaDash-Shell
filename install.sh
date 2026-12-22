#!/usr/bin/env bash
set -euo pipefail

repo_url=https://github.com/LunaDashWM/LunaDash-Shell.git
slintlu_url=https://github.com/LunaDashWM/SlintLu.git
# Empty when the script is piped into bash: the source tree is downloaded below.
script_source=${BASH_SOURCE[0]:-}
script_dir=
[[ -z $script_source ]] || script_dir=$(cd -- "$(dirname -- "$script_source")" && pwd)
prefix=${HOME:?HOME must be set}/.local
custom_data_home=${XDG_DATA_HOME:-}
prefix_set=false
destdir=
dry_run=false
install_slintlu=false
check=auto
terminal_config=false
apps=false

usage() {
    cat <<'EOF'
Usage: ./install.sh [--prefix DIR] [--destdir DIR] [--install-slintlu] [--no-check] [--dry-run]
       ./install.sh --terminal-config [--dry-run]
       ./install.sh --apps [--dry-run]

Install this LunaDash Shell revision to PREFIX/share/lunadash/shell, and the
`lunadash-shell` launcher and `lunadash-app-theme` to PREFIX/bin.
By default, files go to ~/.local/share/lunadash/shell (or
XDG_DATA_HOME/lunadash/shell when XDG_DATA_HOME is set) and ~/.local/bin.
For a system install, use: sudo ./install.sh --prefix /usr

The shell runs on SlintLu (https://github.com/LunaDashWM/SlintLu).
  --install-slintlu  build and install SlintLu with cargo when it is missing
  --no-check         do not compile the shell with `slintlu check` first

  --terminal-config  only copy the Kitty, Fish, Starship and Fastfetch starters
                     from extras/terminal/ into your config directory. An app whose
                     settings already exist is left alone.
  --apps             only pick everyday applications (browsers, editors, media,
                     fonts, input method, Kitty, Fish, ...) to install on Arch
                     with pacman, or yay for the AUR. Nothing is upgraded.

When run from a downloaded installer without the source tree, the script
fetches the current main branch first. It requires git and Bash.
EOF
}

while (($#)); do
    case "$1" in
        --prefix) (($# >= 2)) || { usage >&2; exit 2; }; prefix=$2; prefix_set=true; shift ;;
        --destdir) (($# >= 2)) || { usage >&2; exit 2; }; destdir=$2; shift ;;
        --install-slintlu) install_slintlu=true ;;
        --no-check) check=false ;;
        --terminal-config) terminal_config=true ;;
        --apps) apps=true ;;
        --dry-run) dry_run=true ;;
        --help|-h) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

if [[ -z $script_dir || ! -f $script_dir/shell.slint ]]; then
    command -v git >/dev/null 2>&1 || { echo 'git is required to download LunaDash-Shell.' >&2; exit 1; }
    checkout=$(mktemp -d "${TMPDIR:-/tmp}/lunadash-shell.XXXXXXXX")
    trap 'rm -rf -- "$checkout"' EXIT
    git -c maintenance.auto=false clone --quiet --depth 1 --branch main "$repo_url" "$checkout"
    args=()
    $prefix_set && args+=(--prefix "$prefix")
    [[ -z $destdir ]] || args+=(--destdir "$destdir")
    $install_slintlu && args+=(--install-slintlu)
    [[ $check == false ]] && args+=(--no-check)
    $terminal_config && args+=(--terminal-config)
    $apps && args+=(--apps)
    $dry_run && args+=(--dry-run)
    "$checkout/install.sh" "${args[@]}"
    exit $?
fi

# Each app's starter is copied whole, and only when none of its files exist yet,
# so a starter is never mixed into settings of your own.
copy_terminal_config() {
    ((EUID)) || { echo 'Run --terminal-config as your own user, not root.' >&2; exit 2; }
    local config=${XDG_CONFIG_HOME:-$HOME/.config} app file found
    [[ $config == /* ]] || { echo 'XDG_CONFIG_HOME must be an absolute path.' >&2; exit 2; }
    local -A apps=(
        [kitty]='kitty/kitty.conf kitty/lunadash.conf kitty/__custom__.conf'
        [fish]='fish/config.fish fish/__custom__.fish'
        [starship]='starship.toml'
        [fastfetch]='fastfetch/config.jsonc'
    )
    for app in kitty fish starship fastfetch; do
        found=
        for file in ${apps[$app]}; do
            if [[ -e $config/$file || -L $config/$file ]]; then found=$file; break; fi
        done
        if [[ -n $found ]]; then
            printf 'Kept your %s settings (%s exists)\n' "$app" "$config/$found"
            continue
        fi
        for file in ${apps[$app]}; do
            if $dry_run; then
                printf 'Would copy %s\n' "$config/$file"
            else
                install -D -m 0600 -- "$script_dir/extras/terminal/$file" "$config/$file"
                printf 'Copied %s\n' "$config/$file"
            fi
        done
    done
}

if $terminal_config; then
    copy_terminal_config
    exit 0
fi
if $apps; then
    if $dry_run; then exec bash "$script_dir/extras/apps.sh" --dry-run; fi
    exec bash "$script_dir/extras/apps.sh"
fi

if $prefix_set; then
    [[ $prefix == /* ]] || { echo 'PREFIX must be an absolute path.' >&2; exit 2; }
    data_directory=${prefix%/}/share
    bin_directory=${prefix%/}/bin
else
    data_directory=${custom_data_home:-$HOME/.local/share}
    [[ $data_directory == /* ]] || { echo 'XDG_DATA_HOME must be an absolute path.' >&2; exit 2; }
    bin_directory=$HOME/.local/bin
fi
shell_directory=${data_directory%/}/lunadash/shell
destination=${destdir%/}$shell_directory
launcher=${destdir%/}${bin_directory%/}/lunadash-shell
app_theme=${destdir%/}${bin_directory%/}/lunadash-app-theme
[[ $destination == /* ]] || { echo 'DESTDIR and PREFIX must form an absolute path.' >&2; exit 2; }

# SlintLu: use the one on PATH, or build it when asked to.
find_slintlu() {
    command -v slintlu 2>/dev/null || { [[ -x $HOME/.cargo/bin/slintlu ]] && echo "$HOME/.cargo/bin/slintlu"; } || true
}
slintlu=$(find_slintlu)
if [[ -z $slintlu ]] && $install_slintlu && ! $dry_run; then
    command -v cargo >/dev/null 2>&1 || { echo 'cargo is required to build SlintLu (https://rustup.rs).' >&2; exit 1; }
    echo 'Building SlintLu with cargo (this takes a few minutes)…'
    cargo install --locked --git "$slintlu_url" slintlu
    slintlu=$(find_slintlu)
fi

if $dry_run; then
    printf 'Would install LunaDash Shell from %s to %s\n' "$script_dir" "$destination"
    printf 'Would install the launcher to %s\n' "$launcher"
    printf 'Would install %s\n' "$app_theme"
    printf 'SlintLu: %s\n' "${slintlu:-not found}"
    exit 0
fi

if [[ -n $slintlu && $check != false ]]; then
    "$slintlu" check "$script_dir" >/dev/null || { echo 'The shell does not compile with this SlintLu; not installing.' >&2; exit 1; }
fi

parent=$(dirname -- "$destination")
install -d -m 0755 -- "$parent"
stage=$(mktemp -d "$parent/.lunadash-shell-stage.XXXXXXXX")
cleanup() { rm -rf -- "$stage"; }
trap cleanup EXIT
while IFS= read -r -d '' file; do
    relative=${file#"$script_dir"/}
    case "$relative" in
        .git/*|.github/*|bin/*|extras/*|packaging/*|scripts/*|tests/*)
            continue
            ;;
        *.slint|*.po|theme.json|*.svg|*.png|*.jpg|*.jpeg|*.webp|*.ttf|LICENSE|*-LICENSE.txt)
            install -D -m 0644 -- "$file" "$stage/$relative"
            ;;
    esac
done < <(find "$script_dir" -type f -print0)
[[ -f $stage/shell.slint ]] || { echo 'shell.slint is missing from the install set.' >&2; exit 1; }
chmod 0755 "$stage"

rm -rf -- "$destination"
mv -- "$stage" "$destination"
trap - EXIT

install -d -m 0755 -- "$(dirname -- "$launcher")"
# Quote the literal path for the POSIX shell used by the generated launcher.
# An apostrophe must close the quote, emit an escaped apostrophe, then reopen it.
quoted_shell_directory=${shell_directory//\'/\'\\\'\'}
cat > "$launcher" <<EOF
#!/bin/sh
# Starts the LunaDash shell with SlintLu. Extra arguments are options of \`slintlu run\`.
slintlu=\$(command -v slintlu || printf '%s\n' "\$HOME/.cargo/bin/slintlu")
exec "\$slintlu" --config '$quoted_shell_directory' "\$@"
EOF
chmod 0755 "$launcher"
install -m 0755 -- "$script_dir/bin/lunadash-app-theme" "$app_theme"

printf 'Installed LunaDash Shell to %s\n' "$destination"
printf 'Installed the launcher %s\n' "$launcher"
printf 'Installed %s\n' "$app_theme"
if [[ -z $slintlu ]]; then
    printf '\nSlintLu was not found. Install it with ./install.sh --install-slintlu or:\n'
    printf '  cargo install --locked --git %s slintlu\n' "$slintlu_url"
fi
