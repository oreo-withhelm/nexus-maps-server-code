function Nexus.Maps:IsStaffMember(ply)
    return Nexus:GetValue("nMaps-superadmins")[ply:GetUserGroup()]
end

function Nexus.Maps:GetStaffMembers()
    local count = 0
    for _, ply in ipairs(player.GetAll()) do
        if Nexus.Maps:IsStaffMember(ply) then
            count = count + 1
        end
    end

    return count
end

function Nexus.Maps:SendPost(endpoint, body)
    HTTP({
        method = "POST",
        url = Nexus.Maps.Domain.."/api/webhooks/"..endpoint,

        body = util.TableToJSON(body),
        type = "application/json",

        headers = {
            ["API-KEY"] = Nexus:GetValue("nMaps-apikey")
        },

        success = function(code, responseBody, headers) end,
        failed = function(reason) print("[ Nexus Maps ] Failed to send POST request to endpoint: "..endpoint.." Reason: "..reason) end
    })
end

function Nexus.Maps:PeriodicSave()
    local data = {}

    for id, module in pairs(Nexus.Maps.Modules) do
        data[id] = math.Round(module.GetValue(), 2)
    end

    data.custom_data = {}

    local function callback(insertDATA)
        table.insert(data.custom_data, insertDATA)
    end

    hook.Run("Nexus:Maps:PrePeriodicSave", callback)

    timer.Create("Nexus:Maps:PeriodicSave", 10, 0, function()
        print("Nexus Maps: Performing periodic save...")
        Nexus.Maps:WriteToSocket("save_metrics", data)

        Nexus.Maps:PeriodicSave()
    end)
end

function Nexus.Maps:SaveDashboard()
    Nexus.Maps:WriteToSocket("dashboard_details", {
        started_at = os.time() - SysTime(),
        tps = 1/engine.TickInterval(),
        activeStaff = Nexus.Maps:GetStaffMembers(),
        activePlayers = player.GetCount(),
        memory_usage = math.Round(collectgarbage("count") / 1024, 2),
        entity_count = ents.GetCount(),
    })

    timer.Create("Nexus:Maps:SaveDashboard", 5, 0, function()
        Nexus.Maps:WriteToSocket("dashboard_details", {
            started_at = os.time() - SysTime(),
            tps = 1/engine.TickInterval(),
            activeStaff = Nexus.Maps:GetStaffMembers(),
            activePlayers = player.GetCount(),
            memory_usage = math.Round(collectgarbage("count") / 1024, 2),
            entity_count = ents.GetCount(),
        })
    end)
end

// Let the websocket know all the info on startup
function Nexus.Maps:InitializeWebsocket()
    Nexus.Maps:SaveDashboard()
    Nexus.Maps:PeriodicSave()

    Nexus.Maps:WriteToSocket("information", { name = GetHostName(), map = game.GetMap(), gamemode = engine.ActiveGamemode() })

    for _, ply in ipairs(player.GetAll()) do
        Nexus.Maps:WriteToSocket("player_data", {
            eventID = "player_connect",
            steamID64 = ply:SteamID64(),
            name = ply:Nick(),
        })
    end

    -- Sync existing player-spawned props on startup/reconnect
    for _, ent in ipairs(ents.FindByClass("prop_physics")) do
        local ownerSteam = ent.NMaps_OwnerSteamID64
        if not ownerSteam and ent.CPPIGetOwner then
            local owner = ent:CPPIGetOwner()
            if IsValid(owner) and owner:IsPlayer() then
                ownerSteam = owner:SteamID64()
            end
        end

        if ownerSteam then
            ent.NMaps_UniqueID = ent.NMaps_UniqueID or ent:EntIndex()
            ent.NMaps_OwnerSteamID64 = ownerSteam

            local size = ent:OBBMaxs() - ent:OBBMins()
            Nexus.Maps:WriteToSocket("prop_data", {
                eventID = "prop_spawned",
                id = tostring(ent.NMaps_UniqueID),
                model = ent:GetModel(),
                pos = tostring(ent:GetPos()),
                ang = tostring(ent:GetAngles()),
                size = tostring(size),
                owner = ownerSteam
            })
        end
    end
end

util.AddNetworkString("Nexus:Maps:PlayerDetails")
net.Receive("Nexus:Maps:PlayerDetails", function(len, ply)
    if ply.NMaps_PlayerDetails then return end
    ply.NMaps_PlayerDetails = true

    local country = net.ReadString()
    Nexus.Maps:SendPost("player/update-details", { steamid64 = ply:SteamID64(), country = country })
end)

hook.Add("PlayerInitialSpawn", "Nexus:Maps:PlayerInitialSpawn", function(ply)
    Nexus.Maps:SendPost("player/connected", { steamid64 = ply:SteamID64(), unixTime = os.time(), name = ply:Nick() })

    Nexus.Maps:WriteToSocket("player_data", {
        eventID = "player_connect",
        steamID64 = ply:SteamID64(),
        name = ply:Nick(),
    })
end)

hook.Add("PlayerDisconnected", "Nexus:Maps:PlayerDisconnected", function(ply)
    local steamid64 = ply:SteamID64()
    Nexus.Maps:SendPost("player/disconnected", { steamid64 = steamid64, unixTime = os.time() })

    Nexus.Maps:WriteToSocket("player_data", {
        eventID = "player_disconnect",
        steamID64 = steamid64,
        name = ply:Nick(),
    })
end)

hook.Add("PlayerSpawnedProp", "Nexus:Maps:PlayerSpawnedProp", function(ply, model, ent)
    if !Nexus:GetValue("nMaps-enableprops") then return end

    local uniqueID = ent:EntIndex()
    ent.NMaps_OwnerSteamID64 = ply:SteamID64()
    ent.NMaps_UniqueID = uniqueID

    local size = ent:OBBMaxs() - ent:OBBMins()

    Nexus.Maps:WriteToSocket("prop_data", {
        eventID = "prop_spawned",
        id = tostring(uniqueID),
        model = model,
        pos = tostring(ent:GetPos()),
        ang = tostring(ent:GetAngles()),
        size = tostring(size),
        owner = ply:SteamID64()
    })
end)

hook.Add("EntityRemoved", "Nexus:Maps:PropRemoved", function(ent)
    if !Nexus:GetValue("nMaps-enableprops") then return end

    if ent:GetClass() == "prop_physics" and ent.NMaps_UniqueID then
        Nexus.Maps:WriteToSocket("prop_data", {
            eventID = "prop_removed",
            id = tostring(ent.NMaps_UniqueID)
        })
    end
end)


hook.Add("Initialize", "Nexus:Maps:Initialize", function()
    Nexus.Maps:SendPost("server/initialized", { name = GetHostName(), map = game.GetMap(), gamemode = gmod.GetGamemode().Name or "Unknown" })
end)

local errorCache = {}
hook.Add("OnLuaError", "Nexus:Maps:LuaError", function(errorStr, realm, stack, name, addon_id)
    Nexus.Maps.ErrorCount = Nexus.Maps.ErrorCount + 1

    local hash = util.SHA256(errorStr..util.TableToJSON(stack))
    if errorCache[hash] then return end
    errorCache[hash] = true

    Nexus.Maps:SendPost("server/add-error", { message = errorStr, stacktrace = string.Left(util.TableToJSON(stack, true), 2000) })
end)

hook.Add("ShutDown", "Nexus:Maps:ShutDown", function()
    Nexus.Maps:PeriodicSave()
end)

// .25 is a good balance between performance and accuracy
// you can raise this all you want but I dont recommend going lower than .1
// for performance reasons and ratelimits from the websocket
local time = 0
hook.Add("Think", "Nexus:Maps:Tick", function()
    if CurTime() < time then return end
    time = CurTime() + math.max(Nexus:GetValue("nMaps-limit"), 0.1)

    local data = {}
    local tbl = {}
    for _, ply in ipairs(player.GetAll()) do
        ply.NMaps_OldHealth = ply.NMaps_OldHealth or ply:Health()
        ply.NMaps_OldArmor = ply.NMaps_OldArmor or ply:Armor()
        ply.NMaps_OldName = ply.NMaps_OldName or ply:Nick()

        if ply:Health() ~= ply.NMaps_OldHealth then
            tbl[ply:SteamID64()] = tbl[ply:SteamID64()] or {}
            tbl[ply:SteamID64()].health = ply:Health()
        end

        if ply:Armor() ~= ply.NMaps_OldArmor then
            tbl[ply:SteamID64()] = tbl[ply:SteamID64()] or {}
            tbl[ply:SteamID64()].armor = ply:Armor()
        end

        if ply:Nick() ~= ply.NMaps_OldName then
            tbl[ply:SteamID64()] = tbl[ply:SteamID64()] or {}
            tbl[ply:SteamID64()].name = ply:Nick()
        end

        ply.NMaps_OldHealth = ply:Health()
        ply.NMaps_OldArmor = ply:Armor()
        ply.NMaps_OldName = ply:Nick()

        data[ply:SteamID64()] = {
            pos = ply:GetPos(),
            ang = ply:EyeAngles(),
            vel = ply:GetVelocity(),
        }
    end

    if table.Count(tbl) > 0 then
        Nexus.Maps:WriteToSocket("player_data", {
            eventID = "player_stats_changed",
            data = tbl
        })
    end

    if table.Count(data) > 0 then
        Nexus.Maps:WriteToSocket("player_data", {
            eventID = "player_position",
            data = data
        })
    end

    if !Nexus:GetValue("nMaps-enableprops") then return end
    -- Check tracked props for movement/rotation changes
    local propUpdates = {}
    for _, ent in ipairs(ents.FindByClass("prop_physics")) do
        if ent.NMaps_UniqueID then
            local pos = ent:GetPos()
            local ang = ent:GetAngles()

            ent.NMaps_OldPos = ent.NMaps_OldPos or pos
            ent.NMaps_OldAng = ent.NMaps_OldAng or ang

            if pos:DistToSqr(ent.NMaps_OldPos) > 0.01 or ang:Forward():Dot(ent.NMaps_OldAng:Forward()) < 0.9999 or ang:Up():Dot(ent.NMaps_OldAng:Up()) < 0.9999 then
                propUpdates[tostring(ent.NMaps_UniqueID)] = {
                    pos = tostring(pos),
                    ang = tostring(ang)
                }
                ent.NMaps_OldPos = pos
                ent.NMaps_OldAng = ang
            end
        end
    end

    if table.Count(propUpdates) > 0 then
        Nexus.Maps:WriteToSocket("prop_data", {
            eventID = "prop_updated",
            data = propUpdates
        })
    end
end)