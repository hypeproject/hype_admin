Db = {}

--- The server runtime has no directory listing, so the migration set is
--- declared here. Add the file name when you add a file to sql/.
local MIGRATIONS = {
    '001_init.sql'
}

table.sort(MIGRATIONS)

local MIGRATION_TABLE = [[
    CREATE TABLE IF NOT EXISTS hype_admin_migrations (
        name       VARCHAR(128) NOT NULL PRIMARY KEY,
        applied_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
    )
]]

local SELECT_APPLIED = 'SELECT name FROM hype_admin_migrations'
local RECORD_APPLIED = 'INSERT IGNORE INTO hype_admin_migrations (name) VALUES (?)'

local ready = false
local failure

---@param text string
---@return string
local function trim(text)
    return (text:gsub('^%s+', ''):gsub('%s+$', ''))
end

--- Splits a migration file into its statements. Quoted sections and line
--- comments are skipped so a semicolon inside one is not a boundary.
---@param sql string
---@return string[]
local function statements(sql)
    local found = {}
    local start = 1
    local quote
    local i = 1

    while i <= #sql do
        local char = sql:sub(i, i)

        if quote then
            if char == '\\' then
                i = i + 1
            elseif char == quote then
                quote = nil
            end
        elseif char == "'" or char == '"' then
            quote = char
        elseif char == '-' and sql:sub(i + 1, i + 1) == '-' then
            i = sql:find('\n', i) or #sql
        elseif char == ';' then
            local statement = trim(sql:sub(start, i - 1))

            if statement ~= '' then
                found[#found + 1] = statement
            end

            start = i + 1
        end

        i = i + 1
    end

    local tail = trim(sql:sub(start))

    if tail ~= '' then
        found[#found + 1] = tail
    end

    return found
end

---@param name string
local function apply(name)
    local sql = LoadResourceFile(cache.resource, 'sql/' .. name)

    if not sql then
        error(('sql/%s is declared as a migration but is not in the resource'):format(name))
    end

    local queries = statements(sql)

    -- The only query text this module does not own. A migration file is the
    -- statement, so it runs as read rather than built from values.
    for i = 1, #queries do
        MySQL.query.await(queries[i])
    end

    MySQL.insert.await(RECORD_APPLIED, { name })

    lib.print.info(('applied migration %s'):format(name))
end

local function migrate()
    MySQL.query.await(MIGRATION_TABLE)

    local rows = MySQL.query.await(SELECT_APPLIED) or {}
    local applied = {}

    for i = 1, #rows do
        applied[rows[i].name] = true
    end

    for i = 1, #MIGRATIONS do
        local name = MIGRATIONS[i]

        if not applied[name] then
            apply(name)
        end
    end
end

--- Whether the schema is in place. A failed bootstrap leaves the resource
--- started, so every query added to this module checks here first and returns
--- a refusal rather than throwing at the caller.
---@return boolean ready
---@return string? err
function Db.status()
    return ready, failure
end

CreateThread(function()
    local ok, err = pcall(migrate)

    if not ok then
        failure = tostring(err)

        lib.print.error(('the database is unreachable, so every database query will refuse until this resource restarts. %s'):format(failure))

        return
    end

    ready = true
end)
