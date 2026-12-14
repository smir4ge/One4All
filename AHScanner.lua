-- One4All AH Scanner Module - Checks inventory items against Auction House prices
local addonName, addon = ...
addon.AHScanner = addon.AHScanner or {}
local AHScanner = addon.AHScanner

local db -- reference to addon.db.profile.ahScanner
local L = addon.GetLocaleString

-- Internal state
local scanQueue = {}
local scanResults = {}
local isScanning = false
local currentScanIndex = 0
local scanFrame
local tooltipHooked = false

-- Default settings
local ahScannerDefaults = {
    enabled = true,
    autoScanAtAH = true,
    showInTooltip = true,
    showVendorPrice = true,
    showAHPrice = true,
    showProfit = true,
    minQuality = 1, -- 0=Poor, 1=Common, 2=Uncommon, 3=Rare, 4=Epic, 5=Legendary
    minItemLevel = 0,
    scanInterval = 2, -- seconds between AH queries to avoid throttle
    priceSource = "market", -- "market", "minBuyout", "historical"
    ignoreSoulbound = true,
    ignoreConjured = true,
    showTotalValue = true,
}

-- Item cache for AH queries
local itemQueryCache = {}
local CACHE_DURATION = 300 -- 5 minutes

-- Create scanner frame
local function CreateScanFrame()
    if scanFrame then return end
    
    scanFrame = CreateFrame("Frame", "One4AllAHScannerFrame")
    scanFrame:Hide()
    scanFrame:SetScript("OnUpdate", function(self, elapsed)
        if not isScanning then return end
        
        self.scanTimer = (self.scanTimer or 0) + elapsed
        if self.scanTimer >= (db.scanInterval or 2) then
            self.scanTimer = 0
            AHScanner:ProcessNextScanItem()
        end
    end)
end

-- Check if item should be scanned
local function ShouldScanItem(itemLink, itemLocation)
    if not itemLink then return false end
    
    local itemName, itemLink, itemQuality, itemLevel, itemMinLevel, itemType, itemSubType, itemStackCount, itemEquipLoc, itemTexture, sellPrice, classID, subClassID, bindType = GetItemInfo(itemLink)
    
    if not itemName then return false end
    
    -- Check quality
    if itemQuality < (db.minQuality or 1) then return false end
    
    -- Check item level
    if itemLevel < (db.minItemLevel or 0) then return false end
    
    -- Check soulbound
    if db.ignoreSoulbound and (bindType == 1 or bindType == 4) then -- BOP or Quest Item
        return false
    end
    
    -- Check conjured
    if db.ignoreConjured and itemQuality == 0 then -- Poor quality often conjured
        return false
    end
    
    -- Check if sellable (has vendor price)
    if not sellPrice or sellPrice == 0 then return false end
    
    -- Check if already cached recently
    local itemID = GetItemInfoInstant(itemLink)
    if itemID and itemQueryCache[itemID] and (GetTime() - itemQueryCache[itemID].time) < CACHE_DURATION then
        return false
    end
    
    return true
end

-- Scan all bags and build queue
function AHScanner:BuildScanQueue()
    wipe(scanQueue)
    wipe(scanResults)
    
    for bag = 0, NUM_BAG_SLOTS do
        local slots = C_Container.GetContainerNumSlots(bag)
        for slot = 1, slots do
            local itemInfo = C_Container.GetContainerItemInfo(bag, slot)
            if itemInfo and itemInfo.hyperlink then
                local itemLocation = ItemLocation:CreateFromBagAndSlot(bag, slot)
                if C_Item.DoesItemExist(itemLocation) and ShouldScanItem(itemInfo.hyperlink, itemLocation) then
                    table.insert(scanQueue, {
                        bag = bag,
                        slot = slot,
                        itemLink = itemInfo.hyperlink,
                        itemLocation = itemLocation,
                        count = itemInfo.stackCount or 1,
                    })
                end
            end
        end
    end
    
    currentScanIndex = 1
    return #scanQueue
end

-- Process next item in queue
function AHScanner:ProcessNextScanItem()
    if currentScanIndex > #scanQueue then
        self:FinishScan()
        return
    end
    
    local item = scanQueue[currentScanIndex]
    currentScanIndex = currentScanIndex + 1
    
    self:QueryAHPrice(item)
end

-- Query AH price for an item
function AHScanner:QueryAHPrice(item)
    local itemID = GetItemInfoInstant(item.itemLink)
    if not itemID then return end
    
    -- Check cache first
    if itemQueryCache[itemID] and (GetTime() - itemQueryCache[itemID].time) < CACHE_DURATION then
        self:OnPriceReceived(item, itemQueryCache[itemID].data)
        return
    end
    
    -- Use C_AuctionHouse API (requires being at AH)
    if not C_AuctionHouse.IsAtAuctionHouse() then
        -- Can't query, use vendor price only
        self:OnPriceReceived(item, { vendorPrice = select(11, GetItemInfo(item.itemLink)) })
        return
    end
    
    -- Search for item
    local searchParams = {
        sorts = { { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false } },
        filters = {},
        itemID = itemID,
    }
    
    C_AuctionHouse.SendSearchQuery(itemID, searchParams)
    
    -- Store pending query
    item.pendingQuery = true
    item.queryStartTime = GetTime()
    
    -- Register for results
    if not self.ahEventRegistered then
        self.ahEventRegistered = true
        addon:RegisterEvent("AUCTION_HOUSE_SEARCH_RESULTS_UPDATED", function(_, itemKey)
            self:OnAHSearchResults(itemKey)
        end)
    end
end

-- Handle AH search results
function AHScanner:OnAHSearchResults(itemKey)
    if not itemKey or not itemKey.itemID then return end
    
    local itemID = itemKey.itemID
    local results = C_AuctionHouse.GetSearchResultInfo(itemID)
    
    if not results or #results == 0 then
        -- No AH data
        self:CacheResult(itemID, { vendorPrice = select(11, GetItemInfo(itemID)) })
        return
    end
    
    -- Find our pending item
    for i = currentScanIndex - 1, 1, -1 do
        local item = scanQueue[i]
        if item and item.pendingQuery and GetItemInfoInstant(item.itemLink) == itemID then
            local priceData = self:ProcessAHResults(results)
            priceData.vendorPrice = select(11, GetItemInfo(item.itemLink))
            self:OnPriceReceived(item, priceData)
            break
        end
    end
end

-- Process AH results into price data
function AHScanner:ProcessAHResults(results)
    local prices = {}
    for _, result in ipairs(results) do
        if result.buyoutAmount and result.buyoutAmount > 0 then
            local perItem = result.buyoutAmount / result.quantity
            table.insert(prices, perItem)
        end
    end
    
    if #prices == 0 then
        return { vendorPrice = 0 }
    end
    
    table.sort(prices)
    
    local priceData = {}
    priceData.minBuyout = prices[1]
    priceData.marketPrice = prices[math.ceil(#prices * 0.5)] -- median
    priceData.avgPrice = 0
    for _, p in ipairs(prices) do priceData.avgPrice = priceData.avgPrice + p end
    priceData.avgPrice = priceData.avgPrice / #prices
    priceData.numListings = #prices
    priceData.totalQuantity = 0
    for _, result in ipairs(results) do
        priceData.totalQuantity = priceData.totalQuantity + result.quantity
    end
    
    return priceData
end

-- Cache price result
function AHScanner:CacheResult(itemID, data)
    itemQueryCache[itemID] = {
        time = GetTime(),
        data = data
    }
end

-- Handle price received
function AHScanner:OnPriceReceived(item, priceData)
    item.pendingQuery = false
    
    -- Cache result
    local itemID = GetItemInfoInstant(item.itemLink)
    if itemID then
        self:CacheResult(itemID, priceData)
    end
    
    -- Store result
    scanResults[item.itemLink] = {
        itemLink = item.itemLink,
        count = item.count,
        vendorPrice = priceData.vendorPrice or 0,
        ahPrice = priceData[db.priceSource] or priceData.minBuyout or 0,
        minBuyout = priceData.minBuyout or 0,
        marketPrice = priceData.marketPrice or 0,
        avgPrice = priceData.avgPrice or 0,
        numListings = priceData.numListings or 0,
        totalQuantity = priceData.totalQuantity or 0,
    }
end

-- Finish scan
function AHScanner:FinishScan()
    isScanning = false
    scanFrame:Hide()
    
    local totalItems = 0
    local totalVendorValue = 0
    local totalAHValue = 0
    
    for _, result in pairs(scanResults) do
        totalItems = totalItems + 1
        totalVendorValue = totalVendorValue + (result.vendorPrice * result.count)
        totalAHValue = totalAHValue + (result.ahPrice * result.count)
    end
    
    if db.showTotalValue and totalItems > 0 then
        print("|cff00ff00One4All AH Scanner|r Scan complete: " .. totalItems .. " items")
        print("  Vendor Value: " .. GetCoinTextureString(totalVendorValue))
        print("  AH Value (" .. db.priceSource .. "): " .. GetCoinTextureString(totalAHValue))
        if totalAHValue > totalVendorValue then
            print("  Profit: " .. GetCoinTextureString(totalAHValue - totalVendorValue))
        end
    end
    
    -- Update tooltip cache
    self:UpdateTooltipCache()
end

-- Start full scan
function AHScanner:StartFullScan()
    if isScanning then return end
    if not C_AuctionHouse.IsAtAuctionHouse() then
        print("|cff00ff00One4All AH Scanner|r You must be at the Auction House to scan.")
        return
    end
    
    local count = self:BuildScanQueue()
    if count == 0 then
        print("|cff00ff00One4All AH Scanner|r No items to scan.")
        return
    end
    
    isScanning = true
    scanFrame:Show()
    print("|cff00ff00One4All AH Scanner|r Scanning " .. count .. " items...")
end

-- Tooltip hooking
function AHScanner:HookTooltips()
    if tooltipHooked then return end
    
    GameTooltip:HookScript("OnTooltipSetItem", function(self)
        if not db.showInTooltip then return end
        
        local _, itemLink = self:GetItem()
        if not itemLink then return end
        
        local result = scanResults[itemLink]
        if not result then return end
        
        self:AddLine(" ")
        self:AddLine("|cff00ff00One4All AH Scanner|r")
        
        if db.showVendorPrice and result.vendorPrice > 0 then
            self:AddDoubleLine("Vendor Price:", GetCoinTextureString(result.vendorPrice * result.count), 1, 1, 1, 1, 1, 1)
        end
        
        if db.showAHPrice and result.ahPrice > 0 then
            self:AddDoubleLine("AH Price (" .. db.priceSource .. "):", GetCoinTextureString(result.ahPrice * result.count), 1, 1, 1, 1, 1, 1)
        end
        
        if db.showProfit and result.ahPrice > 0 and result.vendorPrice > 0 then
            local profit = (result.ahPrice - result.vendorPrice) * result.count
            local r, g, b = 1, 1, 1
            if profit > 0 then r, g, b = 0, 1, 0 else r, g, b = 1, 0, 0 end
            self:AddDoubleLine("Profit:", GetCoinTextureString(profit), 1, 1, 1, r, g, b)
        end
        
        if result.numListings and result.numListings > 0 then
            self:AddDoubleLine("Listings:", result.numListings .. " (" .. result.totalQuantity .. " total)", 0.7, 0.7, 0.7, 0.7, 0.7, 0.7)
        end
        
        self:Show()
    end)
    
    tooltipHooked = true
end

-- Update tooltip cache (for items already scanned)
function AHScanner:UpdateTooltipCache()
    -- Tooltips will pick up from scanResults automatically
end

-- Slash command
function AHScanner:RegisterSlashCommands()
    SLASH_ONE4ALL_AH1 = "/one4allah"
    SLASH_ONE4ALL_AH2 = "/14ah"
    SlashCmdList["ONE4ALL_AH"] = function(msg)
        msg = msg:lower()
        if msg == "scan" then
            AHScanner:StartFullScan()
        elseif msg == "clear" then
            wipe(scanResults)
            wipe(itemQueryCache)
            print("|cff00ff00One4All AH Scanner|r Cache cleared.")
        else
            print("|cff00ff00One4All AH Scanner|r Commands:")
            print("  /one4allah scan  - Start full inventory scan (at AH)")
            print("  /one4allah clear - Clear price cache")
        end
    end
end

-- Enable/Disable module
function AHScanner:Enable()
    db = addon.db.profile.ahScanner
    
    -- Ensure all defaults exist
    for k, v in pairs(ahScannerDefaults) do
        if db[k] == nil then
            db[k] = v
        end
    end
    
    CreateScanFrame()
    self:HookTooltips()
    self:RegisterSlashCommands()
    
    -- Auto-scan at AH
    if db.autoScanAtAH then
        addon:RegisterEvent("AUCTION_HOUSE_SHOW", function()
            C_Timer.After(2, function()
                if C_AuctionHouse.IsAtAuctionHouse() then
                    self:StartFullScan()
                end
            end)
        end)
    end
    
    print("|cff00ff00One4All|r AH Scanner module enabled.")
end

function AHScanner:Disable()
    addon:UnregisterEvent("AUCTION_HOUSE_SHOW")
    addon:UnregisterEvent("AUCTION_HOUSE_SEARCH_RESULTS_UPDATED")
    
    if scanFrame then
        scanFrame:Hide()
    end
    isScanning = false
    
    print("|cff00ff00One4All|r AH Scanner module disabled.")
end

function AHScanner:IsEnabled()
    return addon.db.profile.enabled and db and db.enabled
end

function AHScanner:GetOption(key)
    return db[key]
end

function AHScanner:SetOption(key, value)
    db[key] = value
end

-- Get scan results for external use
function AHScanner:GetResults()
    return scanResults
end

function AHScanner:GetCachedPrice(itemLink)
    local itemID = GetItemInfoInstant(itemLink)
    if itemID and itemQueryCache[itemID] then
        return itemQueryCache[itemID].data
    end
    return nil
end