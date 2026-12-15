# BC-250 + Bazzite: a PS5-style living-room setup

How I set up an **AMD BC-250** (the PS5 "Oberon" APU board, GPU gfx1013 "Cyan Skillfish") running
**Bazzite** (`bazzite-deck`, Steam Gaming Mode) on a TV with a DualSense controller.

Everything here is scripts and notes from a working box. Most of the heavy lifting is other people's
projects. See [Credits](#credits).

> ⚠️ Unlocking cores/CUs, changing GPU limits and loading ACPI tables can make a board unstable.
> Keep an older Bazzite deployment pinned (`sudo ostree admin pin 0`) before you start.

> **Looking for the Discord-in-the-PS-menu plugin?** It works on any Decky device (Steam Deck, Ally,
> Legion Go, SteamOS/Bazzite PCs) and lives in its own repo:
> **[saparothRob/Deckcord](https://github.com/saparothRob/Deckcord)**.

## What's in here

| Area | What it does | Files |
|---|---|---|
| **Discord in the PS menu** | Discord voice + text right in Steam's main (PS-button) menu, not the Decky sidebar: full-screen stream watching, Go Live, friends/DM calls, quick replies, per-person volume, DualSense mute button, controller battery toasts. Joined-call view, servers/channels in Discord's own category order, text channels in their own section, voice settings with a mic test | [Deckcord fork, `ps5-menu` branch](https://github.com/saparothRob/Deckcord/tree/ps5-menu) |
| **Password-free plugin updates** | One-time install of a root-owned helper + narrow sudo rule that installs only the staged Deckcord files (backups, syntax check, Decky restart). Trade-off: the plugin runs as root, so this is effectively root for your user | `scripts/install-sudo-helper.sh` |
| **Discord reliability** | Watchdog that brings Discord back if Steam restarts, mic re-attach fixes | `scripts/deckcord-watchdog.sh`, `systemd/deckcord-watchdog.service` |
| **8-core CPU unlock** | Re-applies the 6→8 core unlock automatically after a cold boot (one extra warm reboot) | `scripts/bc250-core-autounlock.sh`, `systemd/bc250-core-autounlock.service` |
| **40 CU GPU unlock** | Live 24→40 CU unlock at boot, plus tuned governor limits | `config/bc250-cu-live-manager.conf`, `config/oberon-config.yaml` |
| **Async compute** | Builds the patched RADV that turns on the GPU's compute queues (~+20% in some games) | `scripts/build-async-compute.sh` |
| **Idle power / CPU idle states** | ACPI C/P-state tables loaded as an early initrd | [docs/acpi-idle.md](docs/acpi-idle.md) |
| **PlayStation button prompts** | Steam setting + Proton env so games show PS glyphs | [docs/playstation-glyphs.md](docs/playstation-glyphs.md) |
| **Bluetooth headset mic** | Keep AirPods/BT headsets in headset mode so the mic works | `config/51-bluetooth-headset.conf` |
| **Misc notes** | VRAM split, sudo on Bazzite 45, PS5 emulator plugin | [docs/notes.md](docs/notes.md) |

## Discord menu

See **[saparothRob/Deckcord](https://github.com/saparothRob/Deckcord)** for screenshots and install
(one URL in Decky's developer settings). This repo only adds the `deckcord-watchdog` service, which
brings Discord back if Steam restarts.

## Install the boot services

```bash
# 8-core auto unlock (needs bc250-cu-live-manager.sh at /usr/local/bin, see Credits)
sudo install -m 755 scripts/bc250-core-autounlock.sh /usr/local/bin/
sudo install -m 644 systemd/bc250-core-autounlock.service /etc/systemd/system/
# Deckcord watchdog
sudo install -m 755 scripts/deckcord-watchdog.sh /usr/local/bin/
sudo install -m 644 systemd/deckcord-watchdog.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now bc250-core-autounlock.service deckcord-watchdog.service
```

## Credits

- [Deckcord](https://github.com/marios8543/Deckcord) by marios8543: Discord for Steam Gaming Mode
- [bc250-cu-live-manager](https://github.com/WinnieLV/bc250-cu-live-manager) by WinnieLV: live CPU/CU unlock (uses `umr`)
- [bc250-async-compute-bazzite](https://github.com/tri3gubki-ops/bc250-async-compute-bazzite) and [bc250-gfx1013-fix](https://github.com/DryhoppedIPA/bc250-gfx1013-fix): async compute
- [bc250-acpi-fix-updated-8c](https://github.com/mendesrr/bc250-acpi-fix-updated-8c) by mendesrr: SSDT C/P-state tables
- [KytyPS5-Native](https://github.com/superkeka/KytyPS5-Native): PS5 emulator Decky plugin
- [amd-bc250-docs](https://elektricm.github.io/amd-bc250-docs): community BC-250 documentation
