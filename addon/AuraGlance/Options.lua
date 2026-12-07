local _, addon = ...

local locale = GetLocale and GetLocale()
local spanish = locale == "esES" or locale == "esMX"
local definitions = {
    { "enabled", true, "Enable AuraGlance", "Activar AuraGlance" },
    { "partyBuffs", true, "Show party buffs", "Mostrar beneficios del grupo" },
    { "raidBuffs", true, "Show raid buffs", "Mostrar beneficios de la banda" },
    { "raidDispels", true, "Show dispellable raid debuffs", "Mostrar perjuicios disipables de la banda" },
    { "numericIndicator", false, "Indicator", "Indicador" },
}

function addon.InitializeOptions(database)
    database = type(database) == "table" and database or {}
    database.iconSize, database.spacing, database.maxBuffs, database.maxDebuffs = nil, nil, nil, nil
    for _, definition in ipairs(definitions) do
        local key, default = unpack(definition)
        if type(database[key]) ~= "boolean" then
            database[key] = default
        end
    end
    return database
end

function addon.RegisterOptions(database, refresh)
    if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnSetting
        and Settings.RegisterAddOnCategory and Settings.CreateCheckbox and Settings.VarType) then
        return
    end

    local category = Settings.RegisterVerticalLayoutCategory("AuraGlance")
    for _, definition in ipairs(definitions) do
        local key, default, english, spanishLabel = unpack(definition)
        local setting = Settings.RegisterAddOnSetting(category, "AuraGlance_" .. key,
            key, database, Settings.VarType.Boolean, spanish and spanishLabel or english, default)
        setting:SetValueChangedCallback(refresh)
        local tooltip
        if key == "numericIndicator" then
            tooltip = spanish and "Marcado: tiempo restante debajo del icono. Desmarcado: reloj dentro del icono."
                or "Checked: remaining time below the icon. Unchecked: clock inside the icon."
        end
        Settings.CreateCheckbox(category, setting, tooltip)
    end
    Settings.RegisterAddOnCategory(category)
end
