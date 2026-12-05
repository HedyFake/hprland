#!/usr/bin/env bash
# 9) Pasang Visual Studio Code (versi .deb resmi Microsoft) untuk HP 14s.
#
# Kenapa .deb, bukan Snap / App Center: versi Snap dibuka dari file squashfs
# yang harus didekompresi CPU setiap kali dibuka, jadi start-nya jauh lebih
# lambat di CPU 2 inti. Versi .deb langsung jalan dari SSD.
#
# Yang dilakukan skrip ini:
#   - cek keaslian file paket/vscode/code_*.deb (sha256 dari server Microsoft)
#   - pasang VS Code + menambah repo apt Microsoft, jadi update berikutnya
#     cukup lewat:  sudo apt update && sudo apt upgrade
#   - TIDAK memasang perintah tambahan /usr/bin/copilot (GitHub Copilot CLI)
#
# Pengaturan ringan (tanpa sudo) SUDAH dipasang terpisah:
#   ~/.config/Code/User/settings.json   dan   ~/.vscode/argv.json
#
# Jalankan sebagai user biasa (bukan sudo); password sudo diminta di dalam:
#    bash ~/hyprland-setup/9-pasang-vscode.sh
set -euo pipefail
export LC_ALL=C.UTF-8

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VER="1.149.0-1796167719"
DEB="$DIR/paket/vscode/code_${VER}_amd64.deb"
SHA="8a0c1d93050d34d35efee5814ac69b55f14ff175f5f05ebfde448850b0f3ad72"
URL="https://vscode.download.prss.microsoft.com/dbazure/download/stable/fd90a6deb021003d28f232fd2199a70348aa3d28/code_${VER}_amd64.deb"
# Tunggu maksimal 15 menit kalau apt sedang dipakai update otomatis
APT=(sudo DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=900 -y)

if [ "$(id -u)" -eq 0 ]; then
  echo "[ERROR] Jalankan sebagai user biasa: bash $0"
  exit 1
fi
if pgrep -x code >/dev/null; then
  echo "[ERROR] VS Code sedang terbuka. Tutup dulu, lalu jalankan lagi."
  exit 1
fi

echo "[INFO] Password sudo diperlukan untuk memasang paket."
sudo -v || exit 1
( while true; do sudo -n -v 2>/dev/null; sleep 50; kill -0 $$ 2>/dev/null || exit; done ) &

# ---------------------------------------------------------------- 1
echo
echo "== [1/3] Cek file VS Code"
if ! echo "$SHA  $DEB" | sha256sum -c --quiet - 2>/dev/null; then
  echo "[INFO] File VS Code tidak ada/rusak, unduh ulang (274 MB)..."
  mkdir -p "$(dirname "$DEB")"
  for i in 1 2 3 4 5 6; do
    curl -fL --retry 3 -C - -o "$DEB" "$URL" && break
    echo "[WARN] unduhan terputus, coba lagi ($i)"; sleep 3
  done
  echo "$SHA  $DEB" | sha256sum -c --quiet -
fi
echo "[OK] VS Code $VER terverifikasi (sha256)"

# ---------------------------------------------------------------- 2
echo
echo "== [2/3] Pasang VS Code"
# Jawab dulu pertanyaan installer supaya tidak muncul dialog biru:
#   - add-microsoft-repo  = true  -> update lewat apt
#   - add-copilot-command = false -> tidak menambah /usr/bin/copilot
printf '%s\n' \
  "code code/add-microsoft-repo boolean true" \
  "code code/add-copilot-command boolean false" | sudo debconf-set-selections
"${APT[@]}" install "$DEB"

# ---------------------------------------------------------------- 3
echo
echo "== [3/3] Daftarkan repo Microsoft ke apt (untuk update nanti)"
if ! "${APT[@]}" update; then
  echo "[WARN] apt update gagal (internet putus?). VS Code tetap terpasang;"
  echo "       jalankan 'sudo apt update' lain kali supaya update VS Code terdeteksi."
fi

echo
echo "================ HASIL ================"
printf '%-28s %s\n' \
  "VS Code"            "$(dpkg-query -W -f='${Version}' code 2>/dev/null || echo GAGAL)" \
  "Repo update (apt)"  "$( [ -f /etc/apt/sources.list.d/vscode.sources ] && echo ada || echo TIDAK ADA)"
echo
echo "Buka VS Code dari menu aplikasi (cari 'Visual Studio Code'),"
echo "atau dari terminal:  code .   (membuka folder yang sedang aktif)"
