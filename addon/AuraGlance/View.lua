local _, addon = ...
local Auras = addon.Auras

local View = {}
addon.View = View

local scratchAuras = {}
local margin, partyMargin = 2, 1
local minimumSize = 6
local hasSecretValues = hasanysecretvalues
local durationHeight, durationWidth = 9, 18
local timedIcons = {}
local durationTicker

local function updateDuration(icon, now)
    local seconds = (icon.expiration - now) / icon.durationRate
    if seconds <= 0 then
        timedIcons[icon] = nil
        icon.durationLabel:Hide()
        return
    end

    local format, amount
    if seconds >= 5400 then
        format, amount = HOUR_ONELETTER_ABBR or "%dh", math.ceil(seconds / 3600)
    elseif seconds >= 90 then
        format, amount = MINUTE_ONELETTER_ABBR or "%dm", math.ceil(seconds / 60)
    else
        format, amount = SECOND_ONELETTER_ABBR or "%ds", math.ceil(seconds)
    end
    if icon.durationFormat ~= format or icon.durationAmount ~= amount then
        icon.durationLabel:SetText(string.format(format, amount))
        icon.durationFormat, icon.durationAmount = format, amount
    end
end

local function stopTickerIfIdle()
    if durationTicker and not next(timedIcons) then
        durationTicker:Cancel()
        durationTicker = nil
    end
end

local function tickDurations()
    local now = GetTime()
    for icon in pairs(timedIcons) do
        updateDuration(icon, now)
    end
    stopTickerIfIdle()
end

local function clearDurationLabel(icon)
    if icon.durationLabel then
        timedIcons[icon] = nil
        icon.durationLabel:Hide()
    end
end

local function showDurationLabel(icon, expiration, rate)
    if not icon.durationLabel then
        local label = icon:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        local face = label:GetFont()
        if face then
            label:SetFont(face, 8, "OUTLINE")
        end
        label:SetPoint("TOP", icon, "BOTTOM", 0, 0)
        icon.durationLabel = label
    end
    icon.expiration, icon.durationRate = expiration, rate
    icon.durationLabel:Show()
    timedIcons[icon] = true
    updateDuration(icon, GetTime())
    if not durationTicker and next(timedIcons) then
        durationTicker = C_Timer.NewTicker(0.25, tickDurations)
    end
end

local function hideTooltip(icon)
    if GameTooltip and GameTooltip:IsOwned(icon) then
        GameTooltip:Hide()
    end
end

local function showTooltip(icon)
    if not GameTooltip or not icon.unit or not icon.auraID then
        return
    end
    local show = icon.harmful and GameTooltip.SetUnitDebuffByAuraInstanceID
        or (not icon.harmful and GameTooltip.SetUnitBuffByAuraInstanceID)
    if show then
        GameTooltip:SetOwner(icon, "ANCHOR_RIGHT")
        show(GameTooltip, icon.unit, icon.auraID, icon.harmful and "RAID" or nil)
    end
end

local function createIcon(parent, harmful)
    local frame = CreateFrame("Frame", nil, parent)
    frame:Hide()
    if frame.SetMouseMotionEnabled and frame.SetMouseClickEnabled then
        frame:SetMouseClickEnabled(false)
        frame:SetMouseMotionEnabled(true)
        frame:SetScript("OnEnter", showTooltip)
        frame:SetScript("OnLeave", hideTooltip)
        frame:SetScript("OnHide", hideTooltip)
    end
    frame.harmful = harmful
    frame.texture = frame:CreateTexture(nil, "ARTWORK")
    frame.texture:SetAllPoints()
    frame.cooldown = CreateFrame("Cooldown", nil, frame, "CooldownFrameTemplate")
    frame.cooldown:SetAllPoints()
    frame.cooldown:SetReverse(true)
    frame.cooldown:SetHideCountdownNumbers(true)
    frame.count = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    frame.count:SetPoint("BOTTOMRIGHT", 0, 0)
    if harmful then
        frame.border = frame:CreateTexture(nil, "OVERLAY")
        frame.border:SetTexture("Interface\\Buttons\\UI-Debuff-Overlays")
        frame.border:SetTexCoord(0.296875, 0.5703125, 0, 0.515625)
        frame.border:SetAllPoints()
    end
    return frame
end

local function hideFrom(icons, first, last)
    for index = first, last do
        local icon = icons[index]
        clearDurationLabel(icon)
        icon:Hide()
        icon.unit, icon.auraID = nil, nil
    end
end

function View.Clear(state)
    hideFrom(state.buffs, 1, state.visibleBuffs)
    hideFrom(state.debuffs, 1, state.visibleDebuffs)
    state.visibleBuffs, state.visibleDebuffs = 0, 0
    stopTickerIfIdle()
end

function View.Attach(state)
    local root = CreateFrame("Frame", nil, state.native)
    root:SetAllPoints(state.native)
    root:SetFrameLevel(state.native:GetFrameLevel() + 4)
    state.root = root
end

local function showIcon(root, icons, index, unit, aura, size, anchor, x, y, harmful, numeric)
    local icon = icons[index]
    if not icon then
        icon = createIcon(root, harmful)
        icons[index] = icon
    end
    local auraID = Auras.IsReadable(aura.auraInstanceID) and aura.auraInstanceID or nil
    local tooltipOwned = GameTooltip and GameTooltip:IsOwned(icon)
    if tooltipOwned and (icon.unit ~= unit or icon.auraID ~= auraID) then
        hideTooltip(icon)
    end
    icon.unit, icon.auraID = unit, auraID
    icon.texture:SetTexture(aura.icon)
    local stacks = Auras.IsReadable(aura.applications) and aura.applications or 0
    icon.count:SetText(stacks > 1 and (stacks >= 100 and (BUFF_STACKS_OVERFLOW or "*") or stacks) or "")

    local duration, expiration, rate = aura.duration, aura.expirationTime, aura.timeMod
    local hasDuration = Auras.IsReadable(duration) and duration and duration > 0
        and Auras.IsReadable(expiration) and expiration and expiration > 0
    if not Auras.IsReadable(rate) or not rate or rate <= 0 then
        rate = 1
    end
    if numeric and hasDuration then
        showDurationLabel(icon, expiration, rate)
    else
        clearDurationLabel(icon)
    end
    if hasDuration and not numeric then
        icon.cooldown:SetCooldown(expiration - duration, duration, rate)
        icon.cooldown:Show()
    else
        icon.cooldown:Clear()
        icon.cooldown:Hide()
    end
    if icon.border then
        local dispel = Auras.IsReadable(aura.dispelName) and aura.dispelName or nil
        local color = dispel and DebuffTypeColor and DebuffTypeColor[dispel]
        if AuraUtil and AuraUtil.SetAuraBorderColor then
            AuraUtil.SetAuraBorderColor(icon.border, dispel)
        elseif color then
            icon.border:SetVertexColor(color.r, color.g, color.b)
        else
            icon.border:SetVertexColor(0.8, 0, 0)
        end
    end
    if icon.size ~= size or icon.x ~= x or icon.y ~= y or icon.anchor ~= anchor then
        icon:SetSize(size, size)
        icon:ClearAllPoints()
        icon:SetPoint(anchor, root, anchor, x, y)
        icon.size, icon.x, icon.y, icon.anchor = size, x, y, anchor
    end
    icon:Show()
    if tooltipOwned and GameTooltip:IsOwned(icon) then
        showTooltip(icon)
    end
end

-- Cache occupied native regions once per render, even when both rows are visible.
-- FontStrings use the occupied text width instead of their full layout rectangle.
local function addBlocker(state, region, scale, text)
    if not region or not region:IsVisible() then
        return
    end
    local left, bottom, width, height = region:GetRect()
    if hasSecretValues and hasSecretValues(left, bottom, width, height) then
        state.blockedGeometry = true
        return
    end
    if not (left and bottom and width and height) or width <= 0 or height <= 0 then
        return
    end
    local right = left + width
    if text then
        local stringWidth = region:GetStringWidth()
        local textWidth = Auras.IsReadable(stringWidth) and math.min(width, stringWidth) or width
        local justify = region:GetJustifyH()
        if justify == "CENTER" then
            left = left + (width - textWidth) / 2
        elseif justify == "RIGHT" then
            left = right - textWidth
        end
        right = left + textWidth
    end
    local ratio = (region:GetEffectiveScale() or scale) / scale
    state.blockerCount = state.blockerCount + 1
    local bounds = state.blockers[state.blockerCount]
    if not bounds then
        bounds = {}
        state.blockers[state.blockerCount] = bounds
    end
    bounds.left, bounds.right = left * ratio, right * ratio
    bounds.bottom, bounds.top = bottom * ratio, (bottom + height) * ratio
end

local function isBlocked(state, left, bottom, right, top)
    for index = 1, state.blockerCount do
        local bounds = state.blockers[index]
        if bounds.left < right and bounds.right > left and bounds.bottom < top and bounds.top > bottom then
            return true
        end
    end
    return false
end

local function availablePartyHeight(nextFrame, bottom, scale)
    if nextFrame and nextFrame:IsVisible() then
        local nextTop = nextFrame:GetTop()
        if not Auras.IsReadable(nextTop) then
            return 0
        end
        if nextTop then
            return bottom - nextTop * nextFrame:GetEffectiveScale() / scale - 2 * partyMargin
        end
    end
    return bottom - 2 * partyMargin
end

-- Collect at most the number of unoccupied slots. Reuse coordinates between
-- updates and discard remaining auras once the visible row is full.
local function placeRow(state, unit, options, size, offset, harmful, left, bottom, width, height, numeric)
    if state.blockedGeometry then
        return 0
    end
    local root = state.root
    local party = state.kind == "party"
    local anchor = party and "TOPLEFT" or harmful and "BOTTOMRIGHT" or "TOPRIGHT"
    local cellWidth = numeric and math.max(size, durationWidth) or size
    local side = (cellWidth - size) / 2
    local labelHeight = numeric and durationHeight or 0
    local step = cellWidth + options.spacing
    local inset = party and 0 or margin
    local limit = harmful and options.maxDebuffs or options.maxBuffs
    local slots = state.slots
    local count = 0
    local y = party and (bottom - partyMargin - size + offset)
        or harmful and (bottom + offset) or (bottom + height - margin - size)

    for column = 0, math.floor((width - 2 * inset - cellWidth) / step) do
        local x = party and left + side + column * step or left + width - inset - size - side - column * step
        local right = x + size
        if not isBlocked(state, x, y, right, y + size)
            and (not numeric or not isBlocked(state, x - side, y - labelHeight, right + side, y)) then
            count = count + 1
            slots[count] = party and x - left or right - left - width
            if count == limit then
                break
            end
        end
    end

    local filter = harmful and Auras.PersonalDispels or Auras.Helpful
    count = Auras.Collect(unit, filter, count, scratchAuras)
    local icons = harmful and state.debuffs or state.buffs
    local dy = party and (-height - partyMargin + offset) or harmful and offset or -margin
    for index = 1, count do
        showIcon(root, icons, index, unit, scratchAuras[index], size, anchor, slots[index], dy, harmful, numeric)
        scratchAuras[index] = nil
    end
    return count
end

function View.Render(state, unit, options)
    local frame = state.native
    local left, bottom, width, height = frame:GetRect()
    if (hasSecretValues and hasSecretValues(left, bottom, width, height))
        or not left or not bottom or not width or not height or width <= 0 or height <= 0 then
        View.Clear(state)
        return
    end

    local scale = frame:GetEffectiveScale()
    local size = options.iconSize
    local numeric = options.numericIndicator and C_Timer.NewTicker and GetTime
    local labelHeight = numeric and durationHeight or 0
    local buffCount, debuffCount = 0, 0
    state.blockerCount, state.blockedGeometry = 0, false
    if state.kind == "party" then
        local pet = frame.PetFrame
        addBlocker(state, frame.AuraFrameContainer, scale)
        addBlocker(state, pet, scale)
        addBlocker(state, pet and pet.AuraFrameContainer, scale)
        local available = availablePartyHeight(state.nextFrame, bottom, scale)
        local rise = numeric and math.min(durationHeight, math.max(0, size + labelHeight - available)) or 0
        if rise > 0 then
            addBlocker(state, frame.Portrait, scale)
            addBlocker(state, frame.HealthBarContainer, scale)
            addBlocker(state, frame.ManaBar, scale)
        end
        size = math.min(size, width, math.floor(available + rise - labelHeight))
        if options.partyBuffs and size >= minimumSize then
            buffCount = placeRow(state, unit, options, size, rise, false, left, bottom, width, height, numeric)
        end
    else
        addBlocker(state, frame.name, scale, true)
        addBlocker(state, frame.roleIcon, scale)
        addBlocker(state, frame.statusText, scale, true)
        addBlocker(state, frame.centerStatusIcon, scale)
        local power = frame.powerBar
        local powerHeight = power and power:IsVisible() and power:GetHeight() or 0
        if not Auras.IsReadable(powerHeight) then
            View.Clear(state)
            return
        end
        local offset = margin + powerHeight + labelHeight
        size = math.min(size, math.floor(width / 4), math.floor(height - offset - margin))
        if size >= minimumSize then
            if state.kind == "raid" and options.raidDispels then
                debuffCount = placeRow(state, unit, options, size, offset, true, left, bottom, width, height, numeric)
            end
            local buffsEnabled = state.kind == "raid" and options.raidBuffs
                or state.kind == "compactParty" and options.partyBuffs
            if buffsEnabled and (debuffCount == 0 or 2 * size + options.spacing + offset + margin + labelHeight <= height) then
                buffCount = placeRow(state, unit, options, size, 0, false, left, bottom, width, height, numeric)
            end
        end
    end
    hideFrom(state.buffs, buffCount + 1, state.visibleBuffs)
    hideFrom(state.debuffs, debuffCount + 1, state.visibleDebuffs)
    state.visibleBuffs, state.visibleDebuffs = buffCount, debuffCount
    stopTickerIfIdle()
end
