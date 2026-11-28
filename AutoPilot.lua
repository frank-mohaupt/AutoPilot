local FADE_DURATION = 0.6

local frame = CreateFrame("Frame", nil, WorldFrame)
local hint = CreateFrame("Frame", nil, WorldFrame, "BackdropTemplate")

local onTaxi = false
local uiVisible = true
local currentAlpha = 1
local targetAlpha = 1

local hiddenCVars = {
    "UnitNameOwn",
    "UnitNameFriendlyPlayerName",
    "UnitNameEnemyPlayerName",
    "UnitNameFriendlyMinionName",
    "UnitNameEnemyMinionName",
    "UnitNameNPC",
    "UnitNameHostleNPC",
    "UnitNameFriendlySpecialNPCName",
    "UnitNameInteractiveNPC",
    "UnitNameNonCombatCreatureName",
    "nameplateShowAll",
    "nameplateShowFriends",
    "nameplateShowEnemies",
    "nameplateShowFriendlyPlayers",
    "nameplateShowFriendlyNpcs",
    "nameplateShowSelf",
}

local savedCVars

local function GetToggleKey()
    return GetBindingKey("TOGGLEUI")
end

local function GetToggleLabel()
    local key = GetToggleKey()
    if not key then
        return nil
    end

    return key:gsub("ALT%-", "Alt+")
              :gsub("CTRL%-", "Ctrl+")
              :gsub("SHIFT%-", "Shift+")
end

local function IsToggleKey(key)
    local binding = GetToggleKey()
    if not binding then
        return false
    end

    local pressed = key

    if IsShiftKeyDown() then
        pressed = "SHIFT-" .. pressed
    end

    if IsControlKeyDown() then
        pressed = "CTRL-" .. pressed
    end

    if IsAltKeyDown() then
        pressed = "ALT-" .. pressed
    end

    return pressed == binding
end

local function HideWorldNames()
    if savedCVars then
        return
    end

    savedCVars = {}

    for _, name in ipairs(hiddenCVars) do
        local value = GetCVar(name)

        if value ~= nil then
            savedCVars[name] = value
            SetCVar(name, "0")
        end
    end
end

local function RestoreWorldNames()
    if not savedCVars then
        return
    end

    for name, value in pairs(savedCVars) do
        SetCVar(name, value)
    end

    savedCVars = nil
end

hint:SetSize(245, 30)
hint:SetPoint("BOTTOMLEFT", WorldFrame, "BOTTOMLEFT", 20, 20)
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

    local key = GetToggleLabel()

    if key then
        local action = uiVisible and "auszublenden" or "einzublenden"
        label:SetText(key .. " drücken, um UI " .. action)
    else
        label:SetText("Interface-Taste nicht belegt")
    end

    hint:Show()
end

local function SetInterfaceVisible(visible)
    uiVisible = visible
    targetAlpha = visible and 1 or 0

    if visible then
        UIParent:Show()
        RestoreWorldNames()
    else
        HideWorldNames()
    end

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

    if currentAlpha == 0 then
        UIParent:Hide()
    end
end)

frame:EnableKeyboard(false)
frame:SetPropagateKeyboardInput(true)

frame:SetScript("OnKeyDown", function(self, key)
    local toggle = onTaxi and IsToggleKey(key)

    self:SetPropagateKeyboardInput(not toggle)

    if toggle then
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

local events = CreateFrame("Frame", nil, WorldFrame)

events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_CONTROL_LOST")
events:RegisterEvent("PLAYER_CONTROL_GAINED")
events:RegisterEvent("UPDATE_BINDINGS")

events:SetScript("OnEvent", function(self, event)
    if event == "UPDATE_BINDINGS" then
        UpdateHint()
    else
        C_Timer.After(0.1, UpdateFlightState)
    end
end)
