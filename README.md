# AuraGlance

<p align="center">
  <img src="docs/images/without_buff.png" alt="A red-bordered Arcane Intellect reminder appears at the upper right of the party frame.">
  <img src="docs/images/with_buff.png" alt="After Arcane Intellect is applied, its icon appears among the active buffs below the party frame and the reminder disappears.">
</p>

**See buffs and dispellable debuffs at a glance in World of Warcraft: Forever.** AuraGlance adds aura icons and cooldowns to the game's party and raid frames.

## At a glance

| Where | What you see |
| --- | --- |
| **Party frames** | Active buffs appear below each member's bars. To the right, red icons align with the top of the name panel and show missing buffs your character can provide. Purple icons align with the bottom of the bars and show debuffs your character can dispel. Both match the active buff icon size. Enable **Remaining time** for text below timed icons. The final minute counts down in white seconds. |
| **Raid and raid-style party frames** | Red missing-buff reminders start at the lower left. Purple dispellable debuffs start at the lower right and show circular cooldowns for timed effects. Both rows fill toward the center. |
| **Settings → AddOns → AuraGlance** | General activation and separate **Party** and **Raid** options. The panel follows the game's language for Spanish and English, with English as the fallback. |

Active buff rows in portrait party frames use 16 × 16 UI unit icons with three units between their edges, based on the last visible member's scale. Stack count text uses half the icon height. A row moves beside its frame if it cannot fit below the bars. Dimmed icons in combat show the last displayed buffs when the client temporarily blocks the aura query. In compact frames, dispellable debuffs get the available space first.

Red and purple icons pulse when Forever confirms that the appropriate buff or dispel spell is in range. With unknown range, the icons stay steady. If an aura read is blocked in combat, a dimmed icon can show the last observed state for that member until live data returns.

## Install

1. Extract the `AuraGlance` folder from the addon ZIP into Forever's `Interface/AddOns/` directory.
2. Restart the game and enable **AuraGlance** under **Glance** in the AddOns list.
3. Join a party or raid. Use the **Party** and **Raid** panels to choose which effects to display.

AuraGlance requires no other addons. To build the ZIP, run `python3 scripts/package_addon.py` from the repository root. The archive is written to `dist/`.

## Availability

AuraGlance targets **World of Warcraft: Forever**, interface `16001`. It displays aura data the client makes readable to addons. Debuff icons indicate effects eligible for dispel by the current character according to the native filter. Missing-buff indicators check supported spells that your character knows, including Arcane Intellect. See the [Forever compatibility notes](docs/FOREVER_FEASIBILITY.md).

## Project

[Contributing](CONTRIBUTING.md) · [Architecture](docs/ARCHITECTURE.md) · [Testing](docs/TESTING.md) · [Changelog](CHANGELOG.md)

## License

AuraGlance is available under the [PolyForm Noncommercial License 1.0.0](LICENSE). You may use, modify and redistribute it for noncommercial purposes, including modified versions. Keep the license terms and required attribution to **Sebastián González Ríos (@sebasgrios)** when redistributing.
