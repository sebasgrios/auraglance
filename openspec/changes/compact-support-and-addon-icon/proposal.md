## Why

Active buff rows take space on compact frames that players use to track a larger group. AuraGlance 1.2.0 focuses that overlay on buffs the player can provide and debuffs the player can dispel. The same range cue should help players use either type of spell, and the AddOns list should identify AuraGlance with its selected custom icon.

## What Changes

- Replace the active-buff overlay on native raid and raid-style party frames with red missing-buff reminders and purple personal dispel indicators.
- Keep the active-buff row on standard party portraits. Use the existing red pulse in compact frames and extend the same pulse to eligible debuffs in all supported party and raid layouts when the appropriate spell is confirmed in range.
- Use the approved gold eye with a purple iris and red glint in the game's AddOns list. Include its texture in the AuraGlance 1.2.0 package.
- List AuraGlance under the new `Glance` category in the game's AddOns list alongside LootGlance.

## Capabilities

### New Capabilities

- `addon-list-icon` configures and packages the custom icon for the native AddOns list.
- `addon-list-category` places AuraGlance in the native AddOns list category shared with LootGlance.

### Modified Capabilities

- `native-group-auras` shows missing buffs and personal dispels on compact frames while retaining active buffs on group portraits.
- `native-party-support-indicators` extends the existing range cue to personally dispellable debuffs and shares its update path with compact frames.

## Impact

Reuse the native aura, spellbook and spell range APIs, the existing icon pools and one shared ticker. Keep the existing visibility preferences and native frame interactions. The implementation updates the TOC, packager, runtime fixture and release documentation. Coordinate the shared category with LootGlance's TOC update. [GitHub issue #11](https://github.com/sebasgrios/auraglance/issues/11)
