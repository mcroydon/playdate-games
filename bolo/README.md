# BOLO (Playdate)

A 50 FPS centrifugal tether-whip arcade game for Panic's Playdate (`com.postneo.bolo`).

Spin a weighted magnetic grapple with the Crank, catch drifting **Plasma Orbs** and incoming **Enemy Bolts** mid-flight, whip up centrifugal charge (`NORM` → `CHRG` → `MAX!`), and release along the live physical tangent to shatter Seekers, armored Shield Cruisers, and every-3rd-wave **Reactor Core Bosses**—in endless **Arcade** mode or shared calendar-seeded **Daily Reactor Challenges** with rotating daily modifiers!

![Bolo Gameplay](press/gameplay.gif)

## Screenshots

| Title | Wave Combat & Tangent Slingshot |
| :---: | :---: |
| ![Title](press/screenshots/01_title_2x.png) | ![Wave Combat](press/screenshots/02_combat_2x.png) |

| Wave 3 Reactor Core Boss | Scrollable Pilot Manual |
| :---: | :---: |
| ![Reactor Boss](press/screenshots/03_boss_2x.png) | ![Pilot Manual](press/screenshots/04_manual_2x.png) |

## Quick Start

```bash
make run    # Stage SDK fonts, compile Bolo.pdx, and open Playdate Simulator
make dist   # Build stripped dist/Bolo-v1.0.2.pdx.zip for sideloading / release
make test   # Run standalone Lua 5.4 tether-physics, Daily & render tests (29 assertions)
```

*(Requires the [Playdate SDK](https://play.date/dev/) at `~/Developer/PlaydateSDK` or `PLAYDATE_SDK_PATH`.)*

## Controls

* **Title Screen:** **Left / Right** switches between **Arcade** and **Daily Challenge** (`YYYY-MM-DD`, featuring 5 rotating modifiers: *Overclock*, *Sniper Storm*, *Boss Rush*, *Glass Hull*, *Orb Surge*); **`[A]`** launches
* **D-Pad:** Micro-dodge thruster around the reactor arena
* **Crank:** Whip magnetic tether to build angular velocity, stretch tether radius, and charge payloads (`NORM` → `CHRG` → `MAX!`)
* **Hold `B`:** Activate magnetic catch ring (`38 px`) to snag Plasma Orbs or Enemy Bolts onto your tether tip
* **Release `B`:** Launch latched payload along the live dashed **tangent trajectory**
* **Reverse-Crank** *(or tap **`A`**)*: Trigger **Yo-Yo Parry Shockwave**, reflecting nearby enemy bolts back as charged counter-shots
* **System Menu → Spin: Auto** *(Crank-Free Mode)*: Automatically orbits & ramps charge while holding **`B`**; tap **`A`** for Yo-Yo Parry
* **Pilot Manual:** **Up / Down or Crank** to scroll | **`A` / `B`** to return

## Accessibility
* Respects Playdate's **Reduce Flashing** setting (disables screen shake, boss-kill display invert flash, and post-hit sprite blink).
* 100% playable without the crank via **System Menu → Spin: Auto** with zero simultaneous button-chording required.
* 100% playable muted with visual `SPN` charge bar, dashed tangent aim line, sniper telegraphs, and hull pips.

## License
MIT License — see [../LICENSE](../LICENSE). Playdate SDK fonts are copied locally from your Playdate SDK at build time.
