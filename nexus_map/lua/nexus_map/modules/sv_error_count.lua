Nexus.Maps.ErrorCount = Nexus.Maps.ErrorCount or 0

local MODULE = {}
MODULE.GetValue = function()
    local count = Nexus.Maps.ErrorCount
    Nexus.Maps.ErrorCount = 0
    return count
end

Nexus.Maps.Modules["error_count"] = MODULE