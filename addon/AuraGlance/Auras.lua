local _, addon = ...

local Auras = {
    Helpful = "HELPFUL",
    PersonalDispels = "HARMFUL|RAID",
}
addon.Auras = Auras

function Auras.IsReadable(value)
    return not issecretvalue or not issecretvalue(value)
end

function Auras.IsAvailable()
    return C_UnitAuras and type(C_UnitAuras.GetAuraDataByIndex) == "function"
end

function Auras.Collect(unit, filter, limit, result)
    local count = 0
    local restricted = C_Secrets and C_Secrets.ShouldAurasBeSecret
    if limit > 0 and not (restricted and restricted()) then
        local read = C_UnitAuras.GetAuraDataByIndex
        local index = 1
        while count < limit do
            local ok, aura = pcall(read, unit, index, filter)
            if not ok or not Auras.IsReadable(aura) or not aura then
                break
            end
            if Auras.IsReadable(aura.icon) and aura.icon then
                count = count + 1
                result[count] = aura
            end
            index = index + 1
        end
    end
    for index = count + 1, #result do
        result[index] = nil
    end
    return count
end
