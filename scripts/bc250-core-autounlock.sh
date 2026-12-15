#!/bin/bash
# Re-apply the BC-250 8-core unlock after a cold boot, then warm-reboot ONCE.
# Loop guard: a marker in /var/lib/bc250 blocks a second automatic reboot until a 16-thread boot clears it.
TOOL=/usr/local/bin/bc250-cu-live-manager.sh
STATE=/var/lib/bc250; MARK=$STATE/autounlock-attempted
mkdir -p "$STATE"
threads=$(nproc --all)
if [ "$threads" -ge 16 ]; then rm -f "$MARK"; echo "8 cores active ($threads threads)"; exit 0; fi
if [ -e "$MARK" ]; then echo "already tried once since last 8-core boot; not rebooting again"; exit 0; fi
"$TOOL" cpu-unlock --yes || { echo "unlock failed"; touch "$MARK"; exit 0; }
touch "$MARK"; sync
echo warm > /sys/kernel/reboot/mode
echo "mask written; warm reboot to bring up 8 cores"
systemctl reboot
