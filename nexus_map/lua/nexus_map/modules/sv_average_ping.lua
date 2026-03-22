local MODULE = {}
MODULE.GetValue = function()
    local players = player.GetAll()
    local total = 0
    for _, v in ipairs(players) do
        total = total + v:Ping()
    end

    local count = #players
    return count > 0 and (total / count) or 0
end

Nexus.Maps.Modules["average_ping"] = MODULE