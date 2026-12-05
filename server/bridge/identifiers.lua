local Identifiers = {}

--- FiveM also issues license2, discord2 and friends. They are separate
--- identifiers holding separate values, so only the exact prefixes below are
--- read and a ban keyed on license is never keyed on license2.
local FIELDS = {
    license = true,
    discord = true,
    steam = true,
    ip = true,
    fivem = true,
    live = true,
    xbl = true,
}

--- Splits a FiveM identifier list into its named parts. Unknown prefixes are
--- ignored and a repeated prefix keeps the first value.
---@param identifiers string[]  as GetPlayerIdentifiers returns, e.g. 'license:abc'
---@return { license?: string, discord?: string, steam?: string, ip?: string, fivem?: string, live?: string, xbl?: string }
function Identifiers.parse(identifiers)
    local parts = {}

    if type(identifiers) ~= 'table' then return parts end

    for i = 1, #identifiers do
        local entry = identifiers[i]

        if type(entry) == 'string' then
            local prefix, value = entry:match('^([^:]+):(.*)$')

            if prefix and FIELDS[prefix] and value ~= '' and not parts[prefix] then
                parts[prefix] = value
            end
        end
    end

    return parts
end

return Identifiers
