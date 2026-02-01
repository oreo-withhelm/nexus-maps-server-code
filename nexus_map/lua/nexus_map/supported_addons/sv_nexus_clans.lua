local xpGainedSession = 0
local clansCreatedSession = 0
local perksUnlockedSession = 0
local membersJoinedSession = 0
local pointsCapturedSession = 0

hook.Add("Nexus:Clans:ClanCreated", "Nexus:Maps:Clans:Create", function(clanID)
    clansCreatedSession = clansCreatedSession + 1
end)

hook.Add("Nexus:Clans:PlayerJoined", "Nexus:Maps:Clans:Join", function(clanID)
    membersJoinedSession = membersJoinedSession + 1
end)

hook.Add("Nexus:Clans:XPGained", "Nexus:Maps:Clans:XP", function(clanID, amount)
    xpGainedSession = xpGainedSession + (tonumber(amount) or 0)
end)

hook.Add("Nexus:Clans:PerkUnlocked", "Nexus:Maps:Clans:Perk", function(clanID, perkLineID, perkID)
    perksUnlockedSession = perksUnlockedSession + 1
end)

hook.Add("Nexus:Clans:CapturePointTaken", "Nexus:Maps:Clans:Capture", function(clanID)
    pointsCapturedSession = pointsCapturedSession + 1
end)

hook.Add("Nexus:Maps:PrePeriodicSave", "Nexus:Maps:Clans", function(callback)
    if not callback then return end
    if not Nexus or not Nexus.Clans or not Nexus.Clans.Database then return end

    local data = {
        numeric = {},
        map = {},
        pie = {},
    }

    local queryCount = 6 
    local finishedQueries = 0

    local function checkComplete()
        finishedQueries = finishedQueries + 1
        if finishedQueries >= queryCount then
            callback({
                moduleName = "Nexus Clans",
                data = data,
            })
        end
    end

    data.numeric["Session Statistics"] = {
        ["New Clans"] = clansCreatedSession,
        ["New Members"] = membersJoinedSession,
        ["Perks Unlocked"] = perksUnlockedSession,
        ["Zones Captured"] = pointsCapturedSession
    }

    data.numeric["Session XP Gained"] = xpGainedSession

    // Clan Size Distribution
    Nexus.Clans.Database:Query("SELECT clanID, COUNT(steamid64) as count FROM nexus_clans_players GROUP BY clanID", function(result)
        data.pie["Clan Size Distribution"] = {}
        
        local sizes = { ["Solo"] = 0, ["Small (2-5)"] = 0, ["Medium (6-15)"] = 0, ["Mega (15+)"] = 0 }

        if result then
            for _, row in ipairs(result) do
                local c = tonumber(row.count) or 0
                if c == 1 then sizes["Solo"] = sizes["Solo"] + 1
                elseif c <= 5 then sizes["Small (2-5)"] = sizes["Small (2-5)"] + 1
                elseif c <= 15 then sizes["Medium (6-15)"] = sizes["Medium (6-15)"] + 1
                else sizes["Mega (15+)"] = sizes["Mega (15+)"] + 1 end
            end
        end

        for k, v in pairs(sizes) do
            if v > 0 then
                table.insert(data.pie["Clan Size Distribution"], {title = k, value = v})
            end
        end
        checkComplete()
    end)

    // Leaderboard
    Nexus.Clans.Database:Query("SELECT name, XP FROM nexus_clans_clans ORDER BY XP DESC LIMIT 15", function(result)
        data.map["Top XP"] = {}
        if result then
            for _, row in ipairs(result) do
                table.insert(data.map["Top XP"], {
                    title = row.name or "Unknown", 
                    value = tonumber(row.XP)
                })
            end
        end
        checkComplete()
    end)

    // Perk Meta
    Nexus.Clans.Database:Query("SELECT perkLineID, COUNT(*) as count FROM nexus_clans_unlocked_perks GROUP BY perkLineID", function(result)
        data.pie["Perks Unlocked"] = {}
        if result then
            for _, row in ipairs(result) do
                table.insert(data.pie["Perks Unlocked"], {
                    title = "Perk Line " .. (row.perkLineID or "?"), 
                    value = tonumber(row.count)
                })
            end
        end
        checkComplete()
    end)

    // Database Scale
    local dbQuery = "SELECT (SELECT COUNT(*) FROM nexus_clans_clans) as clans, (SELECT COUNT(*) FROM nexus_clans_players) as players, (SELECT COUNT(*) FROM nexus_clans_capture_points) as zones"
    Nexus.Clans.Database:Query(dbQuery, function(result)
        if result and result[1] then
            data.numeric["Database Statistics"] = {
                ["Total Clans"] = tonumber(result[1].clans) or 0,
                ["Total Players"] = tonumber(result[1].players) or 0,
                ["Capture Zones"] = tonumber(result[1].zones) or 0
            }
        else
            data.numeric["Database Statistics"] = { ["Total Clans"] = 0 }
        end
        checkComplete()
    end)

    // Unspent Potential
    Nexus.Clans.Database:Query("SELECT SUM(perkPoints) as total FROM nexus_clans_clans", function(result)
        if result and result[1] then
            data.numeric["Unspent Perk Points"] = tonumber(result[1].total) or 0
        else
            data.numeric["Unspent Perk Points"] = 0
        end
        checkComplete()
    end)

    // Inventory Load
    Nexus.Clans.Database:Query("SELECT COUNT(*) as count FROM nexus_clans_inventory", function(result)
        if result and result[1] then
            data.numeric["Stored Items"] = tonumber(result[1].count) or 0
        else
            data.numeric["Stored Items"] = 0
        end
        checkComplete()
    end)

    // Reset accumulators for next save
    xpGainedSession = 0
    clansCreatedSession = 0
    perksUnlockedSession = 0
    membersJoinedSession = 0
    pointsCapturedSession = 0
end)