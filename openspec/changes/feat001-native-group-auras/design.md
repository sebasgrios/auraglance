## Context

The pinned Forever UI export exposes a party frame pool and compact raid unit assignment. Blizzard's native public aura filter can identify harmful auras the current character can remove. The export can support implementation decisions but cannot certify client restrictions, protected actions or visual overlap.

## Goals / Non-Goals

**Goals**

- Preserve native unit frames and action semantics.
- Fit party and raid rows to visible member frames with unit-scoped aura reads.
- Keep the addon dependency-free and opt out of restricted data.

**Non-Goals**

- Secure click-to-dispel, a replacement raid UI or support for other WoW clients.
- Automated storefront publication before validation and owner approval.

## Decisions

1. Observe frame assignment and layout through additive hooks and paint addon-owned children.
2. Use `HELPFUL` and `HARMFUL|RAID` public snapshots sized to the free slots. Let the client determine personal dispel categories.
3. Coalesce invalidation into a one-shot callback, index visible frames by unit and reuse icons.
4. Use Blizzard Settings for controls and saved values. Prioritize visible debuffs when rows compete for height.

## Risks / Trade-offs

- Some aura data may be private or secret. Skip inaccessible data and retest after changes in restrictions.
- Blizzard's private auras can occupy the same corners. Confirm coexistence across native layouts and establish any necessary visual changes in the actual client.
- Native scale and compact sizes can reduce visible icon count below the user's configured maximum.
