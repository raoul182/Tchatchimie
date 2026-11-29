local _, TC = ...

local connections = {}
local mainComposer
local mainDestination

local GOLD = {0.88,0.71,0.30}
local BORDER = 2
local SIDE = 8

local function Bounds(frame)
    if not frame then return end

    local l,r = frame:GetLeft(),frame:GetRight()
    local b,t = frame:GetBottom(),frame:GetTop()

    if not l or not r or not b or not t then
        return
    end

    local scale = frame:GetEffectiveScale()
        /UIParent:GetEffectiveScale()

    return {
        l=l*scale,
        r=r*scale,
        b=b*scale,
        t=t*scale
    }
end

local function CreateConnection(owner)
    local frame = CreateFrame("Frame",nil,UIParent)

    frame:SetAllPoints(UIParent)
    frame:SetFrameStrata(owner:GetFrameStrata())
    frame:SetFrameLevel(owner:GetFrameLevel()+20)
    frame:EnableMouse(false)

    frame:Hide()

    return {
        frame=frame,
        textures={},
        used=0
    }
end

local function Draw(c,l,b,r,t,red,green,blue,alpha)
    if r-l < 0.01 or t-b < 0.01 then return end

    c.used = c.used+1

    local texture = c.textures[c.used]

    if not texture then
        texture = c.frame:CreateTexture(
            nil,"ARTWORK"
        )

        c.textures[c.used] = texture
    end

    texture:ClearAllPoints()

    texture:SetPoint(
        "BOTTOMLEFT",UIParent,
        "BOTTOMLEFT",l,b
    )

    texture:SetSize(r-l,t-b)

    texture:SetColorTexture(
        red,green,blue,alpha
    )

    texture:Show()
end

local function Gold(c,l,b,r,t)
    Draw(
        c,l,b,r,t,
        GOLD[1],GOLD[2],GOLD[3],1
    )
end

local function Finish(c)
    for i=c.used+1,#c.textures do
        c.textures[i]:Hide()
    end
end

local function Restore(c)
    if not c then return end

    c.frame:Hide()
    c.signature = nil

    local button = c.button
    local composer = c.composer
    local tab = c.tab

    if button and button.tcGlassConnected then
        button.tcGlassConnected = nil

        if tab then
            local color = tab.color

            button:SetBackdropColor(
                color[1]*0.09,
                color[2]*0.09,
                color[3]*0.09,0.95
            )
        end

        button:SetBackdropBorderColor(
            GOLD[1],GOLD[2],GOLD[3],1
        )
    end

    if composer and composer.tcGlassConnected then
        composer.tcGlassConnected = nil

        composer:SetBackdropColor(
            0.08,0.1,0.12,
            TC.db.appearance.composerOpacity
        )

        local kind = tab and tab.kind

        if TC.editBox:GetParent() == composer
        and TC.writing then
            kind = TC.editBox:GetAttribute("chatType")
        end

        local color = kind and ChatTypeInfo
            and ChatTypeInfo[kind]

        if color then
            composer:SetBackdropBorderColor(
                color.r,color.g,color.b,0.65
            )
        else
            composer:SetBackdropBorderColor(
                0.3,0.33,0.36,0.8
            )
        end
    end

    c.button = nil
    c.composer = nil
    c.tab = nil
end

local function AddRect(rects,l,b,r,t,bridge)
    if r-l < 0.01 or t-b < 0.01 then return end

    rects[#rects+1] = {
        l=l,b=b,r=r,t=t,
        bridge=bridge
    }
end

local function UniqueSorted(values)
    table.sort(values)

    local result = {}

    for _,v in ipairs(values) do
        if #result == 0
        or math.abs(v-result[#result]) > 0.01 then
            result[#result+1] = v
        end
    end

    return result
end

local function Covered(rects,x,y)
    for _,r in ipairs(rects) do
        if x >= r.l and x <= r.r
        and y >= r.b and y <= r.t then
            return true
        end
    end

    return false
end

-- Dessiner uniquement le contour exterieur
-- de l'union des rectangles.

local function DrawUnion(c,rects,r,g,b,a)
    local xs,ys = {},{}

    for _,rect in ipairs(rects) do
        xs[#xs+1] = rect.l
        xs[#xs+1] = rect.r
        ys[#ys+1] = rect.b
        ys[#ys+1] = rect.t
    end

    xs = UniqueSorted(xs)
    ys = UniqueSorted(ys)

    local cells = {}

    for i=1,#xs-1 do
        cells[i] = {}

        for j=1,#ys-1 do
            local x = (xs[i]+xs[i+1])/2
            local y = (ys[j]+ys[j+1])/2

            cells[i][j] = Covered(rects,x,y)
        end
    end

    local function Inside(i,j)
        return cells[i] and cells[i][j]
    end

    -- Remplissage des raccords seulement.
    -- Les fonds des deux cadres restent natifs.

    for i=1,#xs-1 do
        for j=1,#ys-1 do
            if Inside(i,j) then
                local x = (xs[i]+xs[i+1])/2
                local y = (ys[j]+ys[j+1])/2

                local native = false

                for _,rect in ipairs(rects) do
                    if not rect.bridge
                    and x >= rect.l and x <= rect.r
                    and y >= rect.b and y <= rect.t then
                        native = true
                        break
                    end
                end

                if not native then
                    Draw(
                        c,
                        xs[i],ys[j],
                        xs[i+1],ys[j+1],
                        r,g,b,a
                    )
                end
            end
        end
    end

    -- Les aretes interieures sont ignorees.

    for i=1,#xs-1 do
        for j=1,#ys-1 do
            if Inside(i,j) then
                local l = xs[i]
                local right = xs[i+1]
                local bottom = ys[j]
                local top = ys[j+1]

                local bx = math.min(
                    BORDER,right-l
                )

                local by = math.min(
                    BORDER,top-bottom
                )

                if not Inside(i-1,j) then
                    Gold(
                        c,l,bottom,l+bx,top
                    )
                end

                if not Inside(i+1,j) then
                    Gold(
                        c,right-bx,bottom,right,top
                    )
                end

                if not Inside(i,j-1) then
                    Gold(
                        c,l,bottom,right,bottom+by
                    )
                end

                if not Inside(i,j+1) then
                    Gold(
                        c,l,top-by,right,top
                    )
                end
            end
        end
    end
end

local function Render(key,owner,button,composer,tab)
    local c = connections[key]

    if not button or not composer or not tab
    or not button:IsVisible()
    or not composer:IsVisible() then
        Restore(c)
        return
    end

    local a = Bounds(button)
    local b = Bounds(composer)

    if not a or not b then
        Restore(c)
        return
    end

    if not c then
        c = CreateConnection(owner)
        connections[key] = c
    end

    if c.button and (
        c.button ~= button
        or c.composer ~= composer
    ) then
        Restore(c)

        -- Retablir le classement des anciens onglets.
        TC.RefreshTabs()
    end

    c.button = button
    c.composer = composer
    c.tab = tab

    button.tcGlassConnected = true
    composer.tcGlassConnected = true

    local color = tab.color
    local opacity = TC.db.appearance.composerOpacity

    local red = color[1]*0.16
    local green = color[2]*0.16
    local blue = color[3]*0.16

    -- Meme couleur et meme opacite.
    -- Les textes restent independants.

    button:SetBackdropColor(
        red,green,blue,opacity
    )

    composer:SetBackdropColor(
        red,green,blue,opacity
    )

    button:SetBackdropBorderColor(0,0,0,0)
    composer:SetBackdropBorderColor(0,0,0,0)

    local cfg = TC.db.interfaceOptions

    local signature = table.concat({
        a.l,a.r,a.b,a.t,
        b.l,b.r,b.b,b.t,
        red,green,blue,opacity,
        cfg.tabsPosition,
        cfg.composerPosition
    },":")

    if c.signature == signature
    and c.frame:IsShown() then
        return
    end

    c.signature = signature
    c.used = 0

    local rects = {}

    AddRect(
        rects,a.l,a.b,a.r,a.t,false
    )

    AddRect(
        rects,b.l,b.b,b.r,b.t,false
    )

    local adjacent =
        cfg.tabsPosition == cfg.composerPosition

    local below = a.t <= b.b

    if adjacent then
        local left = math.min(a.l,b.l)
        local right = math.min(a.r,b.r)

        if right > left then
            if below then
                AddRect(
                    rects,left,a.t,right,b.b,true
                )
            else
                AddRect(
                    rects,left,b.t,right,a.b,true
                )
            end
        end
    else
        -- Passage lateral hors du texte.

        local left = math.min(a.l,b.l)
        local right = left+SIDE

        local startY = below and a.t or a.b
        local endY = (b.b+b.t)/2

        AddRect(
            rects,left,
            math.min(startY,endY-SIDE/2),
            right,
            math.max(startY,endY+SIDE/2),
            true
        )

        AddRect(
            rects,left,endY-SIDE/2,
            math.max(right,b.l),
            endY+SIDE/2,true
        )
    end

    DrawUnion(
        c,rects,red,green,blue,opacity
    )

    Finish(c)
    c.frame:Show()
end

function TC.RefreshGlassConnections()
    if not TC.db.glassConnection.enabled then
        for _,c in pairs(connections) do
            Restore(c)
        end

        return
    end

    local selected = TC.tabs[TC.selected]

    if selected and not selected.detached then
        Render(
            "main",TC.root,
            selected.button,
            mainComposer,
            selected
        )
    else
        Restore(connections.main)
    end

    for index,w in pairs(TC.detachedWindows or {}) do
        local tab = TC.tabs[index]

        if tab and tab.detached and w:IsVisible() then
            Render(
                index,w,
                w.header,
                w.composer,
                tab
            )
        else
            Restore(connections[index])
        end
    end
end

-- ==========================================
-- CHUCHOTEMENTS : CONVERSATION JEU DE ROLE
-- ==========================================

local routingWhisper = false

local routeKinds = {
    CHANNEL=1,
    GUILD=2,
    OFFICER=2,
    PARTY=3,
    RAID=3,
    RAID_WARNING=3,
    INSTANCE_CHAT=3,
    SAY=4,
    YELL=4,
    EMOTE=4,
    WHISPER=4
}

function TC.RouteIndex(kind)
    return routeKinds[kind]
end

local function ActiveIndex()
    local edit = TC.editBox

    for index,w in pairs(TC.detachedWindows or {}) do
        if edit:GetParent() == w.composer then
            return index
        end
    end

    return TC.selected
end

local function RouteWhisper()
    if routingWhisper then return end

    local edit = TC.editBox

    if not edit or not edit:IsVisible()
    or not edit:HasFocus() then
        return
    end

    local kind = edit:GetAttribute("chatType")
    local index = TC.RouteIndex(kind)

    if not index then return end

    local target = edit:GetAttribute("tellTarget")
    local channel = edit:GetAttribute("channelTarget")

    if kind == "WHISPER"
    and (not target or target == "") then
        return
    end

    local previousIndex = ActiveIndex()

    if previousIndex == index then return end

    local text = edit:GetText() or ""
    local cursor = edit:GetCursorPosition() or 0
    local previousTab = TC.tabs[previousIndex]

    local saved = {}

    local keys = {
        "draft",
        "draftCursor",
        "draftKind",
        "draftTarget",
        "draftChannel"
    }

    if previousTab then
        for _,key in ipairs(keys) do
            saved[key] = previousTab[key]
        end
    end

    routingWhisper = true

    local ok,err = pcall(function()
        TC.SelectTab(index)

        if previousTab then
            for _,key in ipairs(keys) do
                previousTab[key] = saved[key]
            end
        end

        edit:SetAttribute("chatType",kind)
        edit:SetAttribute("tellTarget",target)
        edit:SetAttribute("channelTarget",channel)

        edit:SetText(text)
        edit:SetCursorPosition(math.min(cursor,#text))

        TC.writing = true
        TC.SetExpanded(true)
        TC.composer:Show()
        TC.UpdateMessageArea()

        edit:Show()
        edit:SetFocus()

        if ChatEdit_UpdateHeader then
            ChatEdit_UpdateHeader(edit)
        end

        TC.SyncComposerAppearance()

        local color = ChatTypeInfo and ChatTypeInfo[kind]

        if color then
            edit:SetTextColor(color.r,color.g,color.b)
            TC.destinationLabel:SetTextColor(
                color.r,color.g,color.b
            )
        end

        TC.RefreshGlassConnections()
    end)

    routingWhisper = false

    if not ok then
        table.insert(TC.errors,"Routage: "..tostring(err))
    end
end

function TC.InitializeGlassConnection()
    TC.db.glassConnection =
        TC.db.glassConnection or {
            enabled=true
        }

    mainComposer = TC.composer
    mainDestination = TC.destinationLabel

    local originalWhisper = TC.OpenWhisper

    TC.OpenWhisper = function(name)
        if not name or name == "" then return end

        routingWhisper = true

        if ActiveIndex() ~= 4 then
            TC.SelectTab(4)
        end

        originalWhisper(name)

        routingWhisper = false

        TC.RefreshGlassConnections()
    end

    -- Les menus natifs et les commandes /w
    -- passent egalement par le champ Blizzard.

    local pending = false

    local function ScheduleWhisper()
        if routingWhisper or pending then return end

        pending = true

        C_Timer.After(0,function()
            pending = false
            RouteWhisper()
        end)
    end

    TC.editBox:HookScript(
        "OnAttributeChanged",
        function(_,name)
            if name == "chatType"
            or name == "tellTarget"
            or name == "channelTarget" then
                ScheduleWhisper()
            end
        end
    )

    TC.editBox:HookScript(
        "OnShow",ScheduleWhisper
    )

    TC.editBox:HookScript(
        "OnTextChanged",ScheduleWhisper
    )

    TC.editBox:HookScript(
        "OnEditFocusGained",ScheduleWhisper
    )

    local observer = CreateFrame("Frame")
    local elapsed = 0

    observer:SetScript("OnUpdate",function(_,dt)
        elapsed = elapsed+dt

        if elapsed < 0.03 then return end

        elapsed = 0

        RouteWhisper()
        TC.RefreshGlassConnections()
    end)

    TC.glassConnectionObserver = observer

    SLASH_TCHATCHIMIEGLASS1 = "/tcliaison"

    SlashCmdList.TCHATCHIMIEGLASS = function()
        local cfg = TC.db.glassConnection

        cfg.enabled = not cfg.enabled

        TC.RefreshGlassConnections()
        TC.RefreshTabs()

        if UIErrorsFrame then
            UIErrorsFrame:AddMessage(
                cfg.enabled
                    and "Liaison graphique activée."
                    or "Liaison graphique désactivée.",
                0.9,0.75,0.4
            )
        end
    end

    TC.RefreshGlassConnections()
end