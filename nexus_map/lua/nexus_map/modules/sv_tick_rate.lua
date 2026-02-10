local MODULE = {}
MODULE.GetValue = function()
    return 1/FrameTime()
end

Nexus.Maps.Modules["tick_rate"] = MODULE