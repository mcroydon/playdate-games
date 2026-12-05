# Dead Reckoning (Playdate)

A platform-native 1-bit maritime survival-navigation roguelite built for Panic's Playdate (`com.postneo.deadreckoning`).

Pilot the steam-cutter *SS Albatross* across three escalating fog-choked sectors (**The Shoals of Ash**, **Bell-Buoy Straits**, and **The Pale Abyss**)—then sail indefinitely into **Endless Open Sea** (`Sector 4+` with scaling currents & repeatable port refits) or tackle today's shared calendar-seeded **Daily Fog Chart** (`YYYY-MM-DD`) with 4 rotating sea conditions!

![Dead Reckoning Gameplay](press/gameplay.gif)

## Screenshots

| Title | Bridge & Sea Chart |
| :---: | :---: |
| ![Title](press/screenshots/01_title_2x.png) | ![Bridge & Sea Chart](press/screenshots/02_bridge_2x.png) |

| Brass Sextant | Underwater Hydrophone |
| :---: | :---: |
| ![Brass Sextant](press/screenshots/03_sextant_2x.png) | ![Hydrophone](press/screenshots/04_hydrophone_2x.png) |

## Quick Start

```bash
make run    # Stage SDK fonts, compile DeadReckoning.pdx, and open Playdate Simulator
make dist   # Build stripped dist/DeadReckoning-v1.0.1.pdx.zip for sideloading / release
make test   # Run standalone Lua 5.4 simulation, Endless & Daily tests (124 assertions)
```

*(Requires the [Playdate SDK](https://play.date/dev/) at `~/Developer/PlaydateSDK` or `PLAYDATE_SDK_PATH`.)*

## Controls

### Default (`Input: Crank` or `Input: Tilt`)
* **Title Screen:** **Left / Right** toggles **Voyage (3 Sectors)**, **Endless Open Sea**, and **Daily Fog Chart** (`Gale Drift`, `Stalker Sea`, `Coal Ration`, `Derelict Tide`); **`[A]`** sets sail
* **Left / Right D-Pad:** Switch stations (`SEXTANT` <-> `BRIDGE` <-> `HYDROPHONE`)
* **Bridge & Chart:**
  * **Crank:** Steer brass ship helm (`Dock Crank` = Helm Lock)
  * **Up / Down:** Engine Telegraph (`STOP` / `SLOW` / `HALF` / `FULL`)
  * **B:** Sound Brass Foghorn (echoes nearby hazards, alerts the Leviathan!)
  * **A:** Fire Signal Flare (lifts fog & repels a stalking Leviathan)
* **Brass Sextant:**
  * **Crank:** Lower the reflected star onto the rolling sea horizon
  * **Tilt Playdate** *(System Menu → `Input: Tilt`)* or **Up / Down:** Center the spirit-level bubble
  * **B** or **Dock Crank:** Snap celestial fix to collapse drift uncertainty & record beacon bearing
* **Hydrophone:**
  * **Crank:** Quietly sweep the 360° underwater dish (zero noise, zero coal burn)
  * **B:** Scribe current bearing line onto your Sea Chart for triangulation

### Crank-Free Accessibility (`System Menu → Input: Buttons`)
* **Left / Right:** Virtual crank (steers helm, lowers sextant star, sweeps hydrophone)
* **A:** Cycle instrument station (`SEXTANT -> BRIDGE -> HYDROPHONE`)
* **B:** Primary instrument action (Foghorn / Snap Fix / Log Bearing); **double-tap `B`** on Bridge to fire a Signal Flare

## Accessibility
* Respects Playdate's **Reduce Flashing** setting (disables screen inversion flashes, screen shake, blinking alerts, and snaps chart panning to 2 px increments).
* Automatically flips accelerometer axes in **Upside Down** left-handed mode.
* 100% playable muted with full live 1-bit oscilloscope, signal labels, and visual stereo pan.

## License
MIT License — see [../LICENSE](../LICENSE). Playdate SDK fonts are copied locally from your Playdate SDK at build time.
