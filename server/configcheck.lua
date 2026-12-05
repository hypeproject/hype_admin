local ConfigCheck = {}

---@class ConfigField
---@field type string
---@field required? boolean
---@field min? number
---@field oneOf? string[]
---@field fields? table<string, ConfigField>

---@type table<string, ConfigField>
local spec = {
    framework = {
        type = 'string',
        required = true,
        oneOf = { 'auto', 'esx', 'qbcore', 'qbox', 'standalone' }
    },

    ranks = { type = 'table', required = true },

    moderation = {
        type = 'table',
        required = true,
        fields = {
            appealUrl = { type = 'string', required = true },
            banIdPrefix = { type = 'string', required = true },
            warnThreshold = { type = 'number', min = 1 },
            checkTokens = { type = 'boolean' },
            reasonMinLength = { type = 'number', required = true, min = 1 }
        }
    },

    reports = {
        type = 'table',
        required = true,
        fields = {
            cooldown = { type = 'number', required = true, min = 0 },
            maxOpenPerPlayer = { type = 'number', required = true, min = 1 },
            categories = { type = 'table', required = true }
        }
    },

    logging = {
        type = 'table',
        required = true,
        fields = {
            retentionDays = { type = 'number', required = true, min = 0 },
            logDevActions = { type = 'boolean', required = true }
        }
    },

    watchdog = {
        type = 'table',
        required = true,
        fields = {
            enabled = { type = 'boolean', required = true },
            explosion = {
                type = 'table',
                fields = {
                    enabled = { type = 'boolean', required = true },
                    maxPerMinute = { type = 'number', required = true, min = 0 }
                }
            },
            entitySpawn = {
                type = 'table',
                fields = {
                    enabled = { type = 'boolean', required = true },
                    maxPerMinute = { type = 'number', required = true, min = 0 }
                }
            },
            teleport = {
                type = 'table',
                fields = {
                    enabled = { type = 'boolean', required = true },
                    maxDistancePerSecond = { type = 'number', required = true, min = 0 }
                }
            }
        }
    }
}

---@param list string[]
---@param value string
---@return boolean
local function contains(list, value)
    for i = 1, #list do
        if list[i] == value then return true end
    end

    return false
end

---@param path? string
---@param key string
---@return string
local function join(path, key)
    if not path then return key end

    return path .. '.' .. key
end

---@param value table
---@param fields table<string, ConfigField>
---@param path? string
---@param errors string[]
local function inspect(value, fields, path, errors)
    for key, field in pairs(fields) do
        local keyPath = join(path, key)
        local given = value[key]

        if given == nil then
            if field.required then
                errors[#errors + 1] = ('%s is required'):format(keyPath)
            end
        elseif type(given) ~= field.type then
            errors[#errors + 1] = ('%s must be a %s, got %s'):format(keyPath, field.type, type(given))
        elseif field.oneOf and not contains(field.oneOf, given) then
            errors[#errors + 1] = ('%s must be one of %s'):format(keyPath, table.concat(field.oneOf, ', '))
        elseif field.min and given < field.min then
            errors[#errors + 1] = ('%s must be %s or higher'):format(keyPath, field.min)
        elseif field.fields then
            inspect(given, field.fields, keyPath, errors)
        end
    end

    for key in pairs(value) do
        if not fields[key] then
            errors[#errors + 1] = ('%s is not a known setting'):format(join(path, key))
        end
    end
end

--- Validates the table returned by the server config against a built-in spec.
--- Reports every problem rather than stopping at the first.
---@param config table
---@return boolean ok
---@return string[] errors empty when ok
function ConfigCheck.validate(config)
    if type(config) ~= 'table' then
        return false, { ('the server config must be a table, got %s'):format(type(config)) }
    end

    local errors = {}

    inspect(config, spec, nil, errors)

    table.sort(errors)

    return #errors == 0, errors
end

return ConfigCheck
