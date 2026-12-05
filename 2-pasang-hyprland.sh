#!/usr/bin/env bash
# =============================================================================
#  LANGKAH 2 - Memasang Hyprland + KooL dotfiles (full fitur)
#  Installer: LinuxBeginnings/Ubuntu-Hyprland branch 24.04 (penerus resmi
#  JaKooLit), commit b576dbf, sudah di-patch untuk laptop ini (lihat PANDUAN.md).
#
#  Pembungkus ini menyiapkan hal-hal yang membuat instalasi panjang (2-3 jam)
#  tetap aman: izin sudo tidak kedaluwarsa, apt tidak bentrok dengan update
#  otomatis Ubuntu, dan output program dibaca dalam bahasa Inggris (bukan
#  Indonesia) supaya tidak ada pengecekan yang salah baca. Setelah installer
#  selesai, optimasi ringan langsung diterapkan (3-optimasi-hyprland.sh).
# =============================================================================
set -uo pipefail

SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALLER_DIR="$HOME/Ubuntu-Hyprland-24.04"
PRESET="preset-hp14s.sh"
APT_WAIT_CONF="/etc/apt/apt.conf.d/99zz-hyprland-install-wait-lock"

hijau() { printf '\e[32m%s\e[0m\n' "$*"; }
kuning() { printf '\e[33m%s\e[0m\n' "$*"; }
merah() { printf '\e[31m%s\e[0m\n' "$*"; }
judul() { printf '\n\e[1;36m==> %s\e[0m\n' "$*"; }
tanya_lanjut() { # tanya_lanjut "pesan"  -> returns 0 on yes
    local j
    read -r -p "$1 [y/N]: " j
    case "$j" in [yY]*) return 0 ;; *) return 1 ;; esac
}

# --- Pemeriksaan awal --------------------------------------------------------
judul "Pemeriksaan awal"
if [ "$EUID" -eq 0 ]; then
    merah "Jangan jalankan dengan sudo. Jalankan sebagai user biasa."
    exit 1
fi
. /etc/os-release
if [ "${VERSION_ID:-}" != "24.04" ]; then
    merah "Khusus Ubuntu 24.04 (terdeteksi: ${PRETTY_NAME:-?})."
    exit 1
fi
if [ ! -x "$INSTALLER_DIR/install.sh" ] || [ ! -f "$INSTALLER_DIR/$PRESET" ] \
    || ! grep -q 'patch-hp14s' "$INSTALLER_DIR/install-scripts/waybar.sh" 2>/dev/null; then
    merah "Folder installer yang sudah di-patch tidak ditemukan di $INSTALLER_DIR."
    exit 1
fi
hijau "Ubuntu 24.04 dan installer (sudah di-patch) ditemukan."

if [ -f /var/run/reboot-required ]; then
    kuning "Ubuntu meminta REBOOT (ada update yang belum aktif)."
    kuning "Reboot dulu, lalu jalankan skrip ini lagi."
    tanya_lanjut "Tetap lanjut tanpa reboot? (tidak disarankan)" || exit 1
fi

pending="$(LC_ALL=C apt-get -s upgrade 2>/dev/null | grep -c '^Inst ' || true)"
if [ "${pending:-0}" -gt 20 ]; then
    kuning "Masih ada $pending paket yang belum di-update. Jalankan 1-persiapan-sistem.sh dulu."
    tanya_lanjut "Tetap lanjut? (tidak disarankan)" || exit 1
fi

# The installer's checklist is a 28x100 whiptail window
cols="$(tput cols 2>/dev/null || echo 0)"
lines="$(tput lines 2>/dev/null || echo 0)"
while [ "$cols" -lt 100 ] || [ "$lines" -lt 30 ]; do
    kuning "Jendela terminal terlalu kecil (${cols}x${lines}). Butuh minimal 100x30."
    kuning "Maksimalkan jendela terminal (klik dua kali judulnya), lalu tekan Enter."
    read -r _ || exit 1
    cols="$(tput cols 2>/dev/null || echo 0)"
    lines="$(tput lines 2>/dev/null || echo 0)"
done
hijau "Ukuran terminal ${cols}x${lines}: cukup."

on_ac=0
for ps in /sys/class/power_supply/*; do
    [ -f "$ps/type" ] && [ "$(cat "$ps/type")" = "Mains" ] && [ "$(cat "$ps/online" 2>/dev/null)" = "1" ] && on_ac=1
done
if [ "$on_ac" -ne 1 ]; then
    kuning "Charger TIDAK terhubung. Instalasi memakan 2-3 jam (banyak kompilasi)."
    kuning "Kalau baterai habis di tengah jalan, instalasi bisa rusak."
    tanya_lanjut "Colokkan charger dulu. Sudah dicolok / tetap lanjut?" || exit 1
else
    hijau "Charger terhubung."
fi

if ! curl -fsI --max-time 15 https://github.com >/dev/null; then
    merah "Tidak bisa menghubungi github.com. Periksa koneksi internet."
    exit 1
fi
hijau "Koneksi internet OK."

free_gb="$(df -BG --output=avail "$HOME" | tail -1 | tr -dc '0-9')"
if [ "${free_gb:-0}" -lt 15 ]; then
    merah "Ruang kosong ${free_gb} GB; butuh minimal 15 GB."
    exit 1
fi
hijau "Ruang disk: ${free_gb} GB kosong."

# --- sudo + perlindungan apt ---------------------------------------------------
judul "Meminta izin sudo (masukkan password Anda)"
sudo -v || exit 1
# Long builds outlast sudo's 15-minute ticket; the installer runs `sudo apt`
# in the background with its output hidden, so an expired ticket would leave
# an invisible password prompt. Refresh the ticket until this script ends.
( while true; do sudo -n -v 2>/dev/null; sleep 50; kill -0 $$ 2>/dev/null || exit; done ) &
KEEPALIVE=$!

cleanup() {
    sudo -n rm -f "$APT_WAIT_CONF" 2>/dev/null || true
    sudo -n systemctl start apt-daily.timer apt-daily-upgrade.timer 2>/dev/null || true
    kill "$KEEPALIVE" 2>/dev/null || true
}
trap cleanup EXIT

# Ubuntu's automatic updates take the apt lock; a package install that hits
# the lock fails at once. Pause the update timers for this run and let apt
# wait up to 15 minutes for a lock instead of failing.
sudo systemctl stop apt-daily.timer apt-daily-upgrade.timer 2>/dev/null || true
echo 'DPkg::Lock::Timeout "900";' | sudo tee "$APT_WAIT_CONF" >/dev/null
hijau "Update otomatis Ubuntu dijeda selama instalasi (aktif lagi setelah selesai)."

# --- Panduan singkat sebelum mulai ----------------------------------------------
judul "Siap memasang. Jawaban yang disarankan saat ditanya:"
cat <<'INFO'
  INSTALLER (layar biru/hitam whiptail):
   - "Continue with Hyprland installation? [y/N]" ............ y
   - Pesan Welcome / login manager GDM / Input Group ......... OK (Enter)
   - Checklist pilihan: sudah dicentang otomatis -> langsung OK (Enter)
   - Konfirmasi pilihan ........................................ Yes
   - Password untuk ganti shell ke zsh (chsh) ................ password Anda
   - Kalau ada yang gagal: "Retry (r) / continue (c) / abort (a)" -> r dulu

  DOTFILES (copy.sh):
   - Menu .............................................. 1) Install
   - "Only supported on Hyprland v0.55 or greater, continue?" ... y
     (Hyprland dari PPA adalah 0.57)
   - Keyboard layout "us" benar? ......................... y
   - Resolusi ............................................ 1  (< 1440p)
   - Jam 12 jam (AM/PM)? ................................. n
   - Satuan cuaca ........................................ C
   - Download wallpaper tambahan 1 GB? ................... n  (hemat SSD)
   - Pertanyaan lain: pakai jawaban default

  PALING AKHIR:
   - "Would you like to reboot now? (y/n)" ............... n
     (supaya optimasi otomatis jalan dulu; skrip ini akan menawarkan reboot)
INFO
echo
tanya_lanjut "Mulai instalasi sekarang?" || exit 0

# --- Jalankan installer ----------------------------------------------------------
judul "Menjalankan installer (2-3 jam, jangan tutup terminal)"
start_ts=$(date +%s)
(
    cd "$INSTALLER_DIR" || exit 1
    # English (C) output so no check misreads translated messages
    export LC_ALL=C.UTF-8
    ./install.sh --preset "$PRESET"
)
rc=$?
dur_min=$(( ($(date +%s) - start_ts) / 60 ))
echo
if [ "$rc" -ne 0 ]; then
    kuning "Installer selesai dengan kode $rc setelah ${dur_min} menit."
    kuning "Log ada di: $INSTALLER_DIR/Install-Logs/"
else
    hijau "Installer selesai dalam ${dur_min} menit."
fi

# --- Optimasi --------------------------------------------------------------------
if [ -f "$HOME/.config/hypr/hyprland.lua" ]; then
    judul "Menerapkan optimasi untuk laptop ini"
    "$SETUP_DIR/3-optimasi-hyprland.sh" || kuning "Optimasi melaporkan masalah (lihat di atas)."
else
    merah "Dotfiles Hyprland belum terpasang (~/.config/hypr/hyprland.lua tidak ada)."
    merah "Optimasi dilewati. Periksa $INSTALLER_DIR/Install-Logs/ lalu jalankan ulang skrip ini."
fi

judul "Selesai"
cat <<'INFO'
  Setelah reboot, di layar login GDM:
   1. Klik nama Anda
   2. Klik ikon roda gigi di pojok kanan bawah -> pilih "Hyprland"
   3. Masukkan password

  Tombol penting: SUPER+H = daftar shortcut, SUPER+Enter = terminal,
  SUPER+D = menu aplikasi, SUPER+A = overview, SUPER+SHIFT+G = Game Mode.
  Sesi GNOME tetap ada di menu roda gigi sebagai cadangan.
INFO
echo
if tanya_lanjut "Reboot sekarang?"; then
    cleanup
    trap - EXIT
    sudo systemctl reboot
fi
