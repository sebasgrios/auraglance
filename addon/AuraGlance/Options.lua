local _, addon = ...

local locale = GetLocale and GetLocale()
local spanish = locale == "esES" or locale == "esMX"
local definitions = {
    { "enabled", true, "Enable AuraGlance", "Activar AuraGlance" },
    { "partyBuffs", true, "Show party buffs", "Mostrar beneficios del grupo", "party" },
    { "raidBuffs", true, "Show raid buffs", "Mostrar beneficios de la banda", "raid" },
    { "raidDispels", true, "Show dispellable raid debuffs", "Mostrar perjuicios disipables de la banda", "raid" },
    { "numericIndicator", false, "Remaining time", "Tiempo restante", "party" },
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
        and Settings.RegisterVerticalLayoutSubcategory and Settings.RegisterAddOnCategory and Settings.CreateCheckbox and Settings.VarType) then
        return
    end

    local category = Settings.RegisterVerticalLayoutCategory("AuraGlance")
    local categories = {
        party = Settings.RegisterVerticalLayoutSubcategory(category, spanish and "Grupo" or "Party"),
        raid = Settings.RegisterVerticalLayoutSubcategory(category, spanish and "Banda" or "Raid"),
    }
    for _, definition in ipairs(definitions) do
        local key, default, english, spanishLabel, group = unpack(definition)
        local panel = categories[group] or category
        local setting = Settings.RegisterAddOnSetting(panel, "AuraGlance_" .. key,
            key, database, Settings.VarType.Boolean, spanish and spanishLabel or english, default)
        setting:SetValueChangedCallback(refresh)
        local tooltip
        if key == "numericIndicator" then
            tooltip = spanish and "Muestra el tiempo restante debajo de los iconos de grupo o dentro si falta espacio. Desmarca la opción para usar un reloj circular."
                or "Show remaining time below party aura icons or inside them in tight layouts. Clear the option to use a circular cooldown."
        end
        Settings.CreateCheckbox(panel, setting, tooltip)
    end
    Settings.RegisterAddOnCategory(category)
end
