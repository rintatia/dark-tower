# Dark Tower

A dark fantasy pixel-art tower builder for Android (Godot 4.7.2). Raise an endless tower, dig crypts, house vampires and liches, farm cursed crops, hunt in the catacombs, brew anything into something new, and trade at the Black Market.

**No ads. No purchases.** Every resource is earned inside the tower.

| Tower | Build | Rooms | Hunt |
|---|---|---|---|
| ![](screenshots/mid.png) | ![](screenshots/build_menu.png) | ![](screenshots/rooms.png) | ![](screenshots/dungeon.png) |
| **Alchemy** | **Bag** | **Farm** | **Loading** |
| ![](screenshots/cauldron.png) | ![](screenshots/bag.png) | ![](screenshots/farm.png) | ![](screenshots/loading.png) |

## Features

- **Endless tower:** build floors up and crypts down, forever. Each floor is 12 units wide; rooms are 1, 2 or 3 units, landmarks 6. Pan in every direction and pinch to zoom.
- **A living tower:** 54 fantasy folk (elves, dwarves, orcs, fairies, dragon whelps, werewolves, vampires, liches, angels, centaurs, naga...) live, shop, queue for the demand-driven Bone Lift, and leave through the gate to the road and come back.
- **Dark fantasy world:** parallax mountains with a vampire castle and volcano, a gothic city, a dead forest with a witch hut, lantern hills, and a dragon crossing the sky.
- **Endless levels:** full-screen level-up celebration; every level from 35 on unlocks two new procedural buildings, forever.
- **130+ buildings at launch, unlimited later:** 30 hand-made archetypes, each in 4 more tiers (Grand, Cursed, Ancient, Infernal). New ones unlock at almost every **Tower Level**, and alchemy Blueprints create one-of-a-kind buildings.
- **Simulation:** rent, shops, customers, Mana and Blood utilities, neighbour synergies, happiness, curses (decay), emergencies, gargoyle workers, Bone Lift reach, day and night, offline income.
- **Endless quests:** three requests at a time from the tower's tenants (Countess Morvane, Old Ilvar, Granny Grizelda...), each with its own dialogue.
- **Farming:** a graveyard farm grows crops from seeds.
- **Hunting:** dungeon runs with door choices, timing-strike combat, bosses and trophies across 7 realms (Catacombs, Frozen Crypt, Infernal Pit, Drowned Abyss, Fungal Hollow, Astral Void, Blood Cathedral), each with its own monsters, look and rule.
- **Arcade:** 12 pixel mini games (Bat Swat, Soul Catcher, Rune Memory, Coffin Stack, Flappy Bat, Grave Whack, Pipe Connect, Soul Gems match 3, Spirit Siege shooter, Bone Serpent, Hex & Bones tic-tac-toe, Shadow Chess) that open as the tower levels up, paid with tokens that refill over time. Rewards: gold, EXP, Soul Shards and items.
- **130 folk:** elves, undead hosts, myth creatures and more; new kinds move in as the tower grows. Room, lift and worker limits rise with tower level.
- **Renting:** the lift splits each floor 1:3. The left wing holds one 3-unit rental home; the right wing holds shops, leisure and landmarks. Tenants pay rent on a schedule you choose (2/5/10 min); pricier homes earn more. Evict tenants who can't pay, open vacant rooms for rent at a cheap/fair/pricey asking price and pick from applicants. Tenants sleep in their rooms (Zzz).
- **Lift tiers:** Bone Cage, Oak, Gothic Iron, Gilded, Crystal and Astral lifts as you upgrade.
- **Cleanse All**, 5-star room cap, a cursed ghost train under the crypts, and a cute-spooky music-box waltz (tools/gen_music.py).
- **Winter Festival:** from 1 December to 6 January (device date) the tower gets snow, lights, a Christmas tree, Santa hats and a yearly gift.
- **EXP bar:** always visible under the top bar with exact numbers.
- **Collecting:** materials across 5 rarities (Common, Rare, Epic, Legendary, Mythic), a Collector's Book with set rewards, and a discovery codex.
- **Alchemy:** combine any two items. The same pair always yields the same new thing: an elixir (timed buff), a relic (equippable passive), a reagent, or a building Blueprint.
- **Trading:** the Black Market's stock rotates, and its "hot" demand changes the sell prices.
- **Pixel art everywhere:** the world, room previews, farm and dungeon render at 1/3 resolution and are scaled up with no smoothing. The UI uses bevelled pixel frames, bitmap icons; text uses the readable Nunito ExtraBold so it stays legible on phones.

## Download

**APK (latest official release build):** https://github.com/rintatia/dark-tower/releases/latest/download/DarkTower.apk

The APK is release-signed (not a debug build), not debuggable, and requests **no Android permissions** (no internet, no storage, nothing). A SHA-256 checksum is published next to it.

## Build the APK (GitHub Actions, free)

1. Open **Actions**, then *Dark Tower Android APK* (it runs automatically on push, or use **Run workflow**).
2. Or download the artifact **Dark-Tower-Android-APK** (`DarkTower.apk`). For a permanent signing key, add repository secrets `KEYSTORE_BASE64` and `KEYSTORE_PASSWORD`.
3. Install it on an ARM64 Android phone (allow installs from unknown sources).

*Dark Tower validation* runs a static audit, the Godot import and a 490-check gameplay smoke test.

## Project layout

```
data/rooms.json         30 base buildings: stats, width, likes, yields, look
data/items.json         materials and seeds (5 rarities)
scripts/game_state.gd   simulation, economy, levels, farm, market, alchemy, quests, save
scripts/content.gd      building tiers + unlock levels
scripts/alchemy.gd      deterministic item fusion and blueprint buildings
scripts/quest_gen.gd    NPCs and endless quest generator
scripts/dungeon_*.gd    dungeon realms, hunting logic and pixel renderer
scripts/arcade_*.gd     arcade mini games and their screen
scripts/art.gd          procedural sprite library (40 props, characters, effects)
scripts/pixel_ui.gd     pixel UI kit: bevel boxes and bitmap icons
scripts/hud.gd          compact pixel HUD and all panels
scripts/boot.gd         loading screen
tests/                  static audit, smoke test, screenshot capture
```

## Run locally

```
godot --path .
godot --headless --path . --script res://tests/gameplay_smoke.gd
python tests/static_audit.py
```

Art and sound are generated in code. Fonts are Nunito and Grenze Gotisch (SIL Open Font License, see `fonts/OFL.txt`).
