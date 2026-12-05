#!/usr/bin/env bash
# =============================================================================
#  LANGKAH 3 - Optimasi KooL Hyprland untuk HP Laptop 14s-dk0xxx
#  (AMD A9-9425 2-core, Radeon R5 Stoney + R7 M340, layar 1366x768)
#
#  Dijalankan otomatis oleh 2-pasang-hyprland.sh. Aman dijalankan ulang kapan
#  saja, dan SEBAIKNYA dijalankan ulang setiap selesai update dotfiles.
#
#  Perubahan ditulis ke ~/.config/hypr/UserConfigs/*.lua (dimuat paling akhir
#  dan tidak ditimpa saat update dotfiles) di antara penanda optimasi-hp14s.
#  Backup otomatis: ~/.config/hypr/.backup-optimasi-hp14s/<tanggal>/
# =============================================================================
set -euo pipefail

CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
HYPR="$CFG/hypr"
UC="$HYPR/UserConfigs"
US="$HYPR/UserScripts"
SC="$HYPR/scripts"
BEGIN='-- >>> optimasi-hp14s (diatur oleh ~/hyprland-setup/3-optimasi-hyprland.sh) >>>'
END='-- <<< optimasi-hp14s <<<'

hijau() { printf '\e[32m%s\e[0m\n' "$*"; }
kuning() { printf '\e[33m%s\e[0m\n' "$*"; }
merah() { printf '\e[31m%s\e[0m\n' "$*"; }

if [ ! -f "$HYPR/hyprland.lua" ] || [ ! -d "$UC" ]; then
    merah "KooL Hyprland dotfiles (versi Lua) belum terpasang di $HYPR."
    exit 1
fi

BK="$HYPR/.backup-optimasi-hp14s/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"
LUA_CHANGED=()

# Replace (or add) the optimasi-hp14s block at the end of a file; the rest of
# the file is left untouched, so reruns do not stack copies.
set_block() { # set_block <file> <content>
    local f="$1" content="$2"
    [ -e "$f" ] && cp -a "$f" "$BK/"
    python3 -I - "$f" "$BEGIN" "$END" "$content" <<'PY'
import pathlib, sys
path, begin, end, content = pathlib.Path(sys.argv[1]), sys.argv[2], sys.argv[3], sys.argv[4]
lines = path.read_text().split("\n") if path.exists() else []
kept, skipping = [], False
for line in lines:
    if line == begin:
        skipping = True
        continue
    if line == end:
        skipping = False
        continue
    if not skipping:
        kept.append(line)
body = "\n".join(kept).rstrip("\n")
path.write_text((body + "\n\n" if body else "") + begin + "\n" + content.rstrip("\n") + "\n" + end + "\n")
PY
    LUA_CHANGED+=("$f")
}

restore_all() {
    local f
    for f in "${LUA_CHANGED[@]}"; do
        if [ -e "$BK/$(basename "$f")" ]; then
            cp -a "$BK/$(basename "$f")" "$f"
        fi
    done
}

echo "Backup file asli: $BK"

# --- 1. Variabel lingkungan GPU (perbaikan bug dotfiles) ---------------------
if lspci 2>/dev/null | grep -qi nvidia; then
    kuning "GPU NVIDIA terdeteksi: perbaikan env AMD dilewati."
else
    set_block "$UC/user_env.lua" '-- GPU AMD (Radeon R5 Stoney + R7 M340). lua/env.lua bawaan dotfiles
-- menyalakan variabel NVIDIA di SEMUA mesin (detektornya hanya pernah
-- menyalakan, tidak pernah mematikan). LIBVA_DRIVER_NAME=nvidia mematikan
-- dekode video hardware di AMD, jadi video di-decode CPU 2-core dan patah-patah.
hl.env("LIBVA_DRIVER_NAME", "radeonsi")
hl.env("VDPAU_DRIVER", "radeonsi")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "mesa")'
    hijau "[1/6] Env GPU: VA-API/VDPAU/GLX diarahkan ke driver Mesa AMD."
fi

# --- 2. Kursor hardware -------------------------------------------------------
set_block "$UC/user_settings.lua" '-- Kursor hardware. Bawaan dotfiles memakai kursor software
-- (no_hardware_cursors = 1, untuk NVIDIA/VM) yang membuat layar dirender
-- ulang setiap kali mouse bergerak. GPU AMD menangani kursor sendiri.
hl.config({
  cursor = {
    no_hardware_cursors = 0,
  },
})'
hijau "[2/6] Kursor hardware diaktifkan."

# --- 3. Dekorasi ringan -------------------------------------------------------
set_block "$UC/user_decorations.lua" '-- Efek ringan untuk Radeon R5 (3 compute unit) di 1366x768.
-- Blur tetap ada (waybar, rofi, terminal transparan), tapi 2 pass (bawaan 3)
-- dengan xray, sehingga blur latar di-cache dan tidak dihitung ulang per jendela.
-- Tanpa blur di popup/menu dan special workspace, tanpa bayangan, dan jendela
-- tidak aktif tidak transparan (hanya sedikit diredupkan).
hl.config({
  decoration = {
    inactive_opacity = 1.0,
    shadow = {
      enabled = false,
    },
    blur = {
      enabled = true,
      size = 4,
      passes = 2,
      new_optimizations = true,
      xray = true,
      popups = false,
      special = false,
    },
  },
})'
hijau "[3/6] Blur diringankan, bayangan dimatikan."

# --- 4. Animasi cepat & ringan ------------------------------------------------
set_block "$UC/user_animations.lua" '-- Animasi cepat dan halus (berbasis preset "ML4W - fast" bawaan dotfiles).
-- Menggantikan animasi bawaan yang memuat borderangle mode "loop", yang
-- membuat layar dirender ulang terus-menerus walau tidak ada yang bergerak.
-- Untuk ganti preset animasi lewat menu KooL, cukup pilih preset lain di sana.
hl.config({
  animations = {
    enabled = true,
  },
})
hl.curve("hp_linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("hp_decel", { type = "bezier", points = { { 0.05, 0.7 }, { 0.1, 1 } } })
hl.curve("hp_expo", { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })
hl.animation({ leaf = "windows", enabled = true, speed = 3, bezier = "hp_decel", style = "popin 80%" })
hl.animation({ leaf = "border", enabled = true, speed = 5, bezier = "hp_linear" })
hl.animation({ leaf = "borderangle", enabled = true, speed = 30, bezier = "hp_linear", style = "once" })
hl.animation({ leaf = "fade", enabled = true, speed = 2.5, bezier = "hp_decel" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "hp_expo", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "hp_decel", style = "slidevert" })'
hijau "[4/6] Animasi ringan dipasang (tanpa render ulang terus-menerus)."

# --- Validasi sintaks Lua -----------------------------------------------------
LUAC="$(command -v luac || command -v luac5.4 || true)"
if [ -n "$LUAC" ]; then
    bad=0
    for f in "${LUA_CHANGED[@]}"; do
        if ! "$LUAC" -p "$f" 2>/tmp/optimasi-luac.err; then
            merah "Sintaks Lua salah di $f:"
            cat /tmp/optimasi-luac.err
            bad=1
        fi
    done
    rm -f /tmp/optimasi-luac.err
    if [ "$bad" -ne 0 ]; then
        restore_all
        merah "Semua file dikembalikan ke kondisi semula. Tidak ada yang berubah."
        exit 1
    fi
    hijau "      Sintaks Lua semua file OK ($LUAC)."
else
    kuning "      luac tidak ditemukan; cek sintaks dilewati."
fi

# --- 5. Skrip bawaan dotfiles (tertimpa saat update dotfiles: jalankan ulang) --
cava_sh="$SC/WaybarCava.sh"
if [ -f "$cava_sh" ] && ! grep -q '^sleep_timer' "$cava_sh"; then
    cp -a "$cava_sh" "$BK/"
    # cava (0.7.4 on 24.04 supports it) stops FFT + output after 3 s of silence,
    # so the bar is not redrawn 30x per second when nothing is playing
    sed -i '/^bars = 10$/a sleep_timer = 3' "$cava_sh"
fi
wall_sh="$SC/WallpaperSelect.sh"
if [ -f "$wall_sh" ] && grep -q '^FPS=60$' "$wall_sh"; then
    cp -a "$wall_sh" "$BK/"
    sed -i 's/^FPS=60$/FPS=30/' "$wall_sh"
fi
hijau "[5/6] Visualizer cava tidur saat hening; transisi wallpaper 30 fps."

# --- 6. Rainbow borders mati (animasi warna terus-menerus) -------------------
mkdir -p "$US"
if [ ! -f "$US/rainbow-borders.mode" ]; then
    echo "disabled" >"$US/rainbow-borders.mode"
fi
hijau "[6/6] Rainbow borders: $(cat "$US/rainbow-borders.mode")."

# --- Sisa dari langkah 2 (kalau installer sempat reboot sendiri) --------------
if [ -e /etc/apt/apt.conf.d/99zz-hyprland-install-wait-lock ]; then
    sudo -n rm -f /etc/apt/apt.conf.d/99zz-hyprland-install-wait-lock 2>/dev/null \
        || kuning "Catatan: hapus file sisa dengan: sudo rm /etc/apt/apt.conf.d/99zz-hyprland-install-wait-lock"
fi

# --- Terapkan langsung kalau sedang di dalam Hyprland -------------------------
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
    hyprctl reload >/dev/null 2>&1 || true
    sleep 1
    errs="$(hyprctl configerrors 2>/dev/null || true)"
    if printf '%s' "$errs" | grep -qE 'user_(env|settings|decorations|animations)\.lua'; then
        merah "Hyprland melaporkan error di file optimasi:"
        printf '%s\n' "$errs"
        restore_all
        hyprctl reload >/dev/null 2>&1 || true
        merah "File dikembalikan ke kondisi semula."
        exit 1
    fi
    hijau "Konfigurasi baru sudah aktif (hyprctl reload)."
else
    echo "Perubahan aktif saat login ke Hyprland berikutnya."
fi

# --- Cek akselerasi video -----------------------------------------------------
if command -v vainfo >/dev/null 2>&1; then
    if LIBVA_DRIVER_NAME=radeonsi vainfo 2>/dev/null | grep -q 'VAProfileH264.*VAEntrypointVLD'; then
        hijau "Dekode video hardware (VA-API H.264) tersedia di GPU AMD."
    else
        kuning "VA-API H.264 tidak terdeteksi; cek dengan: LIBVA_DRIVER_NAME=radeonsi vainfo"
    fi
fi
echo
hijau "Optimasi selesai. Untuk membatalkan, salin file dari $BK kembali ke tempatnya."
