local MODULE = {}
MODULE.GetValue = function()
    return 1/engine.TickInterval()
end

Nexus.Maps.Modules["tick_rate"] = MODULE