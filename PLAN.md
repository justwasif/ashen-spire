# Ashen Spire — Build Plan

Godot 4.6.3 · `gl_compatibility` renderer · branch `ashen-spire`
Scope: Ruined Plaza hub + Floor 1 (Lower Halls) + Floor 2 (Ember Chapel), playable end to end.

---

## Implementation checkpoint

The eight-character costume upgrade is exported, including refreshed Kael/Vael LODs, curved demon horns, covered hero trousers, dual daggers, knight sword wisps and boss weapons. Blockbench prop textures were rebuilt with valid 16×16 images; seven transparent icons were rendered from the repaired GLBs. Editable character sources are `assets/source/upgraded_*.blend`, with reproducible builders in `scripts/upgrade_dark_fantasy.py` and `scripts/build_character_lods.py`. Godot close-ups are `mel-images/upgrade-*.png`.

The presentation rebuild includes connected masonry floors, six Blender demons, violet-glass HUD, distinct combat motions and swept-sphere camera clearance. The follow-up adds a telegraphed hound leap, six merchant cards with rendered item icons, cached combat/enemy effects, three distinct crossfading CC0 music tracks and reduced-detail hero/knight variants. Seven regression checks passed, including earned-resource traversal to victory at levels 8 and 15. The Linux export has been refreshed and smoke-tested. Software-rendered FPS remains below 30 and human 5–10 minute pacing is not established; see README.md for measurements. The original phases remain acceptance targets, not a claim that every detail is finished.

## Tool verification (done)

| tool | status |
|---|---|
| Godot | 4.6.3.stable.nixpkgs — editor open, bridge addon v0.17.0 connected |
| Blender | 5.2.3 LTS — MCP addon v2.2 on localhost:9876, telemetry off |
| Blockbench | 5.1.6 desktop — MCP plugin v1.10.1 on localhost:3000 |
| ElevenLabs | free tier, 10,000 chars available, 21 premade voices — HTTP API via key in `.env.local` |

All audio (TTS + SFX) is pre-generated through the ElevenLabs HTTP API, cached as `.ogg`/`.mp3` in `assets/audio/`, and never called at runtime.

---

## Folder layout

```
assets/
  models/        .glb from Blender (characters, door, bosses, hero props)
  props/         .glb from Blockbench (daggers, potions, coins, soul orbs)
  icons/         .png from Blockbench (item icons, UI)
  packs/         CC0 packs unpacked here (characters, animations, dungeon, enemies, music)
  audio/
    music/       CC0 .ogg loops
    sfx/         ElevenLabs sound-generation .mp3
    voice/       ElevenLabs TTS .mp3
    lines.md     every voice line written down
  textures/      recolour / custom materials
scenes/          .tscn per level + UI + menus
scripts/         .gd autoloads, player, enemies, shadows, shop, HUD
data/            dagger stats, enemy stats, shop items (JSON or .tres)
export/linux/    final build (gitignored)
CREDITS.md       every CC0 asset: pack, author, licence, URL
README.md        how to run, controls, credits link
```

---

## Build order (9 phases)

Each phase ends with a commit and a play/screenshot check before moving on.

### Phase 1 — Characters and assets
- Kael (hero) and Ser Vael (shadow knight) modelled in **Blender** on a rigged CC0 base (Quaternius Universal Base Characters), custom outfit/armour pieces added, exported `.glb` → `assets/models/`.
- 4 daggers (Rusted Kris, Fang of the Hollow, Nightglass Edge, Vowbreaker) in **Blockbench** → `assets/props/` + PNG icons → `assets/icons/`.
- CC0 enemy + dungeon packs brought in (see asset map below).
- CC0 animation library retargeted to the hero/shadow rig.
- **Verify:** test scene in Godot showing Kael and Vael playing idle, run, attack, death animations — no T-pose, no sliding.

### Phase 2 — Hub: Ruined Plaza + the door
- Plaza layout: ruined ground, ash rain particles, fog, ember glow, fake light shafts.
- Big sealed stone **Spire door** (custom Blender, glowing violet cracks).
- Intro system window (translucent dark glass, violet edges) + voiced line.
- Door opens on **E** press → light burst → fade to Floor 1.
- Door-opening SFX + system voice (ElevenLabs).
- **Verify:** run from plaza start, hear intro, press E, see door open + fade.

### Phase 3 — Floor 1 map + dagger combat
- Lower Halls: entry hall → corridors → barracks → great hall, built from CC0 dungeon kit pieces with collision + navmesh.
- Full Kael moveset: 4-hit combo (spin on 4th), heavy stab (charge), dodge roll (i-frames), Shadow Step (Q), Fang Flurry (R), Dagger Throw (F), Umbral Rend (X), lock-on (Tab), hit-stop 40–60 ms, slash trails, ember sparks, damage numbers, crits in different colour, camera shake on heavies, animation-cancel into dodge.
- Enemies: Hollow Imps (fast/weak/groups), Ash Ghouls (slow/hard). Navmesh AI, aggro, telegraphs, hit-react, death anim, group behaviour.
- **Verify:** play Floor 1, fight imps + ghouls, feel combat speed, fix sliding/stuck/T-pose.

### Phase 4 — Shadows, stats, gold, shop
- Ser Vael follows, fights, own HP/level/XP, Cleave every 10 s.
- **Bind** (G): corpse glows violet 6 s, roll chance = 30% base + INT − tier penalty (boss 10%, Warden bindable, Vharok not). Success → shadow version (black/violet material, glowing eyes, smoke). Fail → crumble to ash. Voiced system line either way.
- Shadow slots: 3 start (Vael + 2), +1 per Shadow Ember (max 2 buys). Shadows panel in stats window with Release button.
- Shadow levelling: own kills + 25% of hero XP, +8% HP/dmg per level. Dead shadow returns after 20 s. Commands 1/2/3 (Follow/Attack/Guard) with icon over each shadow.
- XP/level/stat points: level up = +5 points + full heal + voiced "Level up". Stats window (I) pauses game, shows level/XP/points/stats/derived numbers.
- Gold drops per enemy + chests. Soul Merchant shop UI: item cards with 3D icon, stats, price, Buy, gold counter. 3 shop daggers + Health potion (50) + Mana potion (60) + Shadow Ember (500, max 2). Equipped dagger shows on hero (dual-wield look).
- **Verify:** buy a dagger, bind an imp, see shadow follow + fight.

### Phase 5 — Horned Warden (Floor 1 boss)
- Great hall boss: big demon, halberd. Attacks: sweep, charge, ground slam (telegraphed red circle). Boss HP bar at top with name. Voiced taunts (2–3). Fair fight at ~level 7. Stairs open on death.
- **Verify:** fight Warden, all 3 attacks telegraph and connect, stairs open.

### Phase 6 — Floor 2: Ember Chapel + Vharok
- Burning cathedral: lava cracks, balconies, fire particles. CC0 dungeon pieces recoloured.
- Enemies: imps, ghouls, Cinder Archers (ranged/kite), Flame Hounds (fast leap). Second Soul Merchant before boss.
- **Vharok, Lord of the Ember Chapel** — 2 phases. Phase 2 at 50% HP: arena edge catches fire, summons imps, adds fire-wave attack. Boss bar + voiced taunts (2–3). End screen "Floor 2 cleared — to be continued" with stats.
- **Verify:** play Floor 2 start → Vharok → end screen.

### Phase 7 — Music, SFX, voices, menus
- Music: CC0 calm dark (plaza), tense loop (floors), boss track. Cross-fade.
- All SFX + voice lines generated via ElevenLabs HTTP API, cached (see inventories below).
- Main menu (New Game, Continue, Settings, Quit), pause screen (controls, volume, quit), settings.
- Save at each shop (JSON in `user://`).
- **Verify:** hear music/SFX/voices through a full run, menu + save/load work.

### Phase 8 — Full playtest + polish
- Play main menu → end screen. Fix every bug: T-poses, sliding, fall-through, stuck enemies, missing sounds, UI overlap, FPS drops (target 30+).
- Write `README.md` (run, controls, credits link) and `CREDITS.md`.
- Export Linux build to `export/linux/`.

---

## Asset map — custom vs CC0

### Custom in Blender (detailed, camera-focus characters + hero props)
| model | notes |
|---|---|
| **Kael Voss** (hero) | Quaternius Universal Base Characters rigged base + custom hooded coat, scarf, bracers, daggers on hips. ~13k tris. |
| **Ser Vael** (shadow knight) | Same base, custom tall armoured knight: plate armour, long cape, violet glowing eyes, smoky edges, longsword. |
| **Spire door** | Huge sealed stone door, glowing violet cracks, opens in two halves. |
| **Horned Warden** (Floor 1 boss) | Big demon, halberd, horns, armoured, ember-orange accents. Custom on CC0 monster base. |
| **Vharok** (Floor 2 boss) | Two-phase demon lord, burning cathedral aesthetic, fire + shadow. Custom on CC0 monster base. |
| Hero props | Kael's belt, scarf physics bone, dagger sheaths. |

Export `.glb` → `assets/models/`. Telemetry stays off. No Premium generators.

### Custom in Blockbench (low-poly stylised items + UI)
| model | export |
|---|---|
| Rusted Kris (dagger 1) | `.glb` + `.png` icon |
| Fang of the Hollow (dagger 2, lifesteal) | `.glb` + `.png` icon |
| Nightglass Edge (dagger 3, bleed) | `.glb` + `.png` icon |
| Vowbreaker (dagger 4, shockwave) | `.glb` + `.png` icon |
| Health potion | `.glb` + `.png` icon |
| Mana potion | `.glb` + `.png` icon |
| Gold coin | `.glb` |
| Soul orb | `.glb` |
| Shadow Ember item | `.glb` + `.png` icon |

Export `.glb`/`.png` → `assets/props/` and `assets/icons/`.

### CC0 packs
| pack | use | source |
|---|---|---|
| **Quaternius — Universal Base Characters** (CC0) | rigged humanoid base for Kael + Vael | quaternius.com/packs/universalbasecharacters.html |
| **Quaternius — Universal Animation Library** (CC0) | 120+ humanoid animations retargeted: idle, run/jog/sprint 8-dir, combat, dodge, death, emotes | quaternius.com/packs/universalanimationlibrary.html |
| **KayKit — Dungeon Pack** (CC0) | walls, floors, stairs, doors, pillars, chests, barrels, chairs, tables, crates, banners — Floor 1 + Floor 2 + plaza structure | kaylousberg.itch.io/kaykit-dungeon-remastered |
| **Quaternius — Ultimate Monsters** (CC0) | base meshes for imps, ghouls, archers, hounds, recoloured to ash/violet/ember palette | quaternius.com/packs/ultimatemonsters.html |
| **CC0 music** (OpenGameArt) | plaza calm dark theme, floor tense loop, boss track — cross-faded | opengameart.org (CC0 tagged) |

Rule followed: characters the camera looks at a lot (Kael, Vael, Warden, Vharok) + Spire door are custom or clearly customised on a CC0 base. Common enemies, walls, floors, pillars, torches, furniture come from CC0 kits recoloured to match. Animations come from the CC0 humanoid library retargeted to the rig; every animation plays correctly in game (no T-pose, no sliding).

---

## Voice lines (ElevenLabs TTS) — `assets/audio/lines.md`

All generated via HTTP API `POST /v1/text-to-speech/{voice_id}` with key from `.env.local`. Cached as `.mp3` in `assets/audio/voice/`. Free-tier premade voices only.

### System voice — cold, calm (voice: **Brian** `nPczCjzI2devNBz1zQrb` — deep, resonant, comforting → cold delivery via stability 0.7)
| line | chars |
|---|---|
| "A Gate has chosen you. Enter the Ashen Spire." (intro) | 44 |
| "Level up." | 9 |
| "Bind succeeded." | 16 |
| "Bind failed." | 12 |
| "New skill." | 10 |
| "Floor cleared." | 14 |
**System subtotal: ~105 chars**

### Kael — young male (voice: **Charlie** `IKne3meq5aSn9XLyUdCD` — deep, confident, energetic)
| line | chars |
|---|---|
| "So this is the Ashen Spire. Let's see how high it goes." (entering door) | 55 |
| "First blood. The Spire remembers." (first kill) | 33 |
| "Rise. You fight for me now." (binding first new shadow) | 30 |
| "Big horned bastard. Good — I like a challenge." (before Warden) | 47 |
| "Vharok. Your chapel burns tonight." (before Vharok) | 37 |
| Grunts (short): 4 × "~hah"/"~ugh" combat exertions | ~16 |
**Kael subtotal: ~218 chars**

### Soul Merchant — warm storyteller (voice: **George** `JBFqnCBsd6RMkjVDRZzb`)
| line | chars |
|---|---|
| "Souls for trade, hunter. Spend them well." (greeting) | 41 |
| "Thank you." | 11 |
**Merchant subtotal: ~52 chars** (appears on both floors, same 2 lines reused)

### Horned Warden — dominant, firm (voice: **Adam** `pNInz6obpgDQGcFmaJgB`)
| line | chars |
|---|---|
| "Another climber. You will feed the Spire." (taunt 1) | 40 |
| "Break." (taunt 2) | 6 |
| "No... the door... opens..." (death) | 27 |
**Warden subtotal: ~73 chars**

### Vharok — old, wise, menacing (voice: **Bill** `pqHfZKP75CvOlQylNhV4`)
| line | chars |
|---|---|
| "You walk into my cathedral, hunter. Foolish." (taunt 1) | 44 |
| "Burn with the rest." (phase 2 trigger) | 20 |
| "The Spire... is eternal..." (death) | 26 |
**Vharok subtotal: ~90 chars**

**Total TTS: ~538 chars** (well under 10,000 free-tier limit, leaves room for retakes)

---

## Sound effects (ElevenLabs sound generation) — `POST /v1/sound-generation`

Cached as `.mp3` in `assets/audio/sfx/`. `prompt_influence` 0.5 for literal descriptions.

| sfx | description | duration |
|---|---|---|
| dagger_swing | sharp whoosh of a small blade cutting air | 0.5s |
| dagger_hit | blade striking flesh and bone, wet impact | 0.5s |
| heavy_stab | heavy stab, deep thrust impact | 0.6s |
| dodge_roll | fabric and leather roll on stone | 0.5s |
| shadow_step | magical blink whoosh with violet shimmer | 0.6s |
| fang_flurry | eight rapid stabs in fast succession | 1.2s |
| dagger_throw | spectral dagger throw and return hum | 1.0s |
| umbral_rend | shadow blade X-slash, deep magical tear | 1.0s |
| bind_smoke | ring of shadow smoke rising from corpse | 1.0s |
| shadow_rise | demon rising as shadow, low rumble + shimmer | 1.5s |
| imp_screech | high-pitched demon screech | 0.5s |
| ghoul_growl | low wet growl, undead | 0.8s |
| hound_bark | fiery beast bark and snarl | 0.5s |
| archer_bow | bowstring release and arrow flight | 0.4s |
| warden_roar | deep demon roar, menacing | 1.0s |
| warden_slam | heavy ground slam, stone crack | 0.8s |
| vharok_roar | demonic lord roar, fire and rage | 1.2s |
| fire_wave | rushing wave of flame | 1.0s |
| door_opening | massive stone door grinding open with light burst | 2.5s |
| coin_pickup | metallic coin clink | 0.3s |
| level_up_chime | bright magical chime, ascending | 0.8s |
| potion_drink | glug of liquid, glass bottle | 0.6s |
| footsteps_stone | leather boots on stone, single step | 0.3s |

**23 SFX.** Each generated once, cached, reused. Total ~17s of audio.

---

## Status

Phases 1–7 have a working first pass and Phase 8 is partly done (README, CREDITS, Linux export). A human-paced full playtest, a sustained 30+ FPS check, authored 5–10 minute floors, demon enemy models, bespoke animations, HUD cooldown icons and shop icon cards are still open. See README.md "Known gaps".
