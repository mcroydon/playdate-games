# BROADSHEET (Playdate)

A clandestine 1-bit letterpress & spatial-synergy newspaper game for Panic's Playdate (`com.postneo.broadsheet`).

Run an underground cellar press printing *THE VELVET MOTH* across **5 escalating nights**—then push your upgraded press as far as you can in **Endless Edition** (`E1`, `E2`, `E3`... with scaling quotas and repeatable Constable Bribes): pack lead headlines, 1-bit woodcuts, decoys, and rebel ciphers onto a 4×4 iron chase, then crank the ink roller across your actual composed newspaper while hiding the press when the Censor's Inspector knocks.

![Broadsheet Gameplay](press/gameplay.gif)

## Screenshots

| Title | 4×4 Iron Chase Typesetting |
| :---: | :---: |
| ![Title](press/screenshots/01_title_2x.png) | ![Typeset Chase](press/screenshots/02_typeset_chase_2x.png) |

| Live Crank Ink Roller | Inspector Alert |
| :---: | :---: |
| ![Press Roller](press/screenshots/03_press_roller_2x.png) | ![Inspector Alert](press/screenshots/04_inspector_knock_2x.png) |

## Quick Start

```bash
make run    # Stage SDK fonts, compile Broadsheet.pdx, and open Playdate Simulator
make dist   # Build stripped dist/Broadsheet-v1.0.2.pdx.zip for sideloading / release
make test   # Run standalone Lua 5.4 synergy, ink-physics & Endless tests (37 assertions)
```

*(Requires the [Playdate SDK](https://play.date/dev/) at `~/Developer/PlaydateSDK` or `PLAYDATE_SDK_PATH`.)*

## Controls

* **Title Screen:** **Left / Right** toggles **Campaign (5 Nights)** vs. **Endless Edition**; **`[A]`** starts printing (or continue directly into Endless Edition after winning Night 5!)
* **Phase 1 — Typeset Chase (4×4 Grid):**
  * **D-Pad:** Move across the 4×4 chase (move down past Row 4 to highlight `[LOCK & PRINT]`)
  * **Crank** (or **`B`** on an empty slot): Cycle Lead Type Tray blocks
  * **A:** Stamp block onto chase (or lock chase & start press on Row 5)
  * **B** (on placed block): Pull block back to tray
* **Phase 2 — Press Run (Live Ink Roller):**
  * **Crank Clockwise** *(or hold/tap **`A`** for crank-free play)*: Roll ink steadily inside the **CRISP** speed band (too slow = `BLOT`, too fast = `SKIP`)
  * **Inspector Knocks:** **Reverse-Crank**, **Dock Crank**, or press **`B`** to slam the false floor shut!
* **Phase 3 — Cellar Shop:**
  * **Up / Down + A:** Buy press-room upgrades
  * **B:** Begin next night's edition

## Accessibility
* Respects Playdate's **Reduce Flashing** setting (disables screen shake and replaces Inspector banner pulses with a steady high-contrast alert frame; normal mode uses a safe ≤ 2 Hz pulse).
* 100% playable without the crank (`B` cycles tray in Typeset; `A` rolls ink and `B` hides in Press Run).
* 100% playable muted with visual speedometer, live on-sheet ink quality feedback, and visual knock alerts.

## License
MIT License — see [../LICENSE](../LICENSE). Playdate SDK fonts are copied locally from your Playdate SDK at build time.
