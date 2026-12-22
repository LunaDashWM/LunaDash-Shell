#!/usr/bin/env bash
# Everyday applications for an Arch desktop, picked from a list: ./install.sh --apps
# Official packages come from pacman, the rest from the AUR through yay (built
# first when missing, after showing its recipe). pacman and yay ask before they
# install anything, and nothing is upgraded.
set -euo pipefail

dry_run=false
[[ ${1:-} == --dry-run ]] && dry_run=true

labels=(
    'Basic utilities' 'Fonts' 'Input method' 'Network shares' 'Media tools'
    'LibreOffice' 'Chromium' 'Google Chrome' 'Discord' 'Zed' 'Visual Studio Code'
    'OBS Studio' 'Spotify' 'ProtonPlus' 'Kitty' 'Fish' 'FileZilla' 'htop' 'Nmap' 'Tor'
)
packages=(
    'xdg-utils xdg-user-dirs unzip zip rsync jq playerctl gnome-keyring'
    'noto-fonts-cjk ttf-jetbrains-mono ttf-jetbrains-mono-nerd'
    'fcitx5 fcitx5-gtk fcitx5-chewing fcitx5-rime'
    'gvfs-smb'
    'mpv imv ffmpegthumbnailer'
    'libreoffice-fresh libreoffice-fresh-zh-tw'
    'chromium' 'google-chrome' 'discord' 'zed' 'visual-studio-code-bin'
    'obs-studio' 'spotify' 'protonplus' 'kitty' 'fish' 'filezilla' 'htop' 'nmap' 'tor'
)

command -v pacman >/dev/null 2>&1 || { echo '--apps needs Arch Linux (pacman).' >&2; exit 1; }
((EUID)) || { echo 'Run --apps as your own user; it asks for sudo when needed.' >&2; exit 2; }
# Questions come from the terminal, also when this script was piped into bash.
{ exec 3</dev/tty; } 2>/dev/null || { echo '--apps needs a terminal.' >&2; exit 2; }

run() {
    printf '+ '; printf '%q ' "$@"; printf '\n'
    $dry_run || "$@" <&3
}

all_installed() {
    local package
    for package in $1; do pacman -Qq "$package" >/dev/null 2>&1 || return 1; done
}

selected=()
for _ in "${labels[@]}"; do selected+=(0); done
while true; do
    for i in "${!labels[@]}"; do
        mark=' '; note=
        [[ ${selected[$i]} == 1 ]] && mark=x
        all_installed "${packages[$i]}" && note='installed'
        printf ' %2d [%s] %-20s %s\n' "$((i + 1))" "$mark" "${labels[$i]}" "$note"
    done
    printf 'Numbers toggle; all, none, -N leaves one out (all -3). Enter to continue.\n> '
    IFS= read -r answer <&3 || exit 1
    [[ -z ${answer// } ]] && break
    read -ra tokens <<< "$answer"
    valid=true
    for token in "${tokens[@]}"; do
        [[ $token == all || $token == none ]] && continue
        [[ $token =~ ^-?[0-9]+$ ]] && ((${token#-} >= 1 && ${token#-} <= ${#labels[@]})) || valid=false
    done
    $valid || { echo 'Not a choice; nothing changed.'; continue; }
    for token in "${tokens[@]}"; do
        case $token in
            all) for i in "${!selected[@]}"; do selected[$i]=1; done ;;
            none) for i in "${!selected[@]}"; do selected[$i]=0; done ;;
            -*) selected[$((-token - 1))]=0 ;;
            *) i=$((token - 1)); selected[$i]=$((1 - selected[i])) ;;
        esac
    done
done

official=() aur=()
for i in "${!labels[@]}"; do
    [[ ${selected[$i]} == 1 ]] || continue
    for package in ${packages[$i]}; do
        pacman -Qq "$package" >/dev/null 2>&1 && continue
        if pacman -Si "$package" >/dev/null 2>&1; then official+=("$package"); else aur+=("$package"); fi
    done
done
((${#official[@]} + ${#aur[@]})) || { echo 'Nothing to install.'; exit 0; }

((${#official[@]})) && run sudo pacman -S --needed -- "${official[@]}"
if ((${#aur[@]})); then
    if ! command -v yay >/dev/null 2>&1; then
        echo "From the AUR: ${aur[*]}. That needs yay; AUR recipes are community code, not Arch packages."
        if $dry_run; then
            echo '+ Fetch yay from the AUR, show its PKGBUILD, makepkg --syncdeps --install'
        else
            work=$(mktemp -d "${TMPDIR:-/tmp}/lunadash-yay.XXXXXXXX")
            trap 'rm -rf -- "$work"' EXIT
            git -c maintenance.auto=false clone --quiet --depth 1 https://aur.archlinux.org/yay.git "$work"
            cat -- "$work/PKGBUILD"
            printf 'Build and install yay from this recipe? [y/N] '
            IFS= read -r answer <&3 || exit 1
            [[ ${answer,,} == y || ${answer,,} == yes ]] || { echo "Skipped: ${aur[*]}"; exit 0; }
            (cd -- "$work" && run makepkg --syncdeps --install)
        fi
    fi
    run yay -S --needed -- "${aur[@]}"
fi
