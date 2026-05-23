if util.IsBinaryModuleInstalled("gwsockets") then
    require("gwsockets")
else
    timer.Create("Nexus:Maps:SocketWarning", 1, 0, function()
        print("https://github.com/FredyH/GWSockets gwsockets module is not installed! Cannot send data to Nexus Maps dashboard!")
    end)
    return 
end

local address = Nexus.Maps.IsTesting and Nexus.Maps.TestingSocket or Nexus.Maps.ProductionSocket

if !Nexus.Maps.Socket then
    Nexus.Maps.Socket = GWSockets.createWebSocket(address)
    Nexus.Maps.Socket:setHeader("Authorization", "Bearer "..Nexus:GetValue("nMaps-apikey"))
    Nexus.Maps.Socket:setMessageCompression(true)

    function Nexus.Maps.Socket:onConsoleCommand(data)
        if !data then return end

        game.ConsoleCommand(data .. "\n")
    end

    function Nexus.Maps.Socket:onMessage(data)
        if !data then return end
        
        local sep = string.find(data, "|")
        if !sep then return end

        local id = string.sub(data, 1, sep - 1)
        local body = string.sub(data, sep + 1)

        if id == "playerAction" then
            self:onPlayerAction(body)
        elseif id == "consoleCommand" then
            self:onConsoleCommand(body)
        elseif id == "sqliteQuery" then
            self:onSQLiteQuery(body)
        end
    end

    function Nexus.Maps.Socket:onSQLiteQuery(data)
        data = util.JSONToTable(data)
        if !data or !data.query or !data.requestId then return end

        local result = sql.Query(data.query)
        local err = sql.LastError()
        
        local payload = {
            requestId = data.requestId,
            results = result,
            error = (result == false) and err or nil
        }

        Nexus.Maps:WriteToSocket("sqlite_response", payload)
    end

    function Nexus.Maps.Socket:onPlayerAction(data)
        print("[ Nexus Maps ] Executing action...")
        data = util.JSONToTable(data)
        if !data then return end
        if (!data.command or !data.steamId or !data.userInput) then return end

        local ply = player.GetBySteamID64(data.steamId)
        if !IsValid(ply) then return end

        if data.command == "kick" then
            ply:Kick(data.userInput)
        elseif data.command == "adduser" then
            ply:SetUserGroup(data.userInput)
        elseif data.command == "ban" then
            local duration = tonumber(data.userInput) or 0
            ply:Ban(duration, false)
        elseif data.command == "kill" then
            ply:Kill()
        elseif data.command == "freeze" then
            ply:Freeze(true)
        elseif data.command == "unfreeze" then
            ply:Freeze(false)
        elseif data.command == "god" then
            ply:GodEnable()
        elseif data.command == "ungod" then
            ply:GodDisable()
        elseif data.command == "strip" then
            ply:StripWeapons()
        elseif data.command == "slay" then
            ply:Kill()
        elseif data.command == "lua" then
            if !Nexus:GetValue("nMaps-luaCommands") then return end
            local func = CompileString(data.userInput, "NexusMaps")
            if func then
                func()
            end
        end
    end

    function Nexus.Maps.Socket:onError(message)
        print("[ Nexus Maps ] WebSocket Error: "..message)
        -- Do not call :open() here; let onDisconnected handle it via a timer
    end

    function Nexus.Maps.Socket:onDisconnected()
        self.IsConnected = false
        print("[ Nexus Maps ] WebSocket Disconnected. Reconnecting in 5 seconds...")
        timer.Simple(5, function()
            if Nexus.Maps.Socket and not Nexus.Maps.Socket.IsConnected then
                Nexus.Maps.Socket:open()
            end
        end)
    end

    function Nexus.Maps.Socket:onConnected()
        self.IsConnected = true
        print("[ Nexus Maps ] WebSocket Connected.")
        Nexus.Maps:InitializeWebsocket()
    end

    function Nexus.Maps:WriteToSocket(id, data)
        Nexus.Maps.Socket:write(id.."|"..util.TableToJSON(data))
    end

    Nexus.Maps.Socket:open()
end