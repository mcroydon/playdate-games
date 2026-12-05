# GNOMON (Playdate)

A 1-bit sundial shadow-stealth puzzle game for Panic's Playdate (`com.postneo.gnomon`).

**White sunlight burns. Black shadow shelters.** Glide as the Umbra Courier across **8 handcrafted architectural courtyards**, push your streak indefinitely in the procedural **Endless Shadow Gauntlet** (`E1, E2, E3...`), or solve today's shared **Daily Sundial** (`YYYY-MM-DD`)—orbiting the sun 360° with the Playdate crank to swing monolith shadows, route around Solar Braziers, slide open Solar-Arc Gates, shade patrolling Sun-Sentinels, and trigger Shard-fueled **Lunar Eclipse**.

![Gnomon Gameplay](press/gameplay.gif)

## Screenshots

| Title | Courtyard I: The First Shadow |
| :---: | :---: |
| ![Title](press/screenshots/01_title_2x.png) | ![Courtyard I](press/screenshots/02_court1_2x.png) |

| Courtyard IV: The Sundial Gate | Courtyard VIII: Solstice Sanctum |
| :---: | :---: |
| ![Solar Gate](press/screenshots/03_solar_gate_2x.png) | ![Solstice Sanctum](press/screenshots/04_solstice_sanctum_2x.png) |

## Quick Start

```bash
make run    # Stage SDK fonts, compile Gnomon.pdx, and open Playdate Simulator
make dist   # Build stripped dist/Gnomon-v1.0.2.pdx.zip for sideloading / release
make test   # Run standalone Lua 5.4 geometry, procedural & stealth tests (132 assertions)
```

*(Requires the [Playdate SDK](https://play.date/dev/) at `~/Developer/PlaydateSDK` or `PLAYDATE_SDK_PATH`.)*

## Controls

* **Title Screen:** **Left / Right** toggles **Campaign (8 Courtyards)**, **Endless Gauntlet**, and **Daily Sundial** (`YYYY-MM-DD`); **`[A]`** launches
* **D-Pad:** Glide through cast black shadows
* **Crank:** Orbit the Sun 360° to swing monolith shadows and open Solar-Arc Gates
* **Dock Crank:** Solar Lock (holds sun azimuth fixed while dashing)
* **B:** Trigger **Lunar Eclipse** — turns daylight safe to cross and freezes Sun-Sentinels briefly
* **Crank-Free Mode (`System Menu → Sun: Btn Toggle`):** Tap **`A`** to toggle the D-Pad cleanly between moving the Courier and orbiting the Sun (zero crank and zero button-chording required)
* **System Menu:** Jump to or skip any Courtyard (`I`–`VIII`), toggle `Sun` mode, or `Restart`

## Accessibility
* Respects Playdate's **Reduce Flashing** setting (replaces Lunar Eclipse full-screen inversion with a steady non-inverting `"MOONLIGHT SAFE"` border frame, removes screen shake, and replaces burn flicker with a steady outline).
* Full crank-free `Btn Toggle` mode and courtyard jump/skip in the System Menu.
* 100% playable muted.

## License
MIT License — see [../LICENSE](../LICENSE). Playdate SDK fonts are copied locally from your Playdate SDK at build time.
