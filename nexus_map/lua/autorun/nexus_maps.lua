local function load()
    if not Nexus then return end

    Nexus.Maps = Nexus.Maps or {}
    Nexus.Maps.Modules = Nexus.Maps.Modules or {}

    Nexus:LoadDirectory("nexus_map")
end
load()

hook.Add("Nexus:Loaded", "Nexus:Maps:Loaded", function()
    load()
end)