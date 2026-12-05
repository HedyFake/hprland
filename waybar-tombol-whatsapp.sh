#!/usr/bin/env bash
# Pasang tombol WhatsApp (sekali klik: buka/sembunyikan) di SEMUA layout waybar
# KooL, supaya tetap ada walau layout diganti (SUPER+ALT+B).
#
#   bash ~/hyprland-setup/waybar-tombol-whatsapp.sh          pasang
#   bash ~/hyprland-setup/waybar-tombol-whatsapp.sh --hapus  hapus lagi
#
# Aman dijalankan berulang kali. Jalankan lagi setelah update dotfiles KooL.
# Setiap baris yang ditambahkan diberi tanda  // [whatsapp]
set -euo pipefail

WB="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/waybar"
UM="$WB/UserModules"

python3 -I - "$WB" "${1:-}" <<'EOF'
import pathlib, sys, re

wb = pathlib.Path(sys.argv[1])
hapus = sys.argv[2] == "--hapus"
um = wb / "UserModules"
MARK = "// [whatsapp]"
MODULE = '''// [whatsapp] tombol WhatsApp: klik = buka/sembunyikan (tetap online)
"custom/whatsapp": {
	"format": "",
	"on-click": "$HOME/.config/hypr/UserScripts/WhatsApp.sh",
	"tooltip": true,
	"tooltip-format": "WhatsApp: klik untuk buka / sembunyikan (SUPER+Z)",
},
'''

# 1) definisi modul di UserModules (file milik user, dipertahankan KooL)
s = um.read_text()
punya = '"custom/whatsapp"' in s
if hapus and punya:
    s = re.sub(r'// \[whatsapp\][^\n]*\n"custom/whatsapp": \{.*?\n\},\n', "", s, flags=re.S)
    um.write_text(s)
elif not hapus and not punya:
    i = s.index("{", s.index("*/\n\n") if "*/\n\n" in s else 0)
    s = s[: i + 1] + "\n" + MODULE + s[i + 1 :]
    um.write_text(s)

# 2) referensi di setiap layout yang memuat UserModules
ubah = 0
for f in sorted((wb / "configs").iterdir()):
    if not f.is_file():
        continue
    t = f.read_text()
    if hapus:
        baru = "".join(l for l in t.splitlines(True) if MARK not in l)
    else:
        if "UserModules" not in t or '"custom/whatsapp"' in t or '"modules-right": [' not in t:
            continue
        # hanya bar pertama (layout TOP-&-BOT punya dua bar)
        baru = t.replace('"modules-right": [', '"modules-right": [\n\t"custom/whatsapp", ' + MARK, 1)
    if baru != t:
        f.write_text(baru)
        ubah += 1
print(("dihapus dari" if hapus else "dipasang di"), ubah, "layout")
EOF

# muat ulang waybar (konfigurasi saja, tanpa menutupnya)
pkill -SIGUSR2 -x waybar 2>/dev/null || true
echo "[OK] Selesai. Waybar dimuat ulang."
