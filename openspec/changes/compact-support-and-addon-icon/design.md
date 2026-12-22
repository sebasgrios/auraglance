## Compact and portrait frames

Use the compact overlay for native raid frames and parties displayed in raid style. Replace AuraGlance's ordinary buff row with red missing-buff reminders at the lower left. Keep the purple personal dispel row at the lower right. Give dispel icons priority when the frame has limited room. Reuse compact sizing, fit checks and native circular cooldowns for timed debuffs. Keep the portrait overlay layout, including its active-buff row and right-aligned red and purple rows.

Keep the stored `raidBuffs` value as the visibility preference for compact missing-buff reminders and relabel that setting accordingly. Keep `raidDispels` as the compact dispel preference. The addon owns these overlays. The client continues to manage protected frame elements and encounter indicators.

## Eligibility and pulse

Reuse the current missing-buff lookup on both layouts. It uses the learned spell and the affected member's readable auras, including equivalent ranks. The current character's mana and spell cooldown do not change whether a missing buff is shown or whether its range is confirmed.

Keep the `HARMFUL|RAID` filter for debuff eligibility. For the purple pulse, use the aura's readable dispel type to select a known friendly dispel spell that handles it. Cache that mapping on spellbook and specialization changes, including supported rank or override differences. The native aura filter remains the eligibility check. It cannot confirm which spell is in range. Only a true result from `C_Spell.IsSpellInRange` for a matching spell and that unit starts the pulse. A still-eligible icon with false, nil, restricted or unreadable range stays steady. Use the same rule for red reminders and the existing native alpha animation for both colors.

Reuse the shared range ticker for visible, range-checkable indicators. It tests spell range without reading auras or rebuilding the spell cache. Aura changes refresh the affected member's bindings. Stop stale pulses when an icon clears, the frame is hidden or reused, the spellbook changes, or the addon is disabled.

When combat blocks a read, keep a previously visible reminder or dispel dimmed for the same observable member. A readable result takes precedence. Clear retained history on roster or spellbook changes and suppress range pulses, tooltips, counts and cooldowns on dimmed icons.

## AddOns list and package

Use the first selected custom design, a gold eye with a purple iris and red glint. The [approved artwork](assets/auraglance-eye.png) is the source reference for the in-game texture. Convert it to a square power-of-two TGA for the client and declare it with `## IconTexture: Interface\AddOns\AuraGlance\Icon` in `AuraGlance.toc`. The pinned AddOns list reads that metadata and renders the texture at 20 × 20 UI units. Package the referenced texture alongside the TOC and Lua files and verify its installed path. The TOC and release candidate ZIP use version `1.2.0`. [Native AddOns list](https://github.com/Gethe/wow-ui-source/blob/e52e9b10ac9a55e7e3a7956f407da0872bf8a922/Interface/AddOns/Blizzard_AddOnList/AddonList.lua#L388-L400)

Use `## Category: Glance` in `AuraGlance.toc`. The pinned Forever AddOns list creates one category node for each distinct `Category` value. LootGlance currently declares `## Category: Lootable`. Coordinate a matching `## Category: Glance` in its TOC so both addons appear as separate entries under one heading. AuraGlance remains independently installable. [Native category handling](https://github.com/Gethe/wow-ui-source/blob/e52e9b10ac9a55e7e3a7956f407da0872bf8a922/Interface/AddOns/Blizzard_AddOnList/AddonList.lua#L449-L495) · [LootGlance TOC](https://github.com/sebasgrios/lootglance/blob/329aaea1d49738b99628ff887e230ce0fd4a9d96/addon/LootGlance/LootGlance.toc#L5)

## Forever evidence and verification

The pinned UI export is Forever 1.60.1, build 71309. Its compact frames expose the frame lifecycle already used by AuraGlance. Its aura utility supplies the native personal dispel filter. Its spell API supports an explicit target and can return nil for an invalid check. [Compact frame](https://github.com/Gethe/wow-ui-source/blob/e52e9b10ac9a55e7e3a7956f407da0872bf8a922/Interface/AddOns/Blizzard_UnitFrame/Shared/CompactUnitFrame.lua) · [Aura filters](https://github.com/Gethe/wow-ui-source/blob/e52e9b10ac9a55e7e3a7956f407da0872bf8a922/Interface/AddOns/Blizzard_FrameXMLUtil/AuraUtil.lua) · [Spell API](https://github.com/Gethe/wow-ui-source/blob/e52e9b10ac9a55e7e3a7956f407da0872bf8a922/Interface/AddOns/Blizzard_APIDocumentationGenerated/SpellDocumentation.lua)

The fixture can check placement, eligibility, range and update scope. The actual client is needed to verify friendly dispel spell IDs, real range transitions, icon readability and the interaction with native layers during combat. Confirm the icon and category in the AddOns list from the installed ZIP, then verify both entries under `Glance` with the matching LootGlance build installed.
