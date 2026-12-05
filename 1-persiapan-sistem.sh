#!/usr/bin/env bash
# =============================================================================
#  LANGKAH 1 - Update sistem + optimasi SSD (jalankan SEBELUM memasang Hyprland)
#  Untuk: HP Laptop 14s-dk0xxx, Ubuntu 24.04, SSD SATA 960 GB
#
#  Yang dilakukan:
#   1. Update penuh Ubuntu (installer Hyprland meminta ini + reboot dulu)
#   2. TRIM SSD sekarang juga (timer fstrim belum pernah jalan di sistem ini)
#   3. zram swap: swap di RAM terkompresi, swap file di SSD hanya cadangan
#   4. Batasi ukuran log journald (100 MB)
#   5. /tmp di RAM (tmpfs), aktif setelah reboot
#   6. Cek kesehatan SSD (SMART), laporan disimpan ke file
#  Semua langkah aman dan bisa dibatalkan (lihat PANDUAN.md bagian "Membatalkan").
# =============================================================================
set -euo pipefail

SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPORT="$SETUP_DIR/laporan-kesehatan-ssd.txt"
ROOT_DEV="/dev/$(lsblk -no PKNAME "$(findmnt -no SOURCE /)" | head -n1)"   # /dev/sda2 -> /dev/sda

hijau() { printf '\e[32m%s\e[0m\n' "$*"; }
kuning() { printf '\e[33m%s\e[0m\n' "$*"; }
merah() { printf '\e[31m%s\e[0m\n' "$*"; }
judul() { printf '\n\e[1;36m==> %s\e[0m\n' "$*"; }

# apt in the C locale so its output is not translated, never waiting on prompts
APT=(sudo env LC_ALL=C.UTF-8 DEBIAN_FRONTEND=noninteractive apt-get
     -o DPkg::Lock::Timeout=900
     -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)

# --- Pemeriksaan awal --------------------------------------------------------
if [ "$EUID" -eq 0 ]; then
    merah "Jangan jalankan dengan sudo. Jalankan sebagai user biasa: ./1-persiapan-sistem.sh"
    exit 1
fi
. /etc/os-release
if [ "${VERSION_ID:-}" != "24.04" ]; then
    merah "Skrip ini khusus Ubuntu 24.04 (terdeteksi: ${PRETTY_NAME:-?})."
    exit 1
fi

judul "Meminta izin sudo (masukkan password Anda)"
sudo -v
# keep the sudo ticket alive while this script runs
( while true; do sudo -n -v 2>/dev/null; sleep 50; kill -0 $$ 2>/dev/null || exit; done ) &
KEEPALIVE=$!
trap 'kill $KEEPALIVE 2>/dev/null || true' EXIT

# --- 1. Update sistem --------------------------------------------------------
judul "1/6  Update penuh Ubuntu (bisa 10-30 menit)"
"${APT[@]}" update
"${APT[@]}" -y full-upgrade
"${APT[@]}" -y autoremove
hijau "Sistem sudah ter-update."

# --- 2. TRIM SSD sekarang ----------------------------------------------------
judul "2/6  TRIM SSD (memberi tahu SSD blok mana yang kosong)"
sudo systemctl enable --now fstrim.timer >/dev/null 2>&1 || true
if sudo fstrim -av; then
    hijau "TRIM selesai. Timer mingguan fstrim tetap aktif."
else
    kuning "fstrim melaporkan masalah (lihat pesan di atas); langkah lain tetap dilanjutkan."
fi

# --- 3. zram swap ------------------------------------------------------------
judul "3/6  zram swap (swap terkompresi di RAM, mengurangi tulis ke SSD)"
"${APT[@]}" install -y zram-tools
sudo tee /etc/default/zramswap >/dev/null <<'EOF'
# Diatur oleh ~/hyprland-setup/1-persiapan-sistem.sh
# zram = swap terkompresi di RAM. Prioritas 100 > swap file (-2), jadi swap
# file di SSD hanya dipakai kalau zram penuh.
ALGO=zstd
PERCENT=25
PRIORITY=100
EOF
sudo systemctl enable zramswap.service >/dev/null 2>&1 || true
sudo systemctl restart zramswap.service
swapon --show
hijau "zram aktif (lihat baris /dev/zram0 dengan PRIO 100 di atas)."

# --- 4. Batasi log journald --------------------------------------------------
judul "4/6  Batasi ukuran log sistem (journald) ke 100 MB"
sudo mkdir -p /etc/systemd/journald.conf.d
sudo tee /etc/systemd/journald.conf.d/50-hemat-ssd.conf >/dev/null <<'EOF'
# Diatur oleh ~/hyprland-setup/1-persiapan-sistem.sh
[Journal]
SystemMaxUse=100M
EOF
sudo systemctl restart systemd-journald
sudo journalctl --vacuum-size=100M >/dev/null 2>&1 || true
hijau "Log dibatasi 100 MB."

# --- 5. /tmp di RAM ----------------------------------------------------------
judul "5/6  /tmp di RAM (tmpfs), aktif setelah reboot"
if [ -f /usr/share/systemd/tmp.mount ]; then
    sudo cp /usr/share/systemd/tmp.mount /etc/systemd/system/tmp.mount
    sudo systemctl daemon-reload
    # enable only: mounting over a live /tmp now would hide sockets of the running desktop
    sudo systemctl enable tmp.mount >/dev/null 2>&1
    hijau "tmpfs /tmp akan aktif setelah reboot (maks. 50% RAM, hanya terpakai sesuai isi)."
else
    kuning "/usr/share/systemd/tmp.mount tidak ditemukan; langkah ini dilewati."
fi

# --- 6. Kesehatan SSD --------------------------------------------------------
judul "6/6  Cek kesehatan SSD (SMART)"
# --no-install-recommends: otherwise smartmontools pulls in a mail server (postfix)
"${APT[@]}" install -y --no-install-recommends smartmontools
{
    echo "Laporan kesehatan SSD - $(date '+%Y-%m-%d %H:%M')"
    echo "Perangkat: $ROOT_DEV"
    echo
    sudo smartctl -i -H -A "$ROOT_DEV" 2>&1 || true
} >"$REPORT"
grep -E 'Device Model|overall-health|Power_On_Hours|Wear|Life|Percent|Used_Rsvd|Reallocat|Total_LBAs_Written|Host_Writes|Lifetime|Uncorrect|Pending' "$REPORT" || true
hijau "Laporan lengkap: $REPORT"

# --- Selesai -----------------------------------------------------------------
judul "Selesai!"
echo "Langkah berikutnya:"
echo "  1) REBOOT laptop sekarang (wajib: kernel/paket baru + /tmp di RAM)."
echo "  2) Setelah reboot, colokkan charger, buka terminal (layar penuh), lalu:"
echo "       ~/hyprland-setup/2-pasang-hyprland.sh"
echo
read -r -p "Reboot sekarang? [y/N]: " jawab
case "$jawab" in
[yY]*) sudo systemctl reboot ;;
*) kuning "Oke, jangan lupa reboot sebelum langkah 2." ;;
esac
