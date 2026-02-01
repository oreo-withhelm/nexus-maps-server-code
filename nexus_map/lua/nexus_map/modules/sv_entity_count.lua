local MODULE = {}
MODULE.GetValue = function()
    return #ents.GetAll()
end

Nexus.Maps.Modules["entity_count"] = MODULE