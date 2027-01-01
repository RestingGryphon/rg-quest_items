local _, ns = ...

local pcall = pcall
local type = type
local string_format = string.format

local TooltipDataProcessor = TooltipDataProcessor
local Enum = Enum
local GameTooltip = GameTooltip
local ItemRefTooltip = ItemRefTooltip

local Tooltips = {}
ns.Tooltips = Tooltips

local MAX_QUEST_LINES = 4

local function DecorateTooltip(tooltip)
    if not tooltip or not ns.db or not ns.db.enabled or not ns.db.showTooltips then
        return
    end
    if not tooltip.GetItem then
        return
    end
    local ok, _, link = pcall(tooltip.GetItem, tooltip)
    if not ok then
        return
    end
    link = ns.SafeString(link)
    if not link then
        return
    end
    local itemID = ns.ExtractItemID(link)
    if not itemID or not ns.Scanner or not ns.Scanner.ClassifyItem then
        return
    end

    local info = ns.Scanner.ClassifyItem(itemID, nil, nil)
    if not info then
        return
    end

    local hex = string_format("%02x%02x%02x", info.r * 255, info.g * 255, info.b * 255)
    tooltip:AddLine(string_format("|cff5fd38aQuest Item:|r |cff%s%s|r", hex, info.label))
    if info.reason then
        tooltip:AddLine("|cffbbbbbb  " .. info.reason .. "|r")
    end

    local quests = info.quests
    if type(quests) == "table" and #quests > 0 then
        local limit = #quests < MAX_QUEST_LINES and #quests or MAX_QUEST_LINES
        for i = 1, limit do
            local q = quests[i]
            local state = "Not in log"
            if q.isActive then
                state = q.isLowLevel and "Active (low)" or "Active"
            elseif q.isCompleted then
                state = "Completed"
            elseif q.role == "start" then
                state = "Starts quest"
            end
            local lvlText = q.level and string_format("[Lv %d] ", q.level) or ""
            local diffText = (q.levelDiff and q.levelDiff > 0) and string_format(" (-%d)", q.levelDiff) or ""
            tooltip:AddLine(string_format("|cff999999  - %s%s - %s%s|r", lvlText, q.title, state, diffText))
        end
        if #quests > MAX_QUEST_LINES then
            tooltip:AddLine(string_format("|cff777777  ...and %d more quest(s)|r", #quests - MAX_QUEST_LINES))
        end
    end

    if tooltip.Show then
        pcall(tooltip.Show, tooltip)
    end
end

function Tooltips.Init()
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip)
            DecorateTooltip(tooltip)
        end)
    else
        if GameTooltip and GameTooltip.HookScript then
            GameTooltip:HookScript("OnTooltipSetItem", DecorateTooltip)
        end
        if ItemRefTooltip and ItemRefTooltip.HookScript then
            ItemRefTooltip:HookScript("OnTooltipSetItem", DecorateTooltip)
        end
    end
end
