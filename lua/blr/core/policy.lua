-- Network format shared by the server's policy store and the client.
-- Values travel as the same text the console variables use, so both ends
-- validate them with the setting's own parser.

local S = BLR.Settings
local P = BLR.Policy or {}
BLR.Policy = P

P.MaxEdits = 1024

--- Returns the canonical text for a value, or nil if the setting can't be forced to it.
function P.Clean(id, text)
    local def = S.byId[id]
    if not def or not def.forcible or not isstring(text) then return nil end
    local value = def.codec.parse(def, text)
    if value == nil then return nil end
    return def.codec.encode(def, value)
end

function P.Write(values)
    local data = util.Compress(util.TableToJSON(values))
    net.WriteUInt(#data, 16)
    net.WriteData(data, #data)
end

function P.Read()
    local size = net.ReadUInt(16)
    local json = util.Decompress(net.ReadData(size), 256 * 1024)
    return json and util.JSONToTable(json, true, true) or {}
end
