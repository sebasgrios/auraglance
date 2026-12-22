## 1. Compact indicators

- [x] 1.1 Replace the ordinary active-buff overlay in raids and raid-style parties with red missing-buff reminders and purple personal dispels. Preserve standard party portraits and migrate the compact setting label without losing saved preferences.
- [x] 1.2 Reuse the existing red pulse for compact missing buffs. Add matching friendly dispel spells to the purple range checks in all supported layouts. Keep only visible indicators on the shared ticker and clear stale state on frame reuse and spellbook updates.

## 2. AddOns list and package

- [x] 2.1 Export the approved eye artwork for the game client and declare its texture in the TOC.
- [x] 2.2 Include the texture in the reproducible ZIP and set the TOC and package version to `1.2.0`.
- [x] 2.3 Declare `## Category: Glance` in the packaged AuraGlance TOC and coordinate the matching category update in [LootGlance PR #11](https://github.com/sebasgrios/lootglance/pull/11).

## 3. Validation

- [x] 3.1 Cover both compact layouts, the portrait buff row, buff application, dispel removal, range transitions, unknown range, low mana, matching dispel types, restricted data and frame reuse in offline fixtures.
- [x] 3.2 Run the shared checks, verify the ZIP and update the README, compatibility evidence, test matrix, changelog and CurseForge description for the new version.
- [x] 3.3 Install the ZIP in Forever and verify the AddOns icon, compact and portrait layout, mage buff and curse examples, a second friendly dispel type, spellbook changes, combat and group update cost. Confirm AuraGlance appears under `Glance` on its own and shares that category with a matching LootGlance build. The product owner's acceptance of the candidate is recorded in [Testing and release evidence](../../../docs/TESTING.md).
- [ ] 3.4 Archive this change after `feat001-native-group-auras` and `party-support-indicators` have passed their client checks and been archived. Confirm that both resulting base specs have a written purpose before validating the archived specs.
