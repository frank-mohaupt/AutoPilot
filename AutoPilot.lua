local frame = CreateFrame("Frame")

local function UpdateInterface()
    UIParent:SetShown(not UnitOnTaxi("player"))
end

local function ScheduleUpdate()
    C_Timer.After(0.1, UpdateInterface)
end

frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PLAYER_CONTROL_LOST")
frame:RegisterEvent("PLAYER_CONTROL_GAINED")

frame:SetScript("OnEvent", ScheduleUpdate)
