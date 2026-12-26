# this isn't intended to be run as a script. 
exit

# this is intended as notes for steps to run on the command line

# install Xcode command line tools 
# trying to run any tool in the cli tools will trigger install
git 
    
# install Nix with Determinate
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
    
# install Devbox (no Homebrew package; needs Nix from above)
# update later with: devbox version update
curl -fsSL https://get.jetify.com/devbox | bash
    
#  install Oh My Zsh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
git clone https://github.com/zsh-users/zsh-syntax-highlighting.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting
git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions

# set up sym links
mkdir -p ~/.local/share/devbox/global/default
ln -sf ~/dotfiles/devbox.json ~/.local/share/devbox/global/default/devbox.json
ln -sf ~/dotfiles/.zshrc ~/.zshrc
ln -sf ~/dotfiles/.gitconfig ~/.gitconfig
ln -sf ~/dotfiles/finicky.js ~/.finicky.js
# ~/.npmrc is NOT linked: it holds the npm auth token and must stay out of this
# public repo. `npm login` creates it. The npm prefix is set in .zshrc instead.

# install devbox global packages (no lock in dotfiles; gets latest)
devbox global install

# install Homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    
# install Apps with Homebrew
cd dotfiles
brew bundle install

# install global npm tools (node comes from devbox; prefix set by NPM_CONFIG_PREFIX in .zshrc)
# claude code lives here instead of devbox so it can auto-update
npm install -g @anthropic-ai/claude-code

# install Python CLI tools with uv (uv comes from the Brewfile)
# osxphotos has no Homebrew formula; it exports the Photos library for backups
# update later with: uv tool upgrade --all
uv tool install osxphotos

# backups (weekly photos export + nightly Kopia to B2): connect KopiaUI to the
# B2 repository first, then install the launchd jobs as described in backup/README.md

# menu bar status (SwiftBar from the Brewfile): point it at the plugin folder, then open it
defaults write com.ameba.SwiftBar PluginDirectory ~/dotfiles/swiftbar
open -a SwiftBar

# screenshot watcher (bin/screenshot-sweep): a launchd job that runs it when ~/Screenshots
# changes, and every 10 minutes
cp ~/dotfiles/launchd/com.jbakse.screenshot-sweep.plist ~/Library/LaunchAgents/
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.jbakse.screenshot-sweep.plist 2>/dev/null

# Linux VM (NixOS + Niri in VMware Fusion; config in nixos/, helper is bin/linux-vm).
# Fusion is a manual install (see manual-installs.md). The VM lives in
# /Volumes/SSD_Data/Virtual Machines/NixOS.vmwarevm and shares ~/linux-shared with the Mac.
# UTM was tried first but its accelerated display cannot draw at Retina resolution.
# To rebuild the VM from nothing: create a Fusion VM (arm64 Linux, NVMe disk, 3D on,
# shared folder named linux-shared), boot the NixOS minimal aarch64 ISO, copy nixos/
# into the installer, and run nixos/install.sh with DISK set to the NVMe disk.
# day to day: linux-vm start | stop | rebuild
mkdir -p ~/linux-shared

# Hammerspoon: Moonlight/Spaces helper for the nixbox stream (config in hammerspoon/).
# Needs System & App Protection Override (Accessibility) in System Settings.
defaults write org.hammerspoon.Hammerspoon MJConfigFile "~/dotfiles/hammerspoon/init.lua"
