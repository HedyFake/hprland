#!/usr/bin/env bash
# Memasang awww (pengganti swww, untuk wallpaper) yang sudah di-build manual
# di ~/Ubuntu-Hyprland-24.04/build/src/awww (build gagal di installer karena
# download dari codeberg putus). Jalankan SETELAH build selesai.
set -euo pipefail

SRC="$HOME/Ubuntu-Hyprland-24.04/build/src/awww"
BIN="$SRC/target/release"

if pgrep -f "cargo build --release --locked --offline" >/dev/null; then
  echo "[TUNGGU] Build awww masih berjalan. Coba lagi beberapa menit lagi."
  exit 1
fi

for b in awww awww-daemon; do
  if [ ! -x "$BIN/$b" ]; then
    echo "[ERROR] $BIN/$b tidak ada; build belum selesai atau gagal."
    echo "        Lihat log: ls -t ~/Ubuntu-Hyprland-24.04/Install-Logs/*awww-manual.log"
    exit 1
  fi
done

# Sama seperti install-scripts/swww.sh: buang binary lama dulu
for old in /usr/bin/swww /usr/bin/swww-daemon /usr/local/bin/swww /usr/local/bin/swww-daemon \
           /usr/bin/awww /usr/bin/awww-daemon /usr/local/bin/awww /usr/local/bin/awww-daemon; do
  [ -e "$old" ] && sudo rm -f "$old"
done

sudo install -m 0755 "$BIN/awww"        /usr/local/bin/awww
sudo install -m 0755 "$BIN/awww-daemon" /usr/local/bin/awww-daemon

# Hapus swww.sh dari daftar kegagalan installer
FAIL="$HOME/Ubuntu-Hyprland-24.04/Install-Logs/optional-failures.txt"
[ -f "$FAIL" ] && sed -i '/^swww\.sh$/d' "$FAIL"

echo "[OK] $(/usr/local/bin/awww --version) terpasang di /usr/local/bin"
