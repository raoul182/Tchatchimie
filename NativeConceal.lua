local _, TC = ...

local function Conceal(frame)
    if not frame then return end

    if frame == TC.editBox then return end
    if frame == ChatFrame1EditBox then return end

    if frame.SetAlpha and frame:GetAlpha() ~= 0 then
        frame:SetAlpha(0)
    end

    if frame.EnableMouse then
        frame:EnableMouse(false)
    end

    if frame.EnableMouseWheel then
        frame:EnableMouseWheel(false)
    end
end

local function ConcealNativeChat()
    if not TC.root then return end

    for i=1,math.max(NUM_CHAT_WINDOWS or 10,50) do
        local name = "ChatFrame"..i

        Conceal(_G[name])
        Conceal(_G[name.."Tab"])
        Conceal(_G[name.."ButtonFrame"])
        Conceal(_G[name.."ScrollBar"])
        Conceal(_G[name.."ResizeButton"])
        Conceal(_G[name.."MinimizeButton"])
    end

    Conceal(GeneralDockManager)
    Conceal(ChatFrameMenuButton)
    Conceal(ChatFrameChannelButton)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")

loader:SetScript("OnEvent",function(self)
    self:UnregisterAllEvents()

    C_Timer.After(3,function()
        if not TC.root then return end

        ConcealNativeChat()

        C_Timer.NewTicker(
            0.10,ConcealNativeChat
        )
    end)
end)