# PROJECT STRIKE (free-strike)
V0.1 — FPS controller dan training arena. Target akhir: tactical FPS 5v5 original.

## Instalasi Roblox Studio
1. Buat Baseplate baru. Hapus SpawnLocation bawaan.
2. ServerScriptService > Script bernama Arena: salin src/Arena.server.lua.
3. StarterPlayer > StarterPlayerScripts > LocalScript bernama FPSController: salin src/FPSController.client.lua.
4. F5 (Play), bukan Run. Cek arena, crosshair, HP, WASD, mouse, Shift untuk sprint dan Space untuk lompat.
5. Shift+F5 untuk stop. Simpan project.

Server mengatur WalkSpeed dari RemoteEvent dengan validasi tipe dan pembatasan permintaan sprint dasar. Belum merupakan anti-cheat movement lengkap. Sentuhan dan gamepad belum diuji. Belum ada senjata, tim, ronde atau pertandingan 5v5. Belum diuji langsung di Studio. GitHub tidak sinkron otomatis.
