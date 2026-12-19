## 1. Native integration

- [ ] 1.1 Verify the supported party-buff spells, equivalent aura IDs and data visibility in Forever, beginning with Arcane Intellect.
- [x] 1.2 Cache known buffs and add scoped missing-buff and native personal-dispel reads.
- [x] 1.3 Add and reuse red and purple icons on the right of standard party frames. Respect native regions, screen bounds, frame reuse and the active-buff row.

## 2. Validation

- [x] 2.1 Add simulated-client cases for missing and applied buffs, different ranks, range transitions, a second caster, restricted and invisible units, personal dispels, roster changes, tight layouts, alignment at the active buff icon size and unit-scoped aura reads.
- [x] 2.2 Pass the shared checks, verify the ZIP and update the addon documentation.
- [ ] 2.3 Verify the appearance on standard party frames in the actual Forever client. Check the mage example, an eligible and ineligible dispel, combat, scale and update cost.
