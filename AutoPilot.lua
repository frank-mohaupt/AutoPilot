local FADE_DURATION = 0.6
local TOGGLE_KEY = "X"

local frame = CreateFrame("Frame", nil, WorldFrame)
local hint = CreateFrame("Frame", nil, WorldFrame, "BackdropTemplate")

local onTaxi = false
local uiVisible = true
local currentAlpha = 1
local targetAlpha = 1

hint:SetSize(245, 30)
hint:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 20, 20)
hint:SetFrameStrata("TOOLTIP")
hint:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
})
hint:SetBackdropColor(0, 0, 0, 0.35)
hint:SetAlpha(0.65)

local label = hint:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
label:SetPoint("CENTER")
label:SetTextColor(1, 1, 1)
label:SetShadowColor(0, 0, 0, 1)
label:SetShadowOffset(1, -1)

hint:Hide()

local function UpdateHint()
    if not onTaxi then
        hint:Hide()
        return
    end

    if uiVisible then
        label:SetText(TOGGLE_KEY .. " drücken, um UI auszublenden")
    else
        label:SetText(TOGGLE_KEY .. " drücken, um UI einzublenden")
    end

    hint:Show()
end

local function SetInterfaceVisible(visible)
    uiVisible = visible
    targetAlpha = visible and 1 or 0
    UpdateHint()
end

frame:SetScript("OnUpdate", function(self, elapsed)
    if currentAlpha == targetAlpha then
        return
    end

    local step = elapsed / FADE_DURATION

    if currentAlpha < targetAlpha then
        currentAlpha = math.min(targetAlpha, currentAlpha + step)
    else
        currentAlpha = math.max(targetAlpha, currentAlpha - step)
    end

    UIParent:SetAlpha(currentAlpha)
end)

frame:EnableKeyboard(false)
frame:SetPropagateKeyboardInput(true)

frame:SetScript("OnKeyDown", function(self, key)
    if onTaxi and key == TOGGLE_KEY then
        SetInterfaceVisible(not uiVisible)
    end
end)

local function UpdateFlightState()
    local flying = UnitOnTaxi("player") and true or false

    if flying == onTaxi then
        return
    end

    onTaxi = flying
    frame:EnableKeyboard(onTaxi)
    SetInterfaceVisible(not onTaxi)
end

local events = CreateFrame("Frame")

events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_CONTROL_LOST")
events:RegisterEvent("PLAYER_CONTROL_GAINED")

events:SetScript("OnEvent", function()
    C_Timer.After(0.1, UpdateFlightState)
end)
