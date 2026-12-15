# CPU idle states (ACPI C/P-state tables)

Stock BC-250 firmware exposes no CPU idle states and no cpufreq on Linux. The SSDT tables from
[mendesrr/bc250-acpi-fix-updated-8c](https://github.com/mendesrr/bc250-acpi-fix-updated-8c) add them.
Follow that repo's Bazzite steps: build `SSDT_ACPI.cpio`, copy it to `/boot`, then add
`GRUB_EARLY_INITRD_LINUX_CUSTOM="../../SSDT_ACPI.cpio"` to `/etc/default/grub` and regenerate GRUB.

Check after a reboot:

```bash
ls /sys/devices/system/cpu/cpu0/cpuidle   # state0..state3
ls /sys/devices/system/cpu/cpu0/cpufreq   # present
```

On my board each thread went from 0 to 4 idle states and the CPU now clocks down at idle.
Whole-board idle power barely moved (~45 W), because most of the idle draw is the GPU and board.

Undo: `sudo grub2-editenv - unset early_initrd` (or remove the line and regenerate GRUB).

It survived a Bazzite 42 → 45 image update.
