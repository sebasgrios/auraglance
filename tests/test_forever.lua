local timers, created, reads = {}, {}, {}
local grouped, raid, combat, editing, restricted = false, false, false, false, false
local now, ticker = 50
local gameLocale = "esES"
local knownDispels = { Poison = true }
local knownSpells, knownPetSpells, invisibleUnits, secretSpells = {}, {}, {}, {}
local spellRange, spellOverrides, rangeReads = {}, {}, {}
local spellbookReads = 0
local unavailable, auras, connected = {}, {}, {}
local memberGuids = {}
local calls = { checks = 0, sliders = 0 }
local secret = {}

local frame = {}
frame.__index = frame

function frame:SetScript(name, callback) self.scripts[name] = callback end
function frame:HookScript(name, callback)
    assert(not self.scripts[name], "fixture expects at most one script per event")
    self.scripts[name] = callback
end
function frame:RegisterEvent(event) self.events[event] = true end
function frame:SetAllPoints(target) self.allPoints = target end
function frame:SetFrameLevel(level) self.level = level end
function frame:GetFrameLevel() return self.level end
function frame:SetAlpha(alpha) self.alpha = alpha end
function frame:GetParent() return self.parent end
function frame:GetName() return self.nameString end
function frame:GetRect() return unpack(self.rect) end
function frame:GetTop() return self.rect[2] + self.rect[4] end
function frame:GetHeight() return self.rect[4] end
function frame:GetWidth() return self.rect[3] end
function frame:GetLeft() return self.rect[1] end
function frame:GetBottom() return self.rect[2] end
function frame:GetEffectiveScale() return self.scale or 1 end
function frame:GetStringWidth() return self.stringWidth end
function frame:GetJustifyH() return self.justify end
function frame:SetMouseClickEnabled(enabled) self.clicks = enabled end
function frame:SetMouseMotionEnabled(enabled) self.motion = enabled end
function frame:SetReverse(reverse) self.reverse = reverse end
function frame:SetHideCountdownNumbers(hidden) self.hideNumbers = hidden end
function frame:GetFont() return "native-font", 10, "" end
function frame:SetFont(face, size, flags) self.font = { face, size, flags } end
function frame:SetTextColor(...) self.textColor = { ... } end
function frame:Clear() self.cooldownArgs = nil end
function frame:SetCooldown(...) self.cooldownArgs = { ... } end
function frame:SetVertexColor(...) self.color = { ... } end
function frame:SetTexCoord(...) self.texCoord = { ... } end
function frame:SetText(text) self.text = text end
function frame:SetTexture(texture) self.art = texture end
function frame:SetSize(width, height) self.rect[3], self.rect[4] = width, height end
function frame:SetPoint(...) self.point = { ... } end
function frame:ClearAllPoints() self.point = nil end
function frame:IsVisible()
    return self.visible and (not self.parent or self.parent:IsVisible())
end
function frame:SetVisibility(visible)
    if self.visible == visible then
        return
    end
    self.visible = visible
    local callback = self.scripts[visible and "OnShow" or "OnHide"]
    if callback then
        callback(self)
    end
end
function frame:Show() self:SetVisibility(true) end
function frame:Hide() self:SetVisibility(false) end

function CreateFrame(kind, name, parent, template)
    local object = setmetatable({
        kind = kind, template = template, parent = parent, nameString = name, rect = { 0, 0, 96, 36 },
        visible = true, scripts = {}, events = {}, children = {}, level = 1,
    }, frame)
    if parent then
        parent.children[#parent.children + 1] = object
    end
    created[#created + 1] = object
    return object
end
function frame:CreateTexture() return CreateFrame("Texture", nil, self) end
function frame:CreateFontString(name, _, template) return CreateFrame("FontString", name, self, template) end
function frame:CreateAnimationGroup()
    local group = { playing = false }
    function group:SetLooping(mode) self.looping = mode end
    function group:IsPlaying() return self.playing end
    function group:Play() self.playing = true end
    function group:Stop() self.playing = false end
    function group:CreateAnimation(kind)
        assert(kind == "Alpha")
        return { SetFromAlpha = function() end, SetToAlpha = function() end, SetDuration = function() end }
    end
    return group
end
GameFontNormalSmall = { GetFont = function() return "native-font", 10 end }
NORMAL_FONT_COLOR = { r = 1, g = 0.82, b = 0 }
HIGHLIGHT_FONT_COLOR = { r = 1, g = 1, b = 1 }
BUFF_DURATION_WARNING_TIME = 30
HOUR_ONELETTER_ABBR, MINUTE_ONELETTER_ABBR, SECOND_ONELETTER_ABBR = "%d h", "%d m", "%d s"

function issecretvalue(value) return value == secret end
function hasanysecretvalues(...)
    for index = 1, select("#", ...) do
        if select(index, ...) == secret then return true end
    end
    return false
end
function InCombatLockdown() return combat end
function IsInGroup() return grouped end
function IsInRaid() return raid end
function UnitExists(unit) return auras[unit] ~= nil end
function UnitGUID(unit) return memberGuids[unit] or unit end
function UnitIsConnected(unit) return connected[unit] ~= false end
function UnitIsVisible(unit) return not invisibleUnits[unit] end
function UnitPower() return 0 end

WOW_PROJECT_ID, WOW_PROJECT_CAMELOT = 18, 18
function GetTime() return now end
function GetLocale() return gameLocale end
C_Timer = {
    After = function(_, callback) timers[#timers + 1] = callback end,
    NewTicker = function(_, callback)
        assert(not ticker, "only one duration ticker should be active")
        ticker = { tick = callback, Cancel = function() ticker = nil end }
        return ticker
    end,
}
C_Secrets = {
    ShouldAurasBeSecret = function() return restricted end,
    ShouldSpellAuraBeSecret = function(spellID) return secretSpells[spellID] == true end,
}
Enum = { SpellBookSpellBank = { Player = 0, Pet = 1 } }
C_SpellBook = {
    IsSpellKnown = function(spellID, bank)
        spellbookReads = spellbookReads + 1
        local spells = bank == Enum.SpellBookSpellBank.Pet and knownPetSpells or knownSpells
        return spells[spellID] == true
    end,
}
C_Spell = {
    GetOverrideSpell = function(spellID) return spellOverrides[spellID] or spellID end,
    GetSpellTexture = function(spellID) return 10000 + spellID end,
    GetSpellName = function(spellID)
        if spellID == 381748 then return "Bendición del Bronce" end
        if spellID == 1459 or spellID == 432778 then return "Intelecto Arcano" end
    end,
    IsSpellInRange = function(spellID, unit)
        rangeReads[#rangeReads + 1] = { spellID, unit }
        local ranges = spellRange[spellID]
        local result = ranges and ranges[unit]
        if result == "denied" then error("spell range unavailable") end
        return result
    end,
}
EditModeManagerFrame = { IsEditModeActive = function() return editing end }
C_UnitAuras = {
    GetUnitAuraBySpellID = function(unit, spellID)
        reads[#reads + 1] = { unit, spellID }
        if unavailable[unit] then error("aura access denied") end
        for _, aura in ipairs(auras[unit].buffs or {}) do
            if aura.spellID == spellID then return aura end
        end
    end,
    GetAuraDataBySpellName = function(unit, name, filter)
        assert(filter == "HELPFUL")
        reads[#reads + 1] = { unit, name }
        if unavailable[unit] then error("aura access denied") end
        for _, aura in ipairs(auras[unit].buffs or {}) do
            if aura.name == name then return aura end
        end
    end,
    GetAuraDataByIndex = function(unit, index, filter)
        reads[#reads + 1] = { unit, filter }
        if unavailable[unit] then
            error("aura access denied")
        end
        local data = auras[unit]
        if filter == "HELPFUL" then
            return data.buffs and data.buffs[index]
        end
        assert(filter == "HARMFUL|RAID")
        local count = 0
        for _, aura in ipairs(data.debuffs or {}) do
            if knownDispels[aura.dispelName] then
                count = count + 1
                if count == index then
                    return aura
                end
            end
        end
    end,
}
function hooksecurefunc(object, key, callback)
    if type(object) == "string" then
        object, key, callback = _G, object, key
    end
    local original = assert(object[key])
    object[key] = function(...)
        original(...)
        callback(...)
    end
end

GameTooltip = {}
function GameTooltip:IsOwned(owner) return self.owner == owner end
function GameTooltip:SetOwner(owner) self.owner = owner end
function GameTooltip:Hide() self.owner = nil end
function GameTooltip:SetUnitBuffByAuraInstanceID(unit, id, filter) self.aura = { unit, id, filter } end
GameTooltip.SetUnitDebuffByAuraInstanceID = GameTooltip.SetUnitBuffByAuraInstanceID
function GameTooltip:SetSpellByID(spellID) self.spellID = spellID end

local function nativeAuraFrame(scale, padding)
    local native = CreateFrame("Frame")
    native.AuraContainer = CreateFrame("Frame", nil, native)
    native.AuraContainer.iconPadding = padding
    local button = CreateFrame("Frame", nil, native.AuraContainer)
    button.Icon = button:CreateTexture()
    button.Icon.rect, button.Icon.scale = { 0, 0, 30, 30 }, scale
    native.auraFrames = { button }
    return native
end

BuffFrame = nativeAuraFrame(1, 16)
DebuffFrame = nativeAuraFrame(0.9, 18)

local controls = {}
Settings = {
    VarType = { Number = "number", Boolean = "boolean" },
    RegisterVerticalLayoutCategory = function(title) return title end,
    RegisterAddOnCategory = function(category) calls.category = category end,
    RegisterVerticalLayoutSubcategory = function(parent, title)
        assert(parent == "AuraGlance")
        return title
    end,
    RegisterAddOnSetting = function(category, _, key, db, _, label)
        local setting = {
            label = label, category = category,
            SetValueChangedCallback = function(self, callback) self.callback = callback end,
            SetValue = function(self, value) db[key] = value; self.callback() end,
        }
        controls[key] = setting
        return setting
    end,
    CreateCheckbox = function() calls.checks = calls.checks + 1 end,
}

UIParent = CreateFrame("Frame", "UIParent")
UIParent.rect = { 0, 0, 900, 600 }
PartyFrame = CreateFrame("Frame", "PartyFrame", UIParent)
local standardParty = {}
function PartyFrame:GetPartyMemberFrame(index) return standardParty[index] end
function PartyFrame:Layout() end
PartyFrame.spacing = 10
local first = CreateFrame("Button", "PartyFirst", PartyFrame)
local second = CreateFrame("Button", "PartySecond", PartyFrame)
first.rect, first.unit = { 20, 200, 120, 53 }, "party1"
second.rect, second.unit = { 20, 137, 120, 53 }, "party2"
standardParty[1], standardParty[2] = first, second

CompactRaidFrameContainer = CreateFrame("Frame", "CompactRaidFrameContainer")
local raidOne = CreateFrame("Button", "CompactRaidFrame1", CompactRaidFrameContainer)
local raidTwo = CreateFrame("Button", "CompactRaidFrame2", CompactRaidFrameContainer)
local group = CreateFrame("Frame", "CompactRaidGroup1", CompactRaidFrameContainer)
local raidThree = CreateFrame("Button", "CompactRaidGroup1Member1", group)
local pet = CreateFrame("Button", "CompactRaidFrame3", CompactRaidFrameContainer)
raidOne.rect, raidTwo.rect = { 0, 0, 112, 80 }, { 0, 0, 96, 45 }
raidOne.frameType, raidTwo.frameType, pet.frameType = "raid", "raid", "pet"
function CompactRaidFrameContainer:ApplyToFrames(_, callback)
    callback(raidOne)
    callback(raidTwo)
    callback(raidThree)
    callback(pet)
end
function CompactUnitFrame_SetUnit(target, unit)
    target.unit, target.displayedUnit = unit, unit
end
CompactUnitFrame_SetUnit(raidOne, "raid1")
CompactUnitFrame_SetUnit(raidTwo, "raid2")
CompactUnitFrame_SetUnit(raidThree, "raid3")
CompactUnitFrame_SetUnit(pet, "raidpet1")
CompactPartyFrame = CreateFrame("Frame", "CompactPartyFrame", PartyFrame)
local compact = CreateFrame("Button", "CompactPartyFrameMember1", CompactPartyFrame)
CompactPartyFrame.memberUnitFrames = { compact }
CompactUnitFrame_SetUnit(compact, "player")
local lateCompactPartyFrame = CompactPartyFrame
lateCompactPartyFrame:Hide()
CompactPartyFrame = nil

local function aura(id, dispel)
    return { auraInstanceID = id, icon = id + 100, applications = 2, expirationTime = 90,
        duration = 30, timeMod = 1, dispelName = dispel }
end
local function buffList(count)
    local list = {}
    for index = 1, count do list[index] = aura(index) end
    return list
end

local function flush()
    while #timers > 0 do table.remove(timers, 1)() end
end
local addon = {}
for _, name in ipairs({ "Auras", "Options", "View", "Forever" }) do
    assert(loadfile("addon/AuraGlance/" .. name .. ".lua"))("AuraGlance", addon)
end
local driver = created[#created]
local function fire(event, ...)
    assert(driver.events[event], event .. " was not registered")
    driver.scripts.OnEvent(driver, event, ...)
end
local function icons(native, harmful, missing)
    local result = {}
    for _, root in ipairs(native.children) do
        if root.allPoints == native then
            for _, icon in ipairs(root.children) do
                if icon:IsVisible() and icon.harmful == harmful and (icon.spellID ~= nil) == (missing == true) then
                    result[#result + 1] = icon
                end
            end
        end
    end
    return result
end
local function assertAllReads(unit, atLeastOne)
    if atLeastOne then assert(#reads > 0) end
    for _, read in ipairs(reads) do assert(read[1] == unit, "unexpected read: " .. read[1]) end
end

AuraGlanceDB = { iconSize = 100, spacing = "broken" }
fire("ADDON_LOADED", "AuraGlance")
fire("PLAYER_ENTERING_WORLD")
flush()
assert(#reads == 0)
assert(AuraGlanceDB.iconSize == nil and AuraGlanceDB.spacing == nil)
assert(calls.category == "AuraGlance" and calls.checks == 5 and calls.sliders == 0)
assert(controls.enabled.label == "Activar AuraGlance" and controls.raidBuffs.label == "Mostrar beneficios faltantes de la banda")
assert(addon.InitializeOptions({ raidBuffs = false, raidDispels = false }).raidBuffs == false)
assert(addon.InitializeOptions({ raidBuffs = false, raidDispels = false }).raidDispels == false)

-- Default party gap, native text/countdown and hover without mouse clicks.
grouped = true
auras.party1 = { buffs = buffList(12) }
auras.party1.buffs[1].applications, auras.party1.buffs[2].applications = 20, 3
auras.party2 = { buffs = { aura(9) } }
fire("GROUP_ROSTER_UPDATE")
flush()
local firstIcons = icons(first, false)
assert(#firstIcons == 6 and #icons(second, false) == 1)
local firstIcon = firstIcons[1]
assert(firstIcon:GetWidth() == 16 and firstIcon:GetHeight() == 16)
assert(firstIcons[2].point[4] - firstIcon.point[4] == 19)
assert(firstIcon.point[1] == "TOPLEFT" and firstIcon.point[4] == 130 and firstIcon.point[5] == -10)
assert(firstIcon.count.text == 20 and firstIcons[2].count.text == 3)
assert(firstIcon.count.font[2] == 8 and firstIcons[2].count.font[2] == 8)
assert(firstIcon.cooldown.cooldownArgs[1] == 60)
assert(firstIcon.motion and not firstIcon.clicks)
assert(firstIcon.cooldown.hideNumbers and not firstIcon.durationLabel)
assert(controls.numericIndicator.label == "Tiempo restante" and AuraGlanceDB.numericIndicator == false)
assert(controls.enabled.category == "AuraGlance")
assert(controls.numericIndicator.category == "Grupo" and controls.partyBuffs.category == "Grupo")
assert(controls.raidBuffs.category == "Banda" and controls.raidDispels.category == "Banda")
auras.party1.buffs[1].expirationTime = now + 61
auras.party1.buffs[2].expirationTime = now + 3600
auras.party1.buffs[3].expirationTime = now + 7200
controls.numericIndicator:SetValue(true)
flush()
local numericIcons = icons(first, false)
assert(numericIcons[2].point[4] - numericIcons[1].point[4] == 19)
assert(#numericIcons > 0 and not firstIcon.cooldown:IsVisible())
local label = firstIcon.durationLabel
assert(label:IsVisible() and label.text:match(" m$") and label.textColor[2] == 0.82)
assert(label.template == "GameFontNormalSmall" and label.font[2] == 6)
assert(label.point[1] == "TOP" and label.point[2] == firstIcon and label.point[3] == "BOTTOM")
assert(label.point[4] == 0 and label.point[5] == 0)
assert(numericIcons[2].durationLabel.text == "60 m" and numericIcons[3].durationLabel.text == "2 h")
assert(firstIcon.point[4] == first:GetWidth() + PartyFrame.spacing)
reads = {}
for elapsed = 1, 60 do
    now = 50 + elapsed
    ticker.tick()
    assert(label.text == string.format("%d s", 61 - elapsed))
    assert(label.textColor[1] == 1 and label.textColor[2] == 1 and label.textColor[3] == 1)
end
now = 111
ticker.tick()
assert(not label:IsVisible() and #reads == 0)
now = 50
auras.party1.buffs[1].expirationTime = 90
controls.numericIndicator:SetValue(false)
flush()
assert(not ticker and not label:IsVisible() and firstIcon.cooldown:IsVisible())
assert(#icons(first, false) == #numericIcons and icons(first, false)[2].point[4] - firstIcon.point[4] == 19)
firstIcon.scripts.OnEnter(firstIcon)
assert(GameTooltip.aura[1] == "party1" and GameTooltip.aura[2] == 1)

reads = {}
auras.party1.buffs[1].applications = 4
fire("UNIT_AURA", "party1")
fire("UNIT_AURA", "party1")
assert(#timers == 1)
flush()
assertAllReads("party1", true)
assert(#reads == 7 and reads[7][2] == "HARMFUL|RAID")
assert(icons(first, false)[1] == firstIcon and firstIcon.count.text == 4)

auras.party1.buffs = { { auraInstanceID = 8, icon = 108, duration = secret, applications = secret } }
fire("UNIT_AURA", "party1")
flush()
assert(#icons(first, false) == 1 and not GameTooltip.owner)
assert(firstIcon.count.text == "" and not firstIcon.cooldown.cooldownArgs)

auras.party2 = nil
second:Hide()
fire("GROUP_ROSTER_UPDATE")
flush()
assert(firstIcon:GetHeight() == 16 and #icons(second, false) == 0)
assert(firstIcon.point[4] == 44 and firstIcon.point[5] == -58)
first.AuraFrameContainer = CreateFrame("Frame", nil, first)
first.AuraFrameContainer.rect = { 72, 210, 0, 0 }
first.ManaBar = CreateFrame("Frame", nil, first)
first.ManaBar.rect = { 66, 207, 72, 8 }
first.HealthBarContainer = CreateFrame("Frame", nil, first)
first.HealthBarContainer.rect = { 69, 220, 70, 10 }
PartyFrame:Layout()
flush()
assert(firstIcon.point[4] == 46 and firstIcon.point[5] == -51)
first.ManaBar:Hide()
PartyFrame:Layout()
flush()
assert(firstIcon.point[4] == 49 and firstIcon.point[5] == -38)
first.ManaBar:Show()
auras.party1.buffs = buffList(8)
controls.numericIndicator:SetValue(true)
flush()
local belowIcons = icons(first, false)
assert(#belowIcons == 6 and belowIcons[1].point[4] == 46 and belowIcons[1].point[5] == -51)
assert(belowIcons[6].point[4] == 141 and belowIcons[6].point[4] > first:GetWidth())
controls.numericIndicator:SetValue(false)
auras.party1.buffs = { aura(8) }
flush()
second:Show()
auras.party2 = { buffs = { aura(9) } }
first.scale, second.scale = 0.8, 0.8
first.ManaBar.scale, first.HealthBarContainer.scale = 0.8, 0.8
fire("UI_SCALE_CHANGED")
flush()
assert(firstIcon.point[4] == first:GetWidth() + PartyFrame.spacing and firstIcon:GetHeight() == 16)
assert(#icons(second, false) == 1)
PartyFrame.spacing = 26
second.rect[2] = first:GetBottom() - PartyFrame.spacing - second:GetHeight()
PartyFrame:Layout()
flush()
assert(firstIcon.point[4] == 46 and firstIcon.point[5] == -51 and firstIcon:GetHeight() == 16)

-- Preserve the row below every member with the same size and spacing in both indicator modes.
PartyFrame.spacing = 10
for index = 3, 4 do
    local member = CreateFrame("Button", nil, PartyFrame)
    member.unit, member.scale = "party" .. index, first.scale
    standardParty[index] = member
end
for index, member in ipairs(standardParty) do
    member.rect = { 20, 300 - (index - 1) * 63, 120, 53 }
    member.ManaBar = member.ManaBar or CreateFrame("StatusBar", nil, member)
    member.ManaBar.rect, member.ManaBar.scale = { 64, member:GetTop() - 38, 74, 7 }, member.scale
    member.Texture = CreateFrame("Texture", nil, member)
    member.Texture.rect, member.Texture.scale = { 20, member:GetBottom(), 120, 51 }, member.scale
    auras[member.unit] = { buffs = { aura(index), aura(index + 10) } }
end
for _, numeric in ipairs({ false, true }) do
    controls.numericIndicator:SetValue(numeric)
    PartyFrame:Layout()
    flush()
    local firstRow = icons(first, false)
    local iconSize = firstRow[1]:GetHeight()
    local pitch = firstRow[2].point[4] - firstRow[1].point[4]
    local barGap = first.ManaBar:GetBottom() - (first:GetTop() + firstRow[1].point[5])
    assert(iconSize == 16 and barGap == 5 and pitch - iconSize == 3, "consistent party buff dimensions")
    for index, member in ipairs(standardParty) do
        local row = icons(member, false)
        local icon = assert(row[1], "missing buff for " .. member.unit)
        assert(icon.point[4] == member.ManaBar:GetLeft() - member:GetLeft(), "buff beside " .. member.unit)
        local top = member:GetTop() + icon.point[5]
        assert(icon:GetHeight() == iconSize, "different buff size for " .. member.unit)
        assert(row[2].point[4] - icon.point[4] == pitch, "different icon spacing for " .. member.unit)
        assert(member.ManaBar:GetBottom() - top == barGap, "different gap below the bars for " .. member.unit)
        local nextMember = standardParty[index + 1]
        if nextMember then
            assert(top - icon:GetHeight() >= nextMember:GetTop())
            if numeric then assert(top - icon:GetHeight() - 6 >= nextMember.Texture:GetTop()) end
        end
        if numeric then
            assert(icon.durationLabel:IsVisible() and icon.durationLabel.point[3] == "BOTTOM")
        end
    end
end

-- Combat art can take up part of the padding that would otherwise fit the timer text.
second.Flash = CreateFrame("Texture", nil, second)
second.Flash.rect, second.Flash.scale = { 20, second:GetBottom(), 120, 52 }, second.scale
reads = {}
fire("UNIT_AURA", "party1")
flush()
assertAllReads("party1", true)
local firstTop = first:GetTop() + firstIcon.point[5]
assert(first.ManaBar:GetBottom() - firstTop == 4)
assert(firstTop - firstIcon:GetHeight() - 6 == second.Flash:GetTop())
assert(firstIcon.durationLabel.point[3] == "BOTTOM")
second.Flash:Hide()

-- A member with a different scale still uses the same visual size and row spacing.
local last = standardParty[4]
local function rescale(region, scale)
    local ratio = region:GetEffectiveScale() / scale
    for index = 1, 4 do
        region.rect[index] = region.rect[index] * ratio
    end
    region.scale = scale
end
rescale(last, 0.7)
rescale(last.ManaBar, 0.7)
rescale(last.Texture, 0.7)
last.scripts.OnSizeChanged(last)
flush()
local upperRow, lowerRow = icons(first, false), icons(last, false)
assert(lowerRow[1]:GetHeight() == 16)
assert(upperRow[1].count.font[2] == upperRow[1]:GetHeight() / 2 and lowerRow[1].count.font[2] == 8)
assert(math.abs(upperRow[1]:GetHeight() * first.scale - lowerRow[1]:GetHeight() * last.scale) < 0.001)
local upperPitch = (upperRow[2].point[4] - upperRow[1].point[4]) * first.scale
local lowerPitch = (lowerRow[2].point[4] - lowerRow[1].point[4]) * last.scale
assert(math.abs(upperPitch - lowerPitch) < 0.001)
local upperGap = (first.ManaBar:GetBottom() - (first:GetTop() + upperRow[1].point[5])) * first.scale
local lowerGap = (last.ManaBar:GetBottom() - (last:GetTop() + lowerRow[1].point[5])) * last.scale
assert(math.abs(upperGap - lowerGap) < 0.001)
first:Hide()
second:Hide()
standardParty[3]:Hide()
flush()
assert(icons(last, false)[1] == lowerRow[1] and lowerRow[1].durationLabel.point[3] == "BOTTOM")
first:Show()
second:Show()
last:Hide()

-- Combat keeps the live party row, including textures the game can render without exposing to Lua.
controls.numericIndicator:SetValue(false)
combat, restricted = true, true
fire("PLAYER_REGEN_DISABLED")
flush()
assert(icons(first, false)[1] == firstIcon and not firstIcon.retained)
local combatBuff = aura(50)
auras.party1.buffs = { combatBuff, { icon = secret, auraInstanceID = secret, duration = secret } }
reads = {}
fire("UNIT_AURA", "party1")
flush()
assertAllReads("party1", true)
assert(firstIcon.auraID == 50 and icons(first, false)[2].texture.art == secret)
assert(not icons(first, false)[2].cooldown:IsVisible())

-- If the entire read fails, dim the last row only for the same observable member.
unavailable.party1 = true
fire("UNIT_AURA", "party1")
flush()
assert(icons(first, false)[1] == firstIcon and firstIcon.alpha < 1 and not firstIcon.auraID)
unavailable.party1 = nil
fire("UNIT_AURA", "party1")
flush()
assert(firstIcon.alpha == 1 and firstIcon.auraID == 50)
unavailable.party1, memberGuids.party1 = true, "different member"
fire("GROUP_ROSTER_UPDATE")
flush()
assert(#icons(first, false) == 0)
unavailable.party1, memberGuids.party1 = nil, nil
auras.party1.buffs = { combatBuff }
fire("UNIT_AURA", "party1")
flush()
assert(icons(first, false)[1] == firstIcon and firstIcon.alpha == 1)
auras.party1.buffs = {}
fire("UNIT_AURA", "party1")
flush()
assert(#icons(first, false) == 0)
combat, restricted = false, false
fire("PLAYER_REGEN_ENABLED")
flush()

-- Standard portrait frames use native icons in separate red and purple rows.
controls.numericIndicator:SetValue(false)
first.Name = CreateFrame("FontString", nil, first)
first.Name.rect, first.Name.scale = { first:GetLeft() + 48, first:GetTop() - 19, 55, 12 }, first.scale
knownSpells[1459], knownDispels = true, { Curse = true }
knownSpells[475], knownSpells[365585] = true, true
local intellect = aura(41)
intellect.spellID, intellect.name, intellect.sourceUnit = 10157, "Intelecto Arcano", "party4"
spellRange[1459] = { party1 = true }
spellRange[475], spellRange[365585] = { party1 = false }, { party1 = true }
auras.party1.buffs = { aura(1) }
auras.party1.debuffs = { aura(42, "Curse"), aura(43, "Poison") }
auras.party2.buffs = { intellect }
fire("SPELLS_CHANGED")
flush()
local missingBuff = assert(icons(first, false, true)[1])
local partyDispel = assert(icons(first, true)[1])
local activeBuff = assert(icons(first, false)[1])
assert(missingBuff:GetWidth() == activeBuff:GetWidth() and missingBuff:GetHeight() == activeBuff:GetHeight())
assert(partyDispel:GetWidth() == activeBuff:GetWidth() and partyDispel:GetHeight() == activeBuff:GetHeight())
assert(first:GetTop() + missingBuff.point[5] == first.Name:GetTop() + 2)
assert(first:GetTop() + partyDispel.point[5] - partyDispel:GetHeight() == first.ManaBar:GetBottom() - 1)
assert(#icons(first, true) == 1 and partyDispel.auraID == 42)
assert(#icons(first, false) == 1 and #icons(second, false, true) == 0)
assert(missingBuff.spellID == 1459 and missingBuff.texture.art == 11459)
assert(missingBuff.border.art == partyDispel.border.art and missingBuff.border.color[1] > missingBuff.border.color[3])
assert(partyDispel.border.color[3] > partyDispel.border.color[1])
assert(missingBuff.point[1] == "TOPLEFT" and partyDispel.point[1] == "TOPLEFT")
assert(missingBuff.point[4] == partyDispel.point[4] and missingBuff.point[4] > first:GetWidth())
assert(missingBuff.point[5] > partyDispel.point[5] + partyDispel:GetHeight())
assert(not missingBuff.clicks and not partyDispel.clicks)
assert(missingBuff.rangePulse:IsPlaying() and missingBuff.rangePulse.looping == "BOUNCE")
assert(not partyDispel.rangePulse)
do
    reads, rangeReads = {}, {}
    local before = spellbookReads
    spellRange[475].party1 = true
    ticker.tick()
    assert(partyDispel.rangePulse:IsPlaying() and UnitPower("player") == 0)
    assert(#reads == 0 and spellbookReads == before and #rangeReads == 2)
    for _, check in ipairs(rangeReads) do
        assert(check[2] == "party1" and (check[1] == 475 or check[1] == 1459))
    end
    partyDispel.scripts.OnEnter(partyDispel)
    assert(GameTooltip:IsOwned(partyDispel) and GameTooltip.aura[2] == 42)
    partyDispel.scripts.OnLeave(partyDispel)
    for _, unavailableRange in ipairs({ false, secret, "denied" }) do
        spellRange[475].party1 = unavailableRange
        ticker.tick()
        assert(not partyDispel.rangePulse:IsPlaying())
    end
    spellRange[475].party1 = nil
    ticker.tick()
    assert(not partyDispel.rangePulse:IsPlaying())
    auras.party1.debuffs[1].dispelName, knownDispels[secret] = secret, true
    spellRange[475].party1 = true
    fire("UNIT_AURA", "party1")
    flush()
    assert(icons(first, true)[1] == partyDispel and not partyDispel.rangePulse:IsPlaying())
    auras.party1.debuffs[1].dispelName, knownDispels[secret] = "Curse", nil
end
reads = {}
spellRange[1459].party1 = false
ticker.tick()
assert(not missingBuff.rangePulse:IsPlaying() and #reads == 0)
spellRange[1459].party1 = true
ticker.tick()
assert(missingBuff.rangePulse:IsPlaying())
spellRange[1459].party1 = secret
ticker.tick()
assert(not missingBuff.rangePulse:IsPlaying() and #reads == 0)
spellRange[1459].party1 = true
ticker.tick()
assert(missingBuff.rangePulse:IsPlaying())

-- Health-only frames keep both rows at their edges even when the icons need separate columns.
first.HealthBarContainer.rect = { first:GetLeft() + 47, first:GetTop() - 30, 70, 10 }
first.ManaBar:Hide()
PartyFrame:Layout()
flush()
assert(icons(first, false, true)[1] == missingBuff and icons(first, true)[1] == partyDispel)
assert(first:GetTop() + missingBuff.point[5] == first.Name:GetTop() + 2)
assert(first:GetTop() + partyDispel.point[5] - partyDispel:GetHeight() == first.HealthBarContainer:GetBottom() - 1)
assert(missingBuff.point[4] >= partyDispel.point[4] + partyDispel:GetWidth())
first.ManaBar:Show()
PartyFrame:Layout()
flush()

missingBuff.scripts.OnEnter(missingBuff)
assert(GameTooltip:IsOwned(missingBuff) and GameTooltip.spellID == 1459)

local dispelOffset = partyDispel.point[5]
local knowledgeReads = spellbookReads
auras.party1.buffs[2] = intellect
reads = {}
fire("UNIT_AURA", "party1")
flush()
assertAllReads("party1", true)
assert(knowledgeReads == spellbookReads and not GameTooltip.owner)
assert(#icons(first, false, true) == 0 and partyDispel.point[5] == dispelOffset)
assert(not missingBuff.rangePulse:IsPlaying() and partyDispel.rangePulse:IsPlaying() and ticker)
intellect.spellID, intellect.name = 432778, nil
fire("UNIT_AURA", "party1")
flush()
assert(#icons(first, false, true) == 0)
intellect.spellID, intellect.name = 10157, "Intelecto Arcano"

auras.party1.buffs[2] = nil
invisibleUnits.party1 = true
fire("UNIT_IN_RANGE_UPDATE", "party1")
flush()
assert(#icons(first, false, true) == 0)
invisibleUnits.party1, secretSpells[1459] = nil, true
fire("UNIT_PHASE", "party1")
flush()
assert(#icons(first, false, true) == 0)
secretSpells[1459], unavailable.party1 = nil, true
fire("UNIT_AURA", "party1")
flush()
assert(#icons(first, false, true) == 0 and #icons(first, true) == 0)
unavailable.party1 = nil
fire("UNIT_AURA", "party1")
flush()
assert(icons(first, false, true)[1] == missingBuff and icons(first, true)[1] == partyDispel)

-- The native right-side icon blocks one slot. The support rows stay inside the screen.
first.NotPresentIcon = CreateFrame("Frame", nil, first)
first.NotPresentIcon.scale = first.scale
first.NotPresentIcon.rect = { first:GetLeft() + missingBuff.point[4], first:GetTop() - 16, 14, 14 }
PartyFrame:Layout()
flush()
assert(missingBuff.point[4] > partyDispel.point[4])
UIParent.rect[3] = first.scale * (first:GetLeft() + first:GetWidth())
fire("UI_SCALE_CHANGED")
flush()
assert(#icons(first, false, true) == 0 and #icons(first, true) == 0)
UIParent.rect[3] = 900
first.NotPresentIcon:Hide()
knownSpells[1459], knownDispels = nil, { Poison = true }
knownSpells[475] = nil
fire("PLAYER_SPECIALIZATION_CHANGED", "player")
flush()
assert(#icons(first, false, true) == 0 and icons(first, true)[1].auraID == 43)
assert(partyDispel.rangePulse:IsPlaying())
knownSpells[365585] = nil
fire("PLAYER_SPECIALIZATION_CHANGED", "player")
flush()
assert(icons(first, true)[1] == partyDispel and not partyDispel.rangePulse:IsPlaying() and not ticker)
knownSpells[364342] = true
local bronze = aura(44)
bronze.spellID, bronze.name = 381753, "Bendición del Bronce"
auras.party2.buffs[2] = bronze
fire("SPELLS_CHANGED")
flush()
assert(icons(first, false, true)[1].spellID == 364342 and #icons(second, false, true) == 0)
first:Hide()
flush()
assert(not missingBuff.visible and not partyDispel.visible)
first:Show()
flush()
assert(icons(first, false, true)[1] == missingBuff and icons(first, true)[1] == partyDispel)
knownSpells[364342] = nil
auras.party1.debuffs = nil
fire("SPELLS_CHANGED")
flush()

-- A generally restricted dungeon can still expose a public buff check and personal dispels.
restricted = true
PartyFrame.children[2].visible = false
first:Hide()
CompactPartyFrame = lateCompactPartyFrame
CompactPartyFrame:Show()
compact.rect = { 0, 0, 72, 36 }
compact.displayedUnit = nil
compact.statusText = CreateFrame("FontString", nil, compact)
compact.statusText.rect = { 3, 10, 66, 12 }
compact.statusText.stringWidth, compact.statusText.justify = secret, "CENTER"
auras.player = { buffs = { aura(20) }, debuffs = { aura(21, "Poison"), aura(22, "Magic") } }
knownSpells[1459], knownSpells[2782] = true, true
spellRange[1459].player = true
spellRange[2782] = { player = true }
fire("SPELLS_CHANGED")
controls.partyBuffs:SetValue(false)
controls.numericIndicator:SetValue(true)
PartyFrame:Layout()
flush()
local compactBuff, compactDispel = icons(compact, false, true)[1], icons(compact, true)[1]
assert(compactBuff and compactDispel and compactDispel.auraID == 21)
assert(#icons(compact, false) == 0 and compactBuff.spellID == 1459)
assert(compactBuff.point[1] == "BOTTOMLEFT" and compactDispel.point[1] == "BOTTOMRIGHT")
assert(not compactBuff.cooldown:IsVisible() and compactDispel.cooldown:IsVisible() and not compactBuff.durationLabel)
assert(compactBuff.rangePulse:IsPlaying() and compactDispel.rangePulse:IsPlaying())
assert(compactBuff.point[5] == 3 and compactDispel.point[5] == 3)
assert(compactBuff:GetWidth() == 14 and compactDispel:GetWidth() == 14)
assert(compactBuff.point[4] == 2 and compactDispel.point[4] == -2)
do
    local poison = auras.player.debuffs[1]
    auras.player.debuffs[1] = { icon = secret, dispelName = secret, auraInstanceID = secret,
        expirationTime = secret, duration = secret, applications = secret }
    knownDispels[secret], secretSpells[1459] = true, true
    reads = {}
    fire("UNIT_AURA", "player")
    flush()
    assertAllReads("player", true)
    for _, read in ipairs(reads) do assert(read[2] == "HARMFUL|RAID") end
    assert(#icons(compact, false, true) == 0 and not compactBuff.rangePulse:IsPlaying())
    assert(icons(compact, true)[1] == compactDispel and compactDispel.texture.art == secret)
    assert(not compactDispel.rangePulse:IsPlaying() and not compactDispel.cooldown:IsVisible())
    assert(not compactDispel.auraID and compactDispel.count.text == "")
    compactDispel.scripts.OnEnter(compactDispel)
    assert(not GameTooltip.owner)
    auras.player.debuffs[1] = poison
    knownDispels[secret], secretSpells[1459] = nil, nil
end

-- A visible compact member keeps dimmed indicators if the live combat read stops.
do
    fire("UNIT_AURA", "player")
    flush()
    combat, unavailable.player, memberGuids.player = true, true, secret
    fire("PLAYER_REGEN_DISABLED")
    flush()
    assert(icons(compact, false, true)[1] == compactBuff and compactBuff.alpha < 1)
    assert(icons(compact, true)[1] == compactDispel and compactDispel.alpha < 1)
    assert(not compactBuff.rangePulse:IsPlaying() and not compactDispel.rangePulse:IsPlaying() and not ticker)
    assert(not compactDispel.cooldown:IsVisible() and compactDispel.count.text == "")
    compactBuff.scripts.OnEnter(compactBuff)
    assert(not GameTooltip.owner)

    unavailable.player = nil
    local debuffs = auras.player.debuffs
    auras.player.buffs[2], auras.player.debuffs = intellect, {}
    fire("UNIT_AURA", "player")
    flush()
    assert(#icons(compact, false, true) == 0 and #icons(compact, true) == 0)
    auras.player.buffs[2], auras.player.debuffs = nil, debuffs
    fire("UNIT_AURA", "player")
    flush()
    assert(compactBuff:IsVisible() and compactBuff.alpha == 1 and compactBuff.rangePulse:IsPlaying())
    assert(compactDispel:IsVisible() and compactDispel.alpha == 1 and compactDispel.rangePulse:IsPlaying())

    unavailable.player = true
    fire("GROUP_ROSTER_UPDATE")
    flush()
    assert(#icons(compact, false, true) == 0 and #icons(compact, true) == 0)
    combat, unavailable.player, memberGuids.player = false, nil, nil
    fire("PLAYER_REGEN_ENABLED")
    flush()
    assert(compactBuff:IsVisible() and compactDispel:IsVisible())
end

compact.statusText.rect[1] = secret
fire("UNIT_AURA", "player")
flush()
assert(#icons(compact, false, true) == 1 and #icons(compact, true) == 1)
assert(compactBuff.point[4] == 2 and compactDispel.point[4] == -2)
compact.statusText:Hide()
fire("UNIT_AURA", "player")
flush()
assert(compactBuff.point[4] == 2 and compactDispel.point[4] == -2)
reads = {}
spellRange[1459].player, spellRange[2782].player = false, nil
ticker.tick()
assert(not compactBuff.rangePulse:IsPlaying() and not compactDispel.rangePulse:IsPlaying() and #reads == 0)
spellRange[1459].player, spellRange[2782].player = true, true
ticker.tick()
assert(compactBuff.rangePulse:IsPlaying() and compactDispel.rangePulse:IsPlaying())
auras.player.buffs[2] = intellect
table.remove(auras.player.debuffs, 1)
fire("UNIT_AURA", "player")
flush()
assertAllReads("player", true)
assert(#icons(compact, false, true) == 0 and #icons(compact, true) == 0 and not ticker)
assert(not compactBuff.rangePulse:IsPlaying() and not compactDispel.rangePulse:IsPlaying())
auras.player.buffs[2] = nil
table.insert(auras.player.debuffs, 1, aura(21, "Poison"))
knownDispels = { Magic = true }
knownSpells[2782], knownSpells[88423], spellOverrides[2782] = nil, true, 88423
spellRange[88423] = { player = true }
fire("SPELLS_CHANGED")
flush()
assert(compactDispel.auraID == 22 and compactDispel.rangePulse:IsPlaying())
spellRange[88423].player = false
knownPetSpells[89808], spellRange[89808] = true, { player = true }
fire("UNIT_PET", "player")
flush()
assert(compactDispel.rangePulse:IsPlaying())
knownPetSpells[89808] = nil
fire("UNIT_PET", "player")
flush()
assert(not compactDispel.rangePulse:IsPlaying())
spellRange[88423].player = true
knownDispels = { Poison = true }
controls.raidBuffs:SetValue(false)
flush()
assert(#icons(compact, false, true) == 0 and compactDispel.auraID == 21)
assert(not compactDispel.rangePulse:IsPlaying() and not ticker)
knownSpells[392378] = true
fire("PLAYER_TALENT_UPDATE")
flush()
assert(compactDispel.rangePulse:IsPlaying())
controls.raidDispels:SetValue(false)
controls.raidBuffs:SetValue(true)
flush()
assert(#icons(compact, false, true) == 1 and #icons(compact, true) == 0)
compact.name = CreateFrame("FontString", nil, compact)
compact.name.rect = { 0, 27, 96, 9 }
compact.name.stringWidth, compact.name.justify = 96, "LEFT"
fire("UNIT_NAME_UPDATE", "player")
flush()
assert(#icons(compact, false, true) == 1 and compactBuff.point[5] == 3)
controls.raidDispels:SetValue(true)
controls.numericIndicator:SetValue(false)
controls.partyBuffs:SetValue(true)
restricted = false

-- Conversion and personal dispels. Other categories are excluded by the native filter.
raid = true
CompactPartyFrame:Hide()
rangeReads = {}
ticker.tick()
assert(#rangeReads == 0)
assert(not compactBuff.rangePulse:IsPlaying() and not compactDispel.rangePulse:IsPlaying())
knownSpells[21562] = true
spellRange[1459].raid1, spellRange[1459].raid2 = true, true
spellRange[88423].raid1 = true
fire("SPELLS_CHANGED")
auras.raid1 = { buffs = buffList(8), debuffs = {
    aura(10, "Magic"), aura(11, "Poison"), aura(12, "Disease"), aura(13, "Curse"),
} }
auras.raid2 = { buffs = buffList(3), debuffs = { aura(10, "Magic") } }
auras.raid3 = { buffs = buffList(2) }
auras.raidpet1 = { buffs = buffList(3) }
fire("GROUP_ROSTER_UPDATE")
flush()
local dispels = icons(raidOne, true)
local buffs = icons(raidOne, false, true)
assert(#dispels == 1 and dispels[1].auraID == 11 and #icons(raidTwo, true) == 0)
assert(#buffs > 1 and buffs[1].point[1] == "BOTTOMLEFT" and buffs[1].point[4] < buffs[2].point[4])
assert(buffs[2].point[4] - buffs[1].point[4] - buffs[1]:GetWidth() == 1)
assert(dispels[1].point[1] == "BOTTOMRIGHT" and dispels[1]:GetHeight() == 14)
assert(dispels[1].border.color[3] > dispels[1].border.color[1])
assert(dispels[1].rangePulse:IsPlaying() and buffs[1].rangePulse:IsPlaying())
assert(#icons(raidOne, false) == 0)
controls.numericIndicator:SetValue(true)
flush()
assert(ticker and not dispels[1].durationLabel and dispels[1].cooldown:IsVisible())
assert(not buffs[1].durationLabel and not buffs[1].cooldown:IsVisible())
assert(dispels[1].point[5] >= 2 and buffs[1].point[5] == dispels[1].point[5])
controls.numericIndicator:SetValue(false)
flush()
assert(ticker and not dispels[1].durationLabel and dispels[1].cooldown:IsVisible())
assert(#icons(raidThree, false, true) == 2 and #icons(pet, false, true) == 0)
assert(#icons(first, false) == 0 and #icons(compact, false, true) == 0)

knownDispels = { Magic = true, Curse = true, Disease = true }
fire("SPELLS_CHANGED")
flush()
assert(#icons(raidOne, true) == 3 and #icons(raidTwo, true) == 1)

local expandedDispels, expandedBuffs = icons(raidOne, true), icons(raidOne, false, true)
assert(expandedDispels[1].point[4] > expandedDispels[2].point[4])
local lastBuff = expandedBuffs[#expandedBuffs]
local lastDispel = expandedDispels[#expandedDispels]
assert(lastBuff.point[4] + lastBuff:GetWidth() < raidOne:GetWidth() + lastDispel.point[4] - lastDispel:GetWidth())
raidOne.rect[3], raidOne.rect[4] = 65, 40
raidOne.scripts.OnSizeChanged(raidOne)
flush()
assert(#icons(raidOne, true) == 3 and #icons(raidOne, false, true) == 0)
knownDispels = {}
fire("ACTIVE_TALENT_GROUP_CHANGED")
flush()
assert(#icons(raidOne, true) == 0 and #icons(raidOne, false, true) > 0)

-- Native occupied text prevents rendering on top of it.
raidTwo.name = CreateFrame("FontString", nil, raidTwo)
raidTwo.name.rect = { 2, 2, 92, 12 }
raidTwo.name.stringWidth, raidTwo.name.justify = 92, "LEFT"
fire("UNIT_NAME_UPDATE", "raid2")
flush()
assert(#icons(raidTwo, false, true) == 0)
raidTwo.name.rect[1] = secret
fire("UNIT_NAME_UPDATE", "raid2")
flush()
assert(#icons(raidTwo, false, true) == 0)
raidTwo.name:Hide()
fire("UNIT_NAME_UPDATE", "raid2")
flush()
local previousReminder = assert(icons(raidTwo, false, true)[1])
assert(previousReminder.rangePulse:IsPlaying())
reads = {}
CompactUnitFrame_SetUnit(raidTwo, "raid3")
assert(not previousReminder.rangePulse:IsPlaying() and not previousReminder.unit)
flush()
reads = {}
fire("UNIT_AURA", "raid2")
flush()
assert(#reads == 0)
fire("UNIT_AURA", "raid3")
flush()
assertAllReads("raid3", true)
assert(#icons(raidTwo, false, true) == 2 and previousReminder.unit == "raid3")

-- Disconnected members retain their binding but cannot show stale auras.
connected.raid3 = false
fire("UNIT_CONNECTION", "raid3")
flush()
assert(#icons(raidTwo, false, true) == 0)
connected.raid3 = true
fire("UNIT_CONNECTION", "raid3")
flush()
assert(#icons(raidTwo, false, true) == 2)
unavailable.raid3 = true
fire("UNIT_AURA", "raid3")
flush()
assert(#icons(raidTwo, false, true) == 0)
unavailable.raid3 = nil

combat, restricted = true, true
unavailable.raid1, unavailable.raid3 = true, true
reads = {}
fire("PLAYER_REGEN_DISABLED")
flush()
assert(#reads > 0 and #icons(raidOne, false, true) > 0 and not ticker)
assert(icons(raidOne, false, true)[1].retained)
local newRaidFrame = CreateFrame("Button", "CompactRaidFrame4", CompactRaidFrameContainer)
newRaidFrame.frameType = "raid"
auras.raid4 = { buffs = { aura(21) } }
CompactUnitFrame_SetUnit(newRaidFrame, "raid4")
flush()
assert(#newRaidFrame.children == 0)

combat, restricted = false, false
unavailable.raid1, unavailable.raid3 = nil, nil
fire("PLAYER_REGEN_ENABLED")
flush()
assert(#icons(newRaidFrame, false, true) == 2)
assert(#icons(raidOne, false, true) > 0)
controls.enabled:SetValue(false)
flush()
assert(#icons(raidOne, false, true) == 0 and #icons(newRaidFrame, false, true) == 0 and not ticker)
controls.enabled:SetValue(true)
flush()
assert(#icons(newRaidFrame, false, true) == 2)

-- A full roster reads just one affected member during ordinary aura changes.
local fullRaid = {}
for index = 5, 40 do
    local unit = "raid" .. index
    local member = CreateFrame("Button", "CompactRaidFrame" .. index, CompactRaidFrameContainer)
    member.frameType = "raid"
    auras[unit] = { buffs = { aura(index) } }
    CompactUnitFrame_SetUnit(member, unit)
    fullRaid[index] = member
end
flush()
assert(#icons(fullRaid[40], false, true) == 2)
local framesBeforeUpdate = #created
reads = {}
auras.raid40.buffs = { intellect }
fire("UNIT_AURA", "raid40")
flush()
assertAllReads("raid40", true)
assert(#created == framesBeforeUpdate and #icons(fullRaid[40], false, true) == 1)
assert(icons(fullRaid[40], false, true)[1].spellID == 21562)
auras.raid40.buffs = {}
fire("UNIT_AURA", "raid40")
flush()
assert(#icons(fullRaid[40], false, true) == 2 and #icons(fullRaid[40], false) == 0)

-- Returning to party and leaving it clears old raid and party data.
raid = false
first:Show()
second:Show()
fire("GROUP_ROSTER_UPDATE")
flush()
assert(#icons(raidOne, false, true) == 0 and #icons(first, false) == 1)
grouped = false
fire("GROUP_ROSTER_UPDATE")
flush()
assert(#icons(first, false) == 0 and #icons(second, false) == 0)

-- Gate startup on the Forever project marker and public aura API.
local framesBefore = #created
WOW_PROJECT_ID = 1
assert(loadfile("addon/AuraGlance/Forever.lua"))("AuraGlance", addon)
WOW_PROJECT_ID, C_UnitAuras = 18, nil
assert(loadfile("addon/AuraGlance/Forever.lua"))("AuraGlance", addon)
assert(#created == framesBefore)

gameLocale = "enUS"
assert(loadfile("addon/AuraGlance/Options.lua"))("AuraGlance", addon)
addon.RegisterOptions(AuraGlanceDB, function() end)
assert(controls.enabled.label == "Enable AuraGlance" and controls.numericIndicator.label == "Remaining time")
assert(controls.numericIndicator.category == "Party" and controls.raidBuffs.category == "Raid")

print("Forever fixture passed (native settings, party, compact party, raid, dispels, restrictions and cleanup)")
