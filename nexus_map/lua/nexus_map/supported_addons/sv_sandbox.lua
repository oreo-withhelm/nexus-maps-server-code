local propSpawns = {}        
local toolUsage = {}         
local npcSpawns = {}         
local damageTypes = {}
local movementStats = {walk = 0, noclip = 0, drive = 0}
local physicsStats = {mass = 0, collisions = 0}
local topBuilders = {}       
local totalCleanups = 0

hook.Add("PlayerSpawnedProp", "Nexus:Maps:Sandbox:Physics", function(ply, model, ent)
    local phys = ent:GetPhysicsObject()
    
    model = string.lower(model)
    propSpawns[model] = (propSpawns[model] or 0) + 1
    if IsValid(ply) then
        topBuilders[ply:SteamID64()] = (topBuilders[ply:SteamID64()] or 0) + 1
    end
end)

timer.Create("Nexus:Maps:Sandbox:Movement", 2, 0, function()
    for _, ply in ipairs(player.GetAll()) do
        if not ply:Alive() then continue end
        
        local velocity = ply:GetVelocity():Length()
        local distance = velocity * 2

        if ply:InVehicle() then
            movementStats.drive = movementStats.drive + distance
        elseif ply:GetMoveType() == MOVETYPE_NOCLIP then
            movementStats.noclip = movementStats.noclip + distance
        else
            movementStats.walk = movementStats.walk + distance
        end
    end
end)

hook.Add("EntityTakeDamage", "Nexus:Maps:Sandbox:Dmg", function(target, dmginfo)
    local dType = "Generic"
    if dmginfo:IsExplosionDamage() then dType = "Explosion"
    elseif dmginfo:IsBulletDamage() then dType = "Bullet"
    elseif dmginfo:IsFallDamage() then dType = "Fall"
    elseif dmginfo:IsDamageType(DMG_CRUSH) then dType = "Physics Crush"
    elseif dmginfo:IsDamageType(DMG_BURN) then dType = "Fire"
    end

    damageTypes[dType] = (damageTypes[dType] or 0) + dmginfo:GetDamage()
end)

hook.Add("PropBreak", "Nexus:Maps:Sandbox:Break", function(attacker, prop)
    physicsStats.collisions = physicsStats.collisions + 1
end)

hook.Add("CanTool", "Nexus:Maps:Sandbox:Tool", function(ply, tr, toolmode)
    toolUsage[toolmode] = (toolUsage[toolmode] or 0) + 1
end)

hook.Add("PlayerSpawnedNPC", "Nexus:Maps:Sandbox:NPC", function(ply, ent)
    npcSpawns[ent:GetClass()] = (npcSpawns[ent:GetClass()] or 0) + 1
end)

hook.Add("PostCleanupMap", "Nexus:Maps:Sandbox:Cleanup", function()
    totalCleanups = totalCleanups + 1
end)

hook.Add("Nexus:Maps:PrePeriodicSave", "Nexus:Maps:Sandbox", function(callback)
    if not callback then return end

    local data = {
        numeric = {},
        map = {},
        pie = {},
    }

    data.numeric["Distance Travelled"] = {
        ["Walking"] = math.floor(movementStats.walk),
        ["Noclip"] = math.floor(movementStats.noclip),
        ["Driving"] = math.floor(movementStats.drive)
    }

    local currentPropCount = #ents.FindByClass("prop_physics")
    data.numeric["Physics Information"] = {
        ["Prop Collisions"] = physicsStats.collisions,
        ["Active Props"] = currentPropCount
    }

    data.pie["Damage Profile"] = {}
    for dtype, amount in pairs(damageTypes) do
        table.insert(data.pie["Damage Profile"], {title = dtype, value = math.floor(amount)})
    end

    data.map["Prop Limits Pressure"] = {}
    local limitUsers = {}
    
    for _, ply in ipairs(player.GetAll()) do
        local count = ply:GetCount("props")
        local limit = cvars.Number("sbox_maxprops", 100)
        if limit > 0 then
            local percent = (count / limit) * 100
            table.insert(limitUsers, {name = ply:Nick(), pct = percent})
        end
    end
    
    table.SortByMember(limitUsers, "pct", false)
    for i = 1, math.min(10, #limitUsers) do
        table.insert(data.map["Prop Limits Pressure"], {
            title = limitUsers[i].name, 
            value = math.Round(limitUsers[i].pct, 1)
        })
    end

    data.pie["Tools Usage"] = {}
    for mode, count in pairs(toolUsage) do
        table.insert(data.pie["Tools Usage"], {title = mode, value = count})
    end

    data.map["Models Used"] = {}
    local sortedProps = {}
    for model, count in pairs(propSpawns) do
        table.insert(sortedProps, {model = model, count = count})
    end
    table.SortByMember(sortedProps, "count", false)
    for i = 1, math.min(15, #sortedProps) do
        local shortName = string.GetFileFromFilename(sortedProps[i].model)
        table.insert(data.map["Models Used"], {title = shortName, value = sortedProps[i].count})
    end

    callback({
        moduleName = "Sandbox",
        data = data,
    })

    propSpawns = {}
    toolUsage = {}
    npcSpawns = {}
    damageTypes = {}
    topBuilders = {}
    physicsStats = {mass = 0, collisions = 0}
    movementStats = {walk = 0, noclip = 0, drive = 0}
    totalCleanups = 0
end)