# Ashen Spire — prompts to send to Mel (desktop app, Genius)

One new conversation, folder set to `~/mel-projects/mel_desktop_build/ashen-spire`. Send them in order. Move to
the next one only when the step works. If something is broken, describe it in plain words like a normal
player would ("the knight slides on the floor", "the shop button does nothing").

**Budget: 5000 Mel credits in total.** Stop at 5000 and report progress to Wasif.

---

### 1. Kick-off and plan
```
Read SPEC.md in this folder. We're making this game in Godot 4.6.3, using the godot, blender and blockbench MCP tools you have, plus CC0 packs and ElevenLabs (key is in .env.local, don't print it).
First, check all three tools work: get the Godot version, ping Blender, ping Blockbench (open Blockbench if it isn't running). Then init git on a branch called ashen-spire, create the Godot project here with the gl_compatibility renderer, open the Godot editor and keep it open.
Then write PLAN.md: the build order, which models you'll make custom in Blender/Blockbench and which come from which CC0 pack, and the list of voice lines and sound effects. Don't build the game yet.
```

### 2. Characters and assets
```
Go with the plan. Make the characters first: Kael (hero) and Ser Vael (shadow knight) in Blender on a rigged CC0 base with the CC0 animation library, the 4 daggers in Blockbench, and bring in the enemy and dungeon packs. Put everything in the Godot project and show me each character in a test scene in the Godot editor playing its idle, run, attack and death animations.
```

### 3. The hub and the door
```
Build the Ruined Plaza with the big door, the intro system window and voice line, and the door opening into Floor 1. Use ElevenLabs for the system voice and the door sound. Run it and show me screenshots.
```

### 4. Floor 1 map + dagger combat
```
Build Floor 1 (The Lower Halls) as in the spec and Kael's full dagger moveset: combo, heavy stab, dodge, Shadow Step, Fang Flurry, dagger throw, Umbral Rend, lock-on, hit-stop, trails and damage numbers. Add imps and ghouls with proper AI. Play it yourself and fix anything that feels off.
```

### 5. Shadows, stats, gold and shop
```
Now add Ser Vael following and fighting, the Bind mechanic to raise killed demons as shadows, shadow levelling and commands, the XP/level/stat points window, gold drops and the Soul Merchant shop with the 3 daggers and potions. Test buying a dagger and binding an imp and show me.
```

### 6. The Horned Warden
```
Add the Horned Warden boss in the great hall with his three attacks, the boss bar, his voice lines and the stairs opening when he dies. Make it a fair but real fight at about level 7.
```

### 7. Floor 2 and Vharok
```
Build Floor 2 (The Ember Chapel) with archers and flame hounds, the second shop, and Vharok with both phases, then the "Floor 2 cleared" end screen.
```

### 8. Music, sounds, voices, menus
```
Add all the music, sound effects and voice lines from the spec (ElevenLabs for SFX and voices, CC0 music), the main menu, pause screen with controls, settings, and saving at the shops.
```

### 9. Full playtest and polish
```
Play the whole game from the main menu to the end screen. Fix every bug you find: T-poses, sliding, falling through floors, stuck enemies, missing sounds, UI overlap, FPS drops. Then write README.md and CREDITS.md and export a Linux build to export/linux/.
```

### Fix prompts (use as needed, plain words)
- "keep going"
- "<what I saw> is broken, fix it" (e.g. "Vael stands still when I attack", "the door opens but the screen stays black")
