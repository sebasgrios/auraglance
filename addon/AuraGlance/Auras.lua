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

function Auras.IsReadable(value)
    return not issecretvalue or not issecretvalue(value)
end

function Auras.IsAvailable()
    return C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex) == "function"
end

local function canReadAuras()
    local restricted = C_Secrets and C_Secrets.ShouldAurasBeSecret
    return not (restricted and restricted())
end

function Auras.RefreshPartyBuffs()
    local isKnown = C_SpellBook and C_SpellBook.IsSpellKnown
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

function Auras.HasKnownPartyBuffs()
    return #knownPartyBuffs > 0
end

local function isMissingBuff(unit, buff, isSecret)
    local alternate = buff.alternateAuraID
    if isSecret and (isSecret(buff.auraID) or alternate and isSecret(alternate)) then
        return false
    end

    -- Different ranks can use different aura IDs while sharing their localized name.
    if buff.auraName then
        local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, buff.auraName, Auras.Helpful)
        if not ok or not Auras.IsReadable(aura) or aura ~= nil then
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
    return ok and Auras.IsReadable(aura) and aura == nil
end

function Auras.CollectMissingPartyBuffs(unit, limit, result)
    if limit <= 0 or not (UnitIsVisible and canReadAuras()) then
        return 0
    end
    local visible = UnitIsVisible(unit)
    local dead = UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit)
    if not Auras.IsReadable(visible) or not visible or not Auras.IsReadable(dead) or dead then
        return 0
    end

    local count = 0
    local isSecret = C_Secrets and C_Secrets.ShouldSpellAuraBeSecret
    for _, buff in ipairs(knownPartyBuffs) do
        if isMissingBuff(unit, buff, isSecret) then
            count = count + 1
            result[count] = buff
            if count == limit then break end
        end
    end
    return count
end

function Auras.Collect(unit, filter, limit, result, partyBuffs)
    local count, complete = 0, true
    if limit > 0 and (partyBuffs or canReadAuras()) then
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
            local readable = Auras.IsReadable(icon)
            if readable and icon or partyBuffs and not readable then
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
