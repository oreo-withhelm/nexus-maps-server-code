local MODULE = {}
MODULE.GetValue = function()
    local count = 0
    for _, v in ipairs(ents.GetAll()) do
        if v:IsVehicle() then
            count = count + 1
        end
    end
    return count
end

Nexus.Maps.Modules["vehicle_count"] = MODULE