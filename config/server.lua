-- This file is deliberately absent from fxmanifest.lua. A client only receives
-- the files the manifest declares, so nothing here ever reaches a player.

-- `limits.banMaxDuration` is in seconds, where 0 forbids banning entirely and
-- -1 allows a permanent ban.
---@type Rank[]
local ranks = {
    {
        name = 'trial',
        label = 'Trial Moderator',
        aces = { 'group.trialmod' },
        permissions = {
            'player.list', 'player.info', 'player.spectate',
            'moderation.kick', 'moderation.warn',
            'report.view', 'report.claim', 'report.reply',
        },
        limits = { banMaxDuration = 0 },
    },
    {
        name = 'mod',
        label = 'Moderator',
        aces = { 'group.mod' },
        inherits = 'trial',
        permissions = {
            'player.teleport', 'player.bring', 'player.freeze',
            'moderation.ban', 'moderation.mute', 'moderation.history',
            'player.screenshot',
        },
        limits = { banMaxDuration = 604800 },
    },
    {
        name = 'admin',
        label = 'Admin',
        aces = { 'group.admin' },
        inherits = 'mod',
        permissions = { 'player.*', 'moderation.*', 'dev.*', 'log.view' },
        limits = { banMaxDuration = -1 },
    },
    {
        name = 'dev',
        label = 'Developer',
        aces = { 'qbcore.dev', 'group.dev' },
        permissions = { 'dev.*', 'player.list', 'player.teleport' },
    },
    {
        name = 'owner',
        label = 'Owner',
        aces = { 'group.owner' },
        permissions = { '*' },
        limits = { banMaxDuration = -1 },
    },
}

return {
    ---@type 'auto' | 'esx' | 'qbcore' | 'qbox' | 'standalone'
    framework = 'auto',

    ranks = ranks,

    moderation = {
        appealUrl = 'https://discord.gg/xxxx',

        -- Prefix of the ban id shown to the player, as in HYPE-00142.
        banIdPrefix = 'HYPE',

        warnThreshold = 3,
        checkTokens = true,
        reasonMinLength = 4,
    },

    reports = {
        cooldown = 60,
        maxOpenPerPlayer = 3,
        categories = { 'player', 'bug', 'question', 'other' },
    },

    logging = {
        retentionDays = 30,
        logDevActions = true,

        -- Webhook URLs are convars named hype_admin:webhook:<category>, read
        -- with GetConvar. A convar lives outside the resource folder, so a
        -- manifest mistake cannot leak it and an update cannot overwrite it.
    },

    watchdog = {
        enabled = true,
        explosion = { enabled = true, maxPerMinute = 5 },
        entitySpawn = { enabled = true, maxPerMinute = 30 },
        teleport = { enabled = true, maxDistancePerSecond = 150.0 },
    },
}
