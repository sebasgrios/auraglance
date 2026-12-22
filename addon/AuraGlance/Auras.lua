local _, addon = ...

local Auras = {
    Helpful = "HELPFUL",
    PersonalDispels = "HARMFUL|RAID",
}
addon.Auras = Auras

local partyBuffSpells = {
    { spellID = 1459, alternateAuraID = 432778 }, -- Arcane Intellect
    { spellID = 21562 },                         -- Power Word: Fortitude
    { spellID = 6673 },                          -- Battle Shout
    { spellID = 1126, alternateAuraID = 432661 }, -- Mark of the Wild
    { spellID = 462854 },                        -- Skyfury
    { spellID = 364342, namedAuraID = 381748 },   -- Blessing of the Bronze
}
local knownPartyBuffs = {}
local knownDispels = {}

-- Only targeted friendly spells belong here. The native aura filter still decides eligibility.
local friendlyDispels = {
    [475] = { "Curse" },                         -- Mage: Remove Curse
    [2782] = { "Curse", "Poison" },              -- Druid: Remove Corruption
    [88423] = { "Magic", talent = 392378, extra = { "Curse", "Poison" } }, -- Druid: Nature's Cure
    [4987] = { "Magic", talent = 393024, extra = { "Disease", "Poison" } }, -- Paladin: Cleanse
    [213644] = { "Disease", "Poison" },           -- Paladin: Cleanse Toxins
    [527] = { "Magic", talent = 390632, extra = { "Disease" } }, -- Priest: Purify
    [213634] = { "Disease" },                     -- Priest: Purify Disease
    [51886] = { "Curse" },                        -- Shaman: Cleanse Spirit
    [77130] = { "Magic", talent = 383016, extra = { "Curse" } }, -- Shaman: Purify Spirit
    [115450] = { "Magic", talent = 388874, extra = { "Disease", "Poison" } }, -- Monk: Detox (Mistweaver)
    [218164] = { "Disease", "Poison" },            -- Monk: Detox
    [365585] = { "Poison" },                       -- Evoker: Expunge
    [360823] = { "Poison", "Magic" },              -- Evoker: Naturalize
    [374251] = { "Bleed", "Curse", "Disease", "Poison" }, -- Evoker: Cauterizing Flame
    [132411] = { "Magic" },                        -- Warlock: Singe Magic (Grimoire of Sacrifice)
    [89808] = { "Magic", pet = true },            -- Warlock: Singe Magic (Imp)
    [115276] = { "Magic", pet = true },           -- Warlock: Sear Magic (Fel Imp)
}

function Auras.IsReadable(value)
    return not issecretvalue or not issecretvalue(value)
end

function Auras.IsAvailable()
    return C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex) == "function"
end

local function refreshPartyBuffs(isKnown)
    local getTexture = C_Spell and C_Spell.GetSpellTexture
    local getName = C_Spell and C_Spell.GetSpellName
    knownPartyBuffs = {}
    if not (isKnown and getTexture) then
        return
    end

    for _, spell in ipairs(partyBuffSpells) do
        local spellID = spell.spellID
        local known = isKnown(spellID)
        if Auras.IsReadable(known) and known then
            local icon = getTexture(spellID)
            local auraID = spell.namedAuraID or spellID
            local auraName = C_UnitAuras.GetAuraDataBySpellName and getName and getName(auraID)
            auraName = Auras.IsReadable(auraName) and auraName or nil
            local lookupByID = not spell.namedAuraID and C_UnitAuras.GetUnitAuraBySpellID ~= nil
            if (auraName or lookupByID) and Auras.IsReadable(icon) and icon then
                local alternateName = spell.alternateAuraID and getName and getName(spell.alternateAuraID)
                local alternateAuraID = Auras.IsReadable(alternateName) and alternateName and spell.alternateAuraID
                knownPartyBuffs[#knownPartyBuffs + 1] = {
                    spellID = spellID, icon = icon, auraID = auraID, auraName = auraName,
                    alternateAuraID = alternateAuraID, lookupByID = lookupByID,
                }
            end
        end
    end
end

local function cacheDispelTypes(spellID, types)
    for _, dispelType in ipairs(types) do
        local spells = knownDispels[dispelType]
        if not spells then
            spells = {}
            knownDispels[dispelType] = spells
        end
        spells[#spells + 1] = spellID
    end
end

function Auras.RefreshSpellbook()
    local isKnown = C_SpellBook and C_SpellBook.IsSpellKnown
    refreshPartyBuffs(isKnown)
    knownDispels = {}
    if not isKnown then
        return
    end

    local getOverride = C_Spell and C_Spell.GetOverrideSpell
    local petBank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet
    local seen = {}
    for baseID, baseTypes in pairs(friendlyDispels) do
        local spellID = getOverride and getOverride(baseID)
        if not Auras.IsReadable(spellID) or not spellID or spellID == 0 then
            spellID = baseID
        end
        if not seen[spellID] then
            local types = friendlyDispels[spellID] or baseTypes
            local known
            if types.pet then
                known = petBank and isKnown(spellID, petBank)
            else
                known = isKnown(spellID)
            end
            if Auras.IsReadable(known) and known then
                seen[spellID] = true
                cacheDispelTypes(spellID, types)
                local talentKnown = types.talent and isKnown(types.talent)
                if Auras.IsReadable(talentKnown) and talentKnown then
                    cacheDispelTypes(spellID, types.extra)
                end
            end
        end
    end
end

function Auras.GetDispelSpells(dispelType)
    if Auras.IsReadable(dispelType) and dispelType then
        return knownDispels[dispelType]
    end
end

function Auras.HasKnownPartyBuffs()
    return #knownPartyBuffs > 0
end

local function isPublicSpellAura(check, spellID)
    local ok, secret = pcall(check, spellID)
    return ok and Auras.IsReadable(secret) and secret == false
end

local function isMissingBuff(unit, buff, checkSecrecy)
    local alternate = buff.alternateAuraID
    if checkSecrecy and (not isPublicSpellAura(checkSecrecy, buff.auraID)
        or alternate and not isPublicSpellAura(checkSecrecy, alternate)) then
        return nil
    end

    -- Different ranks can use different aura IDs while sharing their localized name.
    if buff.auraName then
        local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, buff.auraName, Auras.Helpful)
        if not ok or not Auras.IsReadable(aura) then
            return nil
        end
        if aura ~= nil then
            return false
        end
    end
    if not buff.lookupByID then
        return true
    end

    local read = C_UnitAuras.GetUnitAuraBySpellID
    local ok, aura = pcall(read, unit, buff.auraID)
    if alternate and ok and Auras.IsReadable(aura) and aura == nil then
        ok, aura = pcall(read, unit, alternate)
    end
    if ok and Auras.IsReadable(aura) then
        return aura == nil
    end
end

function Auras.CanObserveMember(unit)
    local visible = UnitIsVisible and UnitIsVisible(unit)
    local dead = UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit)
    return Auras.IsReadable(visible) and visible and Auras.IsReadable(dead) and not dead
end

function Auras.CollectMissingPartyBuffs(unit, limit, result, dimmed, previous)
    if limit <= 0 or not Auras.CanObserveMember(unit) then
        return 0
    end
    -- The overall predicate describes typical results. Use the spell-specific check when available.
    local checkSecrecy = C_Secrets and C_Secrets.ShouldSpellAuraBeSecret
    local unavailable = not checkSecrecy and C_Secrets and C_Secrets.ShouldAurasBeSecret
        and C_Secrets.ShouldAurasBeSecret()

    local count = 0
    for _, buff in ipairs(knownPartyBuffs) do
        local missing
        if not unavailable then
            missing = isMissingBuff(unit, buff, checkSecrecy)
        end
        local remembered = missing == nil and previous and previous[buff.spellID]
        if missing or remembered then
            count = count + 1
            result[count] = buff
            dimmed[count] = remembered
            if count == limit then break end
        end
    end
    return count
end

function Auras.Collect(unit, filter, limit, result)
    local count, complete = 0, true
    if limit > 0 then
        local read = C_UnitAuras.GetAuraDataByIndex
        local index = 1
        while count < limit do
            local ok, aura = pcall(read, unit, index, filter)
            if not ok or not Auras.IsReadable(aura) then
                complete = false
                break
            end
            if not aura then break end
            -- SetTexture accepts secret texture handles without exposing their values to Lua.
            local icon = aura.icon
            if not Auras.IsReadable(icon) or icon then
                count = count + 1
                result[count] = aura
            end
            index = index + 1
        end
    end
    for index = count + 1, #result do
        result[index] = nil
    end
    return count, complete
end
