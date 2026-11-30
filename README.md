# Goatscaping (v7)

A progression game about a deadpan goat. You start alone in an overgrown
backyard: graze until your belly is full, walk to a trough, and barf the cud
into it. Cud buys upgrades, upgrades buy helpers, and a herd that started as
one goat ends up clearing six fields for you.

Needs **Godot 4.3 or newer** (the standard version, not .NET).

## Open it

1. Unzip this folder somewhere you'll keep it, for example `Documents/Godot/goatscaping`.
   If you have an older version, delete that folder first rather than unzipping over it.
   Saves from v6 carry over.
2. In Godot's Project Manager, click **Import**, pick `project.godot` in this folder, and confirm.
3. If Godot asks to upgrade or convert the project to your version, click OK.
4. Press **F5** (Cmd+B on a Mac) to play.

## Controls

Every key can be changed in **Menu > Settings**. Gamepads work too (shown in brackets).

| Key | What it does |
|---|---|
| WASD or arrows (left stick, d-pad) | Move. You can also hold the left mouse button to walk towards the pointer |
| Space (A) | Chomp: eat faster but walk slower, while held |
| Shift (X) | Sprint: a short burst of speed, then a cooldown |
| E (B) | Barf into a trough, tip out a full trough, or headbutt a rock |
| Q (Y) | Whistle: every helper with anything in its belly goes to barf now |
| G (LB) | Plant the "graze here" flag (press again to pick it up) |
| B (Back) | Open the barn (upgrades) from anywhere |
| Tab (RB) | Fast-forward, once you own Goat time |
| F (right stick) | Camera follows your goat, or shows the whole field |
| Esc (Start) | Close a window, or pause |
| Mouse wheel | Zoom |
| Click a goat | Pet it |
| Click the barn | Go in and shop |
| Right-click a trough | Move it |

On a touchscreen, on-screen buttons appear for moving, chomping, sprinting and barfing.

## How it plays

- **The farm.** Each field is a fenced paddock on a working farm: a red barn on the top fence,
  steel troughs on gravel pads just outside the fence, a dirt track the cud carts drive round,
  the farmhouse, and a gate on the right that leads to the next field.
- **Graze and barf.** Walk over grass to eat it. When your belly is full, an arrow points to
  the nearest trough; walk up to its gap in the fence and your goat barfs over automatically
  (or press E, if you turned on manual barfing in Settings). Bigger bellies make bigger barfs.
- **The barn is the shop.** Walk onto its doormat and the doors slide open. Inside, upgrades sit
  on shelves by branch, with the tech tree and the hat rack at the bottom. A badge on the roof
  (and on the Barn button) counts what you can afford. Walk away, or press Esc, to leave.
- **Dense grass** (darker, with little sparkles) is taller and worth 1.5× as much. It's the
  best thing to eat early on.
- **Munch streak:** keep eating without a break and your Cud builds up to a bonus.
- **Troughs fill up.** Each holds a few barfs and drains slowly. When one is full, tip it
  out with E, buy **Deeper troughs** and **Drain pipe**, or buy a **Cud cart** to empty them.
  You choose where new troughs go, and can move them by right-clicking.
- **Helpers** have names, coats and quirks. Saanens are all-rounders, Toggenburgs have big
  bellies, Blacks are fast, and Caramels eat weeds before anyone else can.
- **Six fields:** Backyard patch, Old meadow (weeds: buy **Tough stomach**), Orchard (apples,
  and rocks hiding grass: buy **Headbutt**), Riverbank (buy a **Bridge** to reach the far side),
  Village edge (flowerbeds are worth a fortune) and the Golf course. Clear a field 100% and
  the gate swings open: walk through it to lead the herd on. Once you're past 95%, missed spots
  glow, and **Keen nose** points arrows at them.
- **Stars:** each field gives one to three stars depending on how fast you clear it.
  You can go back and replant any field from the **Fields** window to try again.
- **Goals** are milestones with small permanent bonuses. They double as achievements.
- **Hats** cost Cud and do nothing at all. With **Herd fashion**, helpers wear them too.
- **Farmer notes** turn up at key moments. **While you were away** pays out what the herd
  earned while the game was closed (up to 2 hours, more with **Night shift**).
- **Weather:** the day slowly turns to evening and back. When it rains, grass grows back faster.
- The game saves every 15 seconds and when you close the window.
- **Testing shortcut:** hold **C** for free Cud. Only works when run from the editor.

In the barn, each upgrade is a card: it shows the change it makes, shift-click buys as many
as you can afford, cards you can afford glow, new ones say NEW, and maxed ones sink to the
bottom. The buttons at the top right open the Barn, Goals, Herd, Stats, Fields and Menu.

**Goat animation:** goats walk with diagonal legs together and break into a bounding gallop at
speed, with footsteps that match the ground they cover (no skating). They lean into speeding up,
turn round with a quick paper-flip hop, dip their heads to graze, chew their cud when standing
about, look around, blink, and wind up before each barf.

## What's where

| File | What it does |
|---|---|
| `scenes/main.tscn` | The main scene: background, camera, troughs, goats and UI |
| `scenes/goat.tscn` | One goat, built from SVG parts: legs, body, head, jaw, eyelid, hat |
| `scripts/main.gd` | Builds fields, troughs and carts, spawns the herd, the barn doormat and the gate, mouse and touch input, camera, flying cud, saving |
| `scripts/farm.gd` | The farm around the field: lawn, cart track, farmhouse, trees, hay, the gate and the neighbouring fields |
| `scripts/barn.gd` | The barn on the top fence: doors, doormat, and the badge counting affordable upgrades |
| `scripts/barn_view.gd` | Inside the barn: upgrade shelves and cards, the tech tree tab and the hat rack |
| `scripts/goat.gd` | Your goat and the helpers: moving, grazing, sprint, chomp, barfing, quirks, and all the animation |
| `scripts/field.gd` | The grass grid: weeds, dense grass, flowerbeds, rocks, trees, river, eating, regrowth, path-finding |
| `scripts/game.gd` | Global state (autoload "Game"): Cud, upgrades, stats, milestones, stars, saving |
| `scripts/settings.gd` | Settings and key bindings (autoload "Settings") |
| `scripts/sfx.gd` | Sound effects, music and rain (autoload "Sfx") |
| `scripts/ui.gd` | HUD, upgrade cards, toasts, farmer notes, touch buttons |
| `scripts/windows.gd` | Pop-up windows: the barn, pause, settings, goals, herd, stats, fields |
| `scripts/tech_tree.gd` | The tech tree map inside the barn (drag to pan, scroll to zoom) |
| `scripts/ui_style.gd` | Shared colours, fonts, card styles and number formatting |
| `scripts/trough.gd`, `cud_cart.gd` | Steel troughs that fill up, and the carts that drive round the track emptying them |
| `scripts/weather.gd` | Time of day and rain |
| `scripts/milestones.gd`, `notes.gd`, `hats.gd`, `herd_data.gd` | Goals, farmer notes, hats, helper names, breeds and quirks |
| `shaders/grass.gdshader` | Draws grass, dense grass, weeds, flowers, sand, water and the missed-spot glow |
| `shaders/ground.gdshader` | The mown lawn of the farm around the field |
| `data/fields/*.tres` | One file per field: size, grass height, weeds, rocks, trees, river, par time, music |
| `data/upgrades/*.tres` | One file per upgrade: cost, effect, requirements, which field it appears in |
| `assets/` | Goat parts, hats, icons, fonts, sound effects and music |

## Easy things to tweak

- **Upgrade prices and effects:** double-click a file in `data/upgrades/` and edit it in the
  Inspector. `min_field` sets which field an upgrade first appears in (0 = backyard).
- **Starting stats** (belly size, speed, eating speed, trough size, and so on): `BASE_STATS`
  in `scripts/game.gd`.
- **Fields:** double-click a file in `data/fields/`. `grass_height` is how much grass each spot
  holds, so it works like the field's health: higher is slower to clear and worth more.
  `par_minutes` sets the time for two stars (three stars needs 60% of it).
- **Add a field:** duplicate a field file, add it to `data/fields.gd`, and set
  `next_field_text` on the field before it.
- **Farm layout:** the constants at the top of `scripts/farm.gd`. `BARN_AT` and `GATE_AT` move
  the barn and the gate along their fences, `TRACK_OUT` moves the cart track, and `VIEW_MARGIN`
  sets how much farm stays on screen around the field.
- **Goat animation:** the constants near the top of `scripts/goat.gd` (`STRIDE_BASE`,
  `GALLOP_SPEED`, the leg timing) and the numbers in `_animate()` and the functions after it.
- **Milestones, notes and hats:** plain lists at the top of `scripts/milestones.gd`,
  `scripts/notes.gd` and `scripts/hats.gd`.
- **Grass, weed and dirt colours:** the colour settings at the top of `shaders/grass.gdshader`.
- **Goat look:** edit the SVGs in `assets/goat/<coat>/` in any vector editor (Inkscape is free).
  Keep each file's size and position, or the parts won't line up.
- **Sounds and music:** replace the files in `assets/sfx/` and `assets/music/`, keeping the names.

## Pacing

Prices and grass heights were tuned with a simulated playthrough of all six fields,
where a bot buys whatever is cheapest the moment it can afford it (and saves up for
Tough stomach, Headbutt and the Bridge when a field needs them). The bot's clear times:

| Field | Grass height | Bot time | Par (2 stars) |
|---|---|---|---|
| Backyard patch | 1 | 5½ min | 9 min |
| Old meadow | 12 | 9 min | 14 min |
| Orchard | 140 | 9 min | 15 min |
| Riverbank | 278 | 13 min | 22 min |
| Village edge | 617 | 15 min | 24 min |
| Golf course | 981 | 18½ min | 30 min |

That's about 70 minutes for the bot, so expect two hours or more for a real player.
By the Golf course the herd is around 140 goats. Three stars needs 60% of par, which
usually means coming back later and replanting a field with a stronger herd.

Grass height works like each field's health, and it goes up a lot from field to field,
so the belly upgrades (Second to Fifth stomach, Golf bag) keep pace: a fully upgraded belly
always holds at least a dozen spots' worth. If you raise a field's grass height, raise belly
sizes too, or goats will spend all their time walking to troughs.

## Publish a browser demo on itch.io

1. In Godot: **Editor > Manage Export Templates > Download and Install** (once).
2. **Project > Export > Add > Web.** Make sure **Thread Support** is unticked, so the
   game runs on itch.io without special server settings.
3. **Export Project** into an empty folder, naming the file `index.html`.
4. Zip the contents of that folder.
5. On itch.io, create a project, set **Kind of project** to **HTML**, upload the zip,
   tick **This file will be played in the browser**, and set the viewport to 1280 x 720.

For a demo, you could stop after the Old meadow: set the meadow's `next_field_text` to
something like "Full game on Steam" and leave the later fields out of `data/fields.gd`.

## Steam, later

- **Achievements:** the Goals already call `Game.unlock_achievement()`. It does nothing until
  you add the GodotSteam plugin and a Steam app ID; then create achievements in Steamworks with
  the same ids as in `scripts/milestones.gd`.
- **Cloud saves:** turn on Steam Auto-Cloud in Steamworks for the file
  `goatscaping_save.dat` in Godot's user data folder. No code needed.
- **Steam Deck:** every action has a gamepad button, and the text size option in Settings helps
  on the small screen.

## Credits

Font: Quicksand by The Quicksand Project Authors, SIL Open Font License 1.1
(see `assets/fonts/OFL-Quicksand.txt`). Sound effects and music are simple synthesised
placeholders made for this project.
