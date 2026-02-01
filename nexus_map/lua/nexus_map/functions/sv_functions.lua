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

if util.IsBinaryModuleInstalled("reqwest") then
    require("reqwest")
else
    timer.Create("Nexus:Maps:ReqwestWarning", 1, 0, function()
        print("https://github.com/WilliamVenner/gmsv_reqwest Reqwest module is not installed! Cannot send data to Nexus Maps dashboard!")
    end)
end

function Nexus.Maps:SendPost(endpoint, body)
    reqwest({
        method = "POST",
        url = Nexus.Maps.Domain.."/api/webhooks/"..endpoint,        
        body = util.TableToJSON(body),
        type = "application/json",

        headers = {
            ["API-KEY"] = Nexus:GetValue("nMaps-apikey"),
        },

        success = function(status, body, headers) end,
        failed = function(err, errExt) end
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

    timer.Create("Nexus:Maps:PeriodicSave", 60, 0, function()
        print("Nexus Maps: Performing periodic save...")
        Nexus.Maps:SendPost("server/save-metrics", data)

        timer.Create("Nexus:Maps:PeriodicSave", 60*29, 0, function()
            Nexus.Maps:PeriodicSave()
        end)
    end)
end

function Nexus.Maps:SaveDashboard()
    Nexus.Maps:WriteToSocket("dashboard_details", {
        started_at = os.time() - CurTime(),
        tps = 1/engine.TickInterval(),
        activeStaff = Nexus.Maps:GetStaffMembers(),
        activePlayers = #player.GetAll(),
        memory_usage = math.Round(collectgarbage("count") / 1024, 2),
        entity_count = #ents.GetAll(),
    })

    timer.Create("Nexus:Maps:SaveDashboard", 5, 0, function()
        Nexus.Maps:WriteToSocket("dashboard_details", {
            started_at = os.time() - CurTime(),
            tps = 1/engine.TickInterval(),
            activeStaff = Nexus.Maps:GetStaffMembers(),
            activePlayers = #player.GetAll(),
            memory_usage = math.Round(collectgarbage("count") / 1024, 2),
            entity_count = #ents.GetAll(),
        })
    end)
end

// Let the websocket know all the info on startup
function Nexus.Maps:InitializeWebsocket()
    Nexus.Maps:SaveDashboard()
    Nexus.Maps:PeriodicSave()

    for _, ply in ipairs(player.GetAll()) do
        Nexus.Maps:WriteToSocket("player_data", {
            eventID = "player_connect",
            steamID64 = ply:SteamID64(),
            name = ply:Nick(),
        })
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
    Nexus.Maps:SendPost("player/disconnected", { steamid64 = ply:SteamID64(), unixTime = os.time() })

    Nexus.Maps:WriteToSocket("player_data", {
        eventID = "player_disconnect",
        steamID64 = ply:SteamID64(),
        name = ply:Nick(),
    })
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
    time = CurTime() + .25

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
    end

    if table.Count(tbl) > 0 then
        Nexus.Maps:WriteToSocket("player_data", {
            eventID = "player_stats_changed",
            data = tbl
        })
    end

    local data = {}
    for _, ply in ipairs(player.GetAll()) do
        data[ply:SteamID64()] = {
            pos = ply:GetPos(),
            ang = ply:EyeAngles(),
            vel = ply:GetVelocity(),
        }
    end

    if table.Count(data) > 0 then
        Nexus.Maps:WriteToSocket("player_data", {
            eventID = "player_position",
            data = data
        })
    end
end)