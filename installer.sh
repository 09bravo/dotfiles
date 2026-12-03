#!/bin/bash
set -e

BOLD=$(tput bold)
RED=$'\033[0;31m'
GREEN=$'\033[0;32m'
NC=$'\033[0m' # No Color

printf '%s%sTHIS SCRIPT WILL REPLACE YOUR SWAY CONFIG AND OTHERS.%s \nThe script will backup your config but I take no responsibility if your config is damaged in any way. In other words it is a good idea to backup yourself too before installing.\n\n' "$RED" "$BOLD" "$NC"
printf 'Continue? [%sy%s/%sn%s] ' "$GREEN" "$NC" "$RED" "$NC"
read -r continue

if [[ "$continue" != "y" && "$continue" != "Y" ]]; then
	printf '%s%sBye!%s\n' "$GREEN" "$BOLD" "$NC" 
	exit 0
fi

arch_packages=(pipewire pipewire-pulse pulsemixer seatd pciutils hicolor-icon-theme git wl-clipboard neovim grim flameshot ttf-dejavu noto-fonts noto-fonts-emoji noto-fonts-cjk swaybg sway foot ttf-nerd-fonts-symbols ttf-fira-code wofi autotiling-rs xdg-desktop-portal-wlr xorg-xwayland xdg-desktop-portal-gtk rust cargo curl xz)

void_packages=(pipewire seatd pulsemixer turnstile pciutils hicolor-icon-theme git wl-clipboard neovim grim flameshot noto-fonts-ttf noto-fonts-emoji noto-fonts-cjk swaybg sway foot nerd-fonts-symbols-ttf font-firacode wofi xdg-desktop-portal-wlr xorg-server-xwayland xdg-desktop-portal-gtk rust cargo curl xz)

# Name taken from blender source code FYI
privilege_escalation_tool=""

if command -v sudo &>/dev/null; then
	privilege_escalation_tool="sudo"
elif command -v doas &>/dev/null; then
	privilege_escalation_tool="doas"
else
	printf '%s%sError: Neither sudo or doas appear to be installed.%s\n' "$RED" "$BOLD" "$NC"
	exit 1
fi

source /etc/os-release

case "$NAME" in
"Arch Linux" | "Artix Linux" | "CachyOS Linux" | "EndeavourOS")
	"$privilege_escalation_tool" pacman -Syu --needed "${arch_packages[@]}"
	"$privilege_escalation_tool" systemctl enable --now seatd
	"$privilege_escalation_tool" usermod -aG seat "$USER"
	
	gpu=$(lspci | grep -io 'NVIDIA' | head -n1)
	if [[ -n "$gpu" ]]; then
		"$privilege_escalation_tool" install -Dm755 scripts/arch-startw-nvidia /bin/startw
	else 
		"$privilege_escalation_tool" install -Dm755 scripts/arch-startw /bin/startw
	fi

	systemctl enable --user --now pipewire
	systemctl enable --user --now pipewire-pulse

	;;
"Void")
	"$privilege_escalation_tool" xbps-install -S "${void_packages[@]}"
	"$privilege_escalation_tool" ln -sfn /etc/sv/seatd /var/services/
	"$privilege_escalation_tool" ln -sfn /etc/sv/turnstiled /var/services/
	"$privilege_escalation_tool" mkdir -p /etc/pipewire/pipewire.conf.d

	gpu=$(lspci | grep -io 'NVIDIA' | head -n1)
	if [[ -n "$gpu" ]]; then
		"$privilege_escalation_tool" install -Dm755 scripts/void-startw-nvidia /bin/startw
	else 
		"$privilege_escalation_tool" install -Dm755 scripts/void-startw /bin/startw
	fi

	"$privilege_escalation_tool" ln -sfn /usr/share/examples/wireplumber/10-wireplumber.conf /etc/pipewire/pipewire.conf.d/
	"$privilege_escalation_tool" ln -sfn /usr/share/examples/pipewire/20-pipewire-pulse.conf /etc/pipewire/pipewire.conf.d/
	"$privilege_escalation_tool" usermod -aG _seatd "$USER"
	
	cargo install --git https://github.com/ammgws/autotiling-rs
	;;
*)
	printf 'unsupported distro: %s\n' "$NAME"
	exit 1
	;;
esac

mkdir -p ~/.config
printf '%s%sTHIS WILL DELETE EXISTING BACKUPS (e.g ~/.config/sway.bak)%s\n' "$RED" "$BOLD" "$NC"
printf '%s%sDo you want to backup your current config for Sway, Foot and Wofi?%s [%sy%s/%sn%s] ' "$RED" "$BOLD" "$NC" "$GREEN" "$NC" "$RED" "$NC"
read -r backup
if [[ $backup == "y" || $backup == "Y" ]]; then
	for dir in sway foot wofi; do
		if [[ -d ~/.config/"$dir" ]]; then
		    rm -Rf -- ~/.config/"$dir".bak
			cp -r ~/.config/"$dir" ~/.config/"$dir".bak
		fi
	done
else
	printf '%s%sYOU ANSWERED %s AND THEREFORE YOUR CONFIG IS GOING TO BE OVERWRITTEN, YOU HAVE ONLY 5 SECONDS TO CANCEL THE SCRIPT USING Ctrl-C%s\n' "$RED" "$BOLD" "$backup" "$NC"
	for _ in {1..5}; do
		printf "."
		sleep 1
	done
fi

rm -rf ~/.config/sway ~/.config/foot ~/.config/wofi
cp -r sway/ foot/ wofi/ ~/.config/
cp -r wall-e ~/

mkdir -p ~/.local/share/icons
cd ~/.local/share/icons
curl -LOs https://github.com/rose-pine/cursors/releases/download/v1.1.0/BreezeX-RosePine-Linux.tar.xz
tar -xf BreezeX-RosePine-Linux.tar.xz
rm -Rf BreezeX-RosePine-Linux.tar.xz
cd -

if [[ "$NAME" == "Void" ]]; then
	sed -i '1i\exec pipewire' ~/.config/sway/config
fi

printf 'Finished!\nYou should now start sway with startw.\nstartw is a simple script which adds some environment variables and starts sway with D-Bus (if you are using Void).\nMake sure D-Bus is installed and enabled.'

printf '\n%sDo you want to install my minimal and lightweight neovim config?%s [%sy%s/%sn%s] ' "$BOLD" "$NC" "$GREEN" "$NC" "$RED" "$NC"
read -r neovim_config 
if [[ $neovim_config == "y" || $neovim_config == "Y" ]]; then
	cd ~/
	git clone https://github.com/09bravo/neovim-config
	cd neovim-config
	mkdir -p ~/.config/nvim
	cp ./init.lua ~/.config/nvim/
fi
printf 'Finished please restart or relogin your user.'
