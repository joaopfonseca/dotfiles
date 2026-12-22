#!/usr/bin/env bash
# Set up a Fedora Workstation machine. Safe to run more than once.
#
#   bash ~/.dotfiles/scripts/setup.sh            # all default steps
#   bash ~/.dotfiles/scripts/setup.sh gnome nvim # only these steps
#   bash ~/.dotfiles/scripts/setup.sh --list

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEFAULT_STEPS=(repos packages flatpak dotfiles zsh tmux fonts node python clis nvim vscode gnome)
OPTIONAL_STEPS=(vim miniconda)
NVM_VERSION=v0.40.7
NODE_VERSION=24
PYTHON_VERSIONS=(3.11 3.13 3.14)
MSTTCORE_RPM=https://downloads.sourceforge.net/project/mscorefonts2/rpms/msttcore-fonts-installer-2.6-1.noarch.rpm

# --- helpers ---------------------------------------------------------------

read_list() { sed -E 's/#.*//; s/[[:space:]]+//g; /^$/d' "$DOTFILES/packages/$1"; }

clone() {  # clone URL DIR [git options]; does nothing if DIR is already a clone
    local url="$1" dir="$2"; shift 2
    if [[ -d "$dir/.git" ]]; then echo "already cloned: $dir"; else git clone "$@" "$url" "$dir"; fi
}

link() {  # link SRC DEST; an existing regular file is kept as DEST.bak
    mkdir -p "$(dirname "$2")"
    if [[ -e "$2" && ! -L "$2" ]]; then mv --backup=numbered "$2" "$2.bak"; fi
    ln -sfn "$1" "$2"
}

# --- steps -----------------------------------------------------------------

step_repos() {
    sudo cp "$DOTFILES"/repos/*.repo /etc/yum.repos.d/
    if ! rpm -q terra-release >/dev/null; then
        # shellcheck disable=SC2016  # dnf expands $releasever itself
        sudo dnf install -y --nogpgcheck \
            --repofrompath 'terra,https://repos.fyralabs.com/terra$releasever' terra-release
    fi
}

step_packages() {
    local pkgs missing=() p
    mapfile -t pkgs < <(read_list dnf.txt)
    sudo dnf install -y --skip-unavailable "${pkgs[@]}"
    if ! rpm -q msttcore-fonts-installer >/dev/null; then
        sudo dnf install -y --nogpgcheck "$MSTTCORE_RPM"
    fi
    sudo systemctl enable --now tailscaled
    for p in "${pkgs[@]}"; do
        rpm -q --whatprovides "$p" >/dev/null || missing+=("$p")
    done
    if (( ${#missing[@]} )); then echo "Not available: ${missing[*]}" >&2; return 1; fi
}

step_flatpak() {
    local apps
    sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    sudo flatpak remote-modify --enable --no-filter flathub
    mapfile -t apps < <(read_list flatpak-flathub.txt)
    flatpak install -y --or-update flathub "${apps[@]}"
    mapfile -t apps < <(read_list flatpak-fedora.txt)
    flatpak install -y --or-update fedora "${apps[@]}"
    mkdir -p ~/.config/autostart
    cp "$DOTFILES"/autostart/*.desktop ~/.config/autostart/
}

step_dotfiles() {
    local f
    for f in tmux.conf condarc gitconfig bashrc zshrc p10k.zsh; do
        link "$DOTFILES/$f" "$HOME/.$f"
    done
}

step_zsh() {
    local omz=~/.oh-my-zsh
    clone https://github.com/ohmyzsh/ohmyzsh.git "$omz"
    clone https://github.com/zsh-users/zsh-autosuggestions "$omz/custom/plugins/zsh-autosuggestions"
    clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$omz/custom/plugins/zsh-syntax-highlighting"
    clone https://github.com/romkatv/powerlevel10k.git "$omz/custom/themes/powerlevel10k" --depth=1
    if [[ "$(getent passwd "$(id -un)" | cut -d: -f7)" != */zsh ]]; then
        sudo usermod --shell /usr/bin/zsh "$(id -un)"
    fi
}

step_tmux() {
    clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
    TMUX_PLUGIN_MANAGER_PATH="$HOME/.tmux/plugins/" ~/.tmux/plugins/tpm/scripts/install_plugins.sh
}

step_fonts() {
    local dir=~/.local/share/fonts/JetBrainsMono
    if [[ ! -d "$dir" ]]; then
        mkdir -p "$dir.tmp"
        curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz \
            | tar -xJ -C "$dir.tmp"
        mv "$dir.tmp" "$dir"
    fi
    fc-cache -f
}

step_node() {
    # PROFILE=/dev/null: zshrc already loads nvm, so don't let it edit the file
    if [[ ! -s ~/.nvm/nvm.sh ]]; then
        curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$NVM_VERSION/install.sh" \
            | PROFILE=/dev/null NVM_DIR="$HOME/.nvm" bash
    fi
    # nvm does not work under `set -e`, hence the separate shell
    bash -c '. ~/.nvm/nvm.sh; nvm install "$1" && nvm alias default "$1" && npm install -g pyright' _ "$NODE_VERSION"
}

step_python() { uv python install "${PYTHON_VERSIONS[@]}"; }

step_clis() {
    if [[ ! -x ~/.local/bin/claude ]]; then curl -fsSL https://claude.ai/install.sh | bash; fi
}

step_nvim() {
    local cfg=~/.config/nvim mason=~/.local/share/nvim/mason/packages t missing=()
    clone https://github.com/NvChad/starter "$cfg"
    link "$DOTFILES/nvchad_mappings.lua"  "$cfg/lua/mappings.lua"
    link "$DOTFILES/nvchad_plugins.lua"   "$cfg/lua/plugins/init.lua"
    link "$DOTFILES/nvchad_lspconfig.lua" "$cfg/lua/configs/lspconfig.lua"
    # Some Mason packages are installed with npm
    if ! command -v npm >/dev/null && [[ -s ~/.nvm/nvm.sh ]]; then
        PATH="$(bash -c '. ~/.nvm/nvm.sh >/dev/null; dirname "$(nvm which default)"'):$PATH"
    fi
    # On a new install, the first launch fetches the latest plugins and rewrites
    # the lockfile, so put the pinned versions in place after it.
    if [[ ! -e "$cfg/lazy-lock.json" ]]; then
        nvim --headless "+Lazy! install" +qa
        cp "$DOTFILES/nvim/lazy-lock.json" "$cfg/"
        nvim --headless "+Lazy! restore" +qa
    fi
    while read -r t; do [[ -d "$mason/$t" ]] || missing+=("$t"); done < <(read_list mason.txt)
    if (( ${#missing[@]} )); then nvim --headless "+MasonInstall ${missing[*]}" +qa; fi
    # nvim exits 0 even if an install failed, so check the result
    missing=()
    while read -r t; do [[ -d "$mason/$t" ]] || missing+=("$t"); done < <(read_list mason.txt)
    if (( ${#missing[@]} )); then echo "Mason packages missing: ${missing[*]}" >&2; return 1; fi
}

step_vscode() {
    local e
    while read -r e; do code --install-extension "$e" </dev/null; done < <(read_list vscode.txt)
    if [[ ! -e ~/.config/Code/User/settings.json ]]; then
        mkdir -p ~/.config/Code/User
        cp "$DOTFILES/vscode/settings.json" ~/.config/Code/User/
    fi
}

step_gnome() {
    local ver uuid tmp failed=()
    ver="$(gnome-shell --version | grep -oE '[0-9]+' | head -n1)"
    tmp="$(mktemp -d)"
    while read -r uuid; do
        [[ -d ~/.local/share/gnome-shell/extensions/$uuid ]] && continue
        if ! { curl -fsSL -o "$tmp/ext.zip" \
                 "https://extensions.gnome.org/download-extension/$uuid.shell-extension.zip?shell_version=$ver" \
               && gnome-extensions install --force "$tmp/ext.zip"; }; then
            failed+=("$uuid")
        fi
    done < <(read_list gnome-extensions.txt)
    rm -r "$tmp"

    # Without -f, one locked key makes dconf reject the whole file
    if ! dconf load / < "$DOTFILES/gnome/settings.ini"; then
        echo "Some keys are locked by system policy; loading the others." >&2
        dconf load -f / < "$DOTFILES/gnome/settings.ini"
    fi
    if (( ${#failed[@]} )); then
        echo "No build for GNOME $ver: ${failed[*]}" >&2
        return 1
    fi
}

step_vim() {
    clone https://github.com/amix/vimrc.git ~/.vim_runtime --depth=1
    sh ~/.vim_runtime/install_awesome_vimrc.sh
    curl -fLo ~/.vim/autoload/plug.vim --create-dirs \
        https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
    link "$DOTFILES/my_configs.vim" ~/.vim_runtime/my_configs.vim
}

step_miniconda() {
    local installer
    installer="$(mktemp --suffix=.sh)"
    curl -fsSL https://repo.anaconda.com/miniconda/Miniconda3-latest-Linux-x86_64.sh -o "$installer"
    bash "$installer"
    rm "$installer"
}

# --- main ------------------------------------------------------------------

if [[ "${1:-}" == --list ]]; then
    echo "Default:  ${DEFAULT_STEPS[*]}"
    echo "Optional: ${OPTIONAL_STEPS[*]}"
    exit 0
fi
if (( EUID == 0 )); then echo "Run this as your normal user, not root." >&2; exit 1; fi

steps=("$@")
(( $# )) || steps=("${DEFAULT_STEPS[@]}")
for s in "${steps[@]}"; do
    declare -F "step_$s" >/dev/null || { echo "Unknown step: $s (see --list)" >&2; exit 1; }
done

export PATH="$HOME/.local/bin:$PATH"
failed=()
for s in "${steps[@]}"; do
    printf '\n==> %s\n' "$s"
    # Not `( ... ) || ...`: that would turn off `set -e` inside the step
    ( set -eo pipefail; "step_$s" )
    (( $? == 0 )) || failed+=("$s")
done

echo
if (( ${#failed[@]} )); then
    echo "Failed steps: ${failed[*]}"
    echo "Retry with: bash $DOTFILES/scripts/setup.sh ${failed[*]}"
    exit 1
fi
echo "Done. Log out and back in to apply the shell and GNOME changes."
