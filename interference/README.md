# INTERFERENCE (Playdate)

A 1-bit optical cryptography & moiré detective game for Panic's Playdate (`com.postneo.interference`).

Crack **15 classified espionage cases across 3 distinct Investigation Lines** on the Ministry's optical bench using real Naor–Shamir 1-bit `kDrawModeXOR` visual cryptography, rotational moiré gratings, and barrier-grid slit-scan sheets. Align each plate to resolve hidden clues directly out of raw 1-bit static, clamp them into your dossier, and deliver the final verdict.

* **Line A — Harbor Ring (5 Cases):** Maritime smuggling, pier dead-drops, ghost freighters, and the Dock 09 escape.
* **Line B — Ministry Mole (5 Cases):** Internal counter-intelligence, stolen vault codes, forged wax seals, darkroom film, and the Censor's safe.
* **Line C — Astral Cipher (5 Cases):** Ridge observatory glass plates, shortwave numbers stations, prism relays, eclipse drops, and the orbital lens.
* **Daily Intercept (4th Tab):** A fresh procedural 3-plate (`XOR` + `MOIRE` + `SLIT`) cipher generated deterministically every calendar day (`YYYY-MM-DD`) so every player shares the exact same daily intercept.

*(Case 1 of every Investigation Line is unlocked from the start—pursue any line in any order from the Case Cabinet!)*

![Interference Gameplay](press/gameplay.gif)

## Screenshots

| Case Cabinet (3 Investigation Lines) | Real 1-Bit XOR Visual Crypto Lock |
| :---: | :---: |
| ![Case Cabinet](press/screenshots/05_dossier_2x.png) | ![XOR Locked](press/screenshots/02_xor_locked_2x.png) |

| Rotational Moiré Grating Sweep | Espionage Case Verdict |
| :---: | :---: |
| ![Moire Sweep](press/screenshots/03_moire_sweep_2x.png) | ![Case Verdict](press/screenshots/04_verdict_2x.png) |

## Quick Start

```bash
make run    # Stage SDK fonts, compile Interference.pdx, and open Playdate Simulator
make dist   # Build stripped dist/Interference-v1.0.1.pdx.zip for sideloading / release
make test   # Run standalone Lua 5.4 alignment, Daily & render tests (176 assertions)
```

*(Requires the [Playdate SDK](https://play.date/dev/) at `~/Developer/PlaydateSDK` or `PLAYDATE_SDK_PATH`.)*

## Controls

* **Case Cabinet (3 Investigation Lines):**
  * **Left / Right:** Switch between **Line A: Harbor Ring**, **Line B: Ministry Mole**, and **Line C: Astral Cipher**
  * **Up / Down + A:** Select & open any unlocked case (open **System Menu → Dossiers** anytime to switch lines)
* **Optical Bench (Decode):**
  * **D-Pad:** Slide optical transparency plate X / Y
  * **Crank:** Rotate vernier moiré / barrier-grid lens (0°–359°)
  * **B:** Clamp aligned plate into dossier
  * **System Menu → Input: Buttons** *(Crank-Free Mode)*: Press **`A`** to toggle D-Pad between Slide and Rotate; press **`B`** to clamp
* **Verdict Modal:**
  * **Up / Down + A:** Select & submit your 3-choice espionage deduction
* **Optics Manual:**
  * **Up / Down or Crank:** Scroll large-type manual | **`A` / `B`**: Return

## Accessibility
* Respects Playdate's **Reduce Flashing** setting (stabilizes optical shimmer on title & bench).
* 100% playable without the crank via **System Menu → Input: Buttons** (no button chording required).
* Zero timers or reflex pressure; 100% playable muted with live `FOCUS %` readout and resonance meter.

## License
MIT License — see [../LICENSE](../LICENSE). Playdate SDK fonts are copied locally from your Playdate SDK at build time.
