fx_version 'cerulean'
use_experimental_fxv2_oal 'yes'
lua54 'yes'
game 'gta5'

name 'hype_admin'
version '4.8.0'
description 'Admin menu for FiveM'
author 'Hype'
-- Forked from dolu_tool by Dolu, LGPL-3.0. See LICENSE.

shared_scripts {
    '@ox_lib/init.lua',
    'shared/init.lua'
}

client_scripts {
    'client/main.lua',
    'client/utils.lua',
    'client/menu.lua',
    'client/controls.lua',
    'client/keybinds.lua',
    'client/noclip.lua',
    'client/instructionalButtons.lua',
    'client/target.lua',
    'client/modules/audio.lua',
    'client/modules/interior.lua',
    'client/modules/locations.lua',
    'client/modules/object.lua',
    'client/modules/peds.lua',
    'client/modules/vehicles.lua',
    'client/modules/weapons.lua',
    'client/modules/world.lua',
}

-- shared/permissions.lua, server/configcheck.lua and everything under
-- server/bridge/ are reached with `require` and so are absent here. A file
-- listed as a script and also required runs twice.
server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/version.lua',
    'server/db.lua',
    'server/permission.lua',
    'server/main.lua'
}

ui_page 'web/build/index.html'

-- The server config module is absent from every block on purpose. A client
-- only downloads what the manifest declares, and that is what keeps the ranks,
-- ACE names and watchdog thresholds off every player's machine.
files {
    'config/shared.lua',
    'config/client.lua',
    'shared/permissions.lua',
    'web/build/index.html',
    'web/build/**/*',
    'locales/*.json'
}

dependencies {
    '/server:5104',
    '/onesync',
    'ox_lib',
    'oxmysql'
}
