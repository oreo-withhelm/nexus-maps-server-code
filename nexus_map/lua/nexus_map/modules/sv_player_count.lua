local MODULE = {}
MODULE.GetValue = function()
    return player.GetCount()
end

Nexus.Maps.Modules["player_count"] = MODULE

local MODULE = {}
MODULE.GetValue = function()
    return Nexus.Maps:GetStaffMembers()
end

Nexus.Maps.Modules["active_staff"] = MODULE