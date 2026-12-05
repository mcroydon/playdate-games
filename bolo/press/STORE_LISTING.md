# Bolo — Storefront & Catalog Submission Pack

- **Title:** Bolo
- **Bundle ID:** `com.postneo.bolo`
- **Version:** `1.0.1` (Build `2`)
- **Release Package:** `dist/Bolo-v1.0.1.pdx.zip`
- **Press Assets Included:** `press/cover_630x500.png`, `press/gameplay.gif`, `press/screenshots/*.png`

---

## Short Tagline (itch.io / Catalog Subtitle)
> 50 FPS centrifugal tether-whip arcade with Arcade & Daily Reactor Challenges: crank to spin, catch orbs & enemy bolts, and slingshot along the tangent.

## Store Description (Ready to Paste)
Pilot a magnetic tether-drone inside a brutalist 1-bit reactor arena running at a locked **50 FPS**!

- **Centrifugal Tether-Whip Physics:** Whip the **Crank** to swing your magnetic grapple—faster spin physically stretches your tether outward and escalates latched payloads from `NORM` → `CHRG` (armor-breaking, 3× pierce) → `MAX!` (full railgun pierce + melee clip!).
- **Catch & Tangential Slingshot:** Hold **B** to project your magnetic catch ring, snag drifting **Plasma Orbs** or incoming **Sniper Bolts** mid-flight, line up the live dashed **tangent trajectory line**, and release **B** to sling them across the arena.
- **Reverse-Crank Yo-Yo Parry:** Snap the crank in reverse (or tap **A**) to emit a concentric **Parry Shockwave** that reflects nearby enemy bolts right back as charged counter-shots!
- **Escalating Waves & Reactor Core Bosses:** Battle homing Seekers, armored Shield Cruisers, and Sniper Turrets—then face the rotating **Reactor Core Boss** every 3 waves, threading high-velocity slingshots cleanly through its spinning shield gaps.
- **Daily Reactor Challenges (`YYYY-MM-DD`):** Switch to **Daily** mode on the Title screen for a shared calendar-seeded wave run featuring 5 rotating daily modifiers (*Overclock*, *Sniper Storm*, *Boss Rush*, *Glass Hull*, and *Orb Surge*) with dedicated daily best tracking!

### Suggested Tags (itch.io)
`playdate`, `1-bit`, `arcade`, `action`, `crank`, `physics`, `score-attack`, `boss-rush`, `50fps`, `daily-challenge`

---

## Playdate Catalog Accessibility Disclosure (Ready to Paste)
- **Inputs:** Uses D-pad, A/B buttons, and Crank. 100% playable without the crank: open **System Menu → Spin: Auto** so your tether orbits and ramps up to `CHRG`/`MAX!` automatically while holding **B**, and tap **A** for Yo-Yo Parry (zero simultaneous button-chording required).
- **Holding Buttons:** Hold **B** while spinning to keep a payload latched; release **B** to launch.
- **Precision & Reaction Time:** Fast-paced 50 FPS arcade action with generous magnetic catch radius (`38 px`), clear dashed tangent aim preview, and `1.4 s` post-hit invulnerability.
- **Audio:** Not required. Spin charge (`NORM`/`CHRG`/`MAX!` meter), tangent aim vector, boss shield arcs, sniper telegraphs, and parry rings are all rendered crisply in 1-bit visuals.
- **Flashing & Motion:** Fully respects Playdate's system **Reduce Flashing** setting (disables screen shake, boss-kill display invert flash, and post-hit player blink).

---

## Playdate Catalog Submission Notes
- **Hardware Tested:** Test `dist/Bolo-v1.0.1.pdx.zip` on physical Playdate hardware to feel the 50 FPS crank gearing, tangential release timing, and reverse-crank Yo-Yo Parry responsiveness.
- **Mandatory GIF:** Attach `press/gameplay.gif` (`800×480`).
- **Launcher Polish Included:** Static `card.png`, 8-frame animated spinning tether-whip `card-highlighted/`, `32×32` `icon.png`, `launchImage.png`, isometric reactor hexagon `wrapping-pattern.png`, and custom `launch.wav` centrifugal synth whip chime.
- **AI Disclosure Draft:** *Code, procedural 1-bit brutalist graphics, procedural audio synthesis, and packaging were developed collaboratively with AI assistance (Antigravity / Gemini) and reviewed, tested, and packaged by Matt Croydon.*
