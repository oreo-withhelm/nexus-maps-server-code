hook.Add("Nexus:Maps:PrePeriodicSave", "Nexus:Maps:Inventory", function(callback)
    if not callback then return end
    if not Nexus or not Nexus.Inventory then return end

    local data = {
        numeric = {},
        map = {},
        pie = {},
    }

    local queryCount = 7
    local finishedQueries = 0

    local function checkComplete()
        finishedQueries = finishedQueries + 1
        if finishedQueries >= queryCount then
            callback({
                moduleName = "Nexus Inventory",
                data = data,
            })
        end
    end

    // Global Item Type Distribution
    Nexus.Inventory:Query("SELECT itemType, COUNT(*) as count FROM nexus_inventory_items GROUP BY itemType", function(result)
        data.map["Item Type Distribution"] = {}
        if result then
            for _, row in ipairs(result) do
                table.insert(data.map["Item Type Distribution"], {
                    title = row.itemType or "Unknown", 
                    value = tonumber(row.count)
                })
            end
        end
        checkComplete()
    end)

    // Most Common Items
    Nexus.Inventory:Query("SELECT class, COUNT(*) as count FROM nexus_inventory_items GROUP BY class ORDER BY count DESC LIMIT 40", function(result)
        data.map["Most Common Items"] = {}
        if result then
            for _, row in ipairs(result) do
                table.insert(data.map["Most Common Items"], {
                    title = row.class, 
                    value = tonumber(row.count)
                })
            end
        end
        checkComplete()
    end)

    // Rarity Value Distribution
    local rarityQuery = [[
        SELECT r.name, COUNT(i.id) as count 
        FROM nexus_inventory_items i 
        LEFT JOIN nexus_inventory_rarities r ON i.rarityID = r.id 
        GROUP BY i.rarityID
    ]]
    Nexus.Inventory:Query(rarityQuery, function(result)
        data.pie["Rarity Distribution"] = {}
        if result then
            for _, row in ipairs(result) do
                local rName = row.name
                if not rName or rName == "NULL" then rName = "Tier " .. (row.rarityID or "?") end
                
                table.insert(data.pie["Rarity Distribution"], {
                    title = rName, 
                    value = tonumber(row.count)
                })
            end
        end
        checkComplete()
    end)

    // Hoarding Behavior (Bank vs Pocket)
    Nexus.Inventory:Query("SELECT inBank, COUNT(*) as count FROM nexus_inventory_items GROUP BY inBank", function(result)
        data.numeric["Storage Distribution"] = {
            ["Inventories"] = 0
        }
        if result then
            for _, row in ipairs(result) do
                local isBank = (tonumber(row.inBank) == 1) or (row.inBank == "true")
                data.numeric["Storage Distribution"][isBank and "Bank" or "Inventories"] = tonumber(row.count)
            end
        end
        checkComplete()
    end)

    // Top Holding Players (By Item Count)
    Nexus.Inventory:Query("SELECT steamid64, COUNT(*) as count FROM nexus_inventory_items GROUP BY steamid64 ORDER BY count DESC LIMIT 15", function(result)
        data.map["Top Holding Players"] = {}
        if result then
            for _, row in ipairs(result) do
                local ply = player.GetBySteamID64(row.steamid64)
                local name = IsValid(ply) and ply:Nick() or row.steamid64
                table.insert(data.map["Top Holding Players"], {
                    title = name, 
                    value = tonumber(row.count)
                })
            end
        end
        checkComplete()
    end)

    // Refund Queue Analysis
    Nexus.Inventory:Query("SELECT class, COUNT(*) as count FROM nexus_inventory_refund_items GROUP BY class ORDER BY count DESC LIMIT 20", function(result)
        data.map["Top Refunded Items"] = {}
        if result then
            for _, row in ipairs(result) do
                table.insert(data.map["Top Refunded Items"], {
                    title = row.class .. " (Refunded)", 
                    value = tonumber(row.count)
                })
            end
        end
        checkComplete()
    end)

    // Economy
    Nexus.Inventory:Query([[
        SELECT COUNT(*) as count FROM nexus_inventory_items;
    ]], function(result)
        if result and result[1] then
            data.numeric["Inventory Items"] = tonumber(result[1].count) or 0
        else
            data.numeric["Inventory Items"] = 0
        end
        checkComplete()
    end)
end)