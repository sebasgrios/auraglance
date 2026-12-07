# AuraGlance

AuraGlance is an experimental World of Warcraft: Forever addon for the native party and raid frames. It adds buff icons to standard party portraits and the lower-left of compact raid frames. Party rows follow the native gap and use the side of the frame when the gap is too narrow. The row beneath a portrait starts at the left edge of the status bars and can extend to the right of the frame. Aura icons are capped at 18 UI units in standard party frames and 14 in compact frames and duration text uses a 6-unit font. The lower-right side of the raid row shows debuffs the current player can dispel according to the native aura filter. Raid-style party frames use the Raid visibility settings for both buffs and dispellable debuffs.

Icons use Blizzard textures, stack counts, cooldowns and tooltips. The vertical options panel under **Settings → AddOns → AuraGlance** offers activation and visibility controls, with Spanish for Spanish clients and English for other locales. Enable **Remaining time** under **Party** to show hours, minutes or seconds below each party icon. Party buffs use the same spacing with the circular cooldown. **Raid** keeps its icons inside member frames and displays circular cooldowns.

## Install the candidate

Extract `AuraGlance-v0.1.17.zip` so that `AuraGlance/AuraGlance.toc` is directly beneath the Forever client's `Interface/AddOns/` directory. Enable AuraGlance in the AddOns list and log in or reload the UI.

Build target `16001` is based on historical Forever client evidence. The pinned **1.60.1 (71309)** UI sources support the integration points. Installation, protected actions and visual behavior still require a game session for this candidate. See the [client evidence](docs/FOREVER_FEASIBILITY.md).

## Development

- [Contribution and release workflow](CONTRIBUTING.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Automated checks and client test matrix](docs/TESTING.md)
- [Changelog](CHANGELOG.md)
