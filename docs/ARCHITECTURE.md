# Architecture

The TOC loads four Lua modules into one addon namespace.

| Module | Responsibility |
| --- | --- |
| `Auras.lua` | Read bounded public aura snapshots, delegate dispel eligibility to the client and cache supported known party buffs. Skip inaccessible data. |
| `Options.lua` | Normalize saved settings, register Blizzard Settings widgets and reset defaults. |
| `View.lua` | Fill addon-owned icon pools, fit rows to geometries, show native cooldowns and tooltips and clear unused icons. |
| `Forever.lua` | Guard the target project, discover native frames, bind visible units and coalesce event updates. |

The standard party overlay starts below the status bars at their left edge and can extend past the right edge of the frame. On layout changes, it takes the full-size icon size, horizontal spacing and gap below the bars from the last visible member. It measures the room above the next member and anchors numeric timers inside the icons across the party if only the text would overlap. A row with too little room for the icons moves beside its frame at the shared size. It skips cells occupied by native pet or aura containers. Buff and debuff sizes take the corresponding player aura texture and effective scale as a reference and are capped at 18 UI units at the last standard party frame's scale and 14 in compact frames. Compact rows fill from opposite bottom corners toward the center and avoid native name, role and status icons. Health text does not affect icon placement. Dispels reserve their occupied space first. Raid-style party frames use Raid visibility options.

Two additional rows start outside the right edge of a standard party member frame. A red spell icon above marks a supported known buff missing from an observable member. A purple aura icon below marks a personally dispellable debuff. Both reuse the native icon and border assets. The rows use available slots around the active-buff row, the on-screen limits and native pet, aura and status regions. The Party buff setting controls both active and missing buff icons. Personal dispel indicators follow the addon's general activation setting.

Existing compact members are found through the raid container and compact party member list. A post-hook on `CompactUnitFrame_SetUnit` observes later assignments and reuse. Standard party frames are found through `PartyFrame:GetPartyMemberFrame` after layout. Hidden frames release their unit bindings and keep the icon pool. Slots retain no aura tables between updates. The current unit token is paired with the current aura instance ID for native tooltips.

A single one-shot callback coalesces pending frame updates. `UNIT_AURA` dispatches directly to the visible bindings for the affected token. Layout, roster, settings and spellbook events can invalidate several frames. No addon frame uses a recurring `OnUpdate`. Numeric labels share one timer while at least one visible aura has a running numeric countdown. That timer reads the clock and updates changed labels without querying unit auras. Root creation is deferred while in combat. Aura visuals remain separate addon-owned regions and never modify secure unit attributes, native aura settings, anchoring or actions.
