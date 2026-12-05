# Open Source Playdate Collection

Five open-source, platform-native 1-bit games built in pure Lua for [Panic's Playdate](https://play.date/). Each game is designed around the Playdate's reflective 1-bit Sharp Memory LCD, analog crank, magnetic crank dock, procedural synth engine, and Playdate accessibility standards.

---

## The Games

### 1. [Dead Reckoning](./dead-reckoning/) — *Fog-Sea Sextant & Hydrophone Navigation*
> No GPS. Only brass, chalk, and sound. Pilot the steam-cutter *SS Albatross* across three escalating fog-choked sectors using a chalk sea chart, brass sextant, and directional underwater hydrophone.

| Live Gameplay | Bridge & Sea Chart | Brass Sextant |
| :---: | :---: | :---: |
| ![Dead Reckoning Gameplay](dead-reckoning/press/gameplay.gif) | ![Dead Reckoning Bridge](dead-reckoning/press/screenshots/02_bridge_2x.png) | ![Dead Reckoning Sextant](dead-reckoning/press/screenshots/03_sextant_2x.png) |

* **Highlights:** True vs. estimated dead-reckoning ocean drift, crank-micrometer sextant fixes (with optional hardware accelerometer tilt), silent 360° stereo-panned hydrophone oscilloscope, foghorn echoes vs. stalking Leviathans, derelict salvage, **Endless Open Sea** (`Sector 4+` + repeatable port refits), and calendar-seeded **Daily Fog Charts**.

---

### 2. [Gnomon](./gnomon/) — *Sundial Shadow-Stealth*
> White sunlight burns. Black shadow shelters. Orbit the sun 360° with the crank to swing razor-sharp 1-bit architectural shadows across eight handcrafted courtyards.

| Live Gameplay | Courtyard I: The First Shadow | Courtyard IV: The Sundial Gate |
| :---: | :---: | :---: |
| ![Gnomon Gameplay](gnomon/press/gameplay.gif) | ![Gnomon Courtyard I](gnomon/press/screenshots/02_court1_2x.png) | ![Gnomon Solar Gate](gnomon/press/screenshots/03_solar_gate_2x.png) |

* **Highlights:** Real-time O(1) extruded 1-bit monolith & column shadows, patrolling Sun-Sentinels blinded when shaded, Solar Braziers piercing cast shadows, Solar-Arc Gates, Shard-fueled **`[B]` Lunar Eclipse**, procedural **Endless Shadow Gauntlet**, and shared **Daily Sundial** courtyards.

---

### 3. [Broadsheet](./broadsheet/) — *Clandestine 1-Bit Letterpress Sim*
> Compose illicit front pages of *THE VELVET MOTH* on a 4×4 iron chase, then crank the ink roller at crisp collector speed while hiding the press from the Censor's Inspector.

| Live Gameplay | 4×4 Iron Chase Typesetting | Live Crank Ink Roller |
| :---: | :---: | :---: |
| ![Broadsheet Gameplay](broadsheet/press/gameplay.gif) | ![Broadsheet Typeset Chase](broadsheet/press/screenshots/02_typeset_chase_2x.png) | ![Broadsheet Press Roller](broadsheet/press/screenshots/03_press_roller_2x.png) |

* **Highlights:** Spatial adjacency synergies (`WOODCUT + TRUTH`, `DECOY` camouflage, `CRYPTO` edge codes, double-value Banned Scoops), live per-slice 1-bit ink physics (`BLOT` / `CRISP` / `SKIP`), Inspector knock concealment (reverse-crank, dock, or `[B]`), a 5-night campaign, and **Endless Edition** (`E1+` with escalating quotas & Constable Bribes).

---

### 4. [Interference](./interference/) — *1-Bit Optical Cryptography & Moiré Detective*
> Slide and rotate real 1-bit visual-cryptography sheets and moiré gratings to physically decode 15 classified espionage cases across 3 investigation lines.

| Live Gameplay | Case Cabinet (3 Investigation Lines) | Real 1-Bit XOR Visual Crypto Lock |
| :---: | :---: | :---: |
| ![Interference Gameplay](interference/press/gameplay.gif) | ![Interference Case Cabinet](interference/press/screenshots/05_dossier_2x.png) | ![Interference XOR Lock](interference/press/screenshots/02_xor_locked_2x.png) |

* **Highlights:** 15 cases across 3 parallel Investigation Lines (*Harbor Ring*, *Ministry Mole*, *Astral Cipher*) plus a procedural **Daily Intercept** cipher every day, authentic Naor–Shamir 1-bit `kDrawModeXOR` pixel interference, 360° rotational moiré gratings, barrier-grid slit scans, `[B]` optical plate clamping, and 3-choice deduction verdicts.

---

### 5. [Bolo](./bolo/) — *50 FPS Centrifugal Tether-Whip Arcade*
> Crank to whip a magnetic grapple, catch drifting plasma orbs and incoming enemy bolts mid-flight, and slingshot them along the exact physical tangent.

| Live Gameplay | Wave Combat & Tangent Slingshot | Wave 3 Reactor Core Boss |
| :---: | :---: | :---: |
| ![Bolo Gameplay](bolo/press/gameplay.gif) | ![Bolo Combat](bolo/press/screenshots/02_combat_2x.png) | ![Bolo Boss](bolo/press/screenshots/03_boss_2x.png) |

* **Highlights:** Locked 50 FPS centrifugal tether-stretch physics (`NORM` → `CHRG` → `MAX!` piercing tiers), live dashed tangent launch trajectory preview, reverse-crank **Yo-Yo Parry** bolt deflection, rotating **Reactor Core Bosses** every 3 waves, and calendar-seeded **Daily Reactor Challenges** with 5 rotating modifiers.

---

## Building & Running

### Prerequisites
* [Playdate SDK](https://play.date/dev/) installed (defaults to `~/Developer/PlaydateSDK`, or set `PLAYDATE_SDK_PATH`)
* `lua` (Lua 5.4, optional—for running the standalone headless unit & render test suites)

### Quick Commands
```bash
# Run all 5 standalone Lua 5.4 unit test suites (no Simulator needed)
make test

# Build all five .pdx bundles (automatically stages SDK fonts locally)
make build

# Build stripped release .pdx.zip archives for sideloading / itch.io / Catalog
make dist

# Launch a specific game in Playdate Simulator
make -C dead-reckoning run
make -C gnomon run
make -C broadsheet run
make -C interference run
make -C bolo run
```

---

## Accessibility
All five games are designed to meet Panic's Playdate Accessibility Guidelines:
* **Reduce Flashing (`playdate.getReduceFlashing()`):** Suppresses full-screen polarity inversions, screen shake, rapid alert blinks, and optical/dither shimmer.
* **Crank-Free Alternatives:** Every game includes full D-Pad + A/B playability alongside crank controls (zero simultaneous button-chording required).
* **Large-Type Scrollable Manuals:** Readable manuals built with `Roobert-11` typography and Up/Down D-Pad + Crank scrolling.
* **Upside Down / Left-Handed (`playdate.getFlipped()`):** Supported across all games, including automatic accelerometer axis inversion in *Dead Reckoning*.
* **Playable Muted:** All audio mechanics—including *Dead Reckoning*'s Hydrophone and *Interference*'s resonance ticks—have complete on-screen visual equivalents.

---

## License & Third-Party Assets
All original source code, procedural synth definitions, level designs, and 1-bit art in this repository are released under the **MIT License** — see [LICENSE](./LICENSE).

To respect Panic's Playdate SDK license, Playdate SDK bitmap fonts (`Roobert-*` and `font-rains-1x`) are **not redistributed in this repository**; each project's `Makefile` copies them automatically from your local Playdate SDK installation during `make build` / `make dist`.
