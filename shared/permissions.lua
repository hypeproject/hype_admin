---@class Rank
---@field name string
---@field label string
---@field aces string[]
---@field inherits? string
---@field permissions string[]
---@field limits? { banMaxDuration?: number }

---@class Grant
---@field ranks string[] resolved rank names, in config order
---@field label string label of the highest-priority matched rank
---@field nodes table<string, true> exact permission nodes
---@field wildcards string[] prefixes from 'a.*' entries, stored as 'a.'
---@field any boolean true when any rank granted '*'
---@field limits { banMaxDuration: number }

local Permissions = {}

--- -1 allows a permanent ban, so it outranks every finite duration, and 0
--- forbids banning at all.
---@param a number
---@param b number
---@return number
local function mostPermissive(a, b)
    if a == -1 or b == -1 then return -1 end

    if a > b then return a end

    return b
end

---@param label string
---@return Grant
local function newGrant(label)
    return {
        ranks = {},
        label = label,
        nodes = {},
        wildcards = {},
        any = false,
        limits = { banMaxDuration = 0 }
    }
end

---@param grant Grant
---@param permissions string[]
---@param seenWildcard table<string, true>
local function absorb(grant, permissions, seenWildcard)
    for i = 1, #permissions do
        local node = permissions[i]

        if node == '*' then
            grant.any = true
        elseif node:sub(-2) == '.*' then
            -- Keeping the dot in the stored prefix is what makes 'player.*'
            -- miss 'playerx.list', and what stops 'player.ban.*' from
            -- granting its own parent 'player.ban'.
            local prefix = node:sub(1, #node - 1)

            if not seenWildcard[prefix] then
                seenWildcard[prefix] = true
                grant.wildcards[#grant.wildcards + 1] = prefix
            end
        else
            grant.nodes[node] = true
        end
    end
end

---@param rank Rank
---@param position integer
local function assertRank(rank, position)
    if type(rank) ~= 'table' then
        error(('rank #%d is not a table'):format(position), 0)
    end

    if type(rank.name) ~= 'string' then
        error(('rank #%d has no name'):format(position), 0)
    end

    if type(rank.label) ~= 'string' then
        error(("rank '%s' has no label"):format(rank.name), 0)
    end

    if type(rank.aces) ~= 'table' or #rank.aces == 0 then
        error(("rank '%s' has no aces"):format(rank.name), 0)
    end

    if type(rank.permissions) ~= 'table' then
        error(("rank '%s' has no permissions"):format(rank.name), 0)
    end

    if rank.limits ~= nil and type(rank.limits) ~= 'table' then
        error(("rank '%s' has a limits that is not a table"):format(rank.name), 0)
    end

    local duration = rank.limits and rank.limits.banMaxDuration

    if duration ~= nil and type(duration) ~= 'number' then
        error(("rank '%s' has a limits.banMaxDuration that is not a number"):format(rank.name), 0)
    end
end

---@param byName table<string, Rank>
---@param rank Rank
---@return Rank[]
local function lineage(byName, rank)
    local chain = { rank }
    local seen = { [rank.name] = true }
    local current = rank

    while current.inherits do
        local parent = byName[current.inherits]

        if not parent then
            error(("rank '%s' inherits unknown rank '%s'"):format(current.name, current.inherits), 0)
        end

        if seen[parent.name] then
            error(("rank '%s' sits in an inherit cycle through '%s'"):format(rank.name, parent.name), 0)
        end

        seen[parent.name] = true
        chain[#chain + 1] = parent
        current = parent
    end

    return chain
end

--- Flattens ranks into a lookup keyed by rank name, resolving `inherits` once.
--- Errors with a message naming the offending rank when a rank has no `aces`,
--- names an unknown `inherits`, forms an inherit cycle, or has a non-number
--- `limits.banMaxDuration`.
---@param ranks Rank[]
---@return table<string, Grant>
function Permissions.compile(ranks)
    if type(ranks) ~= 'table' then
        error('ranks must be a table', 0)
    end

    local byName = {}
    local order = {}

    for i = 1, #ranks do
        local rank = ranks[i]

        assertRank(rank, i)

        if byName[rank.name] then
            error(("rank '%s' is declared twice"):format(rank.name), 0)
        end

        byName[rank.name] = rank
        order[rank.name] = i
    end

    local compiled = {}

    for i = 1, #ranks do
        local rank = ranks[i]
        local chain = lineage(byName, rank)

        table.sort(chain, function(a, b) return order[a.name] < order[b.name] end)

        local grant = newGrant(rank.label)
        local seenWildcard = {}

        for j = 1, #chain do
            local member = chain[j]

            grant.ranks[j] = member.name

            absorb(grant, member.permissions, seenWildcard)

            local duration = member.limits and member.limits.banMaxDuration or 0

            grant.limits.banMaxDuration = mostPermissive(grant.limits.banMaxDuration, duration)
        end

        compiled[rank.name] = grant
    end

    return compiled
end

--- Unions the grants of every matched rank. `banMaxDuration` takes the most
--- permissive value, where -1 beats any positive number and 0 is the least.
--- `rankNames` is read as a priority order, lowest first, so the last match
--- supplies the label.
---@param compiled table<string, Grant>
---@param rankNames string[]
---@return Grant
function Permissions.merge(compiled, rankNames)
    local grant = newGrant('')
    local seenRank = {}
    local seenWildcard = {}

    for i = 1, #rankNames do
        local matched = compiled[rankNames[i]]

        if matched then
            grant.label = matched.label

            for j = 1, #matched.ranks do
                local name = matched.ranks[j]

                if not seenRank[name] then
                    seenRank[name] = true
                    grant.ranks[#grant.ranks + 1] = name
                end
            end

            for node in pairs(matched.nodes) do
                grant.nodes[node] = true
            end

            for j = 1, #matched.wildcards do
                local prefix = matched.wildcards[j]

                if not seenWildcard[prefix] then
                    seenWildcard[prefix] = true
                    grant.wildcards[#grant.wildcards + 1] = prefix
                end
            end

            if matched.any then
                grant.any = true
            end

            grant.limits.banMaxDuration = mostPermissive(grant.limits.banMaxDuration, matched.limits.banMaxDuration)
        end
    end

    return grant
end

---@param grant Grant
---@param node string
---@return boolean
function Permissions.has(grant, node)
    if grant.any then return true end
    if grant.nodes[node] then return true end

    local wildcards = grant.wildcards

    for i = 1, #wildcards do
        local prefix = wildcards[i]

        if node:sub(1, #prefix) == prefix then return true end
    end

    return false
end

return Permissions
