# Pokémon Survivors — iPhone and iPad port

An unofficial, personal-use iOS fork of the Godot port of **[PokéSurvivor](https://github.com/JPTER78/pokesurvivor) by JPTER78**. Survive endless waves of Pokémon, level up, evolve your moves, enter rifts to fight legendaries and face the Judgment of Arceus.

- **Original game:** [JPTER78](https://github.com/JPTER78). All game design, systems and content come from the original.
- **Godot port (Android and PC):** [JayElDragon](https://github.com/JayElDragon), from [`JayElDragon/poke-survivor`](https://github.com/JayElDragon/poke-survivor).
- **This fork:** iPhone and iPad support and everything under [What we added](#what-we-added).

## What we added

### Prestige
Every Pokémon can earn up to **10 stars**:

1. Max its 11 stat upgrades on the Upgrades screen. It then gets one random challenge.
2. Complete the challenge in a normal run with that Pokémon. A tracker below the minimap shows your progress. Failing costs nothing.
3. Press **Prestige**. The 11 stat upgrades reset and you get a star. Everything else stays.

Each star permanently gives that Pokémon **+6% damage, +12 health, +8% coins and +4% XP**. The bonus does not count in the weekly challenge. You can swap a challenge for another one for 1,000 coins.

<details>
<summary>All 18 challenges</summary>

**X** rises steadily from star 1 to star 10.

| Challenge | Goal | X at star 1 | X at star 10 |
| --- | --- | --- | --- |
| Loyal | Survive **X** without switching your active move | 6:00 | 12:00 |
| No Dash | Survive **X** without dashing | 5:00 | 12:00 |
| No Second Thoughts | Survive **X** without rerolling cards | 6:00 | 12:00 |
| Healthy | Survive **X** without dropping below 30% health | 4:00 | 10:00 |
| Minimalist | Survive **X** with no more than 2 moves | 4:00 | 8:00 |
| Raw Power | Survive **X** without using Dynamax, Z-Moves or Mega | 6:00 | 12:00 |
| Untouched | Take no damage for **X** in a row | 0:45 | 2:00 |
| Restless | Keep moving for **X** without stopping | 0:30 | 1:30 |
| Killing Spree | Defeat **X** enemies within 30 seconds | 40 | 120 |
| Exterminator | Defeat **X** enemies in one run | 400 | 1,800 |
| Boss Hunter | Bosses defeated in one run: **X** | 1 | 4 |
| Treasure Hunter | Open **X** chests in one run | 3 | 8 |
| Fast Learner | Reach level **X** in one run | 15 | 35 |
| Evolver | Moves evolved in one run: **X** | 1 | 3 |
| Sharpshooter | Land **X** critical hits in one run | 75 | 400 |
| Type Expert | Defeat **X** enemies of one type (picked when each run starts) | 40 | 200 |
| Rift Walker | Rift fights won in one run: **X** | 1 | 3 |
| Speedrunner | Defeat 200 enemies in the first **X** | 5:00 | 3:00 |

</details>

### Secret codes
The **Codes** button on the home screen hides 13 Easter egg codes. Each one starts as a riddle. Reach its milestone, and the game reveals the code for you to type in.

- Rewards: coins, tickets, shiny eggs, shiny Pokémon, trails and a few silly visual effects
- **Secret abilities and natures** that exist nowhere else in the game. Equip them on any Pokémon you own, on its page in the Pokémon list. They do not count in the weekly challenge

### Gameplay
- **Balance:** life steal heals a limited amount per second, random items no longer flood you, and Hard and Nightmare cap damage reduction lower, have tougher late bosses and send enemies you outran back ahead of you. The clock stops during rift fights, and hordes get no crowd bonus
- **Smoother late game:** shots, enemies and pictures need far less work per frame
- **Run log:** the game records speed and balance during your last 3 runs. **Copy run log** is on the summary after a run and in Settings → Account. The log has no name in it.
- **×100 pulls** show still pictures, sorted from the best down: shinies, then legendaries, down to common
- **Bonds of up to 4 moves** in one slot, instead of 2. Each bond you earn adds a move or joins two bonds
- **Current values:** cards, items, Tower pacts, Kecleon's shop and permanent upgrades show what you have now and what you would get, such as "Defense 24% → 30%"
- **Dodge dash:** an on-screen button with a 3-second cooldown (F on a keyboard, B on a controller)
- **Continue run:** leaving the app pauses and saves the run, and the home screen offers to resume it. Not available in challenges, weekly or party mode

### Menus
- **Shiny icon:** a red star marks every Pokémon you own as a shiny, in the list and next to its name. Shiny colors are now on by default. Your partner has a Poké Ball
- **Second starting move:** after buying Repertoire you can choose the second move in Upgrades instead of getting a random one
- **Pokémon filters:** choose several rarities and types at once, plus shiny, no shiny yet, favorites, prestiged, mine or missing
- **Five new gacha machines:** World (every Pokémon), Shiny, Legend, Newcomer (Pokémon you still need) and Daily type. Shiny, Legend and Newcomer have better odds and cost double
- The **Pokémon list** is one continuous scroll instead of pages

### iPhone and iPad
- iOS export, landscape only, iOS 14 or later
- **Frame rate setting:** Battery (30), 60 or Max (up to 120 on ProMotion screens)
- Vibration that is lighter or stronger depending on the event (iPads have no vibration)
- Unsigned IPA builds with GitHub Actions, started by hand
- Small game updates inside the app, without reinstalling (see [Game updates](#game-updates))

### Dev menus
Hidden until you enter the code `iamacheater`. You can hide them again on the Codes page.

- **Home screen** (opened from the Codes page): coins, tickets and every other currency, permanent upgrades, Mastery levels and prestige, unlock Pokémon, TMs, Z-Moves, trails and difficulties, bag items and eggs, reveal all codes, with an undo button
- **During a run** (third tab in the pause screen): no damage, game speed, levels, skip time, spawn boss or horde, clear enemies, coins and tickets, and a stats overlay

### Fixes
- ×100 gacha results no longer lock the game: they scroll, and **Accept** is always on screen
- The Back button works in Backpack & Wardrobe
- Level-ups no longer skip the upgrade cards when only new moves are offered
- The pause summary stays clear of the notch

## From the original port
- Touch controls (floating or fixed joystick) and gamepad support with Xbox, PlayStation and Nintendo layouts, fully remappable
- 11 languages: English, Español (España / Latinoamérica), Français, Italiano, Português (Brasil / Portugal), Русский, 日本語, 中文（普通话）, 廣東話
- Minimap, field-of-view slider, quality and accessibility options
- 960+ Pokémon, gacha, permanent upgrades, missions, achievements, trainer profile
- No ads and no purchases

## Get the IPA
The IPA is **unsigned**. You sign it with your own certificate when you install it.

1. Open **Actions > iOS IPA** and press **Run workflow**. Builds only start by hand. Every build gets its own version, such as 7.2.5, where the last number is the build. The home screen shows the same number.
2. When it finishes, download **PokeSurvivor-unsigned-ipa** from the run page and unzip it to get the `.ipa`.
3. In [Feather](https://github.com/khcrysalis/Feather), add your certificate (`.p12` and `.mobileprovision`), import the `.ipa`, then sign and install it.
4. To update an app you already have, install the new IPA over it with the same certificate and bundle ID. Deleting the app also deletes your save.

You only need this for the first install and for the few changes that a [game update](#game-updates) can't deliver.

## Game updates
You install the IPA once. After that, most changes reach the game as a small download (under 1 MB so far, instead of about 230 MB), without Feather and without a Mac.

### Which one do I need?

| What changed | What to run |
| --- | --- |
| Scripts, menus, texts, balance, images, sounds | **Game update** |
| `project.godot`, `scripts/live_boot.gd`, the Godot version, the app icon or the iOS settings | **iOS IPA**, then install it over the old app |

### Release an update
1. Add an entry with the next version number at the top of `scripts/port_notes.gd`. It appears in the game under **What's new** and opens once after updating.
2. Merge your changes into `main`.
3. Open **Actions > Game update**, press **Run workflow** and leave the build number empty. Updates only start by hand.
4. Wait for the green check mark, usually 1 to 2 minutes. The update is online from then on.

The job does the rest:

1. **Fetch:** it downloads the game files of the latest IPA from Cloudflare R2.
2. **Test:** it runs the regression tests.
3. **Pack:** it packs only the files that differ from that IPA, then opens the menu and a run with the update on top of it.
4. **Publish:** it signs the update and uploads it. The notice that tells the game about it goes last, so a failed upload is never offered.
5. **Check:** the installed game version finds, downloads and verifies the update from the public address, just like a phone.

### Install it on your iPhone or iPad
1. Open the game. If there is something new, it shows the version and size. **Check for updates** on the credits page does the same by hand.
2. Press **Download**.
3. Close the game completely and open it again. Your save is not touched.

### Version numbers
In `7.2.6.3`, `7.2.6` is the installed IPA and `3` is the number of the **Game update** run. Every update contains everything changed since that IPA, so skipping some is fine.

### When something goes wrong

| What you see | What to do |
| --- | --- |
| The job fails before **Sign and publish** | Nothing was released. Fix the error and run it again |
| "Nothing has changed since that IPA" | There is nothing to release. Check that your changes are merged |
| The job fails at **Check it with the game** | The update is online, but the game can't get it. Look at Cloudflare's security events and the bucket's custom domain |
| An update crashes on the phone | After two starts that never reach the menu, the game goes back to the version before it and skips that update |
| An update works but you don't want it | Revert the change in `main` and release another update. Numbers only go up |
| "The update isn't valid" in the game | The file is damaged or signed with another key, and was not installed |

### After a new IPA
A new IPA already contains all earlier updates, and new updates are made for it from then on. Devices that still have an older IPA only get updates if you enter that IPA's build number (for example `1006`) when you run **Game update**.

### Set it up in your own fork
1. In Cloudflare, create an **R2 bucket** and connect a **custom domain** to it. Put that domain at the top of `tools/live_update.sh`.
2. Create an **R2 API token** with **Object Read & Write** for that bucket only.
3. Create a signing key pair. The public half goes into `tools/update_key.pub.pem` and into `PUB` in `scripts/live_boot.gd`. Never commit the private half.
   ```
   openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out private.pem
   openssl pkey -in private.pem -pubout -out tools/update_key.pub.pem
   openssl pkcs8 -topk8 -nocrypt -in private.pem -outform DER | openssl base64 -A
   ```
4. Add these under **Settings > Secrets and variables > Actions**:

   | Secret | Value |
   | --- | --- |
   | `R2_ACCOUNT_ID` | Your Cloudflare account ID |
   | `R2_BUCKET` | The name of the bucket |
   | `R2_ACCESS_KEY_ID` | Access Key ID of the token |
   | `R2_SECRET_ACCESS_KEY` | Secret Access Key of the token |
   | `UPDATE_SIGNING_KEY` | The output of the last command above |

5. Build an IPA with **Actions > iOS IPA** and install it. Without `UPDATE_SIGNING_KEY` the IPA still works, but doesn't get updates.

Keep a copy of the signing key somewhere safe. If you lose it, you need a new key and a new IPA.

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
