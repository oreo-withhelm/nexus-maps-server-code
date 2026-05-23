Nexus:AddLanguages("nMaps", "en", {
    [":API Key"] = "nexusmaps.xyz API Key",
    [":AdminRanks"] = "Usergroups that are counted as admins on the dashboard",
    [":Limit"] = "How often player data is synced with the API (s). Lower = Higher accuracy but higher server load.",
    [":Enable Lua Commands"] = "Allow execution of Lua commands from the dashboard. Use with caution.",
    [":Enable Props"] = "Enable props networking",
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

    :AddTextEntry({
        id = "nMaps-limit",
        dontNetwork = true,
        numeric = true,

        label = {":Limit", "nMaps"},
        defaultValue = 0.25,

        placeholder = "seconds",

        onChange = function(value) end,
    })

    :AddButtons({
        id = "nMaps-luaCommands",
        defaultValue = false,
        dontNetwork = false,
        showSelected = true,

        label = {":Enable Lua Commands", "nMaps"},
        buttons = {
            {text = "✅", value = true},
            {text = "X", value = false},
        },
        onChange = function(value) end,
    })

    :AddButtons({
        id = "nMaps-enableprops",
        defaultValue = true,
        showSelected = true,

        label = {":Enable Props", "nMaps"},
        buttons = {
            {text = "✅", value = true},
            {text = "X", value = false},
        },
        onChange = function(value) end,
    })
:End()