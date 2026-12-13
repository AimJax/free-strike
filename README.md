# PROJECT STRIKE (free-strike)
V0.2 — FPS controller, training arena dan Gun System. Target akhir: tactical FPS 5v5 original.

## Instalasi Roblox Studio
1. Buat Baseplate baru. Hapus SpawnLocation bawaan.
2. ServerScriptService > Script bernama Arena: salin src/Arena.server.lua.
3. StarterPlayer > StarterPlayerScripts > LocalScript bernama FPSController: salin src/FPSController.client.lua.
4. F5 (Play), bukan Run. Cek arena, crosshair, HP, WASD, mouse, Shift untuk sprint dan Space untuk lompat.
5. Shift+F5 untuk stop. Simpan project.

Server mengatur WalkSpeed dari RemoteEvent dengan validasi tipe dan pembatasan permintaan sprint dasar. Belum merupakan anti-cheat movement lengkap. Sentuhan dan gamepad belum diuji. Senjata latihan tersedia; belum ada damage antarpemain, tim, ronde atau pertandingan 5v5. Belum diuji langsung di Studio. GitHub tidak sinkron otomatis.

## v0.2 — Gun System
- Rifle 30 ammo, pistol 12 ammo; server validates equipped weapon, magazine, reload, fire interval and raycast from character head.
- Five regenerating practice targets; damage only affects targets, not other players yet.
- Client ammo HUD, hitmarker, basic camera recoil, automatic rifle, semi-automatic pistol, placeholder weapon block, keyboard/gamepad/touch controls.
- Controls: mouse left / Fire, R reload, 1 rifle, 2 pistol. Infinite reserve ammo for training.
- Replace both existing scripts with v0.2; no additional script or manual RemoteEvent required.
- Studio runtime, multiplayer, mobile and recoil behavior not verified; not full anti-cheat.
