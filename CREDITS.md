# Asset credits — Ashen Spire

All downloaded art in this project is **CC0 1.0 Universal**. Original licence files remain alongside the packs.

| Pack | Author | Licence | Source | Local directory / use |
|---|---|---|---|---|
| Universal Base Characters — Standard | Quaternius | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | https://quaternius.com/packs/universalbasecharacters.html | `assets/packs/universal_base_characters/` — rigged base for Kael and Ser Vael |
| Universal Animation Library — Standard | Quaternius | CC0 1.0 | https://quaternius.com/packs/universalanimationlibrary.html | `assets/packs/universal_animation_library/` — Idle_Loop, Sprint_Loop, Sword_Attack, Death01 |
| KayKit Dungeon Pack 1.1 Free | Kay Lousberg | CC0 1.0 | https://kaylousberg.itch.io/kaykit-dungeon-pack | `assets/packs/kaykit_dungeon/` — dungeon architecture and props |
| KayKit Skeletons 1.1 Free | Kay Lousberg | CC0 1.0 | https://kaylousberg.itch.io/kaykit-skeletons | `assets/packs/kaykit_skeletons/` — animated enemy character pack |
| Dungeon Ambience | yd | CC0 1.0 | https://opengameart.org/content/dungeon-ambience | `assets/audio/music/plaza.ogg` — plaza ambience |
| Battle Theme | Wolfgang_ (Theodore Kerr) | CC0 1.0 | https://opengameart.org/content/battle-theme-0 | `assets/audio/music/floor_battle.ogg` — converted from Battle.mp3 |
| Epic Boss Battle | Juhani Junkala / SubspaceAudio | CC0 1.0 | https://opengameart.org/content/boss-battle-music | `assets/audio/music/boss_epic.ogg` — converted from the seamlessly looping WAV |
| Lara — free anime badass girl 3D character | Kai Sama ([Sketchfab](https://sketchfab.com/3d-models/lara-free-anime-badass-girl-3d-character-69fe1747636e475bae7eaf76fc7341d6)) | [CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/) | https://sketchfab.com/3d-models/lara-free-anime-badass-girl-3d-character-69fe1747636e475bae7eaf76fc7341d6 | `assets/packs/lara/lara.glb` — base model and VRoid-style J_Bip rig for the playable hero Kaela Voss; attribution required |
| Stylized dagger | a_wilczek ([Sketchfab](https://sketchfab.com/3d-models/stylized-dagger-f051afb0125f419fa4a4108adb7f4f53)) | [CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/) | https://sketchfab.com/3d-models/stylized-dagger-f051afb0125f419fa4a4108adb7f4f53 | `assets/props/source/stylized_dagger.glb` — base model for the Rusted Kris starter dagger; attribution required |
| VRoid sample avatar — HairSample_Male | pixiv / VRoid Studio samples (redistributed by madjin) | CC0 1.0 | https://github.com/madjin/vrm-samples (`vroid/beta/HairSample_Male.vrm`; licence named CC0 in the file's VRM meta and in the repo README) | `assets/packs/vroid_samples/HairSample_Male.vrm` — anime face and hair cards for Kael only. The rest of that repo's models are NOT CC0 and are not used. |

The voices and sound effects in `assets/audio/voice/` and `assets/audio/sfx/` were generated through the ElevenLabs HTTP API using premade voices, not downloaded as CC0. Their use is subject to the account's ElevenLabs terms; a free account may require attribution and may not permit commercial use. Do not assume these generated files are CC0. Voice transcripts and voice IDs are listed in `assets/audio/lines.md`.

Lighting, the live Main Menu, rune telegraph rings, health-bar and light-shaft shaders (`assets/materials/*.gdshader`) and all combat VFX were written for this project in Godot. Banners, torches, pillars, rubble and tables come from the credited KayKit Dungeon pack.

The Spire door and six demon models were built or customised in Blender; GLBs are in `assets/models/` and sources in `assets/source/`. The imp, ghoul, archer and bosses derive from the Quaternius humanoid base with horns, claws, armour, weapons and ember materials. Their four locomotion/combat/death clips use the credited Quaternius library. The quadruped hound has custom geometry and Blender-authored motion on a modified version of the same skeleton.

Kael's face and hair cards come from the credited CC0 VRoid sample, recoloured (violet-crimson iris, raven hair) and fitted to his existing 65-bone rig. His hooded coat, crimson scarf, bracers, belt, straps, pauldrons and boots were built for Ashen Spire in Blender (`scripts/build_kael.py`, source `assets/source/kael_anime.blend`). The four daggers were modelled in Blender (`scripts/build_daggers.py`, sources `assets/source/*.blend`) with bevelled blades, fullers, crossguards, leather-wrapped grips and pommels; their shop icons are Godot renders of those models. Ser Vael's armour, visor, cape and sword remain a Blender customisation of the credited Quaternius rig. The extended hero rig is in `assets/source/kael_combat.blend`.

The Standard animation pack is a free subset, not the complete paid/source library. Alongside Idle_Loop, Sprint_Loop, Sword_Attack and Death01, Kael now exports Roll (Dodge), Punch_Cross (Heavy), Punch_Jab (Flurry), Spell_Simple_Shoot (Throw), Spell_Simple_Enter (Rend), Crouch_Fwd_Loop (Step) and Hit_Chest (Hit). These motions were assigned to matching named bones and resampled in Blender. Heavy and skill motions are adaptations, not original dagger-specific choreography.

Latest costume revisions are preserved in `assets/source/upgraded_kael.blend`, `upgraded_ser_vael.blend`, `upgraded_imp.blend`, `upgraded_ghoul.blend`, `upgraded_archer.blend`, `upgraded_hound.blend`, `upgraded_warden.blend` and `upgraded_vharok.blend`. `scripts/upgrade_dark_fantasy.py` rebuilds them from archived rigged inputs. Merchant textures, fittings and icons were refined in Blockbench and rendered in Godot; `scripts/refine_merchant_props.js` preserves the Blockbench operation.

KayKit Skeletons remains in the source asset archive but is no longer used by the enemy loader. Ultimate Monsters was investigated but no assets from it are included.
