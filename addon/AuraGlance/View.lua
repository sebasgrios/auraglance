local _, addon = ...
local Auras = addon.Auras

local View = {}
addon.View = View

local scratchAuras = {}
local margin = 2
local maxIconGap = 2
local hasSecretValues = hasanysecretvalues
local maxIconSize = 18
local partyBarGap = 5
local durationFontSize = 6
local durationHeight, buffCellWidth = 9, 21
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
        format, amount = HOUR_ONELETTER_ABBR or "%d h", math.ceil(seconds / 3600)
    elseif seconds >= 90 then
        format, amount = MINUTE_ONELETTER_ABBR or "%d m", math.ceil(seconds / 60)
    else
        format, amount = SECOND_ONELETTER_ABBR or "%d s", math.ceil(seconds)
    end
    if icon.durationFormat ~= format or icon.durationAmount ~= amount then
        icon.durationLabel:SetText(string.format(format, amount))
        icon.durationFormat, icon.durationAmount = format, amount
    end
    local warning = BUFF_DURATION_WARNING_TIME and seconds < BUFF_DURATION_WARNING_TIME
    local color = warning and HIGHLIGHT_FONT_COLOR or NORMAL_FONT_COLOR
    if color and icon.durationColor ~= color then
        icon.durationLabel:SetTextColor(color.r, color.g, color.b)
        icon.durationColor = color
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
        local face, _, flags = label:GetFont()
        if face then
            label:SetFont(face, durationFontSize, flags)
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

-- The native aura texture is 30x30. Read the actual player icon and
-- convert its effective scale to the coordinate space of the member frame.
local function nativeAuraMetrics(native, scale)
    local container = native and native.AuraContainer
    local button = native and native.auraFrames and native.auraFrames[1]
    local icon = button and button.Icon
    local containerScale = container and container:GetEffectiveScale() or UIParent and UIParent:GetEffectiveScale() or scale
    local iconSize = icon and icon:GetWidth()
    local size
    if Auras.IsReadable(iconSize) and iconSize and iconSize > 0 then
        size = iconSize * icon:GetEffectiveScale() / scale
    else
        size = 30 * (container and container.iconScale or 1) * containerScale / scale
    end
    local padding = container and container.iconPadding or maxIconGap
    -- The player aura grid may reserve extra room for its own duration labels.
    return math.min(size, maxIconSize), math.min(maxIconGap, math.max(0, padding * containerScale / scale))
end

-- Collect only as many auras as fit into unoccupied cells.
local function placeRow(state, unit, row)
    if state.blockedGeometry then
        return 0
    end
    local size = row.size
    local labelHeight = row.numeric and durationHeight or 0
    local cellWidth = row.harmful and size or math.max(size, buffCellWidth)
    local side = (cellWidth - size) / 2
    local step = cellWidth + row.spacing
    local count = 0

    for column = 0, math.floor((row.width - cellWidth) / step) do
        local x = row.party and row.left + column * step
            or row.left + row.width - size - side - column * step
        local right = x + size
        if not isBlocked(state, x, row.bottom, right, row.bottom + size)
            and (not row.numeric or not isBlocked(state, x - side, row.bottom - labelHeight, right + side, row.bottom)) then
            count = count + 1
            state.slots[count] = row.party and x - row.frameLeft or right - row.frameRight
        end
    end

    local harmful = row.harmful
    local filter = harmful and Auras.PersonalDispels or Auras.Helpful
    count = Auras.Collect(unit, filter, count, scratchAuras)
    local icons = harmful and state.debuffs or state.buffs
    local anchor = row.party and "TOPLEFT" or harmful and "BOTTOMRIGHT" or "TOPRIGHT"
    for index = 1, count do
        showIcon(state.root, icons, index, unit, scratchAuras[index], size, anchor, state.slots[index], row.dy,
            harmful, row.numeric)
        scratchAuras[index] = nil
    end
    return count
end

local function placePartyRow(state, unit, row, bottom, height, scale)
    local frame = state.native
    local parent = frame:GetParent()
    local gap = parent and parent.spacing or 10
    local nextFrame = state.nextFrame
    local nextTop = nextFrame and nextFrame:IsVisible() and nextFrame:GetTop()
    local labelHeight = row.numeric and durationHeight or 0
    local bars = frame.ManaBar
    if not bars or not bars:IsVisible() then
        bars = frame.HealthBarContainer
    end
    local barLeft, barBottom
    if bars and bars:IsVisible() then
        local left, lowerEdge = bars:GetLeft(), bars:GetBottom()
        if Auras.IsReadable(left) and Auras.IsReadable(lowerEdge) and left and lowerEdge then
            local ratio = bars:GetEffectiveScale() / scale
            barLeft, barBottom = left * ratio, lowerEdge * ratio
        end
    end
    local belowLeft = barLeft or row.frameLeft + 44
    local belowTop = (barBottom or bottom) - partyBarGap
    local fitsBelow = Auras.IsReadable(nextTop) and (not nextTop
        or belowTop - row.size - labelHeight >= nextTop * nextFrame:GetEffectiveScale() / scale)

    local cellWidth = math.max(row.size, buffCellWidth)
    local screenRight = UIParent and UIParent:GetWidth() * UIParent:GetEffectiveScale() / scale
    local belowWidth = screenRight and math.min(row.width, screenRight - belowLeft) or row.width
    row.party = true
    if fitsBelow and belowTop >= row.size + labelHeight and belowWidth >= cellWidth then
        row.left, row.width = belowLeft, belowWidth
        row.dy = belowTop - bottom - height
    else
        -- The stock member gap can be narrower than a single full-size icon.
        row.left = row.frameRight + gap
        row.dy = -gap
        if screenRight then
            local rightSpace = screenRight - row.left
            if rightSpace < cellWidth and row.frameLeft - gap >= cellWidth then
                row.width = math.min(row.width, row.frameLeft - gap)
                row.left = row.frameLeft - gap - row.width
            else
                row.width = math.min(row.width, rightSpace)
            end
        end
    end
    row.bottom = bottom + height + row.dy - row.size
    return placeRow(state, unit, row)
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
    local numeric = state.kind == "party" and options.numericIndicator and C_Timer.NewTicker and GetTime
    local labelHeight = numeric and durationHeight or 0
    local buffCount, debuffCount = 0, 0
    state.blockerCount, state.blockedGeometry = 0, false
    local row = state.row or {}
    state.row = row
    row.numeric, row.harmful, row.party = numeric, false, false
    row.frameLeft, row.frameRight = left, left + width
    row.left, row.width = left, width
    local buffSize = nativeAuraMetrics(BuffFrame, scale)
    if state.kind == "party" then
        if options.partyBuffs then
            local pet = frame.PetFrame
            addBlocker(state, frame.AuraFrameContainer, scale)
            addBlocker(state, pet, scale)
            addBlocker(state, pet and pet.AuraFrameContainer, scale)
            row.size, row.spacing = buffSize, 0
            buffCount = placePartyRow(state, unit, row, bottom, height, scale)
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
        row.left, row.width = left + margin, width - 2 * margin
        local debuffSize = 0
        if options.raidDispels then
            local debuffSpacing
            debuffSize, debuffSpacing = nativeAuraMetrics(DebuffFrame, scale)
            if state.kind == "compactParty" and options.raidBuffs then
                local sharedSize = math.floor((height - offset - 2 * margin) / 2)
                if sharedSize >= 10 then
                    buffSize = math.min(buffSize, sharedSize)
                    debuffSize = math.min(debuffSize, sharedSize)
                end
            end
            if debuffSize + offset + margin <= height then
                row.harmful, row.size, row.spacing = true, debuffSize, debuffSpacing
                row.bottom, row.dy = bottom + offset, offset
                debuffCount = placeRow(state, unit, row)
            end
        end
        local occupied = debuffCount > 0 and debuffSize + labelHeight + margin or 0
        if options.raidBuffs and buffSize + offset + margin + occupied <= height then
            row.harmful, row.size, row.spacing = false, buffSize, 0
            row.bottom, row.dy = bottom + height - margin - buffSize, -margin
            buffCount = placeRow(state, unit, row)
            if buffCount == 0 and state.kind == "compactParty" and frame.name and frame.name:IsVisible() then
                local nameBottom = frame.name:GetBottom()
                if Auras.IsReadable(nameBottom) and nameBottom then
                    local nameBottomInFrame = nameBottom * frame.name:GetEffectiveScale() / scale
                    local rowTop = nameBottomInFrame - margin
                    if rowTop < row.bottom + buffSize and rowTop - buffSize >= bottom + offset + occupied then
                        row.bottom, row.dy = rowTop - buffSize, rowTop - bottom - height
                        buffCount = placeRow(state, unit, row)
                    end
                end
            end
        end
    end
    hideFrom(state.buffs, buffCount + 1, state.visibleBuffs)
    hideFrom(state.debuffs, debuffCount + 1, state.visibleDebuffs)
    state.visibleBuffs, state.visibleDebuffs = buffCount, debuffCount
    stopTickerIfIdle()
end
