## Why

Players using the standard party portrait frames need to see which party buffs they can provide and which debuffs they can remove for each member. The current row below the bars displays active buffs. The existing personal dispel indicator belongs to compact frames.

## What Changes

- Show a missing party buff's native spell icon just outside the upper-right edge of its member frame, with a subtle red border. Arcane Intellect is the acceptance example.
- Show readable debuffs that the current player can dispel just outside the lower-right edge of the same frame, below the missing-buff row, with the same border style in purple.
- Attach both rows to the standard Blizzard party portrait frames. Preserve the active-buff row below the bars and the compact party and raid layouts.

## Capabilities

### New Capabilities

- `native-party-support-indicators` shows missing learned party buffs and personally dispellable debuffs beside each standard party member frame.

## Impact

Extends the addon-owned party overlay with native icons, aura queries and spellbook data. Reuses frame pools and event-driven updates. Both rows are informational. No external addons or runtime libraries are required.
