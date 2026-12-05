#!/usr/bin/env bash
# 7) Pasang aplikasi harian yang ringan untuk HP 14s (Hyprland):
#    - ONLYOFFICE Desktop  : pengganti Microsoft Word. Tampilan pita (ribbon) dan tab
#                            menunya seperti Word, format asli .docx (paling cocok dengan
#                            file dari Word), menu bahasa Indonesia, gratis & open source.
#                            Bonus: lembar kerja (Excel), presentasi (PowerPoint), PDF.
#    - wf-recorder         : mesin perekam layar (menu & tombol SUPER+SHIFT+R sudah siap)
#    - FreeTube            : YouTube ringan tanpa iklan (video diputar lewat mpv)
#
# Yang TIDAK perlu dipasang di sini (sudah siap tanpa sudo):
#    - WhatsApp (ikon "WhatsApp" di menu aplikasi, jendela sendiri via Chrome)
#    - Menu proyektor SUPER+P, mpv + yt-dlp terbaru
#
# Jalankan sebagai user biasa (bukan sudo); password sudo diminta di dalam:
#    bash ~/hyprland-setup/7-pasang-aplikasi.sh
set -euo pipefail
export LC_ALL=C.UTF-8

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FT_DEB="$DIR/paket/freetube_0.26.0_beta_amd64.deb"
FT_SHA="b8ae0441283843ada8b6506792cb2c872637a26cd73fffaa2ce19c42e617daa3"
FT_URL="https://github.com/FreeTubeApp/FreeTube/releases/download/v0.26.0-beta/freetube_0.26.0_beta_amd64.deb"
# ONLYOFFICE Desktop Editors 10.0.0 (rilis 13 Okt 2026) dari GitHub resmi ONLYOFFICE;
# sha256 sama dengan yang dicantumkan GitHub untuk file tersebut.
OO_DEB="$DIR/paket/onlyoffice-desktopeditors_10.0.0_amd64.deb"
OO_SHA="2190edb4022a2ac2f6eee0f78815520f0e4ece1e8a1097c645a6f9b225c8b59c"
OO_URL="https://github.com/ONLYOFFICE/DesktopEditors/releases/download/v10.0.0/onlyoffice-desktopeditors_amd64.deb"
# Tunggu maksimal 15 menit kalau apt sedang dipakai update otomatis
APT=(sudo apt-get -o DPkg::Lock::Timeout=900 -y)

if [ "$(id -u)" -eq 0 ]; then
  echo "[ERROR] Jalankan sebagai user biasa: bash $0"
  exit 1
fi

unduh_cek() {  # unduh_cek <file> <sha256> <url> <nama> <ukuran>
  local file=$1 sha=$2 url=$3 nama=$4 ukuran=$5 i
  if ! echo "$sha  $file" | sha256sum -c --quiet - 2>/dev/null; then
    echo "[INFO] File $nama tidak ada/rusak, unduh ulang ($ukuran)..."
    mkdir -p "$DIR/paket"
    for i in $(seq 1 20); do
      curl -fL --retry 3 -C - -o "$file" "$url" && break
      echo "[WARN] unduhan terputus, coba lagi ($i)"; sleep 3
    done
    if ! echo "$sha  $file" | sha256sum -c --quiet -; then
      echo "[ERROR] File $nama tidak cocok dengan sha256 yang diharapkan."
      echo "        Hapus file itu lalu jalankan skrip ini lagi (unduhan mungkin rusak)."
      exit 1
    fi
  fi
  echo "[OK] $nama terverifikasi (sha256)"
}

echo "[INFO] Password sudo diperlukan untuk memasang paket."
sudo -v || exit 1
( while true; do sudo -n -v 2>/dev/null; sleep 50; kill -0 $$ 2>/dev/null || exit; done ) &

# ---------------------------------------------------------------- 1
echo
echo "== [1/6] Cek file FreeTube dan ONLYOFFICE"
unduh_cek "$FT_DEB" "$FT_SHA" "$FT_URL" "FreeTube"   "97 MB"
unduh_cek "$OO_DEB" "$OO_SHA" "$OO_URL" "ONLYOFFICE" "266 MB"

# ---------------------------------------------------------------- 2
echo
echo "== [2/6] apt update"
"${APT[@]}" update

# ---------------------------------------------------------------- 3
echo
echo "== [3/6] Font pengganti Microsoft + wf-recorder"
# carlito/caladea  : ukurannya sama persis dengan Calibri/Cambria (font bawaan Word),
#                    jadi tata letak dokumen .docx dari Word tidak bergeser
# fonts-liberation : ukurannya sama dengan Times New Roman/Arial/Courier New
"${APT[@]}" install \
  fonts-crosextra-carlito fonts-crosextra-caladea fonts-liberation \
  wf-recorder

# ---------------------------------------------------------------- 4
echo
echo "== [4/6] Font asli Microsoft (Times New Roman, Arial, Verdana, dll) — opsional"
echo "   Berguna untuk tugas sekolah/kampus yang mewajibkan 'Times New Roman 12'."
echo "   Font ini diunduh dari internet (~10 MB) dan memakai lisensi EULA Microsoft"
echo "   (boleh dipakai gratis, tidak boleh dijual/disebarkan ulang)."
echo "   Tanpa ini pun dokumen tetap rapi: Liberation Serif dipakai sebagai pengganti"
echo "   dengan ukuran huruf yang sama persis."
read -r -p "   Pasang dan setujui EULA Microsoft? [y/N] " jawab
if [[ ${jawab,,} == y* ]]; then
  echo "ttf-mscorefonts-installer msttcorefonts/accepted-mscorefonts-eula select true" | sudo debconf-set-selections
  if sudo DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=900 -y install ttf-mscorefonts-installer \
     && fc-list | grep -qi "Times New Roman"; then
    echo "[OK] Font Microsoft terpasang"
  else
    echo "[WARN] Unduhan font Microsoft gagal (WiFi?). Ulangi nanti dengan:"
    echo "       sudo dpkg-reconfigure ttf-mscorefonts-installer"
  fi
else
  echo "[LEWATI] Font Microsoft tidak dipasang"
fi

# ---------------------------------------------------------------- 5
echo
echo "== [5/6] FreeTube (YouTube ringan) + ONLYOFFICE (pengganti Word)"
"${APT[@]}" install "$FT_DEB"
# --no-install-recommends: jangan ikut memasang font Jepang (takao) dan jangan memaksa
# EULA font Microsoft (pilihan font Microsoft sudah ditanyakan di langkah 4).
"${APT[@]}" install --no-install-recommends "$OO_DEB"

# ---------------------------------------------------------------- 6
echo
echo "== [6/6] Setelan (sebagai user biasa)"
APPS="$HOME/.local/share/applications"
mkdir -p "$APPS"
# ONLYOFFICE memakai Qt 5.9 yang hanya bisa X11 (lewat XWayland). Hyprland mengisi
# QT_QPA_PLATFORM=wayland;xcb, jadi dipaksa ke xcb supaya tidak gagal mencari "wayland".
# Bahasa menu otomatis mengikuti bahasa sistem (id_ID = Bahasa Indonesia).
OO_SYS=/usr/share/applications/onlyoffice-desktopeditors.desktop
if [ -f "$OO_SYS" ]; then
  sed 's|^Exec=/usr/bin/onlyoffice-desktopeditors|Exec=env QT_QPA_PLATFORM=xcb /usr/bin/onlyoffice-desktopeditors|' \
    "$OO_SYS" > "$APPS/onlyoffice-desktopeditors.desktop"
  # Menu SUPER+D: "Word (ONLYOFFICE)" langsung membuka dokumen kosong, seperti membuka Word
  cat > "$APPS/word-onlyoffice.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Word (ONLYOFFICE)
GenericName=Pengolah Kata
Comment=Dokumen baru seperti Microsoft Word, disimpan sebagai .docx
Exec=env QT_QPA_PLATFORM=xcb /usr/bin/onlyoffice-desktopeditors --new:word
Icon=onlyoffice-desktopeditors
Terminal=false
StartupWMClass=ONLYOFFICE
Categories=Office;WordProcessor;
Keywords=word;microsoft word;docx;doc;dokumen;surat;makalah;tugas;writer;onlyoffice;
EOF
fi
# .docx/.doc/.rtf/.odt dibuka dengan ONLYOFFICE saat diklik dua kali
xdg-mime default onlyoffice-desktopeditors.desktop \
  application/vnd.openxmlformats-officedocument.wordprocessingml.document \
  application/msword application/vnd.oasis.opendocument.text application/rtf 2>/dev/null || true
update-desktop-database "$APPS" 2>/dev/null || true
fc-cache -f >/dev/null 2>&1 || true

echo
echo "================ SELESAI ================"
printf '  %-28s %s\n' \
  "Word  -> ONLYOFFICE"         "$(dpkg-query -W -f='${Version}' onlyoffice-desktopeditors 2>/dev/null || echo GAGAL)" \
  "Rekam layar (wf-recorder)"   "$(dpkg-query -W -f='${Version}' wf-recorder 2>/dev/null || echo GAGAL)" \
  "YouTube (FreeTube)"          "$(dpkg-query -W -f='${Version}' freetube 2>/dev/null || echo GAGAL)" \
  "yt-dlp (untuk mpv)"          "$("$HOME/.local/bin/yt-dlp" --version 2>/dev/null || echo GAGAL)"
echo
echo "  Buka: SUPER+D lalu ketik 'word', 'youtube', atau 'rekam'."
echo "  Cara pakai: lihat bagian 'Aplikasi harian' di ~/hyprland-setup/PANDUAN.md"
