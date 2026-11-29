local addonName, TC = ...

TC.name = addonName
TC.version = "0.2-alpha2.3.12"
TC.errors = {}

function TC.InitializeDatabase()
    TchatchimieDB = TchatchimieDB or {}
    TC.db = TchatchimieDB

    TC.db.layout = TC.db.layout or {
        x = 28,
        y = 28,
        width = 580,
        height = 350
    }
end

local function Initialize(name,callback)
    local ok,err = pcall(callback)

    if not ok then
        table.insert(TC.errors,name..": "..tostring(err))
    end

    return ok
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")

events:SetScript("OnEvent",function()
    if not Initialize("Database",TC.InitializeDatabase) then
        return
    end

    if not Initialize("Layout",TC.InitializeLayout) then
        return
    end

    if not Initialize("Conversations",TC.InitializeConversations) then
        return
    end

    Initialize("Composer",TC.InitializeComposer)
    Initialize("Interactions",TC.InitializeInteractions)
    Initialize("Appearance",TC.InitializeAppearance)
    Initialize("InterfaceOptions",TC.InitializeInterfaceOptions)
    Initialize("DetachedWindows",TC.InitializeDetachedWindows)
    Initialize("GlassConnection",TC.InitializeGlassConnection)
    Initialize("Diagnostic",TC.InitializeDiagnostic)

    if #TC.errors == 0 then
        TC.HideNativeChat()
    else
        UIErrorsFrame:AddMessage(
            "Tchatchimie : erreur d'initialisation. /tcdiag",
            1,0.3,0.3
        )
    end
end)