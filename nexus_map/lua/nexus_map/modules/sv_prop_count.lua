local MODULE = {}
MODULE.GetValue = function()
    return #ents.FindByClass("prop_physics")
end

Nexus.Maps.Modules["prop_count"] = MODULE