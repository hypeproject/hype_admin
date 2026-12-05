Perm = {}

local Permissions = require 'shared.permissions'
local ConfigCheck = require 'server.configcheck'
local Bridge = require 'server.bridge'
local config = require 'config.server'

local DENIED = Permissions.merge({}, {})

local ready, errors = ConfigCheck.validate(config)
local compiled

if ready then
    local ok, result = pcall(Permissions.compile, config.ranks)

    if ok then
        compiled = result
    else
        ready = false
        errors = { tostring(result) }
    end
end

if ready then
    local registered = {}

    for i = 1, #config.ranks do
        local rank = config.ranks[i]

        for j = 1, #rank.aces do
            local ace = rank.aces[j]

            if not registered[ace] then
                registered[ace] = true

                lib.addAce(ace, 'hype_admin')
            end
        end
    end
else
    lib.print.error('the server config is invalid, every permission check denies until it is fixed')

    for i = 1, #errors do
        lib.print.error(errors[i])
    end
end

local grants = {}

--- Resolves and caches the player's grant. The entry is keyed by server id,
--- and server ids are reused, so it is cleared when the player drops.
---@param playerId number
---@return Grant
function Perm.get(playerId)
    local grant = grants[playerId]

    if grant then return grant end
    if not ready then return DENIED end

    -- Collected in config order, which `Permissions.merge` reads as priority,
    -- so the last rank a player matches supplies their label.
    local matched = {}

    for i = 1, #config.ranks do
        local rank = config.ranks[i]

        for j = 1, #rank.aces do
            if IsPlayerAceAllowed(playerId, rank.aces[j]) then
                matched[#matched + 1] = rank.name
                break
            end
        end
    end

    grant = Permissions.merge(compiled, matched)
    grants[playerId] = grant

    return grant
end

---@param playerId number
---@param node string
---@return boolean
function Perm.has(playerId, node)
    return Permissions.has(Perm.get(playerId), node)
end

---@param playerId number
---@return boolean
function Perm.isStaff(playerId)
    return #Perm.get(playerId).ranks > 0
end

--- Registers an admin action as a callback gated on `node`. `fn` runs only
--- when the caller holds it, so no action handler checks permissions itself.
---@param name string callback name, as in 'hype_admin:moderation:ban'
---@param node string permission node the caller must hold
---@param fn fun(playerId: number, data: any, grant: Grant): any
function Perm.handler(name, node, fn)
    lib.callback.register(name, function(source, data)
        local playerId = source

        if not Perm.has(playerId, node) then
            lib.print.warn(('player %s was denied %s, missing %s'):format(playerId, name, node))

            return { ok = false, err = 'no_permission' }
        end

        return fn(playerId, data, Perm.get(playerId))
    end)
end

--- The NUI renders tabs and buttons from this list. The server never reads it
--- back from the client.
---@param grant Grant
---@return string[]
local function renderableNodes(grant)
    local nodes = {}

    if grant.any then
        nodes[#nodes + 1] = '*'
    end

    for node in pairs(grant.nodes) do
        nodes[#nodes + 1] = node
    end

    for i = 1, #grant.wildcards do
        nodes[#nodes + 1] = grant.wildcards[i] .. '*'
    end

    table.sort(nodes)

    return nodes
end

lib.callback.register('hype_admin:session:get', function(source)
    local playerId = source
    local grant = Perm.get(playerId)

    return {
        rank = {
            name = grant.ranks[#grant.ranks] or '',
            label = grant.label
        },
        permissions = renderableNodes(grant),
        limits = { banMaxDuration = grant.limits.banMaxDuration },
        capabilities = Bridge.capabilities(),
        counts = { openReports = 0, watchdogUnread = 0 }
    }
end)

AddEventHandler('playerDropped', function()
    local playerId = source

    grants[playerId] = nil
end)
