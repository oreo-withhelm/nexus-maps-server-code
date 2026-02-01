local MODULE = {}
MODULE.GetValue = function()
    return collectgarbage("count")/1024 -- in MB
end

Nexus.Maps.Modules["memory_usage"] = MODULE