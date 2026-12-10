# nixos

NixOS (26.11) for **ariel** (home desktop, dual boot with Windows, local user gfl)
and **calisto** (office laptop, company FreeIPA user gabriel.franco over netbird).
Flake + Home Manager. Hyprland and the hypr tools come from their own flakes,
started with UWSM.

```
flake.nix               inputs, one nixosConfiguration per host
modules/common.nix      system: boot, users, audio, Hyprland, docker, fonts
modules/luks-btrfs.nix  disko content shared by both hosts
home.nix                packages, dotfile links, theming, session services
hosts/<host>/           hardware, disk layout, keyboard, users (calisto: FreeIPA)
```

Dotfiles stay in their own repos under `~/Repos` and `home.nix` links them in place
(`~/.config/hypr` -> `~/Repos/hypr`, `~/.zshrc` -> `~/Repos/shell/zshrc`, ...), so
editing them needs no rebuild.

## Day to day

```sh
nrs     # nh os switch: rebuild and switch, with a diff
nup     # update flake inputs, then switch
ns foo  # search nixpkgs
ngc     # collect garbage
hypr    # start Hyprland from the TTY (uwsm start hyprland-uwsm.desktop)
```

## Install

Boot the NixOS 26.11 ISO in UEFI mode, with Secure Boot off. Get online: a cable just
works. On Wi-Fi with the minimal ISO, `sudo systemctl start wpa_supplicant`, then
`wpa_cli` (`add_network`, `set_network 0 ssid "..."`, `set_network 0 psk "..."`,
`enable_network 0`). Then, in the same shell for every step below:

```sh
sudo -i
export NIX_CONFIG="experimental-features = nix-command flakes
extra-substituters = https://hyprland.cachix.org
extra-trusted-public-keys = hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
nix-shell -p git gptfdisk parted       # git for the flake, sgdisk/partprobe for ariel
git clone https://github.com/GFLdev/nixos /tmp/nixos
```

### ariel: replace FreeBSD, keep Windows

Back up FreeBSD's home first: p5/p6 are wiped.

```sh
lsblk -o NAME,SIZE,FSTYPE,PARTLABEL /dev/nvme0n1
```

Check that p1-p4 are the ESP, MSR, Windows (ntfs) and recovery, and p5/p6 are
FreeBSD's swap (8G) and UFS (365G). Only then recreate p5/p6:

```sh
sgdisk -d 6 -d 5 /dev/nvme0n1
sgdisk -n 5:0:+1G -t 5:8300 -c 5:boot -n 6:0:0 -t 6:8309 -c 6:nixos /dev/nvme0n1
partprobe /dev/nvme0n1
```

disko lists the devices it will wipe and asks first; it must be only
`/dev/nvme0n1p5` and `/dev/nvme0n1p6`. It asks for the LUKS password:

```sh
nix run github:nix-community/disko/latest -- --mode destroy,format,mount /tmp/nixos/hosts/ariel/disko.nix
mkdir -p /mnt/boot/efi && mount -o umask=0077 /dev/nvme0n1p1 /mnt/boot/efi
```

### calisto: whole disk

```sh
nix run github:nix-community/disko/latest -- --mode destroy,format,mount /tmp/nixos/hosts/calisto/disko.nix
```

### Install the system

Replace `HOST` with `ariel` or `calisto`. The repo goes to root's home for now and
moves to the desktop user's `~/Repos` after the first boot:

```sh
mkdir -p /mnt/root && mv /tmp/nixos /mnt/root/nixos && cd /mnt/root/nixos
nixos-generate-config --no-filesystems --root /mnt --show-hardware-config > hosts/HOST/hardware-configuration.nix
git add -A
nixos-install --flake .#HOST          # asks for the root password
reboot
```

### First boot: ariel

Log in as root on the TTY:

```sh
passwd gfl
mkdir -p ~gfl/Repos && mv /root/nixos ~gfl/Repos/ && chown -R gfl:users ~gfl/Repos
```

### First boot: calisto

calisto has no local user: logins come from the company FreeIPA (`imai`), which is
only reachable through netbird. Log in as root on the TTY:

```sh
netbird up --management-url https://netbird.geterr.tec.br   # open the SSO link it prints
host imai.internal.geterr.tec.br       # must resolve, through netbird's DNS

kinit gabriel.franco
ipa-join -k /etc/krb5.keytab           # registers calisto.internal.geterr.tec.br
systemctl restart ipa-activation sssd
id gabriel.franco                      # the IPA user is visible now

# zsh as login shell, once for every IPA machine (needs self-service rights on loginshell)
ipa user-mod gabriel.franco --shell=/bin/zsh && sss_cache -u gabriel.franco

# Home Manager failed at boot (the user didn't resolve yet): create the home and rerun it
install -d -m 700 -o gabriel.franco -g "$(id -gn gabriel.franco)" /home/gabriel.franco
mkdir -p ~gabriel.franco/Repos && mv /root/nixos ~gabriel.franco/Repos/
chown -R gabriel.franco:"$(id -gn gabriel.franco)" ~gabriel.franco/Repos
systemctl restart home-manager-gabriel.franco
```

sudo for gabriel.franco comes from IPA's sudo rules; root's password is the
fallback. Credentials are cached, so later logins work before netbird reconnects.

### Both: dotfiles

Log in as the desktop user (gfl on ariel, gabriel.franco on calisto), restore
`~/.ssh` from the backup, then clone the dotfiles where `home.nix` links them (the
links resolve as soon as they exist):

```sh
cd ~/Repos
git -C nixos remote set-url origin git@github.com:GFLdev/nixos.git
for r in hypr nvim kitty shell scripts; do git clone git@github.com:GFLdev/$r.git; done
nvim '+!npm i -g mcp-hub' +q   # mcphub.nvim's server, from nvim's own node
hypr
```

Commit the generated `hardware-configuration.nix` back to this repo.
