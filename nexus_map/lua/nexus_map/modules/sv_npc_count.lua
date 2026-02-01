local MODULE = {}
MODULE.GetValue = function()
    local count = 0
    for _, v in ipairs(ents.GetAll()) do
        if v:IsNPC() then
            count = count + 1
        end
    end
    return count
end

Nexus.Maps.Modules["npc_count"] = MODULE