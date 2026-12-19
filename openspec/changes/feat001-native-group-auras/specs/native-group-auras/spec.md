## ADDED Requirements

### Requirement: Party buff indicators

The addon SHALL render readable active buff icons on visible native party member frames and size the display within available space.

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

The addon SHALL display raid buffs at the lower left and harmful auras eligible for dispel by the current character at the lower right, within available slots.

#### Scenario: Different dispel capabilities

- **WHEN** the current character can dispel Poison and a raid member has a dispellable Poison and an unavailable Magic effect
- **THEN** the personal dispel row displays the Poison effect and excludes the Magic effect

#### Scenario: Compact frame cannot fit both rows

- **WHEN** visible buffs and eligible debuffs compete for the same space
- **THEN** eligible debuffs reserve their space first, and buffs use the available space to their left

### Requirement: Native settings and lifecycle

The addon SHALL support its activation, visibility and indicator settings through Blizzard's addon settings. Native frame reuse clears stale visuals for the previous member.

#### Scenario: Disable and re-enable

- **WHEN** the user disables the addon and then re-enables it
- **THEN** the addon clears its overlays and repopulates visible member frames using the saved visibility options

#### Scenario: Choose the duration indicator

- **WHEN** the user checks Remaining time in the Party settings
- **THEN** readable remaining durations appear centered below party icons in hours, minutes or seconds
- **AND** durations over 60 seconds are yellow, and the final 60 seconds count down one second at a time in white
- **AND** clearing the checkbox switches timed icons to the circular cooldown and preserves buff spacing
- **AND** raid icons remain inside the member frame and use circular cooldowns

#### Scenario: An aura update arrives for one raid member

- **WHEN** the client signals an aura change for one visible raid member
- **THEN** the addon refreshes that unit's active bindings without querying the other raid members
