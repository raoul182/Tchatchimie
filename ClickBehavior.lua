local _, TC = ...

local function Contains(frame,x,y)
    if not frame or not frame:IsVisible() then
        return false
    end

    local scale = frame:GetEffectiveScale()

    x = x/scale
    y = y/scale

    local l,r = frame:GetLeft(),frame:GetRight()
    local b,t = frame:GetBottom(),frame:GetTop()

    return l and r and b and t
        and x >= l and x <= r
        and y >= b and y <= t
end

local function InsideChat()
    local x,y = GetCursorPosition()

    if Contains(TC.root,x,y)
    or Contains(TC.panel,x,y)
    or Contains(TC.composer,x,y) then
        return true
    end

    for _,w in pairs(TC.detachedWindows or {}) do
        if Contains(w,x,y) then
            return true
        end
    end

    for _,w in pairs(TC.whisperWindows or {}) do
        if Contains(w,x,y) then
            return true
        end
    end

    return false
end

local function OutsideClick()
    if not TC.writing then return end

    local edit = TC.editBox

    if not edit then return end
    if InsideChat() then return end

    -- Ne jamais perdre un brouillon.
    if (edit:GetText() or "") ~= "" then
        return
    end

    if TC.CloseComposer then
        TC.CloseComposer()
    end
end

local function ReinforceTabs()
    for _,tab in ipairs(TC.tabs or {}) do
        local button = tab.button

        if button then
            button:EnableMouse(true)

            if button.EnableMouseClick then
                button:EnableMouseClick(true)
            end

            local parent = button:GetParent()

            button:SetFrameLevel(
                parent:GetFrameLevel()+10
            )
        end
    end
end

local function Install()
    if not TC.root or not TC.editBox then
        return
    end

    ReinforceTabs()

    local originalRefresh = TC.RefreshTabs

    TC.RefreshTabs = function(...)
        originalRefresh(...)
        ReinforceTabs()
    end

    local mouse = CreateFrame("Frame")

    local registered = pcall(
        mouse.RegisterEvent,
        mouse,
        "GLOBAL_MOUSE_DOWN"
    )

    if registered then
        mouse:SetScript("OnEvent",function(_,_,button)
            if button == "LeftButton"
            or button == "RightButton" then
                OutsideClick()
            end
        end)
    else
        -- Compatibilite si l'evenement global
        -- n'est pas disponible sur Forever.

        local previousLeft = false
        local previousRight = false

        mouse:SetScript("OnUpdate",function()
            local left = IsMouseButtonDown("LeftButton")
            local right = IsMouseButtonDown("RightButton")

            if (left and not previousLeft)
            or (right and not previousRight) then
                OutsideClick()
            end

            previousLeft = left
            previousRight = right
        end)
    end

    SLASH_TCHATCHIMIECLIC1 = "/tcclic"

    SlashCmdList.TCHATCHIMIECLIC = function()
        print("Tchatchimie - Diagnostic des onglets")

        for i,tab in ipairs(TC.tabs) do
            local b = tab.button

            if b then
                print(
                    i.." - "..tab.name
                    .." | Visible : "..tostring(b:IsVisible())
                    .." | Souris : "..tostring(b:IsMouseEnabled())
                    .." | Niveau : "..b:GetFrameLevel()
                )
            end
        end

        print("Placez la souris sur General.")

        C_Timer.After(3,function()
            local focus

            if GetMouseFoci then
                local frames = GetMouseFoci()
                focus = frames and frames[1]
            elseif GetMouseFocus then
                focus = GetMouseFocus()
            end

            local general = TC.tabs[1].button

            print(
                "General sous la souris : "
                ..tostring(general:IsMouseOver())
            )

            print(
                "General recoit le clic : "
                ..tostring(focus == general)
            )

            if focus then
                print(
                    "Element survole : "
                    ..tostring(focus:GetName() or "Sans nom")
                )

                if focus.GetFrameLevel then
                    print(
                        "Niveau : "
                        ..focus:GetFrameLevel()
                    )
                end
            end
        end)
    end
end

local loader = CreateFrame("Frame")

loader:RegisterEvent("PLAYER_LOGIN")

loader:SetScript("OnEvent",function(self)
    self:UnregisterAllEvents()
    C_Timer.After(3,Install)
end)