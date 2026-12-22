local _, addon = ...
local Auras = addon.Auras

local View = {}
addon.View = View

local scratchAuras, scratchDimmed, previousMissing = {}, {}, {}
local margin = 2
local maxIconGap = 2
local hasSecretValues = hasanysecretvalues
local maxIconSize = 18
local partyIconSize = 16
local maxCompactIconSize = 14
local partyBarGap, minPartyBarGap = 5, 1
local durationFontSize = 6
local buffCellWidth = partyIconSize + 3
local layoutTolerance = 0.001
local compactBuffGap = 1
local compactBottomGap = 3
local missingBuffBorder = { 0.9, 0.35, 0.35, 0.85 }
local dispelBorder = { 0.68, 0.4, 0.92, 0.85 }
local partyStyle = { gap = partyBarGap }
local timedIcons, rangeIcons = {}, {}
local iconTicker

local function updateDuration(icon, now)
    local seconds = (icon.expiration - now) / icon.durationRate
    if seconds <= 0 then
        timedIcons[icon] = nil
        icon.durationLabel:Hide()
        return
    end

    local lastMinute = seconds <= 60
    local format, amount
    if lastMinute then
        format, amount = SECOND_ONELETTER_ABBR or "%d s", math.ceil(seconds)
    elseif seconds >= 5400 then
        format, amount = HOUR_ONELETTER_ABBR or "%d h", math.ceil(seconds / 3600)
    else
        format, amount = MINUTE_ONELETTER_ABBR or "%d m", math.ceil(seconds / 60)
    end
    if icon.durationFormat ~= format or icon.durationAmount ~= amount then
        icon.durationLabel:SetText(string.format(format, amount))
        icon.durationFormat, icon.durationAmount = format, amount
    end
    local color = lastMinute and HIGHLIGHT_FONT_COLOR or NORMAL_FONT_COLOR
    if color and icon.durationColor ~= color then
        icon.durationLabel:SetTextColor(color.r, color.g, color.b)
        icon.durationColor = color
    end
end

local function stopRangePulse(icon)
    if icon.rangePulse and icon.rangePulse:IsPlaying() then
        icon.rangePulse:Stop()
    end
end

local function clearRange(icon)
    if rangeIcons[icon] then
        rangeIcons[icon] = nil
        stopRangePulse(icon)
    end
    icon.dispelSpells = nil
end

local function spellInRange(spellID, unit)
    local ok, inRange = pcall(C_Spell.IsSpellInRange, spellID, unit)
    return ok and Auras.IsReadable(inRange) and inRange == true
end

local function matchingSpellInRange(icon)
    if icon.spellID then
        return spellInRange(icon.spellID, icon.unit)
    end
    for _, spellID in ipairs(icon.dispelSpells) do
        if spellInRange(spellID, icon.unit) then
            return true
        end
    end
    return false
end

local function updateSpellRange(icon)
    if not matchingSpellInRange(icon) then
        stopRangePulse(icon)
        return
    end

    if not icon.rangePulse then
        local pulse = icon:CreateAnimationGroup()
        pulse:SetLooping("BOUNCE")
        local fade = pulse:CreateAnimation("Alpha")
        fade:SetFromAlpha(1)
        fade:SetToAlpha(0.45)
        fade:SetDuration(0.6)
        icon.rangePulse = pulse
    end
    if not icon.rangePulse:IsPlaying() then
        icon.rangePulse:Play()
    end
end

local function stopTickerIfIdle()
    if iconTicker and not next(timedIcons) and not next(rangeIcons) then
        iconTicker:Cancel()
        iconTicker = nil
    end
end

local function tickIcons()
    if next(timedIcons) then
        local now = GetTime()
        for icon in pairs(timedIcons) do
            updateDuration(icon, now)
        end
    end
    for icon in pairs(rangeIcons) do
        if icon:IsVisible() then
            updateSpellRange(icon)
        else
            clearRange(icon)
        end
    end
    stopTickerIfIdle()
end

local function startTickerIfNeeded()
    if not iconTicker and (next(timedIcons) or next(rangeIcons)) then
        iconTicker = C_Timer.NewTicker(0.25, tickIcons)
    end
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
    startTickerIfNeeded()
end

local function hideTooltip(icon)
    if GameTooltip and GameTooltip:IsOwned(icon) then
        GameTooltip:Hide()
    end
end

local function showTooltip(icon)
    if not GameTooltip or not icon.unit or icon.retained then
        return
    end
    if icon.spellID and GameTooltip.SetSpellByID then
        GameTooltip:SetOwner(icon, "ANCHOR_RIGHT")
        GameTooltip:SetSpellByID(icon.spellID)
        return
    end
    if not icon.auraID then
        return
    end
    local show = icon.harmful and GameTooltip.SetUnitDebuffByAuraInstanceID
        or (not icon.harmful and GameTooltip.SetUnitBuffByAuraInstanceID)
    if show then
        GameTooltip:SetOwner(icon, "ANCHOR_RIGHT")
        if not pcall(show, GameTooltip, icon.unit, icon.auraID, icon.harmful and "RAID" or nil) then
            hideTooltip(icon)
        end
    end
end

local function createIcon(parent, harmful, borderColor)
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
    if borderColor then
        frame.border = frame:CreateTexture(nil, "OVERLAY")
        frame.border:SetTexture("Interface\\Buttons\\UI-Debuff-Overlays")
        frame.border:SetTexCoord(0.296875, 0.5703125, 0, 0.515625)
        frame.border:SetAllPoints()
        frame.border:SetVertexColor(unpack(borderColor))
    end
    return frame
end

local function hideFrom(icons, first, last)
    for index = first, last do
        local icon = icons[index]
        clearDurationLabel(icon)
        clearRange(icon)
        icon:Hide()
        icon.unit, icon.auraID, icon.spellID = nil, nil, nil
    end
end

function View.InvalidateSupport(state)
    state.supportUnit, state.supportMember = nil, nil
end

function View.Clear(state)
    hideFrom(state.buffs, 1, state.visibleBuffs)
    hideFrom(state.debuffs, 1, state.visibleDebuffs)
    hideFrom(state.missingBuffs, 1, state.visibleMissingBuffs)
    state.visibleBuffs, state.visibleDebuffs, state.visibleMissingBuffs = 0, 0, 0
    state.buffMember = nil
    View.InvalidateSupport(state)
    stopTickerIfIdle()
end

function View.Attach(state)
    local root = CreateFrame("Frame", nil, state.native)
    root:SetAllPoints(state.native)
    root:SetFrameLevel(state.native:GetFrameLevel() + 4)
    state.root = root
end

local function positionIcon(icon, root, anchor, x, row)
    local size, y = row.size, row.dy
    if icon.size ~= size then
        icon:SetSize(size, size)
        if row.party and not row.harmful and not row.borderColor then
            local face, _, flags = icon.count:GetFont()
            if face then
                icon.count:SetFont(face, size / 2, flags)
            end
        end
        icon.size = size
    end
    if icon.x ~= x or icon.y ~= y or icon.anchor ~= anchor then
        icon:ClearAllPoints()
        icon:SetPoint(anchor, root, anchor, x, y)
        icon.x, icon.y, icon.anchor = x, y, anchor
    end
end

local function dimIcon(icon)
    if not icon.retained then
        icon.retained = true
        icon:SetAlpha(0.65)
        icon.count:SetText("")
        clearDurationLabel(icon)
        clearRange(icon)
        icon.cooldown:Clear()
        icon.cooldown:Hide()
        hideTooltip(icon)
        icon.auraID = nil
    end
end

local function showIcon(root, icons, index, unit, aura, anchor, x, row, dimmed)
    local harmful, numeric = row.harmful, row.numeric
    local icon = icons[index]
    if not icon then
        icon = createIcon(root, harmful, row.borderColor)
        icons[index] = icon
    end
    local spellID = row.borderColor == missingBuffBorder and aura.spellID or nil
    if dimmed then
        icon.unit, icon.spellID = unit, spellID
        icon.texture:SetTexture(aura.icon)
        dimIcon(icon)
        positionIcon(icon, root, anchor, x, row)
        icon:Show()
        return
    end
    if icon.retained then
        icon.retained = nil
        icon:SetAlpha(1)
    end
    local auraID = Auras.IsReadable(aura.auraInstanceID) and aura.auraInstanceID or nil
    local dispelSpells = harmful and Auras.GetDispelSpells(aura.dispelName) or nil
    local rebound = icon.unit ~= unit or icon.auraID ~= auraID or icon.spellID ~= spellID
    local tooltipOwned = GameTooltip and GameTooltip:IsOwned(icon)
    if tooltipOwned and rebound then
        hideTooltip(icon)
    end
    if rebound or icon.dispelSpells ~= dispelSpells then
        clearRange(icon)
    end
    icon.unit, icon.auraID, icon.spellID = unit, auraID, spellID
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
    positionIcon(icon, root, anchor, x, row)
    icon:Show()
    if (spellID or dispelSpells) and C_Spell and C_Spell.IsSpellInRange
        and C_Timer.NewTicker and icon.CreateAnimationGroup and icon:IsVisible() then
        icon.dispelSpells = dispelSpells
        rangeIcons[icon] = true
        updateSpellRange(icon)
        startTickerIfNeeded()
    end
    if tooltipOwned and GameTooltip:IsOwned(icon) then
        showTooltip(icon)
    end
end

local function retainIcons(state, icons, row, count, anchor)
    for index = 1, count do
        local icon = icons[index]
        dimIcon(icon)
        positionIcon(icon, state.root, anchor, state.slots[index], row)
    end
    return count
end

local function addBounds(state, left, bottom, right, top)
    state.blockerCount = state.blockerCount + 1
    local bounds = state.blockers[state.blockerCount]
    if not bounds then
        bounds = {}
        state.blockers[state.blockerCount] = bounds
    end
    bounds.left, bounds.bottom, bounds.right, bounds.top = left, bottom, right, top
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
        local textWidth = Auras.IsReadable(stringWidth) and math.min(width, stringWidth)
            or width
        local justify = region:GetJustifyH()
        if justify == "CENTER" then
            left = left + (width - textWidth) / 2
        elseif justify == "RIGHT" then
            left = right - textWidth
        end
        right = left + textWidth
    end
    local ratio = (region:GetEffectiveScale() or scale) / scale
    addBounds(state, left * ratio, bottom * ratio, right * ratio, (bottom + height) * ratio)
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
    local labelHeight = row.numeric and durationFontSize or 0
    local cellWidth = size
    if row.party and not row.harmful and not row.borderColor then
        cellWidth = row.cellWidth
    end
    local side = (cellWidth - size) / 2
    local step = cellWidth + row.spacing
    local count = 0
    local rightAligned = row.harmful and not row.party

    for column = 0, math.floor((row.width - cellWidth) / step) do
        local x = not rightAligned and row.left + column * step
            or row.left + row.width - size - side - column * step
        local right = x + size
        if not isBlocked(state, x, row.bottom, right, row.bottom + size)
            and (labelHeight == 0 or not isBlocked(state, x - side, row.bottom - labelHeight, right + side, row.bottom)) then
            count = count + 1
            state.slots[count] = not rightAligned and x - row.frameLeft or right - row.frameRight
        end
    end

    local harmful = row.harmful
    local icons, retained
    local partyBuffs = row.party and not harmful and not row.borderColor
    local missing = row.borderColor == missingBuffBorder
    local anchor = row.party and "TOPLEFT" or harmful and "BOTTOMRIGHT" or "BOTTOMLEFT"
    if missing then
        icons = state.missingBuffs
        if state.canRetainSupport then
            for index = 1, state.visibleMissingBuffs do
                previousMissing[icons[index].spellID] = true
            end
        end
        count = Auras.CollectMissingPartyBuffs(unit, count, scratchAuras, scratchDimmed, previousMissing)
        for spellID in pairs(previousMissing) do
            previousMissing[spellID] = nil
        end
    else
        local filter = harmful and Auras.PersonalDispels or Auras.Helpful
        local slots, complete = count
        count, complete = Auras.Collect(unit, filter, slots, scratchAuras)
        icons = harmful and state.debuffs or state.buffs
        if partyBuffs then
            local member = row.member
            local visible = not complete and UnitIsVisible and UnitIsVisible(unit)
            if count == 0 and not complete and InCombatLockdown() and member and member == state.buffMember
                and Auras.IsReadable(visible) and visible then
                count, retained = retainIcons(state, icons, row, math.min(slots, state.visibleBuffs), anchor), true
            else
                state.buffMember = count > 0 and member or nil
            end
        elseif harmful and count == 0 and not complete and state.canRetainSupport then
            count, retained = retainIcons(state, icons, row, math.min(slots, state.visibleDebuffs), anchor), true
        end
    end
    if not retained then
        for index = 1, count do
            showIcon(state.root, icons, index, unit, scratchAuras[index], anchor, state.slots[index], row,
                missing and scratchDimmed[index])
            scratchAuras[index] = nil
            scratchDimmed[index] = nil
        end
    end
    if count > 0 and partyBuffs then
        local labelSide = labelHeight > 0 and side or 0
        addBounds(state, row.frameLeft + state.slots[1] - labelSide, row.bottom - labelHeight,
            row.frameLeft + state.slots[count] + size + labelSide, row.bottom + size)
    end
    return count
end

local function partyBarEdges(frame, bottom, scale)
    local bars = frame.ManaBar
    if not bars or not bars:IsVisible() then
        bars = frame.HealthBarContainer
    end
    if bars and bars:IsVisible() then
        local left, lowerEdge = bars:GetLeft(), bars:GetBottom()
        if Auras.IsReadable(left) and Auras.IsReadable(lowerEdge) and left and lowerEdge then
            local ratio = bars:GetEffectiveScale() / scale
            return left * ratio, lowerEdge * ratio
        end
    end
    return nil, bottom
end

local function scaledTop(region, scale)
    local top = region:GetTop()
    if Auras.IsReadable(top) and top then
        return top * (region:GetEffectiveScale() / scale)
    end
end

local function partyLowerLimit(nextFrame, scale, labelHeight)
    if not nextFrame or not nextFrame:IsVisible() then
        return labelHeight
    end
    local top = scaledTop(nextFrame, scale)
    if not top then
        return nil
    end
    local limit = math.max(0, top)
    if labelHeight == 0 then
        return limit
    end

    -- Text can use the blank space above the artwork while the icons stay outside the frame.
    local art = nextFrame.Texture
    local overlay = nextFrame.PartyMemberOverlay
    if not art or not art:IsVisible()
        or overlay and ((overlay.LeaderIcon and overlay.LeaderIcon:IsVisible())
            or (overlay.GuideIcon and overlay.GuideIcon:IsVisible())
            or (overlay.Disconnect and overlay.Disconnect:IsVisible())) then
        return limit + labelHeight
    end
    local artTop = scaledTop(art, scale) or top
    local flash = nextFrame.Flash
    if flash and flash:IsVisible() then
        artTop = math.max(artTop, scaledTop(flash, scale) or top)
    end
    local status = overlay and overlay.Status
    if status and status:IsVisible() then
        artTop = math.max(artTop, scaledTop(status, scale) or top)
    end
    return math.max(limit, labelHeight, artTop + labelHeight)
end

local function usesNumericPartyTimer(options)
    return options.numericIndicator and C_Timer.NewTicker and GetTime
end

function View.UpdatePartyStyle(visibleMembers, options)
    -- Members are discovered from the bottom of the native stack.
    local last = visibleMembers[1]
    if not last then
        return
    end

    local scale = last.native:GetEffectiveScale()
    local gap = partyBarGap
    if options.partyBuffs and usesNumericPartyTimer(options) then
        for _, state in ipairs(visibleMembers) do
            local frame = state.native
            local frameScale = frame:GetEffectiveScale()
            local bottom = frame:GetBottom()
            local lowerLimit = partyLowerLimit(state.nextFrame, frameScale, durationFontSize)
            if Auras.IsReadable(bottom) and bottom and lowerLimit then
                local _, barBottom = partyBarEdges(frame, bottom, frameScale)
                local room = (barBottom - lowerLimit) * (frameScale / scale) - partyIconSize
                if room >= minPartyBarGap - layoutTolerance then
                    gap = math.min(gap, math.max(minPartyBarGap, room))
                end
            end
        end
    end
    partyStyle.scale, partyStyle.gap = scale, gap
end

local function partyScaleRatio(scale)
    return partyStyle.scale and partyStyle.scale / scale or 1
end

local function placePartyRow(state, unit, row, bottom, height, scale)
    local frame = state.native
    local parent = frame:GetParent()
    local gap = parent and parent.spacing or 10
    local ratio = partyScaleRatio(scale)
    row.size, row.cellWidth, row.spacing = partyIconSize * ratio, buffCellWidth * ratio, 0
    local labelHeight = row.numeric and durationFontSize or 0
    local barLeft, barBottom = partyBarEdges(frame, bottom, scale)
    local belowLeft = barLeft or row.frameLeft + 44
    local belowTop = barBottom - partyStyle.gap * ratio
    local lowerLimit = partyLowerLimit(state.nextFrame, scale, labelHeight)
    if lowerLimit and row.numeric then
        -- Native artwork can change between layout passes, for example when a member enters combat.
        belowTop = math.min(barBottom - minPartyBarGap * ratio, math.max(belowTop, lowerLimit + row.size))
    end

    local cellWidth = row.cellWidth
    local screenRight = UIParent and UIParent:GetWidth() * UIParent:GetEffectiveScale() / scale
    local belowWidth = screenRight and math.min(row.width, screenRight - belowLeft) or row.width
    row.party = true
    -- Allow for rounding when converting the shared metrics between frame scales.
    if lowerLimit and belowTop - row.size >= lowerLimit - layoutTolerance and belowWidth >= cellWidth then
        row.left, row.width = belowLeft, belowWidth
        row.dy = belowTop - bottom - height
    else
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

local function placePartySupportRows(state, unit, row, options, bottom, width, height, scale)
    local size = partyIconSize * partyScaleRatio(scale)
    if not UIParent or height < size then
        return 0, 0
    end
    local frame = state.native
    addBlocker(state, frame.NotPresentIcon, scale)
    local screenScale = UIParent:GetEffectiveScale() / scale
    local screenTop = UIParent:GetHeight() * screenScale
    row.left = math.max(0, row.frameRight + margin)
    row.width = math.min(width, UIParent:GetWidth() * screenScale - row.left)
    row.party, row.numeric, row.size, row.spacing = true, false, size, maxIconGap

    -- Align with the trim around the name and bars beside the portrait.
    local frameTop = bottom + height
    local name = frame.Name
    local nameTop = name and name:IsVisible() and scaledTop(name, scale)
    local art = frame.Texture
    local artTop = not nameTop and art and art:IsVisible() and scaledTop(art, scale)
    local upperTop = math.min(frameTop, nameTop and nameTop + 2 or artTop or frameTop)
    local barLeft, barBottom = partyBarEdges(frame, bottom, scale)
    local lowerBottom = barLeft and math.max(bottom, barBottom - 1) or bottom

    local dispelCount, missingCount = 0, 0
    if lowerBottom >= 0 and lowerBottom + size <= screenTop then
        row.harmful, row.borderColor = true, dispelBorder
        row.bottom, row.dy = lowerBottom, lowerBottom + size - frameTop
        dispelCount = placeRow(state, unit, row)
    end

    local upperBottom = upperTop - size
    if options.partyBuffs and Auras.HasKnownPartyBuffs()
        and upperBottom >= 0 and upperTop <= screenTop then
        if dispelCount > 0 and upperBottom < lowerBottom + size then
            addBounds(state, row.frameLeft + state.slots[1], lowerBottom,
                row.frameLeft + state.slots[dispelCount] + size, lowerBottom + size)
        end
        row.harmful, row.borderColor = false, missingBuffBorder
        row.bottom, row.dy = upperBottom, upperTop - frameTop
        missingCount = placeRow(state, unit, row)
    end
    return missingCount, dispelCount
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
    local member = UnitGUID and UnitGUID(unit)
    member = Auras.IsReadable(member) and member or nil
    -- Roster and spellbook events invalidate this history when the client hides the GUID.
    local sameMember = state.supportUnit == unit
        and (not member or not state.supportMember or member == state.supportMember)
    state.canRetainSupport = sameMember and InCombatLockdown() and Auras.CanObserveMember(unit)
    state.supportUnit, state.supportMember = unit, member or sameMember and state.supportMember or nil
    local numeric = state.kind == "party" and usesNumericPartyTimer(options)
    local buffCount, debuffCount, missingCount = 0, 0, 0
    state.blockerCount, state.blockedGeometry = 0, false
    local row = state.row or {}
    state.row = row
    row.member = member
    row.numeric, row.harmful, row.party = numeric, false, false
    row.borderColor = nil
    row.frameLeft, row.frameRight = left, left + width
    row.left, row.width = left, width
    if state.kind == "party" then
        local pet = frame.PetFrame
        addBlocker(state, frame.AuraFrameContainer, scale)
        addBlocker(state, pet, scale)
        addBlocker(state, pet and pet.AuraFrameContainer, scale)
        if options.partyBuffs then
            buffCount = placePartyRow(state, unit, row, bottom, height, scale)
        end
        missingCount, debuffCount = placePartySupportRows(state, unit, row, options, bottom, width, height, scale)
    else
        addBlocker(state, frame.name, scale, true)
        addBlocker(state, frame.roleIcon, scale)
        addBlocker(state, frame.centerStatusIcon, scale)
        local power = frame.powerBar
        local powerHeight = power and power:IsVisible() and power:GetHeight() or 0
        if not Auras.IsReadable(powerHeight) then
            View.Clear(state)
            return
        end
        local offset = compactBottomGap + powerHeight
        row.left, row.width = left + margin, width - 2 * margin
        row.bottom, row.dy = bottom + offset, offset
        local buffSize = math.min(nativeAuraMetrics(BuffFrame, scale), maxCompactIconSize)
        if options.raidDispels then
            local debuffSize, debuffSpacing = nativeAuraMetrics(DebuffFrame, scale)
            debuffSize = math.min(debuffSize, maxCompactIconSize)
            if debuffSize > 0 and debuffSize + offset + margin <= height then
                row.harmful, row.size, row.spacing = true, debuffSize, debuffSpacing
                row.borderColor = dispelBorder
                debuffCount = placeRow(state, unit, row)
                if debuffCount > 0 then
                    -- Reserve through the left edge of the last visible dispel icon.
                    row.width = row.frameRight + state.slots[debuffCount] - debuffSize - margin - row.left
                end
            end
        end
        if options.raidBuffs and Auras.HasKnownPartyBuffs() and buffSize > 0 and buffSize + offset + margin <= height then
            row.harmful, row.size, row.spacing = false, buffSize, compactBuffGap
            row.borderColor = missingBuffBorder
            missingCount = placeRow(state, unit, row)
        end
    end
    hideFrom(state.buffs, buffCount + 1, state.visibleBuffs)
    hideFrom(state.debuffs, debuffCount + 1, state.visibleDebuffs)
    hideFrom(state.missingBuffs, missingCount + 1, state.visibleMissingBuffs)
    state.visibleBuffs, state.visibleDebuffs, state.visibleMissingBuffs = buffCount, debuffCount, missingCount
    stopTickerIfIdle()
end
