# Architecture

The TOC loads four Lua modules into one addon namespace.

| Module | Responsibility |
| --- | --- |
| `Auras.lua` | Read bounded public aura snapshots, delegate dispel eligibility to the client and cache known buff and dispel spells. Skip inaccessible data. |
| `Options.lua` | Normalize saved settings, register Blizzard Settings widgets and reset defaults. |
| `View.lua` | Fill addon-owned icon pools, fit rows to geometries, show native cooldowns and tooltips and clear unused icons. |
| `Forever.lua` | Guard the target project, discover native frames, bind visible units and coalesce event updates. |

The standard party overlay starts below the status bars at their left edge and can extend past the right edge of the frame. Active party buffs use 16 × 16 UI unit icons and 19 units between icon centers, measured at the last visible member's scale. Stack count text uses half the icon height. The preferred gap below the bars is 5 units. Numeric timers can use blank space above the next member's artwork. The bar gap narrows only as needed to prevent the text from covering the artwork. A row with too little room for the icons and their text moves beside its frame at the shared size. It skips cells occupied by native pet or aura containers. Compact rows use the player aura textures and effective scale as a size reference, capped at 14 UI units. They fill from opposite bottom corners toward the center and avoid native name, role and status icons. Health text does not affect icon placement. Dispels reserve their occupied space first. Raid-style party frames use Raid visibility options.

Two additional rows start outside the right edge of a standard party member frame with the same icon size as the active buff row. The red spell icons align with the visible trim above the name. The purple aura icons align with the trim below the lowest visible status bar. Both reuse the native icon and border assets. The rows use available slots around each other, the active-buff row, the on-screen limits and native pet, aura and status regions. The Party buff setting controls active and missing buff icons. The Raid settings control red reminders and purple dispels separately on compact frames. The existing `raidBuffs` value carries over to missing-buff visibility.

Existing compact members are found through the raid container and compact party member list. A post-hook on `CompactUnitFrame_SetUnit` observes later assignments and reuse. Standard party frames are found through `PartyFrame:GetPartyMemberFrame` after layout. Hidden frames release their unit bindings and keep the icon pool. Slots retain no aura tables between updates. The current unit token is paired with the current aura instance ID for native tooltips.

Active portrait buffs query the public aura API during combat. The texture setter accepts opaque icon handles directly. Numeric labels, cooldowns and stacks require readable fields. If aura reads fail and yield no live textures in combat, only a matching, readable unit GUID and an observable member allow the existing icons to remain visible. Those icons are dimmed and show no counts, timers or tooltips until the client provides live data again.

A single one-shot callback coalesces pending frame updates. `UNIT_AURA` dispatches directly to the visible bindings for the affected token. Layout, roster, settings and spellbook events can invalidate several frames. No addon frame uses a recurring `OnUpdate`. A shared timer updates visible numeric labels and checks spell range for visible red and purple indicators without querying auras or the spellbook. Purple indicators use cached known friendly spells that match their debuff type. A native animation pulses the icon when the client confirms range. The timer stops when both jobs are idle. Root creation is deferred while in combat. Aura visuals remain separate addon-owned regions and never modify secure unit attributes, native aura settings, anchoring or actions.
