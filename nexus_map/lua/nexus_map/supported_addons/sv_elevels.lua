// Script made by Eve Haddox
// discord evehaddox


///////////////////
// NMap integration
///////////////////
hook.Add("Nexus:Maps:PrePeriodicSave", "Nexus:Maps:ELevels", function(callback)
    if not callback then return end
    if not elv then return end

    local data = {
        numeric = {},
        map = {},
        pie = {},
    }

    -- Total Players with Levels
    local playersResult = sql.Query("SELECT COUNT(*) as total FROM elv_player_data")
    data.numeric["Total Players"] = (playersResult and playersResult[1] and tonumber(playersResult[1].total)) or 0

    -- Average Player Level
    local avgLevelResult = sql.Query("SELECT AVG(level) as avg FROM elv_player_data")
    data.numeric["Average Level"] = (avgLevelResult and avgLevelResult[1] and avgLevelResult[1].avg) and math.Round(tonumber(avgLevelResult[1].avg), 2) or 0

    -- Total Experience Distributed
    local totalXpResult = sql.Query("SELECT SUM(xp) as total FROM elv_player_data")
    data.numeric["Total XP Distributed"] = (totalXpResult and totalXpResult[1] and tonumber(totalXpResult[1].total)) or 0

    -- Total Prestige Count
    local totalPrestigeResult = sql.Query("SELECT SUM(prestige) as total FROM elv_player_data")
    data.numeric["Total Prestige"] = (totalPrestigeResult and totalPrestigeResult[1] and tonumber(totalPrestigeResult[1].total)) or 0

    -- Top 10 Players by Level
    local topLevelResult = sql.Query([[
        SELECT steamid, level, xp 
        FROM elv_player_data 
        ORDER BY level DESC, xp DESC 
        LIMIT 10
    ]])
    data.map["Top Players by Level"] = {}
    if topLevelResult then
        for _, row in ipairs(topLevelResult) do
            local ply = player.GetBySteamID64(tostring(row.steamid))
            local displayName = IsValid(ply) and ply:Nick() or tostring(row.steamid)
            table.insert(data.map["Top Players by Level"], {
                title = displayName .. " (Lvl " .. row.level .. ")",
                value = tonumber(row.level)
            })
        end
    end

    -- Top 10 Players by XP
    local topXpResult = sql.Query([[
        SELECT steamid, level, xp 
        FROM elv_player_data 
        ORDER BY xp DESC 
        LIMIT 10
    ]])
    data.map["Top Players by XP"] = {}
    if topXpResult then
        for _, row in ipairs(topXpResult) do
            local ply = player.GetBySteamID64(tostring(row.steamid))
            local displayName = IsValid(ply) and ply:Nick() or tostring(row.steamid)
            table.insert(data.map["Top Players by XP"], {
                title = displayName,
                value = tonumber(row.xp)
            })
        end
    end

    -- Top 10 Skills by Usage
    local topSkillsResult = sql.Query([[
        SELECT skill, SUM(level) as total_level, COUNT(*) as player_count 
        FROM elv_player_skills 
        GROUP BY skill 
        ORDER BY total_level DESC 
        LIMIT 10
    ]])
    data.map["Top Skills"] = {}
    if topSkillsResult then
        for _, row in ipairs(topSkillsResult) do
            table.insert(data.map["Top Skills"], {
                title = row.skill .. " (" .. row.player_count .. " players)",
                value = tonumber(row.total_level)
            })
        end
    end

    -- Prestige Distribution
    local prestigeDistResult = sql.Query([[
        SELECT prestige, COUNT(*) as count 
        FROM elv_player_data 
        GROUP BY prestige 
        ORDER BY prestige DESC
    ]])
    data.pie["Prestige Distribution"] = {}
    if prestigeDistResult then
        for _, row in ipairs(prestigeDistResult) do
            local prestigeLabel = row.prestige == "0" and "No Prestige" or (row.prestige .. "x Prestige")
            table.insert(data.pie["Prestige Distribution"], {
                title = prestigeLabel,
                value = tonumber(row.count)
            })
        end
    end

    -- Level Distribution (bracket distribution)
    local levelDistResult = sql.Query([[
        SELECT 
            CASE 
                WHEN level BETWEEN 1 AND 20 THEN '1-20'
                WHEN level BETWEEN 21 AND 40 THEN '21-40'
                WHEN level BETWEEN 41 AND 60 THEN '41-60'
                WHEN level BETWEEN 61 AND 80 THEN '61-80'
                WHEN level BETWEEN 81 AND 100 THEN '81-100'
                ELSE '100+'
            END as level_bracket,
            COUNT(*) as count
        FROM elv_player_data
        GROUP BY level_bracket
        ORDER BY level_bracket
    ]])
    data.pie["Level Distribution"] = {}
    if levelDistResult then
        for _, row in ipairs(levelDistResult) do
            table.insert(data.pie["Level Distribution"], {
                title = "Level " .. row.level_bracket,
                value = tonumber(row.count)
            })
        end
    end

    callback({
        moduleName = "ELevels",
        data = data,
    })
end)
