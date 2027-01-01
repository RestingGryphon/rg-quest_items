local _, ns = ...

local pcall = pcall
local type = type
local tostring = tostring
local string_format = string.format
local table_insert = table.insert
local table_sort = table.sort

local C_Container = C_Container
local C_Item = C_Item
local C_QuestLog = C_QuestLog
local Enum = Enum

local Scanner = {}
ns.Scanner = Scanner

Scanner.STATUS = {
    ACTIVE  = { label = "NEEDED",         badge = "Q",   r = 0.25, g = 0.95, b = 0.45 },
    LOW     = { label = "LOW LEVEL",      badge = "LOW", r = 1.00, g = 0.65, b = 0.15 },
    OLD     = { label = "OLD / UNNEEDED", badge = "OLD", r = 1.00, g = 0.32, b = 0.32 },
    START   = { label = "STARTS QUEST",   badge = "!",   r = 1.00, g = 0.88, b = 0.20 },
    UNKNOWN = { label = "QUEST ITEM",     badge = "?",   r = 0.72, g = 0.72, b = 0.78 },
}

local function GetQuestClassID()
    if Enum and Enum.ItemClass and Enum.ItemClass.Questitem then
        return Enum.ItemClass.Questitem
    end
    return 12
end

local function IsQuestClassItem(itemID)
    if not itemID or not C_Item or not C_Item.GetItemInfoInstant then
        return false
    end
    local ok, _, _, _, _, _, classID = pcall(C_Item.GetItemInfoInstant, itemID)
    if not ok then
        return false
    end
    classID = ns.SafeNumber(classID)
    return classID == GetQuestClassID()
end

local function GetActiveQuestInfo(questID)
    if not questID or not C_QuestLog then
        return nil
    end
    if C_QuestLog.GetLogIndexForQuestID then
        local okIdx, idx = pcall(C_QuestLog.GetLogIndexForQuestID, questID)
        idx = okIdx and ns.SafeNumber(idx) or nil
        if idx and idx > 0 and C_QuestLog.GetInfo then
            local okInfo, info = pcall(C_QuestLog.GetInfo, idx)
            if okInfo and type(info) == "table" and not ns.IsSecret(info) then
                return {
                    questID = questID,
                    title = ns.SafeString(info.title),
                    level = ns.SafeNumber(info.level),
                    isActive = true,
                    isCompleted = false,
                    role = "objective",
                }
            end
        end
    end
    return nil
end

local function IsQuestCompleted(questID)
    if not questID or not C_QuestLog or not C_QuestLog.IsQuestFlaggedCompleted then
        return false
    end
    local ok, done = pcall(C_QuestLog.IsQuestFlaggedCompleted, questID)
    return ok and (not ns.IsSecret(done)) and (done == true)
end

local function GetBagQuestInfo(bag, slot)
    if bag == nil or slot == nil or not C_Container or not C_Container.GetContainerItemQuestInfo then
        return false, nil, false
    end
    local ok, info = pcall(C_Container.GetContainerItemQuestInfo, bag, slot)
    if not ok or type(info) ~= "table" or ns.IsSecret(info) then
        return false, nil, false
    end
    local isQuestItem = (not ns.IsSecret(info.isQuestItem)) and (info.isQuestItem == true)
    local questID = ns.SafeNumber(info.questID)
    local isActive = (not ns.IsSecret(info.isActive)) and (info.isActive == true)
    return isQuestItem, questID, isActive
end

-- Quest-provided/usable items not indexed in drop-based quest DBs.
-- Checked live against C_QuestLog.GetLogIndexForQuestID & IsQuestFlaggedCompleted.
local PROVIDED_ITEMS = {
    [5838] = { -- Kodo Skin Scroll
        { questID = 1136, title = "Frostmaw", level = 37, role = "provided", safeToDestroy = true,
          note = "Readable scroll only - safe to destroy even while on the quest." },
    },
    [5827] = { -- Fizzle Brassbolts' Letter
        { questID = 1106, title = "Martek the Exiled", level = 35, role = "provided" },
    },
    [14542] = { -- Kravel's Crate
        { questID = 5762, title = "Hemet Nesingwary", level = 31, role = "provided" },
    },
    [13507] = { -- Cliffwatcher Longhorn Report
        { questID = 5361, title = "Family Tree", level = 35, role = "provided" },
    },
    [9173] = { -- Goblin Transponder
        { questID = 2843, title = "Gnomer-gooooone!", level = 35, role = "provided", reusable = true,
          note = "Gnomeregan teleport - bank if still running Gnomeregan." },
    },
    [273015] = { -- Toxin Extractor (WoW Forever)
        { questID = 96241, title = "Talkin' bout Toxins, Mon", level = nil, role = "provided" },
    },
    [16972] = { -- Karang's Banner
        { questID = 6621, title = "King of the Foulweald", level = 26, role = "provided" },
    },
}

local function LookupProvidedQuests(itemID)
    local raw = PROVIDED_ITEMS[itemID]
    if not raw then
        return nil
    end
    local out = {}
    for i = 1, #raw do
        local e = raw[i]
        local live = GetActiveQuestInfo(e.questID)
        local isCompleted = IsQuestCompleted(e.questID)
        out[#out + 1] = {
            questID = e.questID,
            title = (live and live.title) or e.title,
            level = (live and live.level) or e.level,
            role = e.role or "provided",
            isActive = (live ~= nil),
            isCompleted = isCompleted,
            safeToDestroy = e.safeToDestroy,
            reusable = e.reusable,
            note = e.note,
        }
    end
    return out
end

local function LookupDBQuests(itemID)
    local api = _G.WoWQuestsAPI
    if api and type(api.GetQuestsForItem) == "function" then
        local ok, list = pcall(api.GetQuestsForItem, itemID)
        if ok and type(list) == "table" and #list > 0 then
            return list
        end
    end
    return nil
end

function Scanner.ClassifyItem(itemID, bag, slot)
    itemID = ns.SafeNumber(itemID)
    if not itemID then
        return nil
    end

    local isBagQuest, bagQuestID, bagIsActive = GetBagQuestInfo(bag, slot)
    local isQuestClass = IsQuestClassItem(itemID)
    local dbQuests = LookupDBQuests(itemID)
    local providedQuests = LookupProvidedQuests(itemID)
    if providedQuests then
        if not dbQuests then
            dbQuests = providedQuests
        else
            for i = 1, #providedQuests do
                dbQuests[#dbQuests + 1] = providedQuests[i]
            end
        end
    end

    local isRealQuestItem = isBagQuest or (bagQuestID ~= nil) or isQuestClass
    if not isRealQuestItem and not dbQuests then
        return nil
    end

    -- Exclude regular crafting reagents, trade goods, consumables, etc. unless they are
    -- truly flagged as a quest item/starter or tied to an active quest in your quest log.
    if not isRealQuestItem and dbQuests then
        local hasRelevant = false
        for i = 1, #dbQuests do
            local q = dbQuests[i]
            if type(q) == "table" and q.isActive == true then
                hasRelevant = true
                break
            end
        end
        if not hasRelevant then
            return nil
        end
    end

    local playerLevel = ns.GetPlayerLevel() or 0
    local threshold = (ns.db and ns.db.levelThreshold) or 5

    local merged = {}
    local seen = {}

    if dbQuests then
        for i = 1, #dbQuests do
            local q = dbQuests[i]
            if type(q) == "table" and q.questID then
                local qID = q.questID
                seen[qID] = true
                local qLvl = ns.SafeNumber(q.level)
                local diff = (playerLevel > 0 and qLvl and qLvl > 0) and (playerLevel - qLvl) or nil
                local isLow = (diff ~= nil and diff > threshold)
                local isActive = q.isActive == true
                local isCompleted = q.isCompleted == true
                table_insert(merged, {
                    questID = qID,
                    title = ns.SafeString(q.title) or ("Quest #" .. tostring(qID)),
                    level = qLvl,
                    role = q.role or "objective",
                    isActive = isActive,
                    isCompleted = isCompleted,
                    levelDiff = diff,
                    isLowLevel = isLow,
                    safeToDestroy = q.safeToDestroy,
                    reusable = q.reusable,
                    note = q.note,
                })
            end
        end
    end

    if bagQuestID and not seen[bagQuestID] then
        local live = GetActiveQuestInfo(bagQuestID)
        local isCompleted = IsQuestCompleted(bagQuestID)
        local qLvl = live and live.level or nil
        local diff = (playerLevel > 0 and qLvl and qLvl > 0) and (playerLevel - qLvl) or nil
        local isLow = (diff ~= nil and diff > threshold)
        table_insert(merged, {
            questID = bagQuestID,
            title = (live and live.title) or ("Quest #" .. tostring(bagQuestID)),
            level = qLvl,
            role = "start",
            isActive = (live ~= nil) or (bagIsActive == true),
            isCompleted = isCompleted,
            levelDiff = diff,
            isLowLevel = isLow,
        })
    end

    table_sort(merged, function(a, b)
        if a.isActive ~= b.isActive then
            return a.isActive
        end
        if a.isCompleted ~= b.isCompleted then
            return not a.isCompleted
        end
        local al = a.level or 0
        local bl = b.level or 0
        return al > bl
    end)

    local hasActiveCurrent = false
    local hasActiveLow = false
    local hasStarterCurrent = false
    local hasStarterLow = false
    local hasUncompleted = false
    local allCompleted = (#merged > 0)
    local primaryQuest = merged[1]
    local isQuestStarter = (bagQuestID ~= nil)

    for i = 1, #merged do
        local q = merged[i]
        if not q.isCompleted then
            allCompleted = false
            hasUncompleted = true
        end
        if q.role == "start" then
            isQuestStarter = true
            if not q.isCompleted then
                if q.isLowLevel then
                    hasStarterLow = true
                else
                    hasStarterCurrent = true
                end
            end
        end
        if q.isActive then
            if q.isLowLevel then
                hasActiveLow = true
            else
                hasActiveCurrent = true
            end
        end
    end

    local statusKey = "UNKNOWN"
    local reason = "No matching quest found in your quest log."

    local primary = merged[1]
    if primary and primary.safeToDestroy then
        statusKey = "OLD"
        reason = primary.note or "Safe to destroy - not required to complete the quest."
    elseif primary and primary.reusable and not hasActiveCurrent then
        if primary.isLowLevel then
            statusKey = "OLD"
            reason = primary.note or "Reusable item for a low-level quest - bank if still needed."
        else
            statusKey = "START"
            reason = primary.note or "Reusable quest utility item - bank instead of destroying."
        end
    elseif hasActiveCurrent then
        statusKey = "ACTIVE"
        reason = "Needed for an active quest in your log."
    elseif hasActiveLow then
        statusKey = "LOW"
        local best = primaryQuest
        if best and best.levelDiff then
            reason = string_format("Active quest is %d levels below you (>%d).", best.levelDiff, threshold)
        else
            reason = string_format("Active quest is more than %d levels below you.", threshold)
        end
    elseif hasStarterCurrent then
        statusKey = "START"
        reason = "Starts a quest within your level range."
    elseif hasStarterLow and not hasUncompleted then
        statusKey = "OLD"
        reason = string_format("Starts a quest more than %d levels below you.", threshold)
    elseif hasStarterLow then
        statusKey = "OLD"
        if primaryQuest and primaryQuest.levelDiff then
            reason = string_format("Quest starter is %d levels below you (>%d).", primaryQuest.levelDiff, threshold)
        else
            reason = string_format("Quest starter is more than %d levels below you.", threshold)
        end
    elseif allCompleted then
        statusKey = "OLD"
        reason = "All linked quests are already completed."
    elseif #merged > 0 then
        local best = primaryQuest
        if best and best.isLowLevel and best.levelDiff then
            statusKey = "OLD"
            reason = string_format("Not in quest log (%d levels below you).", best.levelDiff)
        elseif best and (best.role == "objective" or best.role == "provided") then
            statusKey = "OLD"
            reason = best.note or "Not needed for any active quest in your log."
        else
            statusKey = "UNKNOWN"
            reason = "Not linked to an active quest in your log."
        end
    elseif bagIsActive then
        statusKey = "ACTIVE"
        reason = "Marked as active quest item by Blizzard."
    else
        statusKey = "UNKNOWN"
        reason = "Quest item with no active quest link."
    end

    local meta = Scanner.STATUS[statusKey] or Scanner.STATUS.UNKNOWN
    return {
        status = statusKey,
        label = meta.label,
        badge = meta.badge,
        r = meta.r,
        g = meta.g,
        b = meta.b,
        playerLevel = playerLevel,
        threshold = threshold,
        primaryQuest = primaryQuest,
        quests = merged,
        reason = reason,
        isQuestStarter = isQuestStarter,
    }
end

function Scanner.ShouldShowBadge(info)
    if not info or not ns.db or not ns.db.enabled or not ns.db.showBagBadges then
        return false
    end
    local st = info.status
    if st == "ACTIVE" then
        return ns.db.showActiveBadges == true
    elseif st == "LOW" then
        return ns.db.showLowLevelBadges == true
    elseif st == "OLD" then
        return ns.db.showOldBadges == true
    elseif st == "START" then
        return ns.db.showStarterBadges == true
    elseif st == "UNKNOWN" then
        return ns.db.showUnknownBadges == true
    end
    return false
end

function Scanner.ScanBags()
    local results = {}
    if not C_Container or not C_Container.GetContainerNumSlots or not C_Container.GetContainerItemLink then
        return results
    end
    for bag = 0, 4 do
        local okN, numSlots = pcall(C_Container.GetContainerNumSlots, bag)
        numSlots = okN and (ns.SafeNumber(numSlots) or 0) or 0
        for slot = 1, numSlots do
            local okL, link = pcall(C_Container.GetContainerItemLink, bag, slot)
            link = okL and ns.SafeString(link) or nil
            if link then
                local itemID = ns.ExtractItemID(link)
                if itemID then
                    local info = Scanner.ClassifyItem(itemID, bag, slot)
                    if info then
                        table_insert(results, {
                            bag = bag,
                            slot = slot,
                            itemID = itemID,
                            link = link,
                            info = info,
                        })
                    end
                end
            end
        end
    end
    return results
end

function Scanner.PrintReport(includeActive)
    local all = Scanner.ScanBags()
    local shown = 0
    local threshold = (ns.db and ns.db.levelThreshold) or 5
    for i = 1, #all do
        local entry = all[i]
        local info = entry.info
        if includeActive or info.status ~= "ACTIVE" then
            shown = shown + 1
            local hex = string_format("%02x%02x%02x", info.r * 255, info.g * 255, info.b * 255)
            local qText = ""
            if info.primaryQuest then
                local q = info.primaryQuest
                local lvlPart = q.level and string_format("[Lv %d] ", q.level) or ""
                qText = " - " .. lvlPart .. q.title
            end
            ns.Print(string_format("|cff%s[%s]|r %s%s |cffaaaaaa(%s)|r", hex, info.label, entry.link, qText, info.reason))
        end
    end
    if shown == 0 then
        if includeActive then
            ns.Print("No quest items found in your bags.")
        else
            ns.Print(string_format("No old, unneeded, or low-level (>%d lvl below) quest items found in your bags.", threshold))
        end
    end
end
