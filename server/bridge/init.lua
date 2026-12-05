local config = require 'config.server'

local DETECTION = {
    { resource = 'qbx_core', framework = 'qbox' },
    { resource = 'qb-core', framework = 'qbcore' },
    { resource = 'es_extended', framework = 'esx' }
}

local IMPLEMENTATIONS = {
    standalone = 'server.bridge.standalone'
}

---@return string framework
local function detect()
    for i = 1, #DETECTION do
        local candidate = DETECTION[i]
        local state = GetResourceState(candidate.resource)

        -- A framework that loads after this resource still reports 'starting',
        -- and it is the framework this server runs either way.
        if state == 'started' or state == 'starting' then
            return candidate.framework
        end
    end

    return 'standalone'
end

---@return table bridge
local function resolve()
    local pinned = config.framework
    local framework = (pinned and pinned ~= 'auto') and pinned or detect()
    local module = IMPLEMENTATIONS[framework]

    if not module then
        lib.print.warn(('no bridge implements %s yet, falling back to standalone'):format(framework))

        module = IMPLEMENTATIONS.standalone
    end

    local bridge = require(module)

    lib.print.info(('the %s bridge is active'):format(bridge.framework))

    return bridge
end

return resolve()
