local _, TC = ...

local categories = {
    {"DISCUSSION", {
        {"Dire", {"CHAT_MSG_SAY"}},
        {"Crier", {"CHAT_MSG_YELL"}},
        {"Emotes", {
            "CHAT_MSG_EMOTE",
            "CHAT_MSG_TEXT_EMOTE"
        }},
        {"Chuchotements", {
            "CHAT_MSG_WHISPER",
            "CHAT_MSG_WHISPER_INFORM"
        }},
        {"Guilde", {"CHAT_MSG_GUILD"}},
        {"Officier", {"CHAT_MSG_OFFICER"}},
        {"Groupe", {
            "CHAT_MSG_PARTY",
            "CHAT_MSG_PARTY_LEADER"
        }},
        {"Raid", {
            "CHAT_MSG_RAID",
            "CHAT_MSG_RAID_LEADER"
        }},
        {"Instance", {"CHAT_MSG_INSTANCE_CHAT"}}
    }},
    {"CANAUX", {
        {"Canaux publics", {"CHAT_MSG_CHANNEL"}}
    }},
    {"AUTRES", {
        {"Messages système", {"CHAT_MSG_SYSTEM"}},
        {"Erreurs", {"UI_ERROR_MESSAGE"}},
        {"Messages des créatures", {
            "CHAT_MSG_MONSTER_SAY",
            "CHAT_MSG_MONSTER_YELL",
            "CHAT_MSG_MONSTER_EMOTE"
        }},
        {"Butin", {"CHAT_MSG_LOOT"}},
        {"Argent", {"CHAT_MSG_MONEY"}},
        {"Compétences", {"CHAT_MSG_SKILL"}},
        {"Artisanat", {"CHAT_MSG_TRADESKILLS"}},
        {"Expérience", {"CHAT_MSG_COMBAT_XP_GAIN"}},
        {"Réputation", {
            "CHAT_MSG_COMBAT_FACTION_CHANGE"
        }}
    }}
}

local defaults = {
    CHAT_MSG_CHANNEL=1,
    CHAT_MSG_SYSTEM=1,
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
    CHAT_MSG_WHISPER=4,
    CHAT_MSG_WHISPER_INFORM=4,
    CHAT_MSG_MONSTER_SAY=4,
    CHAT_MSG_MONSTER_YELL=4,
    CHAT_MSG_MONSTER_EMOTE=4,
    CHAT_MSG_LOOT=5,
    CHAT_MSG_MONEY=5,
    CHAT_MSG_SKILL=5,
    CHAT_MSG_TRADESKILLS=5,
    CHAT_MSG_COMBAT_XP_GAIN=5,
    CHAT_MSG_COMBAT_FACTION_CHANGE=5,
    UI_ERROR_MESSAGE=0
}

local function Database(index)
    TchatchimieDB = TchatchimieDB or {}
    TchatchimieDB.chatFilters =
        TchatchimieDB.chatFilters or {}

    local db = TchatchimieDB.chatFilters

    db[index] = db[index] or {}

    return db[index]
end

function TC.AllowsMessage(index,event,fallback)
    local db = Database(index)

    if db[event] ~= nil then
        return db[event]
    end

    local route = defaults[event]

    if route == nil then
        route = fallback
    end

    return route == 0 or route == index
end

local function ActiveIndex()
    for index,w in pairs(TC.detachedWindows or {}) do
        if w.composer == TC.composer then
            return index
        end
    end

    return TC.selected or 1
end

local frame
local currentIndex
local rows = {}
local title

local function Refresh()
    local tab = TC.tabs[currentIndex]
    if not tab then return end

    title:SetText(
        "Configuration - "..tab.name
    )

    for _,row in ipairs(rows) do
        local checked = true

        for _,event in ipairs(row.events) do
            if not TC.AllowsMessage(
                currentIndex,event,defaults[event]
            ) then
                checked = false
                break
            end
        end

        row.button:SetChecked(checked)
    end
end

local function CreateSettings()
    frame = TC.CreatePanel(
        UIParent,0.035,0.045,0.055,0.98
    )

    frame:SetSize(540,550)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")

    frame:SetScript("OnDragStart",function(self)
        self:StartMoving()
    end)

    frame:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
    end)

    title = frame:CreateFontString(
        nil,"OVERLAY","GameFontNormalLarge"
    )

    title:SetPoint("TOPLEFT",20,-18)

    local close = CreateFrame(
        "Button",nil,frame,"UIPanelCloseButton"
    )

    close:SetPoint("TOPRIGHT",-4,-4)

    local info = frame:CreateFontString(
        nil,"OVERLAY","GameFontHighlightSmall"
    )

    info:SetPoint("TOPLEFT",20,-50)
    info:SetText(
        "Les modifications sont enregistrées immédiatement."
    )

    local y = -82

    for index,tab in ipairs(TC.tabs) do
        local b = CreateFrame(
            "Button",nil,frame,"UIPanelButtonTemplate"
        )

        b:SetSize(96,24)
        b:SetPoint("TOPLEFT",20+(index-1)*101,y)
        b:SetText(tab.name)

        b:SetScript("OnClick",function()
            currentIndex = index
            Refresh()
        end)
    end

    local function AddCategory(category,x,y)
        local heading = frame:CreateFontString(
            nil,"OVERLAY","GameFontNormal"
        )

        heading:SetPoint("TOPLEFT",x,y)
        heading:SetText(category[1])

        y = y-25

        for _,item in ipairs(category[2]) do
            local check = CreateFrame(
                "CheckButton",nil,frame,
                "UICheckButtonTemplate"
            )

            check:SetSize(24,24)
            check:SetPoint("TOPLEFT",x,y)

            local label = frame:CreateFontString(
                nil,"OVERLAY","GameFontHighlight"
            )

            label:SetPoint("LEFT",check,"RIGHT",4,0)
            label:SetText(item[1])

            local events = item[2]

            check:SetScript("OnClick",function(self)
                local db = Database(currentIndex)
                local value = not not self:GetChecked()

                for _,event in ipairs(events) do
                    db[event] = value
                end
            end)

            table.insert(rows,{
                button=check,
                events=events
            })

            y = y-29
        end

        return y
    end

    local leftY = AddCategory(categories[1],20,-125)
    AddCategory(categories[2],20,leftY-12)
    AddCategory(categories[3],285,-125)

    local reset = CreateFrame(
        "Button",nil,frame,"UIPanelButtonTemplate"
    )

    reset:SetSize(220,26)
    reset:SetPoint("BOTTOMLEFT",20,20)
    reset:SetText("Réinitialiser cet onglet")

    reset:SetScript("OnClick",function()
        TchatchimieDB.chatFilters[currentIndex] = {}
        Refresh()
    end)

    local done = CreateFrame(
        "Button",nil,frame,"UIPanelButtonTemplate"
    )

    done:SetSize(110,26)
    done:SetPoint("BOTTOMRIGHT",-20,20)
    done:SetText("Fermer")
    done:SetScript("OnClick",function()
        frame:Hide()
    end)

    frame:Hide()
end

function TC.OpenFilters()
    currentIndex = ActiveIndex()

    if not frame then
        CreateSettings()
    end

    Refresh()
    frame:Show()
end

SLASH_TCHATCHIMIEFILTERS1 = "/tcfiltres"

SlashCmdList.TCHATCHIMIEFILTERS = function()
    TC.OpenFilters()
end