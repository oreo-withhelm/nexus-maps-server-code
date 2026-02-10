// Script made by Eve Haddox
// discord evehaddox


///////////////////
// NMap integration
///////////////////
hook.Add("Nexus:Maps:PrePeriodicSave", "Nexus:Maps:EReport", function(callback)
    if not callback then return end
    if not erp then return end

    local data = {
        numeric = {},
        map = {},
        pie = {},
    }

    -- Active Reports Count
    local activeReports = 0
    if erp.active then
        activeReports = table.Count(erp.active)
    end
    data.numeric["Active Reports"] = activeReports

    -- Claimed Reports Count
    local claimedReports = 0
    if erp.claimed then
        claimedReports = table.Count(erp.claimed)
    end
    data.numeric["Claimed Reports"] = claimedReports

    -- Total Reports (active + claimed combined)
    data.numeric["Total Reports"] = activeReports + claimedReports

    -- Staff Online Count
    local staffOnline = 0
    if erp.allowedStaff then
        for _, ply in ipairs(erp.allowedStaff) do
            if IsValid(ply) then
                staffOnline = staffOnline + 1
            end
        end
    end
    data.numeric["Staff Online"] = staffOnline

    -- Escalators Online Count
    local escalatorsOnline = 0
    if erp.escalators then
        for _, ply in ipairs(erp.escalators) do
            if IsValid(ply) then
                escalatorsOnline = escalatorsOnline + 1
            end
        end
    end
    data.numeric["Escalators Online"] = escalatorsOnline

    -- Most Reported Players (from active and claimed reports)
    local reportedCount = {}
    
    if erp.active then
        for _, report in pairs(erp.active) do
            local reportedSteamID = report.reported
            reportedCount[reportedSteamID] = (reportedCount[reportedSteamID] or 0) + 1
        end
    end
    
    if erp.claimed then
        for _, claim in pairs(erp.claimed) do
            if claim.data then
                local reportedSteamID = claim.data.reported
                reportedCount[reportedSteamID] = (reportedCount[reportedSteamID] or 0) + 1
            end
        end
    end
    
    data.map["Most Reported Players"] = {}
    local sortedReported = {}
    for steamID, count in pairs(reportedCount) do
        table.insert(sortedReported, {steamID = steamID, count = count})
    end
    table.SortByMember(sortedReported, "count", true)
    
    for i = 1, math.min(10, #sortedReported) do
        local entry = sortedReported[i]
        local ply = player.GetBySteamID64(entry.steamID)
        local displayName = IsValid(ply) and ply:Nick() or entry.steamID
        table.insert(data.map["Most Reported Players"], {
            title = displayName,
            value = entry.count
        })
    end

    -- Report Reasons Distribution
    local reasonCount = {}
    
    if erp.active then
        for _, report in pairs(erp.active) do
            local reason = report.reason or "Unknown"
            reasonCount[reason] = (reasonCount[reason] or 0) + 1
        end
    end
    
    if erp.claimed then
        for _, claim in pairs(erp.claimed) do
            if claim.data then
                local reason = claim.data.reason or "Unknown"
                reasonCount[reason] = (reasonCount[reason] or 0) + 1
            end
        end
    end
    
    data.pie["Report Reasons"] = {}
    for reason, count in pairs(reasonCount) do
        table.insert(data.pie["Report Reasons"], {
            title = reason,
            value = count
        })
    end

    -- Staff with Reviews (from admin_reviews table)
    if erp.Database and erp.Database.DB then
        local whereClause = ""
        erp.Database.DB:Query("SELECT admin_steamid, COUNT(*) as review_count, AVG(rating) as avg_rating FROM admin_reviews GROUP BY admin_steamid ORDER BY review_count DESC LIMIT 10", function(results)
            data.map["Staff Reviews"] = {}
            if results then
                for _, row in ipairs(results) do
                    local ply = player.GetBySteamID64(row.admin_steamid)
                    local displayName = IsValid(ply) and ply:Nick() or row.admin_steamid
                    local avgRating = tonumber(row.avg_rating) or 0
                    table.insert(data.map["Staff Reviews"], {
                        title = displayName .. " (" .. math.Round(avgRating, 1) .. "/5)",
                        value = tonumber(row.review_count)
                    })
                end
            end
        end, function(err) end)
    end

    -- Reports by Reporters (who reported the most)
    local reporterCount = {}
    
    if erp.active then
        for _, report in pairs(erp.active) do
            local reporterSteamID = report.victim
            reporterCount[reporterSteamID] = (reporterCount[reporterSteamID] or 0) + 1
        end
    end
    
    if erp.claimed then
        for _, claim in pairs(erp.claimed) do
            if claim.data then
                local reporterSteamID = claim.data.victim
                reporterCount[reporterSteamID] = (reporterCount[reporterSteamID] or 0) + 1
            end
        end
    end
    
    data.pie["Top Reporters"] = {}
    local sortedReporters = {}
    for steamID, count in pairs(reporterCount) do
        table.insert(sortedReporters, {steamID = steamID, count = count})
    end
    table.SortByMember(sortedReporters, "count", true)
    
    for i = 1, math.min(10, #sortedReporters) do
        local entry = sortedReporters[i]
        local ply = player.GetBySteamID64(entry.steamID)
        local displayName = IsValid(ply) and ply:Nick() or entry.steamID
        table.insert(data.pie["Top Reporters"], {
            title = displayName,
            value = entry.count
        })
    end

    callback({
        moduleName = "EReport",
        data = data,
    })
end)
