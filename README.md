# pc-setup

My PC setup as code: install [Omarchy](https://omarchy.org) unattended, then configure everything else with Ansible and a dotfiles repo.

This repo versions the recipe, not the artifacts. ISOs and disk images never go in git. The stock Omarchy ISO is downloaded and verified (SHA-256 and GPG) by version.

## What exists today

`vm/omarchy-vm` builds a throwaway QEMU/KVM VM and installs stock Omarchy into it with no wizard, using Omarchy's own `cidata` autoinstall mechanism. The VM is the test bench for everything below.

```
vm/omarchy-vm fetch       # download and verify the Omarchy ISO
vm/omarchy-vm install     # unattended install into a read-only base image
vm/omarchy-vm run         # boot a disposable working copy
vm/omarchy-vm unlock      # type the disk passphrase
vm/omarchy-vm ssh         # SSH in (127.0.0.1:2222, VM-only key)
vm/omarchy-vm reset       # back to the fresh install
```

Needs QEMU, OVMF, mtools, socat, jq and ImageMagick. Tested on Ubuntu 22.04 with QEMU 6.2.

The `omarchy` / `omarchy` credentials in the script are throwaway test values for a local-only VM, on purpose. Real machines get their own credentials from a local, git-ignored file.

## Layout

```
vm/         test VM (this exists)
iso/        OS install: unattended-install (cidata) templates and ISO handling
ansible/    system-level setup: packages, SSH hardening, firewall, users, dev tools
```

The look (themes, icons, bar, wallpaper) lives in a separate repo, [GonzMenSeb/dotfiles](https://github.com/GonzMenSeb/dotfiles), not here. Flow on a new machine: stock Omarchy ISO plus a generated `cidata` drive, then `ansible-playbook` over SSH, which applies the look from that repo.

## Secrets

Nothing secret belongs in this repo. Disk passphrases, password hashes and vault passwords stay in git-ignored local files.
