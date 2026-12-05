local Identifiers = require 'server.bridge.identifiers'

---@class BridgeJob
---@field name string
---@field label string
---@field grade number
---@field gradeLabel string

---@class BridgeGang
---@field name string
---@field label string

---@class BridgeMoney
---@field cash number
---@field bank number

---@class BridgePlayer
---@field identifier string?  canonical license, nil on a server that issues none
---@field identifiers table<string, string>  every identifier, kept for ban evasion checks
---@field source number
---@field name string
---@field charName string?
---@field job BridgeJob?
---@field gang BridgeGang?
---@field money BridgeMoney?
---@field framework string

local Standalone = {}

Standalone.framework = 'standalone'

---@param action string
---@return false
---@return string
local function refuse(action)
    return false, ('a standalone server cannot %s'):format(action)
end

---@param playerId number
---@return BridgePlayer?
function Standalone.getPlayer(playerId)
    local name = GetPlayerName(playerId)

    if not name or name == '' then return nil end

    local parts = Identifiers.parse(GetPlayerIdentifiers(playerId))

    return {
        identifier = parts.license,
        identifiers = parts,
        source = playerId,
        name = name,
        framework = Standalone.framework
    }
end

---@return BridgePlayer[]
function Standalone.getPlayers()
    local ids = GetPlayers()
    local players = {}

    for i = 1, #ids do
        local player = Standalone.getPlayer(tonumber(ids[i]))

        if player then
            players[#players + 1] = player
        end
    end

    return players
end

---@param playerId number
---@param name string
---@param grade number
---@return boolean ok
---@return string? err
function Standalone.setJob(playerId, name, grade)
    return refuse('set a job')
end

---@param playerId number
---@param name string
---@param grade number
---@return boolean ok
---@return string? err
function Standalone.setGang(playerId, name, grade)
    return refuse('set a gang')
end

---@param playerId number
---@param account 'cash' | 'bank'
---@param amount number
---@param reason string
---@return boolean ok
---@return string? err
function Standalone.adjustMoney(playerId, account, amount, reason)
    return refuse('move money')
end

--- A standalone server keeps no inventory of its own, so the list is empty
--- rather than a refusal. `capabilities().inventory` is what gates the tab.
---@param playerId number
---@return table[]
function Standalone.getInventory(playerId)
    return {}
end

---@param playerId number
---@param item string
---@param count number
---@param metadata table?
---@return boolean ok
---@return string? err
function Standalone.giveItem(playerId, item, count, metadata)
    return refuse('give an item')
end

---@param playerId number
---@return boolean ok
---@return string? err
function Standalone.revive(playerId)
    return refuse('revive a player')
end

--- The NUI renders a framework button only when its capability is true, so a
--- key is false here until this bridge really does the thing.
---@return table<string, boolean>
function Standalone.capabilities()
    return {
        charName = false,
        job = false,
        gang = false,
        money = false,
        inventory = false,
        revive = false
    }
end

return Standalone
