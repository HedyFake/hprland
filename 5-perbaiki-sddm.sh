#!/usr/bin/env bash
# Memperbaiki layar login SDDM (tema simple-sddm) dan menyamakan tampilannya
# dengan Hyprland.
#
# Masalah: installer berhenti di dialog "pilih display manager" (gdm3/sddm),
# jadi modul QML yang dibutuhkan tema tidak pernah terpasang:
#   "module QtGraphicalEffects is not installed"
#
# Warna, wallpaper, blur, dan teks tema SUDAH diatur (tanpa sudo) di
#   /usr/share/sddm/themes/simple-sddm/theme.conf   (cadangan: theme.conf.bak-asli)
# Skrip ini hanya mengerjakan bagian yang butuh sudo.
#
# Aman dijalankan di dalam Hyprland: SDDM TIDAK di-restart (itu akan menutup sesi).
# Hasilnya terlihat setelah logout atau reboot.
set -euo pipefail

USER_NAME="${SUDO_USER:-$USER}"
USER_HOME="$(getent passwd "$USER_NAME" | cut -d: -f6)"
FONT_SRC="$USER_HOME/.local/share/fonts/JetBrainsMonoNerd"
CURSOR_SRC="$USER_HOME/.icons/Bibata-Modern-Ice"
SESSION_FILE="/usr/share/wayland-sessions/hyprland.desktop"

echo "== 1/4 Memasang modul QML yang dibutuhkan tema =="
# QtGraphicalEffects (blur/bayangan), Controls 2 + Layouts (form login),
# Window (dipakai ComboBox di Controls 2). VirtualKeyboard sengaja tidak dipasang.
sudo apt-get -o Acquire::Retries=5 install -y --no-install-recommends \
  qml-module-qtgraphicaleffects \
  qml-module-qtquick-controls2 \
  qml-module-qtquick-layouts \
  qml-module-qtquick-window2

echo "== 2/4 Menyalin font JetBrainsMono Nerd Font ke folder sistem =="
# SDDM berjalan sebagai user 'sddm' dan tidak bisa membaca ~/.local/share/fonts
if [ -d "$FONT_SRC" ]; then
  sudo install -d -m 0755 /usr/local/share/fonts/JetBrainsMonoNerd
  for f in JetBrainsMonoNerdFont-Regular.ttf JetBrainsMonoNerdFont-Bold.ttf; do
    [ -f "$FONT_SRC/$f" ] && sudo install -m 0644 "$FONT_SRC/$f" /usr/local/share/fonts/JetBrainsMonoNerd/
  done
  sudo fc-cache -f /usr/local/share/fonts >/dev/null
else
  echo "[LEWATI] $FONT_SRC tidak ada; SDDM akan memakai font bawaan."
fi

echo "== 3/4 Menyalin kursor Bibata-Modern-Ice (sama dengan Hyprland) =="
if [ -d "$CURSOR_SRC" ] && [ ! -d /usr/share/icons/Bibata-Modern-Ice ]; then
  sudo cp -r "$CURSOR_SRC" /usr/share/icons/
  sudo chmod -R a+rX /usr/share/icons/Bibata-Modern-Ice
fi
if [ -d /usr/share/icons/Bibata-Modern-Ice ]; then
  printf '[Theme]\nCursorTheme=Bibata-Modern-Ice\nCursorSize=24\n' \
    | sudo tee /etc/sddm.conf.d/10-kursor-hyprland.conf >/dev/null
fi

echo "== 4/4 Menjadikan Hyprland sesi bawaan di layar login =="
# Tanpa ini, SDDM memilih "Ubuntu on Xorg" sebagai sesi pertama.
if [ -f "$SESSION_FILE" ] && id sddm >/dev/null 2>&1; then
  sudo install -d -o sddm -g sddm /var/lib/sddm
  printf '[Last]\nUser=%s\nSession=%s\n' "$USER_NAME" "$SESSION_FILE" \
    | sudo tee /var/lib/sddm/state.conf >/dev/null
  sudo chown sddm:sddm /var/lib/sddm/state.conf
fi

echo
echo "Selesai. Logout (atau reboot) untuk melihat layar login yang baru."
echo "Kalau ingin kembali ke tampilan tema asli:"
echo "  cp /usr/share/sddm/themes/simple-sddm/theme.conf.bak-asli /usr/share/sddm/themes/simple-sddm/theme.conf"
