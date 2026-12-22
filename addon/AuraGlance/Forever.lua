local addonName, addon = ...
local Auras, View = addon.Auras, addon.View
local foreverProject = WOW_PROJECT_CAMELOT or 18

if WOW_PROJECT_ID ~= foreverProject or not Auras.IsAvailable()
    or not (C_Timer and C_Timer.After and hooksecurefunc) then
    return
end

local driver = CreateFrame("Frame")
local states, dirty, byUnit = {}, {}, {}
local visibleParty = {}
local database
local scheduled, discoverParty, discoverCompactParty, discoverRaid
local hookedParty, hookedCompact

local function getUnit(state)
    local frame = state.native
    if not database.enabled or not frame:IsVisible() then
        return nil
    end
    if EditModeManagerFrame and EditModeManagerFrame:IsEditModeActive() then
        return nil
    end

    local unit = state.kind == "raid" and frame.displayedUnit or frame.unit
    if not Auras.IsReadable(unit) or type(unit) ~= "string" then
        return nil
    end
    local isRaid = IsInRaid()
    local inParty = unit == "player" or unit:match("^party[1-4]$")
    if state.kind == "party" then
        if isRaid or not (IsInGroup() and inParty) then
            return nil
        end
    else
        local validMember = state.kind == "raid" and isRaid and unit:match("^raid%d+$")
            or state.kind == "compactParty" and not isRaid and IsInGroup() and inParty
        if not (validMember and (database.raidBuffs or database.raidDispels)) then
            return nil
        end
    end
    local exists = UnitExists(unit)
    if not Auras.IsReadable(exists) or not exists then
        return nil
    end
    return unit
end

local function bindUnit(state, unit)
    local previous = state.unit
    if previous == unit then
        return
    end
    if previous then
        byUnit[previous][state] = nil
    end
    state.unit = unit
    if unit then
        local bindings = byUnit[unit]
        if not bindings then
            bindings = {}
            byUnit[unit] = bindings
        end
        bindings[state] = true
    end
end

local requestFlush

local function queue(state)
    dirty[state] = true
    requestFlush()
end

local function requestPartyLayout()
    discoverParty = true
    requestFlush()
end

local function track(frame, kind)
    local state = states[frame]
    if not state then
        state = {
            native = frame, kind = kind, buffs = {}, debuffs = {}, slots = {}, blockers = {},
            missingBuffs = {},
            visibleBuffs = 0, visibleDebuffs = 0, visibleMissingBuffs = 0,
        }
        states[frame] = state
        frame:HookScript("OnShow", function()
            if kind == "party" then
                discoverParty = true
            end
            queue(state)
        end)
        frame:HookScript("OnHide", function()
            bindUnit(state, nil)
            View.Clear(state)
            if kind == "party" then
                requestPartyLayout()
            end
        end)
        if kind == "party" then
            frame:HookScript("OnSizeChanged", requestPartyLayout)
            for _, key in ipairs({ "ManaBar", "HealthBarContainer" }) do
                local bar = frame[key]
                if bar then
                    bar:HookScript("OnShow", requestPartyLayout)
                    bar:HookScript("OnHide", requestPartyLayout)
                    bar:HookScript("OnSizeChanged", requestPartyLayout)
                end
            end
        else
            frame:HookScript("OnSizeChanged", function() queue(state) end)
        end
    end
    queue(state)
    return state
end

local function trackCompact(frame)
    local state = states[frame]
    if state and state.unit and state.unit ~= getUnit(state) then
        bindUnit(state, nil)
        View.Clear(state)
    end
    local parent = frame:GetParent()
    local name = frame:GetName()
    if parent == CompactPartyFrame and parent then
        for _, member in ipairs(parent.memberUnitFrames or {}) do
            if frame == member then
                track(frame, "compactParty")
                break
            end
        end
    elseif parent and CompactRaidFrameContainer and (parent == CompactRaidFrameContainer
        or parent:GetParent() == CompactRaidFrameContainer) then
        local raidMember = name and name:match("^CompactRaidGroup%d+Member%d+$")
        if frame.frameType == "raid" or raidMember then
            track(frame, "raid")
        elseif states[frame] then
            queue(states[frame])
        end
    end
end

local function updatePartyFrames()
    if not (PartyFrame and PartyFrame.GetPartyMemberFrame) then
        return
    end
    local nextFrame, visibleCount = nil, 0
    for index = MAX_PARTY_MEMBERS or 4, 1, -1 do
        local frame = PartyFrame:GetPartyMemberFrame(index)
        if frame then
            local state = track(frame, "party")
            state.nextFrame = nextFrame
            if frame:IsVisible() then
                visibleCount = visibleCount + 1
                visibleParty[visibleCount] = state
                nextFrame = frame
            end
        end
    end
    for index = visibleCount + 1, #visibleParty do
        visibleParty[index] = nil
    end
    View.UpdatePartyStyle(visibleParty, database)
end

local function updateRaidFrames()
    if CompactRaidFrameContainer and CompactRaidFrameContainer.ApplyToFrames then
        CompactRaidFrameContainer:ApplyToFrames("normal", trackCompact)
    end
end

local function updateCompactPartyFrames()
    if CompactPartyFrame and CompactPartyFrame.memberUnitFrames then
        for _, frame in ipairs(CompactPartyFrame.memberUnitFrames) do
            track(frame, "compactParty")
        end
    end
end

local function flush()
    if discoverParty then
        discoverParty = false
        updatePartyFrames()
    end
    if discoverCompactParty then
        discoverCompactParty = false
        updateCompactPartyFrames()
    end
    if discoverRaid then
        discoverRaid = false
        updateRaidFrames()
    end

    for state in pairs(dirty) do
        dirty[state] = nil
        local unit = getUnit(state)
        bindUnit(state, unit)
        if unit and not state.root and not InCombatLockdown() then
            View.Attach(state)
        end
        local connected = unit and UnitIsConnected(unit)
        if state.root and Auras.IsReadable(connected) and connected then
            View.Render(state, unit, database)
        else
            View.Clear(state)
        end
    end
    scheduled = false
end

requestFlush = function()
    if not scheduled then
        scheduled = true
        C_Timer.After(0, flush)
    end
end

local function refreshAll()
    discoverParty = true
    for _, state in pairs(states) do
        dirty[state] = true
    end
    requestFlush()
end

local function invalidateSupport()
    for _, state in pairs(states) do
        View.InvalidateSupport(state)
    end
end

local function installHooks()
    if not hookedParty and PartyFrame and type(PartyFrame.Layout) == "function" then
        hooksecurefunc(PartyFrame, "Layout", function()
            discoverParty, discoverCompactParty = true, true
            requestFlush()
        end)
        hookedParty = true
    end
    if not hookedCompact and type(CompactUnitFrame_SetUnit) == "function" then
        hooksecurefunc("CompactUnitFrame_SetUnit", trackCompact)
        hookedCompact = true
    end
end

local function refreshUnit(unit)
    if not Auras.IsReadable(unit) then
        return
    end
    local bindings = byUnit[unit]
    if bindings then
        for state in pairs(bindings) do
            queue(state)
        end
    end
end

local function refreshSpellbook()
    Auras.RefreshSpellbook()
    invalidateSupport()
    refreshAll()
end

local function initialize()
    AuraGlanceDB = addon.InitializeOptions(AuraGlanceDB)
    database = AuraGlanceDB
    addon.RegisterOptions(database, refreshAll)
    Auras.RefreshSpellbook()
    installHooks()
    if EventRegistry then
        EventRegistry:RegisterCallback("EditMode.Enter", refreshAll, driver)
        EventRegistry:RegisterCallback("EditMode.Exit", refreshAll, driver)
    end

    driver:RegisterEvent("PLAYER_ENTERING_WORLD")
    driver:RegisterEvent("GROUP_ROSTER_UPDATE")
    driver:RegisterEvent("UNIT_AURA")
    driver:RegisterEvent("UNIT_NAME_UPDATE")
    driver:RegisterEvent("UNIT_CONNECTION")
    driver:RegisterEvent("UNIT_PHASE")
    driver:RegisterEvent("UNIT_IN_RANGE_UPDATE")
    driver:RegisterEvent("UNIT_FLAGS")
    driver:RegisterEvent("UNIT_PET")
    driver:RegisterEvent("SPELLS_CHANGED")
    driver:RegisterEvent("PLAYER_TALENT_UPDATE")
    driver:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
    driver:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
    driver:RegisterEvent("PLAYER_REGEN_DISABLED")
    driver:RegisterEvent("PLAYER_REGEN_ENABLED")
    driver:RegisterEvent("UI_SCALE_CHANGED")
    discoverParty, discoverCompactParty, discoverRaid = true, true, true
    requestFlush()
end

driver:SetScript("OnEvent", function(_, event, unit)
    if event == "ADDON_LOADED" then
        if unit == addonName then
            initialize()
        elseif database and (unit == "Blizzard_CompactRaidFrames" or unit == "Blizzard_UnitFrame") then
            installHooks()
            discoverParty, discoverCompactParty, discoverRaid = true, true, true
            requestFlush()
        end
    elseif event == "UNIT_AURA" or event == "UNIT_NAME_UPDATE" or event == "UNIT_CONNECTION"
        or event == "UNIT_PHASE" or event == "UNIT_IN_RANGE_UPDATE" or event == "UNIT_FLAGS" then
        refreshUnit(unit)
    elseif event == "UNIT_PET" then
        discoverParty = true
        if Auras.IsReadable(unit) and unit == "player" then
            refreshSpellbook()
        else
            requestFlush()
        end
    elseif event == "PLAYER_SPECIALIZATION_CHANGED" then
        if Auras.IsReadable(unit) and unit == "player" then
            refreshSpellbook()
        end
    elseif event == "SPELLS_CHANGED" or event == "PLAYER_TALENT_UPDATE" or event == "ACTIVE_TALENT_GROUP_CHANGED" then
        refreshSpellbook()
    else
        if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
            invalidateSupport()
            discoverParty, discoverCompactParty = true, true
        end
        if event == "PLAYER_ENTERING_WORLD" then
            Auras.RefreshSpellbook()
            installHooks()
            discoverRaid = true
        end
        refreshAll()
    end
end)
driver:RegisterEvent("ADDON_LOADED")
