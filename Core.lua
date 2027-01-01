local addonName, ns = ...

ns.ADDON_NAME = addonName
ns.TITLE = "RG's Simple Quest Items"
ns.VERSION = "0.1.0"

local pcall = pcall
local type = type
local tostring = tostring
local tonumber = tonumber
local pairs = pairs
local string_match = string.match
local string_lower = string.lower
local string_format = string.format
local string_gsub = string.gsub

local UnitLevel = UnitLevel
local CreateFrame = CreateFrame
local issecretvalue = issecretvalue

ns.DEFAULTS = {
    enabled = true,
    levelThreshold = 5,
    showTooltips = true,
    showBagBadges = true,
    showActiveBadges = false,
    showLowLevelBadges = true,
    showOldBadges = true,
    showStarterBadges = true,
    showUnknownBadges = true,
    debug = false,
}

function ns.IsSecret(v)
    if v == nil then
        return false
    end
    if type(issecretvalue) == "function" then
        local ok, sec = pcall(issecretvalue, v)
        if ok and sec then
            return true
        end
    end
    return false
end

function ns.SafeString(v)
    if ns.IsSecret(v) then
        return nil
    end
    if type(v) == "string" then
        return v
    end
    return nil
end

function ns.SafeNumber(v)
    if ns.IsSecret(v) then
        return nil
    end
    if type(v) == "number" then
        return v
    end
    return nil
end

function ns.Print(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage("|cff5fd38a[RG's Simple Quest Items]|r " .. tostring(msg))
    end
end

function ns.GetPlayerLevel()
    if not UnitLevel then
        return nil
    end
    local ok, lvl = pcall(UnitLevel, "player")
    if not ok then
        return nil
    end
    return ns.SafeNumber(lvl)
end

function ns.ExtractItemID(link)
    local safe = ns.SafeString(link)
    if not safe then
        return nil
    end
    local id = string_match(safe, "item:(%d+)")
    if id then
        return tonumber(id)
    end
    return nil
end

local function ApplyDefaults(target, defaults)
    for k, v in pairs(defaults) do
        if target[k] == nil then
            target[k] = v
        end
    end
end

function ns.InitDB()
    if type(RGQuestItemsDB) ~= "table" then
        RGQuestItemsDB = {}
    end
    ApplyDefaults(RGQuestItemsDB, ns.DEFAULTS)
    ns.db = RGQuestItemsDB
end

function ns.RefreshUI()
    if ns.Badges and ns.Badges.UpdateBagBadges then
        ns.Badges.UpdateBagBadges()
    end
end

local function HandleSlashCommand(raw)
    local msg = string_lower(string_gsub(tostring(raw or ""), "^%s*(.-)%s*$", "%1"))
    if msg == "scan" then
        if ns.Scanner and ns.Scanner.PrintReport then
            ns.Scanner.PrintReport(false)
        end
    elseif msg == "all" then
        if ns.Scanner and ns.Scanner.PrintReport then
            ns.Scanner.PrintReport(true)
        end
    elseif msg == "options" or msg == "config" or msg == "settings" then
        if ns.Options and ns.Options.Open then
            ns.Options.Open()
        end
    elseif msg == "help" then
        ns.Print("Commands:")
        ns.Print("  /rqi - Open settings")
        ns.Print("  /rqi scan - List old, unneeded, or low-level quest items in your bags")
        ns.Print("  /rqi all - List all quest items in your bags (including active/needed)")
    else
        if ns.Options and ns.Options.Open then
            ns.Options.Open()
        elseif ns.Scanner and ns.Scanner.PrintReport then
            ns.Scanner.PrintReport(false)
        end
    end
end

local evFrame = CreateFrame("Frame")
evFrame:RegisterEvent("ADDON_LOADED")
evFrame:RegisterEvent("PLAYER_LOGIN")
evFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        local name = ns.SafeString(arg1)
        if name == addonName then
            ns.InitDB()
            if ns.Options and ns.Options.Init then
                ns.Options.Init()
            end
            if ns.Tooltips and ns.Tooltips.Init then
                ns.Tooltips.Init()
            end
            if ns.Badges and ns.Badges.Init then
                ns.Badges.Init()
            end
            SLASH_RGQUESTITEMS1 = "/rqi"
            SLASH_RGQUESTITEMS2 = "/rgqi"
            SlashCmdList["RGQUESTITEMS"] = HandleSlashCommand
        end
    elseif event == "PLAYER_LOGIN" then
        ns.InitDB()
        ns.RefreshUI()
        local hasDB = (_G.WoWQuestsAPI and type(_G.WoWQuestsAPI.GetQuestsForItem) == "function")
        if hasDB then
            ns.Print(string_format("v%s loaded (using RG's Simple Quests database). Type /rqi scan to check your bags.", ns.VERSION))
        else
            ns.Print(string_format("v%s loaded (quest-log mode; install RG's Simple Quests for full item lookups). Type /rqi scan to check your bags.", ns.VERSION))
        end
    end
end)
