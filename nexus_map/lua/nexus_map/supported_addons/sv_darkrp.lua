local moneyIncome = 0
local moneySpent = 0
local top10Spenders = {}
local top10Income = {}
local shipments = {}
local entities = {}
local policeStats = {arrests = 0, wanted = 0, warrants = 0}
local hitStats = {accepted = 0, completed = 0, failed = 0}
local lockpickStats = {success = 0, fail = 0}

hook.Add("playerWalletChanged", "Nexus:Maps:DarkRP:WalletChanged", function(ply, amount)
    if amount > 0 then
        moneyIncome = moneyIncome + amount
        top10Income[ply:SteamID64()] = (top10Income[ply:SteamID64()] or 0) + amount
    else
        moneySpent = moneySpent + math.abs(amount)
        top10Spenders[ply:SteamID64()] = (top10Spenders[ply:SteamID64()] or 0) + math.abs(amount)
    end
end)

hook.Add("playerBoughtShipment", "Nexus:Maps:DarkRP:Shipment", function(ply, shipmentTable, ent, price)
    shipments[shipmentTable.name] = (shipments[shipmentTable.name] or 0) + 1
end)

hook.Add("playerBoughtPistol", "Nexus:Maps:DarkRP:Pistol", function(ply, weaponTable, ent, price)
    shipments[weaponTable.name] = (shipments[weaponTable.name] or 0) + 1
end)

hook.Add("playerBoughtCustomEntity", "Nexus:Maps:DarkRP:Entity", function(ply, entityTable, ent, price)
    entities[entityTable.name] = (entities[entityTable.name] or 0) + 1
end)

hook.Add("playerBoughtVehicle", "Nexus:Maps:DarkRP:Vehicle", function(ply, ent, cost)
    local vehicleName = (ent.VehicleTable and ent.VehicleTable.Name) or "Unknown Vehicle"
    entities[vehicleName] = (entities[vehicleName] or 0) + 1
end)

hook.Add("playerArrested", "Nexus:Maps:DarkRP:Arrest", function(criminal, time, actor)
    policeStats.arrests = policeStats.arrests + 1
end)

hook.Add("playerWanted", "Nexus:Maps:DarkRP:Wanted", function(criminal, actor, reason)
    policeStats.wanted = policeStats.wanted + 1
end)

hook.Add("playerWarranted", "Nexus:Maps:DarkRP:Warrant", function(criminal, actor, reason)
    policeStats.warrants = policeStats.warrants + 1
end)

hook.Add("onHitAccepted", "Nexus:Maps:DarkRP:HitAccept", function(hitman, target, customer)
    hitStats.accepted = hitStats.accepted + 1
end)

hook.Add("onHitCompleted", "Nexus:Maps:DarkRP:HitComplete", function(hitman, target, customer)
    hitStats.completed = hitStats.completed + 1
end)

hook.Add("onHitFailed", "Nexus:Maps:DarkRP:HitFail", function(hitman, target, reason)
    hitStats.failed = hitStats.failed + 1
end)

hook.Add("onLockpickCompleted", "Nexus:Maps:DarkRP:Lockpick", function(ply, success, ent)
    if success then
        lockpickStats.success = lockpickStats.success + 1
    else
        lockpickStats.fail = lockpickStats.fail + 1
    end
end)

hook.Add("Nexus:Maps:PrePeriodicSave", "Nexus:Maps:DarkRP", function(callback)
    if not callback then return end
    if not DarkRP or not MySQLite then return end

    local data = {
        numeric = {},
        map = {},
        pie = {},
    }

    local counter = 0
    local function checkComplete()
        if counter == 2 then
            callback({
                moduleName = "DarkRP",
                data = data,
            })
        end
    end

    // Job Distribution
    local jobDistribution = {}
    for _, ply in ipairs(player.GetAll()) do
        local teamID = ply:Team()
        jobDistribution[teamID] = (jobDistribution[teamID] or 0) + 1
    end
    data.map["Job Distribution"] = {}
    for teamID, count in pairs(jobDistribution) do
        local teamName = team.GetName(teamID) or "Unknown"
        table.insert(data.map["Job Distribution"], {title = teamName, value = count})
    end

    // Shipment/Weapon Popularity
    data.map["Shipment Purchases"] = {}
    for name, count in pairs(shipments) do
        table.insert(data.map["Shipment Purchases"], {title = name, value = count})
    end

    // Entity/Vehicle Popularity
    data.map["Entity Purchases"] = {}
    for name, count in pairs(entities) do
        table.insert(data.map["Entity Purchases"], {title = name, value = count})
    end

    // Economy Flow (In vs Out)
    data.numeric["Income vs Spending"] = {
        ["income"] = moneyIncome, 
        ["spent"] = moneySpent
    }

    // Police Activity (Arrests vs Wanted vs Warrants)
    data.numeric["Police Activity"] = {
        ["arrests"] = policeStats.arrests,
        ["wanted"] = policeStats.wanted,
        ["warrants"] = policeStats.warrants
    }

    // Hitman Stats (Accepted vs Completed vs Failed)
    data.numeric["Hitmen Hits"] = {
        ["accepted"] = hitStats.accepted,
        ["completed"] = hitStats.completed,
        ["failed"] = hitStats.failed
    }

    // Lockpicking (Success vs Fail)
    data.numeric["Lockpicking"] = {
        ["success"] = lockpickStats.success,
        ["fail"] = lockpickStats.fail
    }

    // Top 10 Spenders
    data.pie["Top Spenders"] = {}
    local sortedSpenders = {}
    for steamID64, amount in pairs(top10Spenders) do
        table.insert(sortedSpenders, {steamID64 = steamID64, amount = amount})
    end
    table.SortByMember(sortedSpenders, "amount", true)
    for i = 1, math.min(10, #sortedSpenders) do
        local entry = sortedSpenders[i]
        local ply = player.GetBySteamID64(entry.steamID64)
        local name = IsValid(ply) and ply:Nick() or entry.steamID64
        table.insert(data.pie["Top Spenders"], {title = name, value = entry.amount})
    end

    // Top 10 Earners
    data.pie["Top Earners"] = {}
    local sortedIncome = {}
    for steamID64, amount in pairs(top10Income) do
        table.insert(sortedIncome, {steamID64 = steamID64, amount = amount})
    end
    table.SortByMember(sortedIncome, "amount", true)
    for i = 1, math.min(10, #sortedIncome) do
        local entry = sortedIncome[i]
        local ply = player.GetBySteamID64(entry.steamID64)
        local name = IsValid(ply) and ply:Nick() or entry.steamID64
        table.insert(data.pie["Top Earners"], {title = name, value = entry.amount})
    end

    // Richest Players
    MySQLite.queueQuery("SELECT rpname, wallet FROM darkrp_player WHERE LENGTH(uid) >= 17 ORDER BY wallet DESC LIMIT 10;", function(results)
        data.pie["Richest Players"] = {}
        for _, v in ipairs(results or {}) do
            table.insert(data.pie["Richest Players"], {title = v.rpname, value = tonumber(v.wallet)})
        end
        counter = counter + 1
        checkComplete()
    end, function() 
        counter = counter + 1
        checkComplete()
    end)

    // Total Server Wealth
    MySQLite.queueQuery("SELECT SUM(wallet) as totalMoney FROM darkrp_player WHERE LENGTH(uid) >= 17;", function(results)
        if results and results[1] and results[1]["totalMoney"] then
            data.numeric["Total Economy Value"] = tonumber(results[1]["totalMoney"]) or 0
        end
        counter = counter + 1
        checkComplete()
    end, function() 
        counter = counter + 1
        checkComplete()
    end)

    // Reset all accumulators for the next interval
    moneyIncome = 0
    moneySpent = 0
    top10Spenders = {}
    top10Income = {}
    shipments = {}
    entities = {}
    policeStats = {arrests = 0, wanted = 0, warrants = 0}
    hitStats = {accepted = 0, completed = 0, failed = 0}
    lockpickStats = {success = 0, fail = 0}
end)