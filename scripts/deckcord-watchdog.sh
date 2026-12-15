#!/bin/bash
# Deckcord watchdog: if Steam is up but Deckcord's Discord tab has been missing for ~60 s
# (boot race, or Steam restarted under it), restart Decky. At most once per 5 minutes.
missing=0; last=0
while true; do
  sleep 10
  tabs=$(curl -s --max-time 5 127.0.0.1:8080/json) || { missing=0; continue; }
  echo "$tabs" | grep -q SharedJSContext || { missing=0; continue; }
  if echo "$tabs" | grep -q discord.com; then missing=0; continue; fi
  missing=$((missing+1))
  now=$(date +%s)
  if [ $missing -ge 6 ] && [ $((now-last)) -ge 300 ]; then
    echo "Discord tab missing ~60 s with Steam up; restarting plugin_loader"
    systemctl restart plugin_loader; last=$now; missing=0
  fi
done
