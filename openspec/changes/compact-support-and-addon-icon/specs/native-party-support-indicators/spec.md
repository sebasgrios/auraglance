## MODIFIED Requirements

### Requirement: Personal party dispel indicators

AuraGlance SHALL show readable debuffs filtered by the current character's native dispel capability outside the right edge of the standard party frame. The icons SHALL match the active buff icon size, align with the visible trim below the lowest status bar and use purple borders in the same style. Each icon SHALL use the red indicator's pulse animation when a known friendly dispel spell that matches the effect is confirmed in range.

#### Scenario: A member has both eligible and ineligible debuffs

- **WHEN** a visible member has a Curse and a Poison effect and the player can dispel only the Curse
- **THEN** only the Curse icon appears in the purple row for that member
- **AND** the purple icon stays in the lower row whether or not a red icon is visible

#### Scenario: A curse is within a mage's dispel range

- **WHEN** the game confirms the affected member is in range of the mage's known curse removal spell
- **THEN** the curse icon pulses in the same way as the buff reminder, independently of the caster's current mana
- **AND** an unrelated spell in range does not trigger a pulse
- **AND** unreliable or unavailable range leaves the visible icon steady

### Requirement: Native frame integration and scoped updates

AuraGlance SHALL fit informational indicators to available space on standard party and compact frames without obstructing the native frames, their actions or the standard party portrait active-buff row. The range pulse SHALL share one ticker for visible eligible icons in both layouts.

#### Scenario: One party member's auras change

- **WHEN** the client signals an aura change for one visible party member
- **THEN** the addon refreshes that member's bindings without querying the other members

#### Scenario: The character's spellbook changes

- **WHEN** a spellbook or specialization change affects which buffs or dispels the character knows
- **THEN** the addon refreshes the affected indicators and clears alerts that no longer apply

#### Scenario: An icon stops representing the same effect and unit

- **WHEN** an aura is applied or removed, a frame is hidden or reused, or the addon is disabled
- **THEN** the old range animation stops and the old range binding is cleared
- **AND** the range ticker checks only currently visible range-checkable icons without querying auras

#### Scenario: An aura read is unavailable in combat

- **WHEN** a support indicator was displayed for an observable member and its live read is blocked in combat while the member's binding remains stable
- **THEN** the last observed indicator may remain visible in a dimmed state without a range pulse, tooltip, count or cooldown
- **AND** a readable result replaces or clears the dimmed indicator, and roster or spellbook changes invalidate the retained history
