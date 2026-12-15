#!/bin/bash
# One-time installer: sets up a narrow password-free sudo path for Deckcord updates.
# Run:  ssh -t bazzite 'sudo ~/bc250/install-sudo-helper.sh'
# Undo: sudo rm /etc/sudoers.d/bc250-deckcord-update /usr/local/sbin/bc250-deckcord-update
set -euo pipefail
umask 022

if [ "$(id -u)" -ne 0 ]; then
  echo "Run as root: ssh -t bazzite 'sudo ~/bc250/install-sudo-helper.sh'" >&2
  exit 1
fi

HELPER=/usr/local/sbin/bc250-deckcord-update
SUDOERS=/etc/sudoers.d/bc250-deckcord-update
TMPD=$(mktemp -d /root/.bc250-sudo-helper.XXXXXX)
trap 'rm -rf "$TMPD"' EXIT

# ---------------------------------------------------------------- helper
cat > "$TMPD/helper" <<'HELPER_EOF'
#!/bin/bash
# bc250-deckcord-update: install staged Deckcord files from ~bazzite/bc250 into
# the root-owned Decky plugin dir. Root-owned, takes no input except --no-restart.
set -euo pipefail
umask 022
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C

TAG=bc250-deckcord-update
SRC_DIR=/home/bazzite/bc250
DST_DIR=/home/bazzite/homebrew/plugins/Deckcord
MAX_BYTES=$((5 * 1024 * 1024))
KEEP=5

log() { logger -t "$TAG" -- "$*"; echo "$TAG: $*"; }
die() { logger -t "$TAG" -p user.err -- "ERROR: $*"; echo "$TAG: ERROR: $*" >&2; exit 1; }

RESTART=1
if [ $# -gt 1 ]; then die "usage: $TAG [--no-restart]"; fi
if [ $# -eq 1 ]; then
  if [ "$1" = "--no-restart" ]; then RESTART=0; else die "usage: $TAG [--no-restart]"; fi
fi
[ "$(id -u)" -eq 0 ] || die "must run as root (sudo -n $0)"

# Serialize concurrent runs.
exec 9>/run/bc250-deckcord-update.lock
flock -n 9 || die "another update is running"

[ -d "$DST_DIR" ] && [ ! -L "$DST_DIR" ] || die "missing plugin dir $DST_DIR"
[ -d "$DST_DIR/dist" ] && [ ! -L "$DST_DIR/dist" ] || die "missing $DST_DIR/dist"

# Fixed source -> destination map. Nothing here comes from the caller.
SRCS=("$SRC_DIR/deckcord-main.py" "$SRC_DIR/deckcord_client.js" "$SRC_DIR/deckcord-index.js" "$SRC_DIR/gst_webrtc.py" "$SRC_DIR/webrtc_client.js")
DSTS=("$DST_DIR/main.py"          "$DST_DIR/deckcord_client.js" "$DST_DIR/dist/index.js" "$DST_DIR/gst_webrtc.py" "$DST_DIR/webrtc_client.js")

STAGE=$(mktemp -d /run/bc250-deckcord-update.XXXXXX)
trap 'rm -rf "$STAGE"' EXIT

# Phase 1: stage + validate everything before touching the plugin dir.
declare -a TODO=()
for i in "${!SRCS[@]}"; do
  src=${SRCS[$i]}
  if [ -L "$src" ]; then die "refusing symlink: $src"; fi
  if [ ! -e "$src" ]; then log "skip (not present): $src"; continue; fi
  [ -f "$src" ] || die "not a regular file: $src"
  [ "$(stat -c %h "$src")" -eq 1 ] || die "refusing hard-linked file: $src"
  [ "$(stat -c %U "$src")" = "bazzite" ] || die "unexpected owner for $src"
  # Copy without following links into a root-owned stage, then re-check the
  # staged copy so the source can't be swapped between check and use.
  stg="$STAGE/$i"
  cp --no-dereference --no-preserve=all -- "$src" "$stg"
  [ -f "$stg" ] && [ ! -L "$stg" ] || die "staged copy is not a regular file: $src"
  size=$(stat -c %s "$stg")
  [ "$size" -le "$MAX_BYTES" ] || die "too large ($size bytes > $MAX_BYTES): $src"
  [ "$size" -gt 0 ] || die "empty file: $src"
  case "${DSTS[$i]}" in
    *.py)
      python3 -I -c 'import ast,sys;ast.parse(open(sys.argv[1]).read())' "$stg" \
        || die "python syntax check failed: $src (nothing installed)"
      ;;
  esac
  TODO+=("$i")
done

if [ ${#TODO[@]} -eq 0 ]; then
  log "no staged files found in $SRC_DIR; nothing to do"
  exit 0
fi

# Phase 2: back up + install.
TS=$(date +%Y%m%d-%H%M%S)
for i in "${TODO[@]}"; do
  dst=${DSTS[$i]}
  if [ -f "$dst" ] && [ ! -L "$dst" ]; then
    if cmp -s "$STAGE/$i" "$dst"; then log "unchanged: $dst"; continue; fi
    cp --preserve=mode,timestamps -- "$dst" "$dst.bak-$TS"
    # Keep newest $KEEP backups of this file.
    ls -1t -- "$dst".bak-[0-9]*-[0-9]* 2>/dev/null | tail -n +$((KEEP + 1)) | while IFS= read -r old; do
      rm -f -- "$old"
    done
  fi
  install -m 644 -o root -g root -- "$STAGE/$i" "$dst"
  log "installed ${SRCS[$i]} -> $dst ($(sha256sum "$dst" | cut -c1-12))"
done

if [ "$RESTART" -eq 1 ]; then
  systemctl restart plugin_loader
  log "restarted plugin_loader (Discord back in ~30 s)"
else
  log "--no-restart: plugin_loader not restarted"
fi
HELPER_EOF

# ---------------------------------------------------------------- sudoers
cat > "$TMPD/sudoers" <<'SUDOERS_EOF'
# Password-free Deckcord plugin updates (installed by ~/bc250/install-sudo-helper.sh).
# NOTE: plugin code runs as root, so this is effectively root for user bazzite.
bazzite ALL=(root) NOPASSWD: /usr/local/sbin/bc250-deckcord-update, /usr/local/sbin/bc250-deckcord-update --no-restart
SUDOERS_EOF

bash -n "$TMPD/helper"
visudo -cf "$TMPD/sudoers"

install -d -m 755 -o root -g root /usr/local/sbin
install -m 755 -o root -g root "$TMPD/helper" "$HELPER.new"
mv -f "$HELPER.new" "$HELPER"

install -m 440 -o root -g root "$TMPD/sudoers" "$TMPD/sudoers.final"
mv -f "$TMPD/sudoers.final" "$SUDOERS"
if ! visudo -c >/dev/null; then
  rm -f "$SUDOERS"
  echo "Full sudoers check failed; removed $SUDOERS" >&2
  exit 1
fi

cat <<EOF

Installed:
  $HELPER   (root:root 755)
  $SUDOERS  (root:root 440)

Use (no password):
  ssh bazzite 'sudo -n $HELPER'               # install staged files + restart Decky
  ssh bazzite 'sudo -n $HELPER --no-restart'  # install only
  Logs: journalctl -t bc250-deckcord-update

Undo:
  sudo rm $SUDOERS $HELPER
EOF
