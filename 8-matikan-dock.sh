#!/usr/bin/env bash
# 8) Matikan dock bawah (nwg-dock-hyprland) secara permanen.
#
# Kotak kecil berikon kotak-kotak di tengah bawah layar adalah nwg-dock. Ia tidak
# menyala sendiri saat login, tapi:
#   - CTRL+ALT+D menyalakannya (tombol ini SUDAH dilepas di user_keybinds.lua), dan
#   - refresh KooL (Refresh.sh) menyalakannya lagi kalau menemukan proses apa pun
#     yang baris perintahnya memuat kata "nwg-dock-hyprland".
# Skrip ini mengganti nama program dock-nya, jadi tidak ada jalur yang bisa
# menyalakannya lagi (refresh, reboot, update dotfiles KooL).
#
# Jalankan sebagai user biasa:  bash ~/hyprland-setup/8-matikan-dock.sh
# Membatalkan: sudo mv /usr/local/bin/nwg-dock-hyprland.dinonaktifkan /usr/local/bin/nwg-dock-hyprland
#              sudo mv /usr/bin/nwg-dock-hyprland.dinonaktifkan /usr/bin/nwg-dock-hyprland
set -euo pipefail

if [ "$(id -u)" -eq 0 ]; then
  echo "[ERROR] Jalankan sebagai user biasa: bash $0"
  exit 1
fi

# hentikan dock yang sedang tampil (berdasarkan nama proses, bukan isi baris
# perintah, supaya tidak ikut membunuh proses lain)
pkill -x nwg-dock-hyprla 2>/dev/null || true
pkill -x nwg-dock-hyprland 2>/dev/null || true

found=0
for b in /usr/local/bin/nwg-dock-hyprland /usr/bin/nwg-dock-hyprland; do
  if [ -e "$b" ]; then
    sudo mv -f "$b" "$b.dinonaktifkan"
    echo "[OK] $b -> $b.dinonaktifkan"
    found=1
  fi
done
[ "$found" -eq 1 ] || echo "[INFO] Program dock sudah tidak ada / sudah dinonaktifkan."

if command -v nwg-dock-hyprland >/dev/null 2>&1; then
  echo "[WARN] Masih ada nwg-dock-hyprland di: $(command -v nwg-dock-hyprland)"
else
  echo "[OK] Dock bawah tidak akan muncul lagi."
fi
