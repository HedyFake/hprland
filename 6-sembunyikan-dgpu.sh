#!/usr/bin/env bash
# Menyembunyikan GPU diskrit Radeon R7 M340 (Topaz/Iceland, PCI 1002:6900) dari
# semua aplikasi biasa. Jalankan sebagai user biasa (bukan sudo); sudo diminta di dalam.
#
# Masalah: dengan kernel 7.0 GPU ini crash dan "copot" dari bus PCIe begitu ada
# aplikasi yang membuat konteks GPU di atasnya (OpenGL, Vulkan, atau dekode video).
# Kernel mencatat "pciehp: Slot(0): Link Down", lalu "finishing device", lalu
# memasang ulang GPU-nya, dan aplikasi yang sedang memakainya ikut crash
# (contoh: Google Chrome, "trace trap (core dumped)"). Membaca info PCI-nya saja
# (lspci) tidak memicunya; yang memicu adalah membuat konteks GPU.
#
# GPU ini tidak punya output layar (layar laptop dipegang Radeon R5 internal), jadi
# aman disembunyikan. Hasilnya: GPU diskrit tetap tidur (mati total, hemat baterai,
# laptop lebih dingin) dan semua aplikasi memakai Radeon R5 internal.
# Hyprland tidak terpengaruh (ia membuka GPU lewat logind, bukan izin file).
#
# Membatalkan:  sudo rm /etc/udev/rules.d/71-hp14s-sembunyikan-dgpu.rules  lalu reboot.
set -euo pipefail

RULE=/etc/udev/rules.d/71-hp14s-sembunyikan-dgpu.rules

if [ "$(id -u)" -eq 0 ]; then
  echo "[ERROR] Jalankan sebagai user biasa: bash $0"
  exit 1
fi

echo "[INFO] Memasang aturan udev: $RULE"
sudo tee "$RULE" >/dev/null <<'EOF'
# [hp14s] GPU diskrit Radeon R7 M340 (1002:6900) crash dan copot dari bus PCIe
# begitu dipakai aplikasi (kernel 7.0). Cabut akses user ke node-nya:
# tag uaccess (ACL untuk user yang login) dibuang, grup render/video diganti root.
# Nama 71-* disengaja: harus SETELAH 70-uaccess.rules (yang memberi tag uaccess)
# dan SEBELUM 73-seat-late.rules (yang memasang ACL dari tag itu).
# Dibuat oleh ~/hyprland-setup/6-sembunyikan-dgpu.sh. Hapus file ini + reboot untuk membatalkan.
SUBSYSTEM=="drm", KERNEL=="card[0-9]*|renderD[0-9]*", ATTRS{vendor}=="0x1002", ATTRS{device}=="0x6900", TAG-="uaccess", GROUP="root", MODE="0600"
EOF

sudo udevadm control --reload-rules

# Cari node GPU diskrit yang sekarang ada (nomornya bisa berubah tiap kali GPU copot).
nodes=()
for n in /sys/class/drm/*; do
  b=$(basename "$n")
  [[ $b =~ ^(card[0-9]+|renderD[0-9]+)$ ]] || continue
  [ "$(cat "$n/device/vendor" 2>/dev/null)" = "0x1002" ] || continue
  [ "$(cat "$n/device/device" 2>/dev/null)" = "0x6900" ] || continue
  nodes+=("$b")
done

if [ ${#nodes[@]} -eq 0 ]; then
  echo "[INFO] Node GPU diskrit tidak ditemukan sekarang; aturan berlaku saat GPU muncul / setelah reboot."
  exit 0
fi

# Terapkan ke node yang sudah ada tanpa reboot. ACL lama dibuang manual karena
# udev tidak mencabut ACL yang sudah terpasang.
for b in "${nodes[@]}"; do
  sudo udevadm trigger --action=change "/sys/class/drm/$b"
done
sudo udevadm settle
for b in "${nodes[@]}"; do
  if [ -e "/dev/dri/$b" ]; then sudo setfacl -b "/dev/dri/$b"; fi
done

ok=1
for b in "${nodes[@]}"; do
  if [ -r "/dev/dri/$b" ] || [ -w "/dev/dri/$b" ]; then
    echo "[GAGAL] /dev/dri/$b masih bisa dibuka user. Reboot lalu cek: ls -l /dev/dri"
    ok=0
  else
    echo "[OK] /dev/dri/$b: $(stat -c '%A %U:%G' "/dev/dri/$b") (user tidak bisa membuka)"
  fi
done
[ $ok -eq 1 ] && echo "[OK] GPU diskrit disembunyikan. Status daya: $(cat /sys/bus/pci/devices/0000:01:00.0/power/runtime_status 2>/dev/null) (akan 'suspended' setelah beberapa detik)."
