#!/bin/bash
# Build the BC-250 async-compute RADV (tri3gubki-ops/bc250-async-compute-bazzite) from source, rootless podman.
set -euo pipefail
mkdir -p ~/bc250 && cd ~/bc250
[ -d async ] || git clone --depth 1 https://github.com/tri3gubki-ops/bc250-async-compute-bazzite async
cd async
W=$PWD/work
mkdir -p "$W"/{src,build,stage,repos}
cp /etc/yum.repos.d/*.repo "$W/repos/"
if [ ! -d "$W/src/mesa-26.2.1" ]; then
  curl -fL --retry 5 --retry-all-errors -o "$W/src/mesa.tar.xz" https://archive.mesa3d.org/mesa-26.2.1.tar.xz \
    || curl -fL --retry 5 --retry-all-errors -o "$W/src/mesa.tar.xz" https://mesa.freedesktop.org/archive/mesa-26.2.1.tar.xz
  tar -xf "$W/src/mesa.tar.xz" -C "$W/src"
fi
for p in "$PWD"/patches/*.patch; do ( cd "$W/src/mesa-26.2.1" && git apply -p1 "$p" ); done
podman run --rm -v "$W/repos:/repos:ro,Z" -v "$W/src:/src:Z" -v "$W/build:/build:Z" -v "$W/stage:/stage:Z" \
  -v "$PWD/build/build-radv.sh:/build-radv.sh:ro,Z" registry.fedoraproject.org/fedora:44 bash /build-radv.sh
mkdir -p payload && cp -r "$W/stage/usr/local/lib/bc250-radv/"* payload/
echo BUILD_OK
