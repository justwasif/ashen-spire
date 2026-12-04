# Ashen Spire — SPEC

A single-player 3D action game made in **Godot 4.6.3** (`/etc/profiles/per-user/juswasif/bin/godot`).
Scope for this build: **a starting hub + 2 full floors**, playable end to end, with proper 3D characters,
animations, maps, combat, shadows, shop, stats, music, sound and voice.

The world, names, characters and designs are **original**. It is a "lone hunter climbs a demon tower and
raises a shadow army" game. Do not use names, characters, logos, art or story from any existing manhwa,
anime or game.

## Folder and keys
- Project root: `~/mel-projects/mel_desktop_build/ashen-spire/` (this folder). Put the Godot project here
  (`project.godot` at the root).
- `.env.local` is already here with `ELEVENLABS_API_KEY`. Read it from the file. Never print it, commit it,
  or write it into any other file, script output or scene. `.gitignore` already ignores it.
- Init git yourself, branch `ashen-spire`. Commit in small steps.
- Keep a `CREDITS.md` listing every downloaded asset (pack name, author, licence, URL). Only CC0 assets.

## Tools Mel has (MCP servers already registered in Mel)
| tool | use it for |
|---|---|
| **godot** (godot-mcp) | create/edit scenes, nodes and scripts, run the game, read errors, take screenshots. If it needs `GODOT_PATH`, it is `/etc/profiles/per-user/juswasif/bin/godot`. After `project.godot` exists, install the bridge addon into it with `~/.local/share/godot-mcp/install-addon.sh <project path>` (it enables the `godot_mcp` editor plugin), then open the editor so the bridge connects. Open the **Godot editor** on this project and leave it visible while you build (it is recorded for the promo). |
| **blender** (mcp-for-blender) | custom detailed models: the hero's outfit (hooded coat, scarf, bracers), the shadow knight's armour and cape, the Spire door, the boss, hero props. Export **.glb** into `assets/models/`. Blender must be open for this tool: start it with `blender-mcp-start` (opens Blender with the MCP server on localhost:9876). Telemetry is off; don't turn it on. Don't use the paid "Premium" generators. |
| **blockbench** (Blockbench MCP plugin) | low-poly props and stylised items: the 4 daggers, shop items/potions, coins, soul orbs, UI item icons (render to PNG). Export .glb / .png into `assets/`. Blockbench must be open for this tool to work: start it with `blockbench --ozone-platform=x11 --use-angle=swiftshader --enable-unsafe-swiftshader` (the MCP plugin then listens on localhost:3000). |
| CC0 packs | where a custom model would take too long: rigged humanoid base + animation library (e.g. Quaternius Universal Animation Library / KayKit Adventurers / KayKit Skeletons, Kenney), dungeon/castle kit pieces (e.g. KayKit Dungeon Remastered, Quaternius Modular Dungeon), CC0 music (e.g. OpenGameArt CC0). |
| ElevenLabs API | voices (text to speech) and sound effects (sound generation). Free tier: keep total TTS text under ~8,000 characters. Cache every file in `assets/audio/`, never call the API at game runtime. |

**Rule for custom vs CC0:** characters the camera looks at a lot (hero, shadow knight, the two bosses) and
the Spire door must be custom or clearly customised (new outfit pieces, armour, materials) in Blender on top of a
rigged CC0 base, so they look detailed and unique. Common enemies, walls, floors, pillars, torches and
furniture can come from CC0 kits, recoloured to match the art style. Animations come from a CC0 humanoid
animation library retargeted to the rig. Every animation a character uses must play correctly in game, with no
T-poses or sliding feet.

**Memory:** the laptop has 16 GB RAM and Wasif is using it at the same time. Keep at most **one** of Blender or
Blockbench open at a time, close it when done, and don't run more than one Godot game instance.

## Art direction
Dark fantasy, stylised-realistic low/mid-poly. Black stone, ash, embers. Accent colours: **violet** (shadow
magic) and **ember orange** (demons). The hero's "system" window is translucent dark glass with violet edges.
Use the `gl_compatibility` renderer (it has to run on any PC and in software GL). Add fog, glow, volumetric-looking
light shafts (fake ones are fine), particles for embers and shadow smoke.

## Story / flow
1. **Hub: Ruined Plaza.** Night, rain of ash. A huge sealed stone **door** with glowing violet cracks. Short
   intro: the system window appears: *"A Gate has chosen you. Enter the Ashen Spire."* (voiced). Player walks
   up, presses **E**, door opens with a light burst and the screen fades to Floor 1.
2. **Floor 1: The Lower Halls** (castle interior: entry hall → corridors → barracks → great hall).
   Enemies: *Hollow Imps* (fast, weak, in groups), *Ash Ghouls* (slow, hit hard). A **Soul Merchant** shrine
   (shop) before the great hall. Mini-boss in the great hall: **the Horned Warden** (big demon with a halberd:
   sweep attack, charge, ground slam with a telegraphed red circle). Beating it opens the stairs.
3. **Floor 2: The Ember Chapel** (burning cathedral, lava cracks, balconies). Enemies: imps, ghouls,
   *Cinder Archers* (ranged, keep distance) and *Flame Hounds* (fast leap). Second Soul Merchant. Boss:
   **Vharok, Lord of the Ember Chapel** — two phases (phase 2 at 50% HP: arena edge catches fire, he summons
   imps, adds a fire-wave attack). Beating him shows a "Floor 2 cleared — to be continued" screen with stats.

Each floor: 5–10 min of play, a clear path, some side rooms with chests (gold/potions), checkpoints at
the shop. Proper collision everywhere and a navmesh for enemies.

## Hero: Kael Voss
Starts at **Level 1** with the **Rusted Kris** (basic dagger). Third-person camera (mouse orbit, lock-on).

**Controls (keyboard + mouse, also show them on a pause screen):**
| key | action |
|---|---|
| WASD / Shift | move / sprint |
| Space | dodge roll (i-frames) |
| LMB | light dagger combo (4 hits, last hit is a spin slash) |
| RMB (hold) | heavy stab (charge = more damage, can break guard) |
| Q | **Shadow Step**: blink behind the locked target and backstab (2× damage), 6 s cooldown, 20 mana |
| R | **Fang Flurry**: 8 rapid stabs in 1.2 s, 12 s cooldown, 35 mana |
| F | **Dagger Throw**: throw a spectral dagger that returns, 4 s cooldown, 10 mana |
| X | ultimate **Umbral Rend**: leap, then a shadow-blade X-slash in a cone, big damage, needs a full Fury bar (filled by hitting enemies) |
| Tab | lock-on to nearest enemy / switch target |
| G | **Bind** (raise a shadow from a fresh corpse, see Shadows) |
| 1 / 2 / 3 | command shadows: Follow / Attack my target / Guard me |
| I | stats window (spend points) |
| E | interact (door, shop, chests) |
| H | drink health potion |
| Esc | pause (controls, volume, quit) |

Dagger combat must feel fast: animation-cancelling into dodge, hit-stop (40–60 ms) on hits, camera shake on
heavies, slash trails, blood-ish ember sparks, damage numbers, enemy stagger/knock-back, crits in a
different colour.

## Stats and levelling
- XP from kills; level up gives **5 stat points** + full heal + a voiced "Level up!" system line.
- Stats (start at 10 each):
  - **STR**: dagger damage +2% per point.
  - **AGI**: attack/move speed +1% per point, dodge cooldown shorter.
  - **VIT**: max HP +10 per point, HP regen.
  - **INT**: max mana +8 per point, skill damage +2%, **Bind success +1.5%** per point.
  - **SENSE**: crit chance +0.5% per point, lock-on range, see enemy HP bars from further.
- Stats window (I): shows level, XP bar, free points, each stat with + buttons, and derived numbers (HP, mana,
  damage, crit, Bind chance). The game pauses while it's open.
- Enemies scale with floor. Reaching level ~6–8 by the Floor 1 boss and ~12–15 by the Floor 2 boss feels right.

## Gold and the shop (Soul Merchant)
- Every kill drops **gold** (imp 5–10, ghoul 15–25, archer/hound 20–30, Warden 300, Vharok 0: it is the end).
  Chests give 50–150.
- Shop UI: item cards with 3D-rendered icon, stats, price, Buy button, gold counter; can't buy without enough gold.
- **Daggers (3 in the shop + the starter):**
  | dagger | dmg | speed | special | price |
  |---|---|---|---|---|
  | Rusted Kris (start) | 10 | 1.0 | — | — |
  | Fang of the Hollow | 18 | 1.05 | 10% lifesteal | 400 |
  | Nightglass Edge | 26 | 1.15 | crits leave a 3 s bleed | 900 |
  | Vowbreaker | 35 | 1.0 | every 4th hit releases a violet shockwave | 1600 |
  Each dagger has its own model (Blockbench), its own trail colour, and shows on the hero when equipped
  (dual-wield look: one in each hand).
- Also in the shop: Health potion (50), Mana potion (60), "Shadow Ember" (+1 shadow slot, 500, max 2 buys).

## Shadows (shadow army)
- The hero starts with **1 shadow: Ser Vael, the Ashen Knight** (custom armoured knight, tall, cape, longsword,
  violet glowing eyes, smoky edges). He follows, fights, and has his own HP, level and XP.
- **New mechanic: Bind.** When a demon dies, its corpse glows violet for **6 s**. Stand near it and press **G**:
  a ring of shadow smoke rises; roll chance = 30% base + INT bonus − enemy tier penalty (bosses: 10% base,
  Warden can be bound, Vharok can't). Success: the demon rises as a **shadow version** of itself (same model,
  black/violet material, glowing eyes, smoke particles) with a voiced system line. Fail: corpse crumbles to ash.
- Shadow slots: 3 at start (Vael + 2), +1 per Shadow Ember. A shadows panel (in the stats window) lists each
  shadow: name, type, level, HP, with a "Release" button.
- Shadows **level up** from XP they earn by getting kills (and 25% of the hero's XP). Each shadow level: +8% HP
  and damage. Vael has a special move every 10 s: *Cleave* (wide sword arc).
- If a shadow dies it returns to the hero's shadow after 20 s (it is not lost).
- Commands 1/2/3 work and show a small icon over each shadow.

## Enemies (AI)
Navmesh pathing, aggro radius, attack telegraphs (wind-up anim + glow), hit-react, death anim, group behaviour
(imps surround, archers keep distance). Boss HP bars at the top of the screen with names.

## HUD
HP, mana, Fury bars, XP bar, level, gold, skill icons with cooldowns (Q R F X), shadow portraits with HP,
lock-on marker, damage numbers, short toast messages from the "system" (violet glass panel, same style as the
stats window). Main menu (New Game, Continue, Settings, Quit) and a save at each shop (JSON in user://).

## Audio
- **Music (CC0):** calm dark theme for the plaza, tense loop for floors, a boss track. Cross-fade between them.
- **Sound effects (ElevenLabs sound generation, cached as .ogg/.wav):** dagger swing/hit, heavy stab, dodge,
  Shadow Step whoosh, Fang Flurry, dagger throw, Umbral Rend, Bind smoke rise, shadow rise, imp screech,
  ghoul growl, hound bark, archer bow, Warden roar/slam, Vharok roar/fire wave, door opening, coin pickup,
  level up chime, potion drink, footsteps on stone.
- **Voices (ElevenLabs TTS, cached):** the "system" (calm, cold voice): intro line, "Level up", "Bind
  succeeded", "Bind failed", "New skill", "Floor cleared"; Kael (short grunts + 4–5 lines: entering the door,
  first kill, binding Vael's first new shadow, before the Warden, before Vharok); Soul Merchant greeting + "Thank
  you"; Warden and Vharok taunts (2–3 each). Pick fitting voices from the ElevenLabs voice list. Write all lines
  in `assets/audio/lines.md`.

## Done means
- The whole run (plaza → Floor 1 → Warden → Floor 2 → Vharok → end screen) can be played without errors.
- No missing textures, no T-poses, no falling through floors, no stuck enemies, 30+ FPS on this laptop.
- Mel has played it through itself (godot-mcp run + screenshots), fixed what broke, and written a short
  `README.md` (how to run, controls, credits link).
- A desktop build exported to `export/linux/` (export templates may need installing; do it if needed).
