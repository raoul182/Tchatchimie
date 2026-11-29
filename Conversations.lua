local _, TC = ...

TC.tabs = {
    {
        name="Général",
        kind="SAY",
        color={1,0.65,0.35}
    },
    {
        name="Guilde",
        kind="GUILD",
        color={0.25,1,0.25}
    },
    {
        name="Groupe",
        kind="PARTY",
        color={0.67,0.67,1}
    },
    {
        name=UnitName("player") or "Personnage",
        kind="SAY",
        color={0.914,0.906,0.855}
    },
    {
        name="Journal",
        kind=nil,
        color={0.588,0.616,0.647}
    }
}

TC.selected = 1
TC.priorityTab = 1

local medals = {
    {0.88,0.71,0.3},
    {0.76,0.79,0.83},
    {0.72,0.45,0.28}
}

function TC.RefreshTabs()
    local order = {}

    for i,tab in ipairs(TC.tabs) do
        if tab.detached then
            tab.button:Hide()
        else
            tab.button:Show()
            table.insert(order,i)
        end
    end

    if #order == 0 then return end

    local previous = {}

    for position,index in ipairs(TC.tabOrder or {}) do
        previous[index] = position
    end

    table.sort(order,function(a,b)
        if a == b then return false end

        if a == TC.priorityTab then return true end
        if b == TC.priorityTab then return false end

        if TC.keepTabOrder then
            return (previous[a] or 100+a)
                < (previous[b] or 100+b)
        end

        local na = TC.tabs[a].unread
        local nb = TC.tabs[b].unread

        if na == nb then return a < b end

        return na > nb
    end)

    TC.tabOrder = order

    local cfg = TC.db.interfaceOptions
    local gap = cfg and cfg.tabGap or 8
    local width = (
        TC.root:GetWidth() - gap*(#order-1)
    )/#order

    for position,index in ipairs(order) do
        local tab = TC.tabs[index]
        local button = tab.button
        local c = tab.color

        button:ClearAllPoints()
        local height = cfg and cfg.tabHeight or 44

        button:SetSize(width,height)

        if button.label and cfg then
            local font,_,flags = button.label:GetFont()

            if font then
                button.label:SetFont(
                    font,cfg.tabFont,flags
                )
            end
        end

        button:SetPoint(
            "LEFT",TC.root,"LEFT",
            (position-1)*(width+gap),0
        )

        local medal

        if index == TC.selected then
            medal = medals[1]
        elseif position <= 3 and tab.unread > 0 then
            medal = medals[position]
        end

        if medal then
            button:SetBackdropBorderColor(
                medal[1],medal[2],medal[3],1
            )
        else
            button:SetBackdropBorderColor(
                c[1],c[2],c[3],0.3
            )
        end

        button:SetBackdropColor(
            c[1]*0.09,c[2]*0.09,c[3]*0.09,0.95
        )

        local fill = math.min(tab.unread,10)*0.08

        if fill > 0 then
            button.liquid:SetHeight(
                math.max(1,height-6)*fill
            )
            button.liquid:Show()
        else
            button.liquid:Hide()
        end

        if tab.unread > 0 then
            button.count:SetText(
                tab.unread >= 10 and "+9"
                or tostring(tab.unread)
            )
        else
            button.count:SetText("")
        end
    end
end

function TC.SelectTab(index)
    TC.keepTabOrder = false
    TC.priorityTab = index
    TC.selected = index

    local tab = TC.tabs[index]
    tab.unread = 0

    TC.view:Clear()

    for _,entry in ipairs(tab.history) do
        TC.view:AddMessage(
            entry.text,entry.r,entry.g,entry.b
        )
    end

    TC.view:ScrollToBottom()
    TC.RefreshTabs()
    TC.SetExpanded(true)

    if TC.OpenComposer and tab.kind then
        TC.OpenComposer(tab)
    elseif TC.CloseComposer then
        TC.CloseComposer()
    end
end

local function AddMessage(index,text,r,g,b,system)
    local tab = TC.tabs[index]

    table.insert(tab.history,{
        text=text,r=r,g=g,b=b
    })

    if #tab.history > 500 then
        table.remove(tab.history,1)
    end

    if tab.detached and TC.ReceiveDetachedMessage then
        TC.ReceiveDetachedMessage(index,text,r,g,b,system)
    elseif index == TC.selected then
        TC.view:AddMessage(text,r,g,b)
    elseif not system then
        tab.unread = tab.unread + 1
    end
end

local routes = {
    CHAT_MSG_CHANNEL=1,
    CHAT_MSG_WHISPER=4,
    CHAT_MSG_WHISPER_INFORM=4,
    CHAT_MSG_GUILD=2,
    CHAT_MSG_OFFICER=2,
    CHAT_MSG_PARTY=3,
    CHAT_MSG_PARTY_LEADER=3,
    CHAT_MSG_RAID=3,
    CHAT_MSG_RAID_LEADER=3,
    CHAT_MSG_INSTANCE_CHAT=3,
    CHAT_MSG_SAY=4,
    CHAT_MSG_YELL=4,
    CHAT_MSG_EMOTE=4,
    CHAT_MSG_TEXT_EMOTE=4,
    CHAT_MSG_MONSTER_SAY=4,
    CHAT_MSG_MONSTER_YELL=4,
    CHAT_MSG_MONSTER_EMOTE=4,
    CHAT_MSG_LOOT=5,
    CHAT_MSG_MONEY=5,
    CHAT_MSG_SKILL=5,
    CHAT_MSG_TRADESKILLS=5,
    CHAT_MSG_COMBAT_XP_GAIN=5,
    CHAT_MSG_COMBAT_FACTION_CHANGE=5,
    CHAT_MSG_SYSTEM=1,
    UI_ERROR_MESSAGE=0
}

local function Receive(_,event,...)
    local message,author = ...

    if event == "UI_ERROR_MESSAGE" then
        message = author
        author = nil
    end

    if type(message) ~= "string" then return end

    local index = routes[event]
    if index == nil then return end

    local key = event:gsub("^CHAT_MSG_","")

    local color = ChatTypeInfo
        and ChatTypeInfo[key]

    local r,g,b = 1,1,1

    if color then
        r,g,b = color.r,color.g,color.b
    end

    if event == "UI_ERROR_MESSAGE" then
        r,g,b = 1,0.2,0.2
    end

    local text = message

    if index ~= 0 and author and author ~= ""
    and index ~= 5 then
        local playerEvents = {
            CHAT_MSG_CHANNEL=true,
            CHAT_MSG_WHISPER=true,
            CHAT_MSG_WHISPER_INFORM=true,
            CHAT_MSG_GUILD=true,
            CHAT_MSG_OFFICER=true,
            CHAT_MSG_PARTY=true,
            CHAT_MSG_PARTY_LEADER=true,
            CHAT_MSG_RAID=true,
            CHAT_MSG_RAID_LEADER=true,
            CHAT_MSG_INSTANCE_CHAT=true,
            CHAT_MSG_SAY=true,
            CHAT_MSG_YELL=true,
            CHAT_MSG_EMOTE=true
        }

        if playerEvents[event]
        and not author:find("|",1,true) then
            text = "|Hplayer:"..author.."|h["
                ..author.."]|h : "..message
        else
            text = "["..author.."] : "..message
        end
    end

    if event == "CHAT_MSG_CHANNEL" then
        local channel = select(4,...)

        if channel then
            text = "["..channel.."] "..text
        end
    end

    local system = event == "CHAT_MSG_SYSTEM"
        or event == "UI_ERROR_MESSAGE"

    for i=1,#TC.tabs do
        local allowed

        if TC.AllowsMessage then
            allowed = TC.AllowsMessage(i,event,index)
        else
            allowed = index == 0 or index == i
        end

        if allowed then
            AddMessage(i,text,r,g,b,system)
        end
    end

    TC.RefreshTabs()
end

function TC.InitializeConversations()
    for i,tab in ipairs(TC.tabs) do
        tab.history = {}
        tab.unread = 0

        local button = CreateFrame(
            "Button",nil,TC.root,"BackdropTemplate"
        )

        button:SetBackdrop({
            bgFile="Interface\\Buttons\\WHITE8X8",
            edgeFile="Interface\\Buttons\\WHITE8X8",
            edgeSize=2
        })

        local liquid = button:CreateTexture(nil,"ARTWORK")

        liquid:SetPoint("BOTTOMLEFT",3,3)
        liquid:SetPoint("BOTTOMRIGHT",-3,3)

        liquid:SetColorTexture(
            tab.color[1],
            tab.color[2],
            tab.color[3],
            0.65
        )

        button.liquid = liquid

        local label = button:CreateFontString(
            nil,"OVERLAY","GameFontHighlight"
        )

        label:SetPoint("CENTER",0,0)
        label:SetText(tab.name)
        button.label = label

        local font,_,flags = label:GetFont()

        if font then
            label:SetFont(font,14,flags)
        end

        label:SetTextColor(
            tab.color[1],tab.color[2],tab.color[3]
        )

        local count = button:CreateFontString(
            nil,"OVERLAY","GameFontNormalSmall"
        )

        count:SetPoint("TOPRIGHT",-5,-4)
        button.count = count

        button:RegisterForClicks("LeftButtonDown")

        button:SetScript("OnClick",function()
            TC.SelectTab(i)
        end)

        tab.button = button
    end

    TC.RefreshTabs()

    local events = CreateFrame("Frame")

    for event in pairs(routes) do
        pcall(events.RegisterEvent,events,event)
    end

    events:SetScript("OnEvent",Receive)

    TC.view:AddMessage(
        "Bienvenue dans Tchatchimie — Alpha 1",
        0.9,0.75,0.4
    )
end