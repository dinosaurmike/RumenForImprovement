# Rumen For Improvement

![Rumen For Improvement](docs/images/rumen-header.gif)

[![Play on itch.io](https://img.shields.io/badge/▶_Play_in_Browser-dinosaurmike.itch.io-5c9e31)](https://dinosaurmike.itch.io/rumen-for-improvement)
![Godot 4.7](https://img.shields.io/badge/engine-Godot_4.7-2d3127)
![Procedural 2D & Synth Audio](https://img.shields.io/badge/world_%26_audio-100%25_procedural-2d3127)

**Graze overgrown pastures, blarf glowing cud into a conveyor trough, and feed a mad-science barn factory.**

### [▶ Play now on itch.io](https://dinosaurmike.itch.io/rumen-for-improvement)
*Runs in any desktop or mobile browser. No install, no account.*

![Live gameplay in Rumen For Improvement](docs/images/gameplay.gif)

---

## The Loop

1. **Mow & Herd**: Walk the pasture with your hand sickle to clear tough patches for instant cash, plant a **Rally Flag** to guide your goats, or click/tap any goat to pet it for happy zoomies.
2. **Blarf Glowing Cud**: When a goat's belly is full, it trots to the side-fence trough and blarfs a parabolic arc of glowing green cud onto an L-shaped conveyor belt.
3. **Feed the Mad-Science Barn**: As you upgrade in the Barn Journal, the red barn evolves across 4 visual tiers, adding interlocking brass gears, bubbling green fermentation vats, steaming chimneys, and a crackling rooftop Tesla coil before loading crates onto a waiting pickup truck.

![Close-up of the farmer and the Mad-Science Barn Factory](docs/images/barn-closeup.png)

---

## How it works

```mermaid
flowchart LR
  pasture["<b>Pasture & Farmer</b><br/>2D shader grass · weeds<br/>apples · sickle mowing"]
  herd["<b>Goat Herd (up to 6)</b><br/>Rally Flag · zoomies<br/>graze & blarf"]
  conveyor["<b>Side Trough Conveyor</b><br/>L-belt · rollers<br/>glowing cud stream"]
  barn["<b>Mad-Science Barn Lab</b><br/>4 evolution tiers · vats<br/>brass gears · Tesla coil"]
  truck["<b>Crate Pickup Truck</b><br/>automated shipping<br/>cash & offline sim"]
  pasture --> herd
  herd -- "parabolic cud blarf" --> conveyor
  conveyor --> barn
  barn -- "packed crates" --> truck
```

| Layer | Implementation |
|---|---|
| **Engine** | Godot 4.7 (`GL Compatibility` renderer for instant WebGL startup on desktop and mobile) |
| **World & Factory** | 100% procedural 2D canvas drawing (`zelda_2d_controller.gd`, `barn_factory_2d.gd`, `field.gd`) |
| **Grass Shader** | Custom GLSL (`grass.gdshader`, `ground.gdshader`) for multi-height grass, weeds, flowers, water, and the >95% missed-spot glow |
| **Goat Rig** | Modular 2D SVG parts (`scenes/goat.tscn`, `goat.gd`) with stride-matched walk/gallop cycles, head-dip grazing, and blarf wind-ups |
| **Barn Journal** | Draggable/zoomable Tech Tree (`tech_tree.gd`), 6-goat Herd Roster, Hat Rack, 3-Star Pasture Mastery, and offline away-earnings simulation |
| **Audio** | Synthesized sound effects, ambient pasture music, and weather mixer in `scripts/sfx.gd` |

---

## Controls

| Action | Desktop | Gamepad | Mobile / Touch |
|---|---|---|---|
| **Move Farmer** | `WASD` / Arrows | Left Stick / D-Pad | On-screen thumbstick |
| **Mow with Sickle** | `Space` | `A` | `MOW` button |
| **Rally Flag** | `Left-Click` pasture (or `G`) | `LB` | Tap pasture |
| **Pet a Goat** | `Left-Click` goat | `B` near goat | Tap goat |
| **Open Barn / Journal** | `Left-Click` Barn / `Tab` / `J` | `Back` / `RB` | Tap Barn / `Journal` button |

---

## Run it yourself

1. Open **Godot 4.3+** (or Godot 4.7), click **Import**, and select `project.godot`.
2. Press **F5** (`Cmd + B` on macOS) to play, or export the **Web** preset (`1280 x 720`, single-threaded `GL Compatibility`) for itch.io.

![Rumen For Improvement Banner](docs/images/banner-art.png)

## Who made it

Created by **Mike Warren** ([@dinosaurmike](https://github.com/dinosaurmike) · [dinomike.ca](https://dinomike.ca)).
