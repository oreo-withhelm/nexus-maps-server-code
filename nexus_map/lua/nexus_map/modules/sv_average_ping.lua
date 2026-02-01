local MODULE = {}
MODULE.GetValue = function()
    local players = player.GetAll()
    local total = 0
    for _, v in ipairs(players) do
        total = total + v:Ping()
    end
    return total / #players
end

Nexus.Maps.Modules["average_ping"] = MODULE