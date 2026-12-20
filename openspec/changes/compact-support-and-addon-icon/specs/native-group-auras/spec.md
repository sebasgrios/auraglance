## MODIFIED Requirements

### Requirement: Party buff indicators

The addon SHALL render readable active buff icons on visible native standard party portrait frames and size the display within available space.

#### Scenario: Standard party buff changes

- **WHEN** a native party member gains a readable buff with multiple applications
- **THEN** the row below its portrait shows the native icon and a stack count at half the icon height, with remaining duration and the native tooltip when the fields are available

#### Scenario: Party spacing is constrained

- **WHEN** there is limited vertical space below the status bars
- **THEN** all visible members use 16 × 16 UI unit icons with three units between icon edges, measured at the last visible member's scale
- **AND** the rows keep the five-unit vertical gap below the bars wherever numeric duration text fits below the icons and above the next frame's artwork
- **AND** a row that cannot fit below the bars uses the side of the portrait at the shared icon size and horizontal spacing

#### Scenario: Party buff data changes in combat

- **WHEN** a visible portrait member's buffs are queried in combat
- **THEN** the addon displays the textures the client makes available and uses readable data for durations, stacks and tooltips
- **AND** if the query fails to provide live textures, the addon may keep the last displayed icons dimmed for the same observable member with verified identity
- **AND** a readable empty result clears the icons

### Requirement: Personal raid dispels

The addon SHALL use the native personal dispel filter to display eligible harmful auras with purple borders at the lower right of compact frames in raids and raid-style parties. Each icon SHALL use the same range pulse as a red reminder when a known friendly dispel matching the aura's type is confirmed in range.

#### Scenario: Different dispel capabilities

- **WHEN** the current character can dispel Poison and a compact frame's member has a dispellable Poison and an unavailable Magic effect
- **THEN** the personal dispel row displays the Poison effect and excludes the Magic effect

#### Scenario: Compact frame cannot fit both rows

- **WHEN** missing benefits and eligible debuffs compete for the same space
- **THEN** eligible debuffs reserve their space first, and missing-buff reminders use the available space to their left

#### Scenario: A compact dispel enters or leaves range

- **WHEN** a known spell that removes the displayed effect is confirmed in range of the unit
- **THEN** the purple icon pulses independently of the caster's current mana
- **AND** it stays steady when range is false or unknown and clears when the effect is removed

## ADDED Requirements

### Requirement: Missing buff reminders on compact frames

AuraGlance SHALL use the left side of its compact overlay for red reminders for confirmed missing, supported buffs the current character knows. The addon SHALL omit its ordinary active-buff overlay in both raids and raid-style parties.

#### Scenario: An active buff and a missing buff coexist

- **WHEN** a member in a raid or raid-style party has active buffs and lacks a learned buff the character can provide
- **THEN** AuraGlance shows the red missing-buff reminder within the available compact space
- **AND** the compact overlay contains only red missing-buff reminders and eligible purple dispels

#### Scenario: Arcane Intellect can be provided

- **WHEN** a mage's visible compact reminder for Arcane Intellect is confirmed within the spell's range
- **THEN** the reminder pulses even if the mage lacks mana
- **AND** it stays steady when range is false or unknown and clears when the member gains an equivalent buff

#### Scenario: Restore compact visibility preferences

- **WHEN** the addon loads existing compact buff and dispel visibility settings
- **THEN** the former controls the red missing-buff reminders and the latter still controls the purple dispel indicators
