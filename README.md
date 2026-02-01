Want to have your own addon supported? Create a file in addons/[youraddon]/lua/nexus_map/supported_addons/sv_your_module.lua then copy and edit the code below:

hook.Add("Nexus:Maps:PrePeriodicSave", "UniqueID", function(callback)

    if not callback then return end

    local data = {

        numeric = {},

        map = {},

        pie = {},

    }



    local function checkComplete()

        // if you are using async db queries you need to call this function when each query completes

        // so you could add a counter to check when all queries are done e.g

        // if counter == totalQueries then

        callback({

            moduleName = "Addon Name",

            data = data,

        })

    end



    // data.numeric is a normal line graph with data shown from x date to y date



    // A single line graph

    data.numeric["Total Money in Economy"] = 100000 



    // A combined graph with multiple lines

    data.numeric["Players Info"] = {

        ["Players Joined"] = 10,

        ["New Players"] = 2,

    }



    // A Pie chart

    data.pie["Most Items"] = {

        {title = "Item One", value = 10},

        {title = "Item Two", value = 40},

        {title = "Item Three", value = 80},

        {title = "Item Four", value = 50},

    }



    // A Treemap graph

    data.map["Highest XP"] = {

        {title = "Player One", value = 10},

        {title = "Player Two", value = 20},

    }

end)
