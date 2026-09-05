-- Text lives in resource/localization/<language>/betterlights_redux.properties.
-- Placeholders are named: "Saved {name}".

local GetPhrase = language.GetPhrase

function BLR.L(key, values)
    local text = GetPhrase(key)
    if values then
        text = string.gsub(text, "{([%w_]+)}", function(name)
            local value = values[name]
            return value ~= nil and tostring(value) or nil
        end)
    end
    return text
end

function BLR.HasPhrase(key)
    return GetPhrase(key) ~= key
end
