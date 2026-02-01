hook.Add("Nexus:Maps:PrePeriodicSave", "Nexus:Maps:Unbox", function(callback)
    if not callback then return end
    if not Nexus or not Nexus.Unbox then return end

    local data = {
        numeric = {},
        map = {},
        pie = {},
    }

    local queryCount = 9
    local finishedQueries = 0

    local function checkComplete()
        finishedQueries = finishedQueries + 1
        if finishedQueries >= queryCount then
            callback({
                moduleName = "Nexus Unbox",
                data = data,
            })
        end
    end

    // Inventory by Item Type
    local typeQuery = [[
        SELECT i.itemType, COUNT(inv.id) as count 
        FROM nexus_unbox_inventory inv 
        LEFT JOIN nexus_unbox_items i ON inv.itemID = i.id 
        GROUP BY i.itemType
    ]]
    Nexus.Unbox.Database:Query(typeQuery, function(result)
        data.map["Item Types"] = {}
        if result then
            for _, row in ipairs(result) do
                table.insert(data.map["Item Types"], {
                    title = row.itemType or "Unknown", 
                    value = tonumber(row.count)
                })
            end
        end
        checkComplete()
    end)

    // Permanent vs Temporary Items
    local permQuery = [[
        SELECT i.isPerm, COUNT(inv.id) as count 
        FROM nexus_unbox_inventory inv 
        LEFT JOIN nexus_unbox_items i ON inv.itemID = i.id 
        GROUP BY i.isPerm
    ]]
    Nexus.Unbox.Database:Query(permQuery, function(result)
        data.pie["Permanent vs Consumable"] = {}
        if result then
            for _, row in ipairs(result) do
                -- Handle Boolean (1/0 or "true"/"false")
                local isPerm = (tonumber(row.isPerm) == 1) or (row.isPerm == "true")
                table.insert(data.pie["Permanent vs Consumable"], {
                    title = isPerm and "Permanent" or "Consumable", 
                    value = tonumber(row.count)
                })
            end
        end
        checkComplete()
    end)

    // Active (Equipped) vs Inactive
    Nexus.Unbox.Database:Query("SELECT isActive, COUNT(*) as count FROM nexus_unbox_inventory GROUP BY isActive", function(result)
        data.pie["Equipped vs Idle"] = {}
        if result then
            for _, row in ipairs(result) do
                local isActive = (tonumber(row.isActive) == 1) or (row.isActive == "true")
                table.insert(data.pie["Equipped vs Idle"], {
                    title = isActive and "Equipped" or "Idle", 
                    value = tonumber(row.count)
                })
            end
        end
        checkComplete()
    end)

    // Top 30 Most Owned Specific Items
    local popularQuery = [[
        SELECT i.name, COUNT(inv.id) as count 
        FROM nexus_unbox_inventory inv 
        LEFT JOIN nexus_unbox_items i ON inv.itemID = i.id 
        GROUP BY inv.itemID 
        ORDER BY count DESC 
        LIMIT 15
    ]]
    Nexus.Unbox.Database:Query(popularQuery, function(result)
        data.map["Most Owned Items"] = {}
        if result then
            for _, row in ipairs(result) do
                table.insert(data.map["Most Owned Items"], {
                    title = row.name or "Unknown", 
                    value = tonumber(row.count)
                })
            end
        end
        checkComplete()
    end)

    // Marketplace Currency Distribution
    Nexus.Unbox.Database:Query("SELECT currencyType, COUNT(*) as count FROM nexus_unbox_marketplace GROUP BY currencyType", function(result)
        data.pie["Marketplace Used Currencies"] = {}
        if result then
            for _, row in ipairs(result) do
                table.insert(data.pie["Marketplace Used Currencies"], {
                    title = row.currencyType or "Standard", 
                    value = tonumber(row.count)
                })
            end
        end
        checkComplete()
    end)

    // Top Market Sellers
    Nexus.Unbox.Database:Query("SELECT steamid64, COUNT(*) as count FROM nexus_unbox_marketplace GROUP BY steamid64 ORDER BY count DESC LIMIT 15", function(result)
        data.map["Top Marketplace Sellers"] = {}
        if result then
            for _, row in ipairs(result) do
                local ply = player.GetBySteamID64(row.steamid64)
                local name = IsValid(ply) and ply:Nick() or row.steamid64
                table.insert(data.map["Top Marketplace Sellers"], {
                    title = name, 
                    value = tonumber(row.count)
                })
            end
        end
        checkComplete()
    end)

    // Case Battle Sizes
    Nexus.Unbox.Database:Query("SELECT playersNeeded, COUNT(*) as count FROM nexus_unbox_casebattles GROUP BY playersNeeded", function(result)
        data.pie["Case Battle Sizes"] = {}
        if result then
            for _, row in ipairs(result) do
                local label = row.playersNeeded .. " Player Battle"
                table.insert(data.pie["Case Battle Sizes"], {
                    title = label, 
                    value = tonumber(row.count)
                })
            end
        end
        checkComplete()
    end)

    // Economy Scale
    Nexus.Unbox.Database:Query([[
        SELECT 
            (SELECT COUNT(*) FROM nexus_unbox_inventory) as items,
            (SELECT COUNT(*) FROM nexus_unbox_marketplace) as market
    ]], function(result)
        if result and result[1] then
            data.numeric["Economy Scale"] = {
                ["Total Items"] = tonumber(result[1].items) or 0,
                ["Active Listings"] = tonumber(result[1].market) or 0
            }
        else
            data.numeric["Economy Scale"] = { ["Total Items"] = 0, ["Active Listings"] = 0 }
        end
        checkComplete()
    end)

    // Rarity Value (Inventory Wealth)
    Nexus.Unbox.Database:Query("SELECT COUNT(*) as count FROM nexus_unbox_inventory inv LEFT JOIN nexus_unbox_items i ON inv.itemID = i.id WHERE i.rarity >= 4", function(result)
        if result and result[1] then
            data.numeric["Rarity Distribution"] = tonumber(result[1].count) or 0
        else
            data.numeric["Rarity Distribution"] = 0
        end
        checkComplete()
    end)
end)