#!/usr/bin/env bash
# Refresh the settings stored in this repo from the current machine.
# Review `git diff` before committing: this repo is public.
#
# Only the dconf sections listed below are exported. A full `dconf dump /`
# also contains file paths, locations, calculator history and account IDs.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

SECTIONS='^org/gnome/('
SECTIONS+='Console|GWeather4'
SECTIONS+='|desktop/(input-sources|interface|peripherals/.*|wm/.*)'
SECTIONS+='|mutter|mutter/keybindings'
SECTIONS+='|nautilus/(list-view|preferences)'
SECTIONS+='|settings-daemon/plugins/media-keys.*'
SECTIONS+='|shell|shell/keybindings'
SECTIONS+='|shell/extensions/(blur-my-shell|caffeine|shatter-shell).*'
SECTIONS+=')$'

# Machine state rather than preferences
SKIP_KEYS='^(last-.*|.*window-(size|width|height|maximi[sz]ed|fullscreen)|current|mru-sources'
SKIP_KEYS+='|app-picker-layout|disabled-extensions|welcome-dialog-last-shown-version'
SKIP_KEYS+='|command-history|looking-glass-history|migrated-gtk-settings)='

tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
dconf dump / | SECTIONS="$SECTIONS" SKIP_KEYS="$SKIP_KEYS" awk '
    /^\[.*\]$/ { name = substr($0, 2, length($0) - 2)
                 keep = (name ~ ENVIRON["SECTIONS"]); header = $0; next }
    !keep || $0 == "" || $0 ~ ENVIRON["SKIP_KEYS"] { next }
    header != "" { if (n++) print ""; print header; header = "" }
    { print }
' > "$tmp"
[[ -s "$tmp" ]] || { echo "dconf export came out empty; nothing changed." >&2; exit 1; }
cat "$tmp" > "$DOTFILES/gnome/settings.ini"

copy() {  # copy SRC DEST, unless SRC is missing or already links to DEST
    if [[ -f "$1" && ! "$1" -ef "$2" ]]; then cp "$1" "$2"; fi
}
copy ~/.p10k.zsh "$DOTFILES/p10k.zsh"
copy ~/.config/nvim/lazy-lock.json "$DOTFILES/nvim/lazy-lock.json"
copy ~/.config/Code/User/settings.json "$DOTFILES/vscode/settings.json"

echo "Exported. Review with: git -C $DOTFILES diff"
