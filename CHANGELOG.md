# Changelog

## Unreleased

## 1.2.0

- Show missing-buff reminders and personally dispellable debuffs on raid and raid-style party frames. Standard party portraits keep their active-buff row.
- Pulse purple debuff icons when the matching friendly dispel is in range. Compact red reminders use the same range cue as portrait reminders.
- Keep support indicators visible in dungeons when Forever still provides the necessary aura data.
- Dim the last observed support indicators in combat when their live data becomes unavailable for the same member.
- Carry over the old Raid buff visibility setting to compact missing-buff reminders.
- List AuraGlance under **Glance** with its gold eye icon in the native AddOns list.

## 1.1.0

- Show missing learned party buffs in red at the top-right and personally dispellable debuffs in purple at the bottom-right of portrait party frames, matching the active buff icon size.
- Clear missing-buff alerts when an equivalent aura or a different rank is applied. Pulse red icons while the member is in spell range.
- Use 16 × 16 UI unit party buff icons with three units between icon edges and stack count text at half the icon height. Keep numeric timers below the icons.
- Count down every second in white during the last minute of a timed party buff.
- Keep active portrait buffs visible in combat when the client supplies their textures. Dim the previous icons during denied reads for the same observable member.

## 1.0.0

- Add party and raid aura overlays with native icons, stacks, tooltips and cooldowns.
- Show a numeric timer in standard party frames and personally dispellable debuffs in raid-style frames.
- Provide separate Party and Raid settings in English and Spanish.
- Distribute the addon under the PolyForm Noncommercial License 1.0.0.

## 0.1.18 candidate

- Raise compact aura rows by one UI unit and leave one unit between adjacent buffs.

## 0.1.17 candidate

- Set the gap between compact buffs to 2 UI units.

## 0.1.16 candidate

- Use 14-unit compact aura icons with a 3-unit gap between compact buffs.

## 0.1.15 candidate

- Reduce compact aura icons to 16 UI units and keep their bottom corners independent of health text.

## 0.1.14 candidate

- Rediscover raid-style party frames on layout changes and leave room for their central health text.

## 0.1.13 candidate

- Anchor raid buffs at the lower left and dispellable debuffs at the lower right, filling toward the center.

## 0.1.12 candidate

- Apply Raid settings to raid-style party frames and fit buffs and eligible debuffs inside compact member frames.

## 0.1.11 candidate

- Rename the duration display option to Remaining time and use the same buff spacing in both modes.
- Group settings under Party and Raid. Numeric timers apply only to Party.

## 0.1.10 candidate

- Reduce the gap between buffs with numeric timers by one UI unit.

## 0.1.9 candidate

- Increase duration text to 6 UI units, reduce horizontal buff spacing and increase the gap below the party bars.

## 0.1.8 candidate

- Reduce the duration text from 7 to 5 UI units.

## 0.1.7 candidate

- Add space below the party status bars and reduce icon and timer text size.

## 0.1.6 candidate

- Anchor the party aura row beneath the status bars and let it extend past the right edge of the frame.

## 0.1.5 candidate

- Reduce icon and timer text size and use the full width beneath party frames, starting at the left edge.

## 0.1.4 candidate

- Limit the gap between adjacent aura icons to keep rows compact.

## 0.1.3 candidate

- Use the native aura duration font, colors and abbreviations below each icon.

## 0.1.2 candidate

- Match the native player aura size and respect the party frame gap.
- Keep activation, visibility and the indicator mode in the options, with automatic Spanish and English labels.

## 0.1.1 candidate

- Add the Indicador checkbox for durations centered below icons or a circular cooldown inside each icon.
- Reserve space for duration labels and hide the native cooldown's overlaid numbers.

## 0.1.0 candidate

- Show native buff icons on standard and compact party frames.
- Add raid buff and personal-dispel rows with space priority for dispel indicators.
- Add native configuration, Lua 5.1 fixtures and a repeatable installable ZIP.
