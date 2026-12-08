# Settings+

**More graphics, camera and sound settings for WoW Forever. You can go past the in-game menus one step at a time, and each setting explains what it does.**

The game's own options stop at a fixed limit, and many settings are not in the menus at all. Settings+ gathers 97 of them in one window. For each setting you can see what it does and the values the game's menu uses. You also see the console default, how far Settings+ goes and what we recommend for a strong PC. Change a value with a slider or with `-` and `+`. The change is live at once, so you can see the result before you keep it.

![The Settings+ window](docs/screenshots/window.png)

## Features

- **97 settings in three tabs.**
  - **Graphics:** View Distance, Ground Clutter, Shadows and Light, Water, Weather and Sky, Effects and Textures, Ambient Occlusion Tuning, Screenshots.
  - **Camera:** Zoom and Distance, Collision.
  - **Sound:** Quality and Performance, Space and Effects, Music and Small Sounds.
- **Every setting is explained.** You see what it does, how it looks and what it costs. Where it helps, there is also a tip or a known side effect.
- **Every value is shown.**
  - The game's own min and max.
  - The console default.
  - The value in your snapshot.
  - How far Settings+ goes.
- **You can see how far you are past the game's range.** An arrow in the list is green, yellow or orange by how far a value is past what the game's menu allows.
- **A snapshot comes first.** On first start, Settings+ saves every value you have. **Revert to Snapshot** puts all of them back in one click, and **All to Default** resets to the console defaults.
- **Normal and raid settings.** The game keeps a second set of graphics settings for raids and battlegrounds. Settings+ edits either set, so you can keep the open world beautiful and still have raids run smoothly.
- **Profiles.** Save all your settings under a name, for the whole account, and switch with **Use Profile**. For example, one profile for screenshots and one for raiding.
- **Search and filters.** You can show only:
  - the settings you changed,
  - the settings that go past the game's options,
  - the settings that are not in the game's menus at all.
- **10 languages:** English, German, French, Spanish, Brazilian Portuguese, Italian, Russian, Korean, and Simplified and Traditional Chinese.

![Details of a setting](docs/screenshots/details.png)

![The filter menu](docs/screenshots/filter.png)

![The Profiles tab](docs/screenshots/profiles.png)

## Install

1. Download `SettingsPlus-<version>.zip` from [Releases](../../releases/latest).
2. Unzip it into `World of Warcraft\_forever_\Interface\AddOns`, so that the folder `SettingsPlus` lands there.
3. Start the game, or type `/reload` if it is running.

## Use

- On the first start, a welcome screen explains the risks of going past the game's limits. It also takes your snapshot. The window opens once the snapshot is taken.
- Open and close the window with `/splus` or the minimap button. You can drag the button to another place. Right-click it to take a new snapshot.
- Pick a setting in the list on the left. On the right you see what it does, its values and a slider.
- **Raid and Battleground Set** at the top left switches between the normal set and the raid set.

![The welcome screen](docs/screenshots/welcome.png)

### Commands

| Command | What it does |
| --- | --- |
| `/splus` | Open or close the window |
| `/splus revert` | Put every setting back to your snapshot |
| `/splus snapshot` | Take a new snapshot (replaces the old one) |
| `/splus welcome` | Show the welcome screen again |
| `/splus minimap` | Show or hide the minimap button |

`/settingsplus` works the same as `/splus`.

## Safe to use

- **Only the game's own settings.**
  - Settings+ only changes console variables (CVars), through the addon API Blizzard provides for that.
  - It does not touch game files or memory, and it does not play the game for you.
  - Settings stored on the server or locked by the game are never touched.
- **Settings+ never goes below a setting's normal range.** The lower limits are never lowered, because values below the range can crash the game.
- **Changes are blocked in combat.**
- **You can always go back.** Your snapshot stays until you take a new one, and a profile never changes it.
- **Higher than the game allows is at your own risk.** Values past the game's own options can cost frame rate, memory or loading time. Each setting tells you what to watch for.

If you change the quality level in the game's own graphics menu, the game writes its own values over the ones from Settings+.

## Development

`Tools\check.ps1` checks the syntax, runs Lua Language Server and a smoke test. `Tools\release.ps1` packs the release zip with dev mode turned off. The developer commands (`/splus dump`, `probe`, `watch` and others) only work in dev mode (`SP.DEV` in `Core\Init.lua`).

## License

[MIT](LICENSE) © Sirillion
