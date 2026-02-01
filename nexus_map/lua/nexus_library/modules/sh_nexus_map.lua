Nexus:AddLanguages("nMaps", "en", {
    [":API Key"] = "nexusmaps.xyz API Key",
    [":AdminRanks"] = "Usergroups that are counted as admins on the dashboard",
})

Nexus.Builder:Start()
    :SetName("Nexus Maps")

    :AddTextEntry({
        id = "nMaps-apikey",
        dontNetwork = true,

        label = {":API Key", "nMaps"},
        defaultValue = "",

        placeholder = "nexusmaps.xyz API Key",

        onChange = function(value) end,
    })

    :AddKeyTable({
        id = "nMaps-superadmins",
        label = {":AdminRanks", "nMaps"},

        defaultValue = {
            ["superadmin"] = true,
        },

        placeholder = "superadmin",
        isNumeric = false,

        onChange = function(value) end,
    })
:End()