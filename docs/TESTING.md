# Testing and release evidence

## Cloud and CI

From the repository root, with Node 24, Python 3.11+ and `lua5.1`/`luac5.1` available:

```sh
npm ci --cache /tmp/auraglance-npm
OPENSPEC_TELEMETRY=0 npm run check
npm run package
unzip -t dist/AuraGlance-v1.1.0.zip
```

The check runs OpenSpec in strict mode, three Python packaging tests, Lua 5.1 syntax checks and the simulated client fixture. The fixture checks settings and defaults, a solo player, standard and compact parties, grouped and ungrouped raid frame bindings, a simulated 40-member raid, filtered dispels, talent/spellbook changes, resizing, stack and duration updates, tooltip ownership, pooling, combat deferral, inaccessible aura data and roster/conversion cleanup. It verifies that repeated aura events for one member are coalesced and do not read other units.

The portrait support fixture checks matched red and purple borders, the active buff icon size, alignment with the name and bars, health-only layout, native spell tooltips, a differently ranked Arcane Intellect from another caster, omitted alerts for invisible or unreadable members, personal dispel capability changes and reuse after the indicators are restored. It checks that range changes start and stop the native pulse without aura reads and that applying the buff clears the icon. An aura event does not rescan the spellbook or another member.

## Actual Forever client

The product owner confirmed the size and alignment of the portrait support icons in the 1.1.0 candidate. Keep the remaining scenarios open for real-client validation. Record the ZIP or commit, locale, UI scale, addons active, and the result of `/dump GetBuildInfo()` and `/dump WOW_PROJECT_ID`. Run with Lua error reporting enabled (`/console scriptErrors 1`). Record only anonymized unit tokens and relevant output.

| Scenario | Expected evidence |
| --- | --- |
| Solo, 2–5 player party, pets, raid-style party | Correct visibility. In stacked portrait frames, check the shared 16 × 16 icon size, horizontal spacing and gap below the bars for every member. Check both duration modes. A row may move beside the frame if it cannot fit below at that size. In compact mode, check the rows inside each frame. No overlap with the next member, pet or native aura row. |
| 10, 20 and full raids, subgroup layouts, role sorting | Correct members and frame reuse. No pet or duplicate flagged-unit overlays. Compare all native aura layouts for corner conflicts. |
| Joins, leaves, disconnect, death, out of range, party-to-raid and back | No stale icons or tooltips. Native availability and range presentation remains in effect. |
| Buff application, stacked refresh, expiration and removal | Native icon, stack, timer and tooltip follow the current instance. Check that the smaller one- and two-digit stack counts remain readable in portrait buffs. |
| Missing party buffs and personal dispels in standard portrait frames | On a mage, move within and beyond Arcane Intellect range while a member lacks the buff. Verify that only an in-range member's red icon pulses, including when mana is low, and that applying the buff from either mage clears it. Apply an eligible Curse and an ineligible effect. Check that the red row is flush with the top name trim and the purple row is flush with the bottom status trim. Compare both sizes with the active buffs and verify the lower row stays anchored when the red row clears. Exercise health-only frames, the other party-buff spells, visibility and phase changes, and portrait frames near the right screen edge or near the lateral active-buff row. |
| Magic, Curse, Disease and Poison with capable and incapable characters | Compare the same native debuffs across classes, builds and a character without dispels. Change spec, talents and learned spells. Check that the addon excludes effects the current player cannot dispel. |
| Combat, combat-time roster changes and restricted aura data | Check that portrait buff textures keep updating in combat when the client supplies them. A denied query can leave the prior icons dimmed for the same observable member, without timers, counts or tooltips. Check that a replacement member inherits none of those icons and that a readable empty row clears. Exercise native clicks, unit menus and applicable click-casting. Check Lua errors and addon-attributed taint. |
| Remaining time and duration mode | Toggle the option under Party and verify three units between icon edges in both modes. At 60 seconds remaining, verify that the yellow minutes switch to white seconds. Check that the number decreases each second and disappears at expiration. Check that centered labels sit below the icons and that rows keep the preferred five-unit bar gap when the text clears the next frame's artwork. Exercise the combat flash and other native indicators that can occupy this space. Verify raid icons stay inside the frame and retain their circular cooldown. Switch back to the circular cooldown and reload to check persistence. |
| UI scale, compact width/height, Edit Mode and reload | Rows remain in bounds, dispels take priority, visibility and indicator settings persist and are labeled in Spanish or English. Verify the AddOns settings panel and native hover/click behavior. |
| AddOns list category | Install the ZIP and open the AddOns list. Check that AuraGlance appears under Glance on its own and beside LootGlance when a build with the same category is installed. |
| CPU and memory in a full raid | Compare identical activity with AuraGlance enabled and disabled using client profiling. Record addon memory, CPU time and event load over the sampled interval. Confirm icon creation levels off after warm-up. |

## Distribution

On an owner-triggered run from canonical `main`, CI uploads a ZIP candidate once the shared checks succeed. Verify that same artifact in the Forever client and keep the manifest, changelog and approved `v<version>` Git tag in sync. After the owner approves a release, attach the verified ZIP to GitHub Releases and upload it to the AuraGlance CurseForge project for the confirmed Forever game version. Use the same ZIP bytes on both platforms. Keep publication manual until a project ID, account permissions and a release workflow are confirmed. AuraGlance uses the PolyForm Noncommercial License 1.0.0. The release ZIP includes the license and attribution notice.
