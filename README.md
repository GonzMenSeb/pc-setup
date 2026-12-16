# pc-setup

My PC setup as code: install [Fedora KDE Plasma Desktop](https://fedoraproject.org/kde/) unattended, then configure everything else with Ansible and a dotfiles repo.

This repo versions the recipe, not the artifacts. ISOs and disk images never go in git. The Fedora netinstall ISO is downloaded and verified by version: the GPG signature of Fedora's CHECKSUM file against the pinned Fedora 45 key, then the ISO's SHA-256.

## What exists today

`vm/fedora-vm` builds a throwaway QEMU/KVM VM and installs Fedora 45 KDE Plasma 6.8 into it with no wizard. It boots the Everything netinstall ISO's kernel with a generated kickstart on an `OEMDRV` drive, and pulls packages from the Fedora mirrors, updates included. The KDE live ISO cannot be kickstarted, so the kickstart installs the package set from the KDE Edition's image definition. The VM is the test bench for everything below.

```
vm/fedora-vm fetch       # download and verify the Fedora netinstall ISO
vm/fedora-vm install     # unattended install into a read-only base image
vm/fedora-vm run         # boot a disposable working copy
vm/fedora-vm unlock      # wait for the disk passphrase prompt, then type it
vm/fedora-vm session     # wait for SSH, turn on autologin, wait for the Plasma session (types the password at the SDDM greeter when SDDM is enabled)
vm/fedora-vm greeter     # wait for the SDDM greeter
vm/fedora-vm login       # wait for the SDDM greeter, type the password, wait for the Plasma session
vm/fedora-vm ssh         # SSH in (127.0.0.1:2222, VM-only key)
vm/fedora-vm push <dir>  # copy a folder into the guest's home, without .git
vm/fedora-vm key tap ret # send key events: down, up or tap, one qcode each
vm/fedora-vm pointer X Y [click]  # put the pointer on workspace pixel X,Y across all monitors, optionally click
vm/fedora-vm shot [out]  # screenshot from inside the guest (works with GL=1)
vm/fedora-vm reset       # back to the fresh install
```

The VM runs with 2 CPUs (`CPUS`) and one 1920×1080 monitor. `OUTPUTS=3` gives it three monitors, one virtual GPU each, because QEMU 6.2 only lights a second head on the same GPU once a display window resizes it. `RESOLUTION` sets the mode, and `session` puts every monitor at that mode in a row from left to right. While it runs, a thermal guard pauses it through QMP when the host CPU reaches 97 °C and resumes it at 87 °C (`GUARD_LIMIT`, `GUARD_RESUME`), reading `k10temp` Tctl or `coretemp` Package id 0. Pauses go to `vm/state/guard.log`, and `session` and `unlock` don't count paused time against their timeouts. `unlock` waits until the passphrase prompt is on screen; with `GL=1` it can't see the screen, so it waits 25 s instead.

Autologin for the test user is a VM-only convenience so tests reach a desktop after every reboot. New installs get it from the kickstart, and `session` sets it on older base images. `session` also turns KDE Wallet, idle dimming, display power-off and autolock off for the test user, so no dialog, dimmed frame or blank display ever reaches a screenshot, and makes dnf keep downloaded packages so test runs can carry them across resets.

The install gives Fedora's btrfs layout with root and home on LUKS2 (only `/boot` and the EFI partition stay unencrypted), Plasma Login Manager, sshd on, and Plasma Setup's first-boot wizard skipped, since the kickstart creates the user. The installer's log streams to `vm/state/anaconda-install.log`.

By default KWin composites with llvmpipe (software OpenGL). `GL=1 vm/fedora-vm run` gives the guest a virgl GPU instead (OpenGL 4.3 on the host's GPU), which suits blur and other KWin effects; with QEMU 6.2, `screenshot` then captures a black frame.

Needs QEMU, OVMF, isoinfo (genisoimage), mtools, socat, jq and ImageMagick. Tested on Ubuntu 22.04 with QEMU 6.2.

The `fedora` / `fedora` credentials in the script are throwaway test values for a local-only VM, on purpose. Real machines get their own credentials from a local, git-ignored file.

## Layout

```
vm/         test VM (this exists)
iso/        OS install: kickstart templates and ISO handling
ansible/    system-level setup: packages, SSH hardening, firewall, users, dev tools
```

The look (themes, icons, bar, wallpaper) lives in a separate repo, [GonzMenSeb/dotfiles](https://github.com/GonzMenSeb/dotfiles), not here. Flow on a new machine: Fedora netinstall ISO plus a generated kickstart (`OEMDRV`) drive, then `ansible-playbook` over SSH, which applies the look from that repo.

## Secrets

Nothing secret belongs in this repo. Disk passphrases, password hashes and vault passwords stay in git-ignored local files.
