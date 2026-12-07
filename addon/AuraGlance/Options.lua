local _, addon = ...

local spanish = GetLocale and (GetLocale() == "esES" or GetLocale() == "esMX")

local definitions = {
    { "enabled", "Enable AuraGlance", true },
    { "partyBuffs", "Show party buffs", true },
    { "raidBuffs", "Show raid buffs", true },
    { "raidDispels", "Show dispellable raid debuffs", true },
    { "numericIndicator", "Indicador", false },
    { "iconSize", "Icon size", 13, 8, 24 },
    { "spacing", "Icon spacing", 1, 0, 5 },
    { "maxBuffs", "Maximum visible buffs", 8, 1, 16 },
    { "maxDebuffs", "Maximum visible debuffs", 4, 1, 8 },
}

function addon.InitializeOptions(database)
    database = type(database) == "table" and database or {}
    for _, definition in ipairs(definitions) do
        local key, default, minimum, maximum = definition[1], definition[3], definition[4], definition[5]
        local value = database[key]
        if type(value) ~= type(default) or value ~= value then
            value = default
        elseif minimum then
            value = math.max(minimum, math.min(maximum, math.floor(value + 0.5)))
        end
        database[key] = value
    end
    return database
end

function addon.RegisterOptions(database, refresh)
    if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnSetting
        and Settings.RegisterAddOnCategory and Settings.CreateCheckbox and Settings.CreateSlider
        and Settings.CreateSliderOptions and Settings.VarType) then
        return
    end

    local category = Settings.RegisterVerticalLayoutCategory("AuraGlance")
    local settings = {}
    local resetting = false
    local function onChanged()
        if not resetting then
            refresh()
        end
    end
    for _, definition in ipairs(definitions) do
        local key, label, default, minimum, maximum = unpack(definition)
        local variableType = minimum and Settings.VarType.Number or Settings.VarType.Boolean
        local setting = Settings.RegisterAddOnSetting(category, "AuraGlance_" .. key,
            key, database, variableType, label, default)
        setting:SetValueChangedCallback(onChanged)
        settings[#settings + 1] = setting

        if minimum then
            local slider = Settings.CreateSliderOptions(minimum, maximum, 1)
            slider:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
            Settings.CreateSlider(category, setting, slider)
        else
            local tooltip
            if key == "numericIndicator" then
                tooltip = spanish and "Marcado: tiempo restante debajo del icono. Desmarcado: reloj dentro del icono."
                    or "Checked: remaining time below the icon. Unchecked: clock inside the icon."
            end
            Settings.CreateCheckbox(category, setting, tooltip)
        end
    end

    if CreateSettingsButtonInitializer and Settings.RegisterInitializer then
        local initializer = CreateSettingsButtonInitializer("", RESET_TO_DEFAULT or "Restore Defaults", function()
            resetting = true
            for index, setting in ipairs(settings) do
                setting:SetValue(definitions[index][3])
            end
            resetting = false
            refresh()
        end, nil, false)
        Settings.RegisterInitializer(category, initializer)
    end
    Settings.RegisterAddOnCategory(category)
end
