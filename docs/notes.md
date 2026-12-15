# Notes

## VRAM split
The board has 16 GB shared. The community recommendation is the modded P3.00 BIOS with **512 MB
dynamic** VRAM (the GPU borrows from system RAM as needed). Some games crash on 512 MB. I saw
gamescope abort with `Failed to pin framebuffer: -ENOMEM` launching a 10-bit game. The fallback
is a fixed 4 GB split in the BIOS. See the [amd-bc250-docs VRAM page](https://elektricm.github.io/amd-bc250-docs/bios/vram).

## 40 CUs: lower clocks, cooler
With all 40 CUs, `/etc/oberon-config.yaml` at 1500 MHz / 900 mV ran ~60–68 °C edge and used
less power than the stock 24 CUs at 2100 MHz / 1050 mV, while holding a 60 fps cap.

## Bazzite update gotchas
- Layered packages (`umr`) can block `rpm-ostree upgrade` across Fedora versions; run
  `rpm-ostree upgrade --uninstall=umr`, then `rpm-ostree install umr` after.
- On Bazzite 45 (sudo 1.9.17), `timestamp_type=global` is no longer honoured, so each SSH
  session asks for the sudo password again. Put root steps into one script and run it with
  `ssh -t box 'sudo ./script.sh'`.

## Async compute
`scripts/build-async-compute.sh` builds the patched RADV from
[bc250-async-compute-bazzite](https://github.com/tri3gubki-ops/bc250-async-compute-bazzite) in a
rootless Fedora container (20–40 min). Then `sudo ./install.sh --yes` from the built folder.
Mesa's freedesktop GitLab archive is slow and resets. The script uses archive.mesa3d.org instead.

## PS5 emulator
[KytyPS5-Native](https://github.com/superkeka/KytyPS5-Native) ships a Decky plugin that applies its
kernel arguments with `rpm-ostree kargs` and installs the emulator. Add other Decky plugins you want
kept running during PS5 games to `~/.config/KytyPS5-Native/keep-plugins` (one name per line).
