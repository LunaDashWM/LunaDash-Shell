# LunaDash Shell

The desktop interface of LunaDash: panel, dock, launcher, dashboard, notifications, lock
screen and settings. It is written entirely in [Slint](https://slint.dev) and runs on
[SlintLu](https://github.com/LunaDashWM/SlintLu), which turns Slint files into Wayland
layer-shell windows and provides the desktop services (audio, network, notifications, MPRIS,
tray, polkit, PAM, idle, clipboard, …). There is no C++, QML or JavaScript in this repository.

It works best on the LunaDash compositor, which starts it as the session shell and sends it
keyboard shortcuts (launcher, settings, wallpaper picker, power menu, …). On LunaDash the
wallpaper and the language are the desktop's own: choosing them in the shell changes them for
LunaDash, and changes made in LunaDash show up in the shell. It also runs on niri, Hyprland and
Sway, where it keeps its own settings.

## Features

- **Look** — like a printed form: thin outlines, nearly square corners, monospace with large
  serif titles, and what is chosen in paper white. The bar is a row of floating islands over
  the wallpaper, and the dashboard, launcher, power menu, dock, popouts, OSD and notifications
  are floating cards that slide in from their edge. The font is the one picked in Settings,
  else the desktop's monospace one; the system's fallback fonts supply glyphs it lacks.
- **Bar** — on any screen edge, as islands: neighbouring items share one, separators split
  them, and the window title, media, CPU / memory and the clock float on their own. Items:
  the launcher (with the LunaDash logo or that of any of 54 operating systems, in the bar's
  colour), numbered workspaces and a taskbar with every window's icon (click to switch, middle-click to close),
  like waybar's, focused window, media, CPU / memory, tray, clock with
  calendar, clipboard history, network, Bluetooth, volume, battery, notifications, settings
  and power.
- **Dashboard** — an overview (your picture, the machine, the time, the month, processor /
  memory / disk rings, now playing, quick toggles and style profiles to switch between), media
  player, per-core performance and notification history, with quick toggles (Wi-Fi, Bluetooth,
  do not disturb, keep awake, dark mode) and volume / brightness sliders beside them.
- **Window switcher** — Alt+Tab shows large pictures of the windows; Super+Tab the workspaces.
- **Launcher** — a list of installed applications with their icon, name and description,
  frequently used first; fuzzy search, Up / Down / Page Up / Page Down to move, right-click to
  pin to the dock.
- **Desktop menu** — right-click the desktop for applications, terminal, files, wallpaper,
  dashboard, settings, lock and power. Settings → Desktop menu shows, hides and reorders the
  entries, adds separators and adds commands of your own. Those commands start without a
  shell (SlintLu's `Shell.run`): quotes group words, but pipes, variables and `;` reach the
  program as text.
- **Dock** — off by default (Settings → Dock): pinned applications and open windows grouped
  per application; click to open, focus or cycle windows.
- **Wallpaper** — a picker with thumbnails for any folder. A new wallpaper is revealed over the
  old one by a fade, wipe, growing disc or zoom (random by default; Settings → Wallpaper →
  Transition).
- **Desktop widgets** — a clock, a calendar, a greeting, resource gauges,
  network traffic, graphics card meters, now playing, a picture frame and a note on the
  wallpaper. The widgets button on the bar (or the desktop menu) opens an editor to move,
  resize, reshape, add and remove them; nothing changes until you save.
- **Audio lines** — what is playing, as thin lines of its frequencies along the bottom or top
  of the desktop (Settings → Desktop widgets), also as a widget. They only listen while
  something plays.
- **Style profiles** — save the look of the desktop (appearance, bar, dock, desktop menu,
  wallpaper and widgets) under a name and switch between looks (Settings → Style profiles).
- **Notifications** — pop-ups with actions and images, history, do not disturb.
- **Lock screen** — PAM authentication, automatic locking after inactivity and before sleep.
- **Polkit dialog**, **power menu**, **volume / brightness OSD**, **welcome card**.
- **Settings** — a quick page (wallpaper, light and dark, a colour wheel and an eyedropper for
  the accent, the bar and the screen), then appearance (mode, palettes, transparency, animations), style profiles,
  wallpaper, desktop widgets, bar (position, items), dock, desktop menu, notifications,
  power and lock, language and about (the machine's processor, graphics, memory, storage,
  displays and system). The eyedropper needs `grim`.
- **Translations** — English and Traditional Chinese (`i18n/zh_TW.po`).

Settings are stored by SlintLu in `$XDG_STATE_HOME/slintlu`. The colours come from
[`theme.json`](theme.json).

## Install

```sh
git clone https://github.com/LunaDashWM/LunaDash-Shell.git
cd LunaDash-Shell
./install.sh --install-slintlu
```

This installs the shell to `~/.local/share/lunadash/shell` (or
`$XDG_DATA_HOME/lunadash/shell`) and a `lunadash-shell` launcher to `~/.local/bin`.
`--install-slintlu` builds SlintLu with `cargo` when it is not installed yet (it needs Rust and
the Wayland, xkbcommon, fontconfig and PAM development packages); without it the installer
only prints the command. When SlintLu is present, the shell is compiled with `slintlu check`
before anything is replaced.

For a system install use `sudo ./install.sh --prefix /usr`; packagers can add
`--destdir DIR`. `--dry-run` shows what would happen. To install the current `main` branch
without cloning:

```sh
curl -fsSL https://raw.githubusercontent.com/LunaDashWM/LunaDash-Shell/main/install.sh | bash -s -- --install-slintlu
```

The installer also puts `lunadash-app-theme` next to the launcher. With Settings → Appearance →
Application colours on, the shell runs it whenever its colours change, so GTK applications and
Kitty use them too; with it off, it only passes on light or dark.

### Arch packages

`packaging/arch` builds two packages, `lunadash-shell` from this checkout and `slintlu` from
SlintLu's current main (`cd packaging/arch && makepkg -si`). LunaDash's `install.sh` builds them
for a full desktop. The AUR packages are in `packaging/aur`; `.github/workflows/release-aur.yml`
publishes them when a release is published here.

### Everyday applications

```sh
./install.sh --apps
```

On Arch, a list of everyday applications to pick from: utilities, fonts, an input method,
browsers, editors, media and office tools, Kitty, Fish and more. Official packages are installed
with pacman, AUR ones with yay (built first, after showing its recipe, when missing). Nothing is
upgraded.

### Terminal starters

`extras/terminal/` holds starter settings for Kitty, Fish, Starship and Fastfetch that match the
shell's look. Copy them with:

```sh
./install.sh --terminal-config
```

An app is skipped when any of its files already exist, so your own settings stay as they are.
Your changes go in `kitty/__custom__.conf` and `fish/__custom__.fish`, which load last. The
starters never change your login shell or install the apps.

## Run

```sh
lunadash-shell
```

Selecting an entry in the clipboard popup restores it to the clipboard and immediately sends
`Ctrl+V` to the previously focused application. This requires the Wayland `wtype` utility;
without it, the entry is still restored to the clipboard and can be pasted manually.

Start it from your compositor's autostart, e.g. `spawn-at-startup "lunadash-shell"` in niri
or `exec lunadash-shell` in Sway / Hyprland. The shell takes over notifications, the tray and
polkit only when no other daemon provides them.

Useful commands while it runs:

```sh
slintlu msg call Shared.set-string overlay launcher   # open the launcher (also: dashboard, settings, gallery, power)
slintlu msg call Session.lock                          # lock the screen
slintlu msg call I18n.set-language zh_TW               # switch the language
```

## Develop

Run a checkout directly; SlintLu reloads it when a file changes:

```sh
slintlu --config .
```

- `slintlu check .` compiles everything and reports errors.
- `scripts/headless-check.sh` runs the shell in a private headless Sway, opens every overlay
  and popup and fails if it dies (`SHOTS=dir` keeps screenshots). CI only builds, so run
  it (and `scripts/extract-tr.py`) before pushing.
- `scripts/extract-tr.py` updates `i18n/*.po` after changing `@tr("…")` texts.
- `python3 -m unittest discover -s tests -v` checks the installer and generated launcher
  on Linux, including custom paths and staged installs. It needs no SlintLu or compositor.
- Icons come from SlintLu's shared set (`Icon` in `@slintlu`, see SlintLu's `res/`); only the
  LunaDash mark lives here (`assets/luna.svg`).

Layout: `panel/` (bar, screen edges and popouts), `dashboard/`, `launcher/`, `dock/`, `wallpaper/`,
`session/` (lock screen, power menu, polkit), `feedback/` (notifications, OSD), `settings/`,
`welcome/`, shared `components/`, `state/` (preferences and cross-window state) and `style/`.
When the shell needs something SlintLu cannot do yet, the feature is added to SlintLu.

## License

GNU General Public License v3, see [LICENSE](LICENSE).
