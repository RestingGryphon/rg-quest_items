local _, ns = ...

local pcall = pcall
local tostring = tostring
local tonumber = tonumber

local Settings = Settings

local Options = {}
ns.Options = Options

local settingsCategory = nil

local function GetRGParentCategory()
    local parentName = "RG's Simple Suite"
    if _G.RGSimpleSuiteOptionsCategory then
        return _G.RGSimpleSuiteOptionsCategory
    end
    if Settings and Settings.GetCategory then
        local ok, existing = pcall(Settings.GetCategory, parentName)
        if ok and existing then
            _G.RGSimpleSuiteOptionsCategory = existing
            return existing
        end
    end
    if Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnCategory then
        local ok, parent = pcall(Settings.RegisterVerticalLayoutCategory, parentName)
        if ok and parent then
            Settings.RegisterAddOnCategory(parent)
            _G.RGSimpleSuiteOptionsCategory = parent
            return parent
        end
    end
    return nil
end

local function AddCheckbox(cat, var, name, tip, def, getter, setter)
    if not Settings or not Settings.RegisterProxySetting then
        return
    end
    local fn = Settings.CreateCheckbox or Settings.CreateCheckBox
    if not fn then
        return
    end
    local s = Settings.RegisterProxySetting(cat, var, Settings.VarType.Boolean, name, def, getter, setter)
    if s then
        fn(cat, s, tip)
    end
end

local function AddDropdown(cat, var, name, tip, def, getOptions, getter, setter)
    if not Settings or not Settings.RegisterProxySetting then
        return
    end
    local fn = Settings.CreateDropdown or Settings.CreateDropDown
    if not fn then
        return
    end
    local s = Settings.RegisterProxySetting(cat, var, Settings.VarType.String, name, def, getter, setter)
    if s then
        fn(cat, s, getOptions, tip)
    end
end

function Options.Init()
    if settingsCategory or not Settings or not Settings.RegisterVerticalLayoutSubcategory then
        return
    end
    local parent = GetRGParentCategory()
    if not parent then
        return
    end
    local ok, cat = pcall(Settings.RegisterVerticalLayoutSubcategory, parent, "Simple Quest Items")
    if not ok or not cat then
        return
    end
    settingsCategory = cat

    AddCheckbox(cat, "RGQI_ENABLED", "Enable RG's Simple Quest Items",
        "Turn quest item detection, tooltips, and bag badges on or off.",
        true,
        function() return ns.db.enabled end,
        function(v) ns.db.enabled = v and true or false; ns.RefreshUI() end)

    AddDropdown(cat, "RGQI_THRESHOLD", "Low-Level Quest Threshold",
        "Flag quest items whose quest is more than this many levels below your current level.",
        "5",
        function()
            local container = Settings.CreateControlTextContainer()
            container:Add("3", "3 levels below")
            container:Add("5", "5 levels below (default)")
            container:Add("7", "7 levels below")
            container:Add("10", "10 levels below")
            container:Add("15", "15 levels below")
            return container:GetData()
        end,
        function() return tostring(ns.db.levelThreshold or 5) end,
        function(v) ns.db.levelThreshold = tonumber(v) or 5; ns.RefreshUI() end)

    AddCheckbox(cat, "RGQI_TOOLTIPS", "Show Tooltip Details",
        "Add quest status and level comparison lines to quest item tooltips.",
        true,
        function() return ns.db.showTooltips end,
        function(v) ns.db.showTooltips = v and true or false end)

    AddCheckbox(cat, "RGQI_BADGES", "Show Bag Badges",
        "Display compact status badges on the top-left corner of quest item slots in your bags.",
        true,
        function() return ns.db.showBagBadges end,
        function(v) ns.db.showBagBadges = v and true or false; ns.RefreshUI() end)

    AddCheckbox(cat, "RGQI_BADGE_OLD", "Badge: Old / Unneeded (OLD)",
        "Show a red OLD badge on items for completed quests or quests no longer in your log.",
        true,
        function() return ns.db.showOldBadges end,
        function(v) ns.db.showOldBadges = v and true or false; ns.RefreshUI() end)

    AddCheckbox(cat, "RGQI_BADGE_LOW", "Badge: Low-Level Active (LOW)",
        "Show an amber LOW badge on items for active quests more than the threshold below your level.",
        true,
        function() return ns.db.showLowLevelBadges end,
        function(v) ns.db.showLowLevelBadges = v and true or false; ns.RefreshUI() end)

    AddCheckbox(cat, "RGQI_BADGE_START", "Badge: Quest Starters (!)",
        "Show a gold ! badge on items that start an uncompleted quest within your level range.",
        true,
        function() return ns.db.showStarterBadges end,
        function(v) ns.db.showStarterBadges = v and true or false; ns.RefreshUI() end)

    AddCheckbox(cat, "RGQI_BADGE_UNKNOWN", "Badge: Unlinked Quest Items (?)",
        "Show a gray ? badge on quest items not matched to an active quest.",
        true,
        function() return ns.db.showUnknownBadges end,
        function(v) ns.db.showUnknownBadges = v and true or false; ns.RefreshUI() end)

    AddCheckbox(cat, "RGQI_BADGE_ACTIVE", "Badge: Needed Active Items (Q)",
        "Show a green Q badge on items currently needed for an active quest in your level range.",
        false,
        function() return ns.db.showActiveBadges end,
        function(v) ns.db.showActiveBadges = v and true or false; ns.RefreshUI() end)
end

function Options.Open()
    if settingsCategory and Settings and Settings.OpenToCategory then
        pcall(Settings.OpenToCategory, settingsCategory:GetID())
    end
end
