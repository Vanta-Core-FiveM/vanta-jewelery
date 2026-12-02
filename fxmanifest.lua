fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'vanta-jewelery'
author 'Vanta Core (based on qb-jewelery by Kakarot)'
description 'Vangelico jewelry store robbery for Vanta Core: smash the display cases, all decided by the server'
version '2.0.0'
repository 'https://github.com/Vanta-Core-FiveM/vanta-jewelery'

-- Lets resources that depend on qb-jewelery run with this one instead.
provide 'qb-jewelery'

shared_scripts {
    '@vanta-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua',
    'config.lua',
}

-- No PolyZone or progressbar: lib/ has the zones and the progress bar.
client_scripts {
    'lib/client.lua',
    'lib/zones.lua',
    'client/main.lua',
}

server_script 'server/main.lua'

dependency 'vanta-core'
