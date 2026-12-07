# AuraGlance

AuraGlance is an experimental World of Warcraft: Forever addon for the native party and raid frames. It adds buff icons below the standard party portraits and in the upper-right of compact raid frames. The lower-right raid row shows debuffs the current player can dispel according to the native aura filter. Raid-style party frames show buffs inside their compact rectangles.

Icons use Blizzard textures, stack counts, cooldowns and tooltips. The vertical options panel under **Settings → AddOns → AuraGlance** controls visibility, size, spacing and row limits and can restore defaults. Enable **Indicador** to show remaining hours, minutes or seconds centered below each icon. Leave it unchecked for the circular cooldown inside the icon.

## Install the candidate

Extract `AuraGlance-v0.1.1.zip` so that `AuraGlance/AuraGlance.toc` is directly beneath the Forever client's `Interface/AddOns/` directory. Enable AuraGlance in the AddOns list and log in or reload the UI.

Build target `16001` is based on historical Forever client evidence. The pinned **1.60.1 (71309)** UI sources support the integration points. Installation, protected actions and visual behavior still require a game session for this candidate. See the [client evidence](docs/FOREVER_FEASIBILITY.md).

## Development

- [Contribution and release workflow](CONTRIBUTING.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Automated checks and client test matrix](docs/TESTING.md)
- [Changelog](CHANGELOG.md)
