# PROJECT STRIKE (free-strike)
V0.9.3 — FOUNDRY tactical FPS prototype with agents, economy, rounds and objectives.

## Instalasi Roblox Studio
1. Buat Baseplate baru. Hapus SpawnLocation bawaan.
2. ServerScriptService > Script bernama Arena: salin src/Arena.server.lua.
3. StarterPlayer > StarterPlayerScripts > LocalScript bernama FPSController: salin src/FPSController.client.lua.
4. F5 (Play), bukan Run. Cek arena, crosshair, HP, WASD, mouse, Shift untuk sprint dan Space untuk lompat.
5. Shift+F5 untuk stop. Simpan project.

Server mengatur WalkSpeed dari RemoteEvent dengan validasi tipe dan pembatasan permintaan sprint dasar. Belum merupakan anti-cheat movement lengkap. Sentuhan dan gamepad belum diuji. Tim, ronde dan objective plant/defuse tersedia. Belum diuji langsung di Studio. GitHub tidak sinkron otomatis.

## v0.2 — Gun System
- Rifle 30 ammo, pistol 12 ammo; server validates equipped weapon, magazine, reload, fire interval and raycast from character head.
- Five regenerating practice targets; damage only affects targets, not other players yet.
- Client ammo HUD, hitmarker, basic camera recoil, automatic rifle, semi-automatic pistol, placeholder weapon block, keyboard/gamepad/touch controls.
- Controls: mouse left / Fire, R reload, 1 rifle, 2 pistol. Infinite reserve ammo for training.
- Replace both existing scripts with v0.2; no additional script or manual RemoteEvent required.
- Studio runtime, multiplayer, mobile and recoil behavior not verified; not full anti-cheat.

## v0.3 — Team System
- Balanced assignment on join, up to five players per team; excess players rejected. Set Roblox experience server capacity to 10 separately.
- Attackers and Defenders team spawns; enemy-only PvP damage, no friendly fire; Kills and Deaths leaderstats; normal automatic respawn.
- Team roster HUD and existing training targets/weapons retained.
- Test with Server & Clients (2–3 clients): opposing teams, same-team damage blocked, enemy hit and kill, respawn, scoreboard. Spawn protection and mobile UI need runtime verification.
- No round system or objectives yet. Studio runtime not verified.

## v0.4 — Round System
- Solo practice when opposing team unavailable; rounds require both teams.
- 8s preparation, 90s combat, 5s results, first to five round wins. Defenders win on timeout; elimination decides otherwise.
- Manual character spawning, one life per round, late joiners wait for next round, server gates firing by round membership and phase.
- Score, timer and round HUD. No spectator camera or plant/defuse yet.
- Replace both scripts. Test two clients: prep freeze, elimination, no immediate respawn, next-round reset, timeout and score reset. Studio runtime not verified.

## v0.5 — Plant & Defuse
- Two marked objective sites A/B, one virtual Spike assigned to a living Attacker at round start.
- Server validates team, round membership, alive status, distance and objective state for pickup, plant and defuse. Interactions are instant in this prototype.
- Dropped Spike can be recovered by Attackers; planted objective has 35-second timer. Defuse wins for Defenders, timer completion or elimination of all Defenders wins for Attackers. Eliminating Attackers after planting does not end the round.
- HUD indicates carrier and objective state. No physical blast simulation or timed interaction animations.
- Replace both scripts. Test with two clients: plant, defuse, timeout, carrier death, pickup and round reset. Runtime not verified.

## v0.6 — Weapon Shop & Economy
- Match-only credits: start 800, kill +200, win +2000, loss +1400, cap 9000; reset on match completion.
- 20-second Buy Phase, free pistol each round, rifle costs 2000; purchased rifle does not carry over. Solo practice still offers both weapons free.
- B opens shop; server validates alive status, roster, phase, ownership and balance before purchase. Duplicate purchases do not deduct again.
- Credits HUD and shop feedback; shop closes when phase changes. Replace both scripts.
- Test two clients: insufficient credits, earn round rewards, buy rifle, switch weapons, reject purchases during combat, reset match. Runtime, mobile and gamepad not verified.

## v0.7 — FOUNDRY Map
- Original 150x150-stud industrial greybox with warehouse wings, containers, A Main, B Main, Mid and rotation passages; existing team spawns and site centers preserved.
- Industrial palette, lighting, route signs and location HUD. Decorative parts do not collide or block raycasts.
- Practice targets hidden and noninteractive outside solo practice; delayed target reset respects current phase.
- Replace both scripts. Test all routes, spawn access, sites, objective interactions, multiplayer target visibility and performance. Map balance, visual quality and runtime not verified in Studio.

## v0.9 — Polishing
- Procedural multi-part first-person models, reload motion, walking bob and server-confirmed shot recoil.
- Four-entry kill feed and teammate spectator (N); overhead fallback if no living teammate.
- Explicit buy phase gate, objective deadline and server line-of-sight checks; spawn protection disabled; shop mouse input fix.
- Audio assets, custom character models, full anti-cheat and runtime verification still pending. Spectator is client-side and not a security boundary.
- Replace both scripts; run full solo and multiplayer regression before publishing.

## v0.8 — Agents
- Phantom smoke, Volt dash, Pulse self-heal, Echo flash; Z/X/C/V selection in preparation or practice, Q ability; server cooldowns.
- Prototype abilities and avatar models; Studio testing pending.

## v0.9.1 — UI cleanup and bug fixes
- Repositioned HUD, responsive widths, contextual controls, hide combat HUD when dead or shop open.
- Corrected spawn orientation, round disconnect handling, practice target reset epoch, gamepad objective binding and shop input.
- Spectator fallback faces boundary rather than showing overhead map. No new gameplay mechanics.
- Static code review only; Studio runtime and device layout still need testing. Replace both scripts.

## v0.9.3 — Rifle handling
- Cosmetic recoil recovery and camera offset restoration; rifle red-dot ADS with right mouse / R3 / touch aim button.
- Server-controlled automatic reload when magazine empties; manual reload retained, infinite reserve ammo unchanged.
- v0.9.2 camera-center ray and local muzzle tracer alignment retained. Update both scripts together.
- Fictional game balancing; Studio runtime, touch/gamepad and visual alignment require testing.
