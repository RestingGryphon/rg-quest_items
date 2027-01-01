local _, ns = ...

local pcall = pcall
local pairs = pairs
local hooksecurefunc = hooksecurefunc

local CreateFrame = CreateFrame
local C_Container = C_Container

local Badges = {}
ns.Badges = Badges

local bagBadges = {}
local evFrame = nil

local function GetOrCreateBadge(key, parent, info)
    local fs = bagBadges[key]
    if not fs then
        fs = parent:CreateFontString(nil, "OVERLAY")
        fs:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
        bagBadges[key] = fs
    end
    fs:SetParent(parent)
    fs:ClearAllPoints()
    -- Anchor TOPLEFT so we never overlap rg-gear_compare's TOPRIGHT badges.
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 2, -2)
    fs:SetTextColor(info.r, info.g, info.b, 1)
    fs:SetText(info.badge)
    fs:Show()
    return fs
end

local function HideAllBadges()
    for _, fs in pairs(bagBadges) do
        fs:Hide()
    end
end

local function ApplyBadgeToButton(btn, bag, slot)
    if not btn or not btn.IsShown or not btn:IsShown() then
        return
    end
    local okL, link = pcall(C_Container.GetContainerItemLink, bag, slot)
    link = okL and ns.SafeString(link) or nil
    if not link then
        return
    end
    local itemID = ns.ExtractItemID(link)
    if not itemID then
        return
    end
    local info = ns.Scanner.ClassifyItem(itemID, bag, slot)
    if info and ns.Scanner.ShouldShowBadge(info) then
        GetOrCreateBadge(bag .. ":" .. slot, btn, info)
    end
end

function Badges.UpdateBagBadges()
    HideAllBadges()
    if not ns.db or not ns.db.enabled or not ns.db.showBagBadges then
        return
    end
    if not C_Container or not C_Container.GetContainerNumSlots or not C_Container.GetContainerItemLink then
        return
    end

    -- Support 12.x combined backpack (ContainerFrameCombinedBags).
    local combined = _G.ContainerFrameCombinedBags
    if combined and combined.IsShown and combined:IsShown() and combined.Items then
        for _, itemBtn in pairs(combined.Items) do
            if itemBtn and itemBtn.IsShown and itemBtn:IsShown() and itemBtn.GetBagID and itemBtn.GetID then
                local bag = ns.SafeNumber(itemBtn:GetBagID())
                local slot = ns.SafeNumber(itemBtn:GetID())
                if bag and slot then
                    ApplyBadgeToButton(itemBtn, bag, slot)
                end
            end
        end
        return
    end

    -- Classic individual bag frames.
    for bag = 0, 4 do
        local okN, slots = pcall(C_Container.GetContainerNumSlots, bag)
        slots = okN and (ns.SafeNumber(slots) or 0) or 0
        for slot = 1, slots do
            local btn = _G["ContainerFrame" .. (bag + 1) .. "Item" .. (slots - slot + 1)]
            if btn then
                ApplyBadgeToButton(btn, bag, slot)
            end
        end
    end
end

function Badges.Init()
    if evFrame then
        return
    end
    evFrame = CreateFrame("Frame")
    evFrame:RegisterEvent("BAG_UPDATE_DELAYED")
    evFrame:RegisterEvent("QUEST_LOG_UPDATE")
    evFrame:RegisterEvent("PLAYER_LEVEL_UP")
    evFrame:SetScript("OnEvent", function()
        Badges.UpdateBagBadges()
    end)

    local combined = _G.ContainerFrameCombinedBags
    if combined and combined.HookScript then
        combined:HookScript("OnShow", function()
            Badges.UpdateBagBadges()
        end)
    end
    if type(_G.ContainerFrame_Update) == "function" then
        hooksecurefunc("ContainerFrame_Update", function()
            Badges.UpdateBagBadges()
        end)
    end
end
