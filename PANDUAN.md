# Panduan Pasang Hyprland: HP Laptop 14s-dk0xxx (Ubuntu 24.04)

Spesifikasi yang terdeteksi: AMD A9-9425 (2 core), Radeon R5 (Stoney) + Radeon R7 M340
(Topaz, tanpa output layar), RAM 14 GB, layar 1366x768, SSD SATA 960 GB, Ubuntu 24.04.2 + kernel 7.0.

## Cara pasang (3 perintah)

```bash
# 1) Update sistem + optimasi SSD (sekitar 15-30 menit), lalu REBOOT
~/hyprland-setup/1-persiapan-sistem.sh

# 2) Setelah reboot: colokkan charger, MAKSIMALKAN jendela terminal, lalu:
~/hyprland-setup/2-pasang-hyprland.sh        # sekitar 2-3 jam (banyak kompilasi)

# 3) Otomatis dijalankan oleh langkah 2. Jalankan manual lagi setiap habis update dotfiles:
~/hyprland-setup/3-optimasi-hyprland.sh
```

Setelah reboot, di layar login: klik nama Anda, lalu **ikon roda gigi (kanan bawah) → Hyprland**.
Sesi **Ubuntu/GNOME tetap ada** di menu yang sama sebagai cadangan.

## Kenapa installer-nya LinuxBeginnings, bukan JaKooLit?

Repo `JaKooLit/Ubuntu-Hyprland` sudah **diarsipkan sejak Maret 2026**. README-nya sendiri
menunjuk **LinuxBeginnings** sebagai penerus resmi. Versi JaKooLit (terakhir Feb 2026) sudah
tidak cocok dengan Hyprland 0.57 yang sekarang ada di PPA:
- versi JaKooLit meng-compile hyprlock 0.3.0 dan hypridle 0.1.2 (versi 2024) yang menimpa versi PPA
- dotfiles terbaru memakai config **Lua** (Hyprland 0.55+)

Yang dipakai: `LinuxBeginnings/Ubuntu-Hyprland` branch `24.04`, dikunci di commit `b576dbf`
(14 Nov 2026, sudah saya periksa isinya), dengan Hyprland **0.57.2** dari PPA `cppiber/hyprland`
dan dotfiles KooL **v2.3.28.3**.

## Fitur yang dipasang (preset `~/Ubuntu-Hyprland-24.04/preset-hp14s.sh`)

| Fitur | Status | Alasan |
|---|---|---|
| Hyprland 0.57 + hyprlock, hypridle, hyprsunset, hyprpicker, portal | ✅ | dari PPA, ikut ter-update lewat `apt upgrade` |
| KooL dotfiles (waybar, rofi, swaync, wlogout, wallust, awww, dll.) | ✅ | inti "full fitur" |
| Quickshell: overview `SUPER+A` + Hyprview `SUPER+CTRL+TAB` | ✅ | satu-satunya overview yang mendukung config Lua |
| GTK themes, Bluetooth, Thunar, nwg-look, zsh + oh-my-zsh, grup input | ✅ | |
| AGS v1 | ❌ | overview-nya duplikat, perintahnya ditolak Hyprland 0.55+ (klik tidak jalan) dan ikut autostart |
| SDDM | ❌ | GDM sudah ada; GNOME tetap bisa dipilih |
| Pokemon colorscript | ❌ | hiasan terminal, memperlambat setiap terminal dibuka |
| ROG / NVIDIA | ❌ | tidak relevan untuk laptop ini |

Semua pilihan bisa diubah di checklist installer dengan tombol **SPASI** sebelum menekan OK.

## Patch pada installer (`patch-installer.diff`, semua ditandai `[patch-hp14s]`)

1. **waybar.sh**: pakai Waybar **0.16.0 dari PPA** (rilis stabil yang sudah mendukung Lua),
   bukan compile cabang *master* yang bisa rusak kapan saja. Dengan begitu waybar juga
   ikut ter-update lewat apt.
2. **03-Final-Check.sh**: menerima waybar PPA (tidak lagi melaporkan "missing" palsu).
3. **quickshell.sh**:
   - membuat alias `qs`. Tanpa alias ini, `SUPER+A` dan Hyprview **tidak jalan** karena
     dotfiles memanggil `qs`, sedangkan installer hanya memasang `quickshell`.
   - mengekstrak AppImage ke `/opt/quickshell`, supaya tidak ada jeda 1-2 detik
     setiap kali overview dibuka di CPU 2-core.
4. **01-hypr-pkgs.sh**: menambah `inotify-tools` (watcher config tidak perlu polling)
   dan `vainfo` (cek akselerasi video).
5. **install.sh**: preset bisa mencentang `nwg-look` otomatis.

## Optimasi supaya ringan dan tidak patah-patah (`3-optimasi-hyprland.sh`)

| Masalah di dotfiles bawaan | Perbaikan |
|---|---|
| Variabel **NVIDIA** aktif di semua mesin (bug upstream) → video di-decode CPU, patah-patah | VA-API/VDPAU/GLX diarahkan ke driver Mesa AMD (`radeonsi`) |
| Kursor software → layar di-render ulang tiap mouse bergerak | kursor hardware |
| Blur 3 pass + bayangan + jendela tidak aktif transparan | blur 2 pass + xray (di-cache), tanpa bayangan, jendela opaque |
| Animasi `borderangle` mode *loop* → render terus-menerus walau diam | animasi cepat (preset ML4W-fast), borderangle sekali jalan |
| Visualizer cava di waybar menggambar 30x/detik walau tidak ada suara | cava tidur setelah 3 detik hening |
| Transisi wallpaper 60 fps (CPU) | 30 fps |
| Rainbow borders (animasi warna terus-menerus) | dimatikan (bisa dinyalakan dari menu KooL) |

Tips saat bermain game atau menonton video berat: tekan **SUPER+SHIFT+G** (Game Mode:
mematikan semua efek). Tekan lagi untuk mengembalikan.

## Optimasi SSD (`1-persiapan-sistem.sh`)

- **TRIM sekarang juga.** Timer `fstrim` di sistem ini belum pernah jalan sejak dipasang.
  SSD yang belum di-TRIM menganggap blok lama masih terisi, sehingga tulisan jadi lambat.
- **zram**: swap terkompresi di RAM. Swap file di SSD hanya dipakai kalau zram penuh.
- **journald** dibatasi 100 MB.
- **/tmp di RAM** (tmpfs), aktif setelah reboot.
- **Cek kesehatan SSD (SMART)**, disimpan ke `~/hyprland-setup/laporan-kesehatan-ssd.txt`.

Tidak diubah (sengaja): `/etc/fstab` (opsi `relatime` bawaan sudah hemat, dan mengedit fstab
berisiko gagal boot), serta `discard` kontinu (TRIM mingguan lebih baik untuk SSD murah).

## Jawaban prompt saat instalasi

| Pertanyaan | Jawab |
|---|---|
| Continue with Hyprland installation? | `y` |
| Welcome / GDM terdeteksi / Input Group | OK |
| Checklist pilihan | sudah tercentang → OK |
| Password ganti shell ke zsh (chsh) | password Anda |
| Ada yang gagal: retry/continue/abort | `r` dulu |
| Menu dotfiles | `1` Install |
| "Only supported on Hyprland v0.55 or greater" | `y` (terpasang 0.57) |
| Keyboard `us` benar? | `y` |
| Resolusi | `1` (< 1440p) |
| Jam 12 jam? | `n` |
| Satuan cuaca | `C` |
| Wallpaper tambahan 1 GB? | `n` |
| **Reboot now?** (paling akhir installer) | **`n`** (skrip akan menawarkan reboot setelah optimasi) |

## Shortcut penting

`SUPER+H` bantuan · `SUPER+SHIFT+K` cari shortcut · `SUPER+Enter` terminal · `SUPER+D` menu aplikasi ·
`SUPER+E` file manager · `SUPER+A` overview · `SUPER+W` ganti wallpaper · `SUPER+Q` tutup jendela ·
`SUPER+CTRL+B` ganti gaya waybar · `CTRL+ALT+L` kunci layar · `CTRL+ALT+P` menu power ·
`SUPER+SHIFT+G` Game Mode.
`SUPER+P` proyektor/layar kedua · `SUPER+SHIFT+R` rekam layar (mulai/berhenti).
Dock bawah (nwg-dock) dimatikan: `CTRL+ALT+D` sudah dilepas; `bash ~/hyprland-setup/8-matikan-dock.sh`
(sudo) menonaktifkan programnya sekalian supaya tidak bisa muncul lagi.
Kalau semua shortcut SUPER tiba-tiba mati: tekan `SUPER+ALT+P` (keluar dari mode "Bind KB").
Tombol masuknya (`SUPER+SHIFT+P`) sudah dilepas supaya tidak terpencet lagi.

## Aplikasi harian (`7-pasang-aplikasi.sh`)

Pasang sekali: `bash ~/hyprland-setup/7-pasang-aplikasi.sh` (minta sudo). WhatsApp, proyektor
dan mpv sudah siap tanpa skrip ini.

| Butuh | Aplikasi | Cara buka | Catatan |
|---|---|---|---|
| Word | ONLYOFFICE Desktop | `SUPER+D` → "word" (langsung dokumen baru) atau "ONLYOFFICE" | Tampilan pita (ribbon) & tab menu seperti Microsoft Word, format asli `.docx` (paling cocok dengan file dari Word), menu bahasa Indonesia, gratis & open source. Bonus: lembar kerja (Excel), presentasi (PowerPoint), PDF |
| Rekam layar | wf-recorder + `UserScripts/RekamLayar.sh` | `SUPER+SHIFT+R` | Encode H.264 di GPU (diuji: CPU ±6%, 30 fps stabil). Pilih: layar penuh/area, suara laptop/mikrofon/keduanya. Tekan lagi untuk berhenti. Hasil: `~/Video/Rekaman/` |
| Proyektor | `UserScripts/Proyektor.sh` | `SUPER+P` | Seperti Windows+P: Layar laptop saja / Duplikat / Perluas / Layar kedua saja. Kalau kabel dicabut, layar laptop otomatis menyala lagi |
| YouTube | FreeTube + mpv | `SUPER+D` → "YouTube" | Tanpa iklan. Klik ikon **mpv** di video = paling ringan (H.264 720p di GPU, 0 frame drop saat diuji). Video butuh ±10 detik untuk mulai |
| WhatsApp | Chrome mode aplikasi + `UserScripts/WhatsApp.sh` | Ikon WhatsApp di waybar, `SUPER+Z`, atau `SUPER+D` → WhatsApp | Menyala diam-diam saat login dan selalu online. Klik = muncul/sembunyi tanpa loading. `SUPER+Q` di WhatsApp hanya menyembunyikan. Tombol waybar dipasang di semua layout oleh `waybar-tombol-whatsapp.sh` (jalankan lagi setelah update KooL) |

- yt-dlp (dipakai mpv untuk YouTube) ada di `~/.local/bin`, update tanpa sudo: `yt-dlp -U`.
  Kalau YouTube di mpv tiba-tiba tidak mau jalan, biasanya cukup update ini.
- Log: rekam layar `$XDG_RUNTIME_DIR/rekam-layar/wf-recorder.log`,
  proyektor `$XDG_RUNTIME_DIR/proyektor/proyektor.log`.
- `UserConfigs/user_laptops.lua` diberi tambahan kecil bertanda `[proyektor]` (supaya mode
  "Layar kedua saja" tidak dibatalkan logika lid KooL). Cadangan aslinya:
  `user_laptops.lua.bak-sebelum-proyektor`.

## Visual Studio Code (`9-pasang-vscode.sh`)

Pasang sekali: `bash ~/hyprland-setup/9-pasang-vscode.sh` (minta sudo). Yang dipasang versi
`.deb` resmi Microsoft, bukan Snap (Snap start-nya lambat di CPU 2 inti). Buka lewat
`SUPER+D` → "Visual Studio Code", atau `code .` di terminal.

Setelan ringan sudah terpasang tanpa sudo:
- `~/.config/Code/User/settings.json`: telemetri, eksperimen, AI/Copilot bawaan, minimap,
  animasi, CodeLens, lampu bohlam, sticky scroll dimatikan; maksimal 10 tab; folder
  `node_modules`/`.venv`/`build`/`dist` tidak dipantau. Semua baris diberi keterangan.
- `~/.vscode/argv.json`: password disimpan di GNOME Keyring, laporan crash mati.
- GPU diskrit sudah disembunyikan (langkah 6), jadi VS Code otomatis memakai GPU internal.

Supaya tetap ringan: pasang ekstensi **seperlunya** saja (tiap ekstensi = beban CPU/RAM),
buka **folder proyek** (bukan seluruh folder Home), dan cek yang berat lewat
`Ctrl+Shift+P` → "Developer: Show Running Extensions".

## Update di kemudian hari

- VS Code: ikut `sudo apt update && sudo apt upgrade` (repo Microsoft ditambah oleh langkah 9).

- Hyprland, hyprlock, waybar, dll.: cukup `sudo apt update && sudo apt upgrade` (dari PPA).
- Dotfiles: `cd ~/Ubuntu-Hyprland-24.04/Hyprland-Dots-Ubuntu-24.04 && ./copy.sh` → pilih
  *Upgrade* atau *Express*, lalu **jalankan lagi** `~/hyprland-setup/3-optimasi-hyprland.sh`.

## Kalau ada masalah

- Log installer: `~/Ubuntu-Hyprland-24.04/Install-Logs/`
- Hyprland tidak mau masuk / layar hitam: di layar login pilih sesi **Ubuntu** (GNOME),
  atau tekan `CTRL+ALT+F3` untuk masuk ke terminal teks.
- Error config: jalankan `hyprctl configerrors` di terminal Hyprland.
  Log sesi yang sedang berjalan: `$XDG_RUNTIME_DIR/hypr/*/hyprland.log`.
- Google Chrome crash `trace trap (core dumped)`: penyebabnya GPU diskrit Radeon R7 M340.
  GPU itu crash dan copot dari bus PCIe begitu dipakai aplikasi (`journalctl -k | grep "Link Down"`).
  - Perbaikan Chrome (sudah terpasang, tanpa sudo): launcher `~/.local/bin/google-chrome`
    (dipakai terminal dan ikon menu) memaksa Chrome memakai GPU internal saja.
    Flag ringan ada di `~/.config/chrome-flags.conf`.
  - Perbaikan untuk semua aplikasi: `bash ~/hyprland-setup/6-sembunyikan-dgpu.sh`
    (minta sudo). GPU diskrit disembunyikan dan tetap tidur, jadi lebih hemat baterai.

## Membatalkan

- Optimasi Hyprland: salin balik file dari `~/.config/hypr/.backup-optimasi-hp14s/<tanggal>/`
  ke `~/.config/hypr/UserConfigs/` (atau hapus blok bertanda `optimasi-hp14s`).
- Hyprland seluruhnya: `cd ~/Ubuntu-Hyprland-24.04 && ./uninstall.sh`
- Aplikasi harian: `sudo apt remove onlyoffice-desktopeditors wf-recorder freetube`; hapus blok
  "PROYEKTOR & REKAM LAYAR" di `UserConfigs/user_keybinds.lua`; kembalikan
  `user_laptops.lua.bak-sebelum-proyektor`; hapus `~/.local/share/applications/{whatsapp-web,freetube,word-onlyoffice,rekam-layar,proyektor}.desktop`.
- VS Code: `sudo apt remove code && sudo rm /etc/apt/sources.list.d/vscode.sources`;
  setelan pribadinya ada di `~/.config/Code` dan `~/.vscode`.
- Optimasi SSD:
  `sudo apt remove zram-tools` ·
  `sudo rm /etc/systemd/journald.conf.d/50-hemat-ssd.conf` ·
  `sudo systemctl disable tmp.mount && sudo rm /etc/systemd/system/tmp.mount` (lalu reboot)
