# Pokémon Survivors — iPhone and iPad port

An unofficial, personal-use iOS fork of the Godot port of **[PokéSurvivor](https://github.com/JPTER78/pokesurvivor) by JPTER78**. Survive endless waves of Pokémon, level up, evolve your moves, enter rifts to fight legendaries and face the Judgment of Arceus.

- **Original game:** [JPTER78](https://github.com/JPTER78). All game design, systems and content come from the original.
- **Godot port (Android and PC):** [JayElDragon](https://github.com/JayElDragon), from [`JayElDragon/poke-survivor`](https://github.com/JayElDragon/poke-survivor).
- **This fork:** iPhone and iPad support and the changes listed below.

## What this fork adds
- iPhone and iPad export, landscape only, iOS 14 or later
- **Dodge dash** with an on-screen button and a 3-second cooldown (F on a keyboard, B on a controller)
- **Continue run:** leaving the app pauses and saves the run, and the home screen offers to resume it. Not available in challenges, weekly or party mode
- **Prestige:** max the 11 stat upgrades of a Pokémon and complete a random challenge in a normal run to trade those upgrades for a star. Up to 10 stars per Pokémon, each with +6% damage, +12 health, +8% coins and +4% XP for good
- **Dev menu on the home screen** (the **Dev** button in the top bar): coins, tickets and every other currency, permanent upgrades, Mastery levels and prestige, unlock Pokémon, TMs, Z-Moves, trails and difficulties, bag items and eggs, with an undo button
- **Dev menu during a run:** a third tab in the pause screen with no damage, game speed, levels, skip time, spawn boss or horde, clear enemies, coins and tickets, and a stats overlay
- **Frame rate setting:** Battery (30), 60 or Max (up to 120 on ProMotion screens)
- Vibration that is lighter or stronger depending on the event (iPads have no vibration)
- The pause summary stays clear of the notch
- Level-ups no longer skip the upgrade cards when only new moves are offered
- The Pokémon list is one continuous scroll instead of pages
- ×100 gacha results scroll, with **Accept** always on screen

## From the original port
- Touch controls (floating or fixed joystick) and gamepad support with Xbox, PlayStation and Nintendo layouts, fully remappable
- 11 languages: English, Español (España / Latinoamérica), Français, Italiano, Português (Brasil / Portugal), Русский, 日本語, 中文（普通话）, 廣東話
- Minimap, field-of-view slider, quality and accessibility options
- 960+ Pokémon, gacha, permanent upgrades, missions, achievements, trainer profile
- No ads and no purchases

## Get the IPA
The IPA is **unsigned**. You sign it with your own certificate when you install it.

1. Open **Actions > iOS IPA** and press **Run workflow**. Builds only start by hand.
2. When it finishes, download **PokeSurvivor-unsigned-ipa** from the run page and unzip it to get the `.ipa`.
3. In [Feather](https://github.com/khcrysalis/Feather), add your certificate (`.p12` and `.mobileprovision`), import the `.ipa`, then sign and install it.

## Build it yourself
You need a Mac with Xcode, [Godot 4.7](https://godotengine.org/) with the iOS export templates, and [Git LFS](https://git-lfs.com/). The sprites are stored in LFS, so run `git lfs pull` first.

1. Open `project.godot` in Godot and let it import.
2. Export with the included **iOS** preset. It creates an Xcode project.
3. Open that project in Xcode, choose your team and run it on your device.

The Android and Windows presets are still included.

## Tests
```
godot --headless --path . -s tests/mobile.gd
godot --headless --path . -s tests/regression.gd
```

## Credits and licenses
- **Code:** see [`LICENSE`](LICENSE) (MIT) and [`LICENSE-NONCOMMERCIAL.md`](LICENSE-NONCOMMERCIAL.md) (PolyForm Noncommercial 1.0.0). Treat this fork as non-commercial.
- **Sprites:** CC BY-NC 4.0, non-commercial use only. The full artist list is in [`CREDITS.md`](CREDITS.md).
- Pokémon and its characters are trademarks of Nintendo, Creatures Inc. and GAME FREAK inc. This is a non-profit fan project with no affiliation to them.
