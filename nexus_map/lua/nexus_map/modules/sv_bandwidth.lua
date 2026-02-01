if !Nexus.Maps.AlteredNetworking then
    Nexus.Maps.AlteredNetworking = true

    Nexus.Maps.NetStats = {
        Incoming = 0,
        Outgoing = 0,
        MaxIncoming = 0,
        MaxOutgoing = 0,
    }

    local original_net_Incoming = net.Incoming
    local original_net_Start = net.Start
    local original_net_Send = net.Send
    local original_net_Broadcast = net.Broadcast
    local original_net_SendToServer = net.SendToServer
    local original_net_SendOmit = net.SendOmit

    function net.Incoming(len, client)
        Nexus.Maps.NetStats.Incoming = Nexus.Maps.NetStats.Incoming + (len / 8)

        if original_net_Incoming then
            original_net_Incoming(len, client)
        end
    end

    local function RecordOutgoing()
        local bytes = net.BytesWritten()
        if bytes then
            Nexus.Maps.NetStats.Outgoing = Nexus.Maps.NetStats.Outgoing + bytes
        end
    end

    function net.Send(ply)
        RecordOutgoing()
        return original_net_Send(ply)
    end

    function net.Broadcast()
        RecordOutgoing()
        return original_net_Broadcast()
    end

    function net.SendToServer()
        RecordOutgoing()
        return original_net_SendToServer()
    end

    function net.SendOmit(ply)
        RecordOutgoing()
        return original_net_SendOmit(ply)
    end

    local next_print = CurTime() + 1
    hook.Add("Think", "Nexus:Maps:MonitorNetworking", function()
        if CurTime() >= next_print then
            Nexus.Maps.NetStats.MaxIncoming = math.max(Nexus.Maps.NetStats.MaxIncoming, Nexus.Maps.NetStats.Incoming)
            Nexus.Maps.NetStats.MaxOutgoing = math.max(Nexus.Maps.NetStats.MaxOutgoing, Nexus.Maps.NetStats.Outgoing)

            Nexus.Maps.NetStats.Incoming = 0
            Nexus.Maps.NetStats.Outgoing = 0            
            next_print = CurTime() + 1
        end
    end)
end

// outgoing
local MODULE = {}
MODULE.GetValue = function()
    local count = Nexus.Maps.NetStats.MaxOutgoing/1024
    Nexus.Maps.NetStats.MaxOutgoing = 0
    return count
end

Nexus.Maps.Modules["outgoing_bandwidth"] = MODULE

// incoming
local MODULE = {}
MODULE.GetValue = function()
    local count = Nexus.Maps.NetStats.MaxIncoming/1024
    Nexus.Maps.NetStats.MaxIncoming = 0
    return count
end

Nexus.Maps.Modules["incoming_bandwidth"] = MODULE