# Ashen Spire

Playable two-floor dark-fantasy action game for **Godot 4.6.3**, using **gl_compatibility**. The full route works from Main Menu to the Floor 2 cleared screen. The 30 FPS target is not met on the software renderer this was built on, and pacing is estimated from a scripted playthrough, not a human one.

## Run

Open `project.godot` and press **F5**, or run `export/linux/ashen-spire.x86_64` with the adjacent `ashen-spire.pck`. Select New Game, approach the violet gate and press E. Defeat the Horned Warden, ascend to the Ember Chapel, defeat Vharok and interact with the stairs for the end screen. Exports are gitignored.

## Controls

| Input | Action |
|---|---|
| WASD / Mouse | Move / orbit camera |
| Hold Shift / tap Shift | Sprint / dodge dash (i-frames) |
| Space | Jump |
| LMB / Hold RMB | Four-hit combo / charged heavy stab (in the air: aerial slash / falling slam) |
| Tab / Z | Lock target / cycle selected shadow |
| Q / R / F / X | Shadow Step / Fang Flurry / Dagger Throw / Umbral Rend |
| E / G | Interact / bind a fresh corpse |
| 1 / 2 / 3 | Shadows: Follow / Attack target (selected shadow; double-tap 2 sends all) / Guard |
| I / H / J / Esc | Stats / health potion / mana potion / pause |

Merchants save on interaction and after purchases. Continue restores progression and the party at that floor's merchant; enemies and chests reset. Saves are JSON in Godot's `user://ashen_save.json`. Automated tests use a separate checkpoint. The game never contacts ElevenLabs or reads `.env.local` at runtime.

## Implemented

Each floor has **14 connected named rooms, 1,035 floor tiles and a 664 m critical route**, optional chest rooms, merchant sanctuary and boss arena. Dark basalt masonry uses spatial MultiMesh batches; enemy visuals and animation are culled beyond 32 m. Braziers and wall torches cast flickering warm light against cool violet shadow. Rooms are furnished with banners, wall torches, decorated pillars, rubble and tables; Floor 2 adds ember-cracked stone, rising embers and chapel balconies with dark obsidian railings. Room names appear as a short fading HUD title. The Main Menu is a live view of the Ruined Plaza and the violet-cracked Spire Gate. The camera sits close behind Kaela, actors are scaled up, and Kaela carries a warm fill light.

Six custom Blender demon exports replace the skeleton stand-ins: imp, ghoul, archer, quadruped hound, Warden and Vharok. The hound telegraphs a physics-driven leap. Bound enemies retain their source model with a violet shadow material. Editable sources are in `assets/source/demon_*.blend`.

Kaela has distinct exported Dodge, Heavy, Flurry, Throw, Rend, Step and Hit clips in addition to Idle/Run/Attack/Death. Dodge cancels flurry. These are adaptations of credited CC0 motions, not bespoke dagger choreography. `assets/source/kael_combat.blend` retains the rig. A swept-sphere camera avoids foreground obstacles. Lower-poly Kaela/Vael variants preserve their rigs and animation clips for software rendering; full-detail originals remain intact.

Enemies show compact health bars only when damaged or locked on, and rune telegraph rings appear only during wind-ups. Slash trails are coloured per equipped dagger, with ember hit sparks, violet smoke on Shadow Step and Bind, and arena fire in Vharok's second phase. The violet-glass HUD displays health, mana, Fury, XP, level, gold, cooldown glyphs, shadow portraits, party health, weapon and potions. Merchant cards display item stats, price and rendered icons. Daggers, potions and Shadow Ember have editable Blockbench models in `assets/props/`. Consumable icons can be regenerated with `godot --path . --script scripts/render_shop_icons.gd` after importing assets.

Three distinct CC0 music tracks crossfade between plaza, floor and boss contexts. Cached ElevenLabs audio covers skills, binding, enemy attacks, footsteps, level-up, potions, combat and dialogue. Concurrent sound effects are capped. Audio players are stopped and streams released before test shutdown.

Choose **Bestiary & Combat Motions** from the menu: Tab changes page, Space pauses, R restarts and Esc returns. The original Kaela/Vael gallery remains available. [Credits and licences](CREDITS.md).

## Balance

Normal wind-ups are 0.8 s and boss wind-ups 1.5 s (phase 1) and 1.3 s (phase 2). Vharok's phase-2 pulse hits within 4 m for 25% of his attack damage. The scripted playthrough reached the Horned Warden at level 7 and Vharok at level 13, with Kaela finishing Vharok at over 85% health. A bot is not a human, so this checks progression and damage only.

## Verification

```bash
G=godot
$G --headless --editor --path . --import
for c in validate_characters validate_demons validate_moveset validate_game validate_presentation validate_completion validate_model_upgrade traverse_castle; do
  $G --headless --path . --script "tests/$c.gd" || exit 1
done
$G --path . --resolution 1280x720 --script tests/full_playthrough.gd   # needs a window
```

`tests/full_playthrough.gd` drives the game from Main Menu through both floors and bosses to the cleared screen, including Bind, shadow commands, Stats, the merchant, Continue, Pause and Controls. It prints `PLAYTEST_PASS` or its failures and uses a separate test save. `tests/measure_progression.gd` reports levels at each boss. `validate_game.gd` supplies resources and lethal damage, so it is not a balance test.

All eight checks and the playthrough passed after the last code change. Screenshots: `mel-images/final-*.png` (playthrough) and `mel-images/trailer-*.png` (trailer views).

## Model upgrade verification

All eight upgraded character GLBs and both hero/knight LODs are exported. Kaela has covered trousers, a layered scarf and visible dual daggers; Vael has a visor, cape and subtle sword wisps. Demons have curved horns, ember accents and role-specific equipment. Editable revisions are `assets/source/upgraded_*.blend`; close-ups are `mel-images/upgrade-*.png`. Blockbench merchant props now have valid 16×16 textures, potion sigils and seven regenerated transparent icons. `scripts/render_shop_icons.gd` renders all seven from their textured GLBs.

The latest eight-check regression includes `tests/validate_model_upgrade.gd`, which checks costumes, animation clips, animated hand attachments, non-black opaque dagger textures and visible transparent merchant icons. The latest earned-resource traversal reached victory in **237.1 s / level 8** on Floor 1 and **249.0 s / level 15** on Floor 2. A fresh 1280×720 llvmpipe probe at 0.50 3D scale measured **16.72 FPS**: the 30 FPS target is still unmet. The Linux export was rebuilt and launched headlessly.

## Remaining limitations

**30+ FPS is unmet on the software renderer.** Earlier probes measured 11-17 FPS; torches, ash, embers, props and VFX were added since and FPS was not re-measured. Real-GPU performance is unmeasured.

Floor 1 now uses warm brown fog and light; Floor 2 keeps its red-ember look. Some KayKit props look blocky at close range. Human pacing and difficulty need real playtesting. Generated ElevenLabs audio is not CC0 and its account terms may restrict commercial use.
