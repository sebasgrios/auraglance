## ADDED Requirements

### Requirement: Missing party buff indicators

AuraGlance SHALL show a native icon with a subtle red border outside the right edge of a visible standard party frame when its member is confirmed to lack a supported party buff known by the current character. The icon SHALL match the active buff icon size and align with the visible trim above the name.

#### Scenario: A mage can provide Arcane Intellect

- **WHEN** the current mage knows Arcane Intellect and a visible party member is confirmed to lack it
- **THEN** the addon shows the Arcane Intellect icon in the red row for that member
- **AND** applying the buff or an equivalent aura from any caster clears the icon, including when the client reports a different rank ID with the same localized aura name

#### Scenario: A missing party buff comes into range

- **WHEN** the native spell range API confirms that the member is in range while the red icon is visible
- **THEN** the icon pulses independently of the caster's current mana
- **AND** the pulse stops if range becomes false or unknown, or the icon is cleared

#### Scenario: The party member cannot be inspected

- **WHEN** the member is unavailable or the addon cannot confirm the absence of an equivalent aura
- **THEN** the addon suppresses the missing-buff icon

### Requirement: Personal party dispel indicators

AuraGlance SHALL show readable debuffs filtered by the current character's native dispel capability outside the right edge of the standard party frame. The icons SHALL match the active buff icon size, align with the visible trim below the lowest status bar and use purple borders in the same style.

#### Scenario: A member has both eligible and ineligible debuffs

- **WHEN** a visible member has a Curse and a Poison effect and the player can dispel only the Curse
- **THEN** only the Curse icon appears in the purple row for that member
- **AND** the purple icon stays in the lower row whether or not a red icon is visible

### Requirement: Native frame integration and scoped updates

AuraGlance SHALL fit informational indicators to available space on standard party frames without obstructing the native frames, their actions or the existing active-buff row. Compact party and raid layouts SHALL retain their current behavior.

#### Scenario: One party member's auras change

- **WHEN** the client signals an aura change for one visible party member
- **THEN** the addon refreshes that member's bindings without querying the other members

#### Scenario: The character's spellbook changes

- **WHEN** a spellbook or specialization change affects which buffs or dispels the character knows
- **THEN** the addon refreshes the affected indicators and clears alerts that no longer apply
