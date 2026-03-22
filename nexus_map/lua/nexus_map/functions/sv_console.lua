if !SERVER then return end

Nexus.Maps.OriginalPrint = Nexus.Maps.OriginalPrint or print
Nexus.Maps.OriginalMsg = Nexus.Maps.OriginalMsg or Msg
Nexus.Maps.OriginalServerLog = Nexus.Maps.OriginalServerLog or ServerLog

local function sendToSocket(msg, type)
    if Nexus.Maps.Socket and Nexus.Maps.Socket.IsConnected then
        Nexus.Maps.Socket:write("console_log|" .. util.TableToJSON({
            message = msg,
            time = os.time(),
            type = type
        }))
    end
end

function print(...)
    Nexus.Maps.OriginalPrint(...)
    
    local args = {...}
    local msg = ""
    for i, v in ipairs(args) do
        msg = msg .. tostring(v) .. (i < #args and "\t" or "")
    end
    
    sendToSocket(msg, "print")
end

function ServerLog(...)
    Nexus.Maps.OriginalServerLog(...)
    
    local args = {...}
    local msg = ""
    for i, v in ipairs(args) do
        msg = msg .. tostring(v) .. (i < #args and "\t" or "")
    end
    
    sendToSocket(msg, "serverlog")
end

function Msg(...)
    Nexus.Maps.OriginalMsg(...)
    
    local args = {...}
    local msg = ""
    for i, v in ipairs(args) do
        msg = msg .. tostring(v)
    end
    
    sendToSocket(msg, "msg")
end

hook.Add("PlayerSay", "Nexus:Maps:ConsoleLog", function(ply, text, teamOnly)
    sendToSocket("[ Chat ] " .. ply:Nick() .. ": " .. text, "chat")
end)

hook.Add("OnLuaError", "Nexus:Maps:ConsoleLog", function(err, isServer, stack)
    sendToSocket("[ Error ] " .. err .. " \n Trace: " .. util.TableToJSON(stack), "error")
end)