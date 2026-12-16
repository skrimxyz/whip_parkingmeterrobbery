fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'whip_parkingmeterrobbery'
description 'Rob parking meters: pick the pin lock (3D minigame), the meter opens its own vault, rip the coin box out (minigame) and break it open for the cash'
version '1.0.2'

dependency 'whip_core'
whip_requires '1.6.2'
whip_updates 'skrimxyz/whip_parkingmeterrobbery'

shared_scripts {
    '@whip_core/lib/satellite.lua',
    'config.lua',
    'shared/settings.lua',
    'shared/ripgame.lua',
}
server_scripts {
    'server/spots.lua',
    'server/main.lua',
}
client_scripts {
    'client/geometry.lua',
    'client/opened.lua',
    'client/meters.lua',
    'client/picking.lua',
    'client/ripgame.lua',
    'client/ripping.lua',
    'client/main.lua',
}

ui_page 'html/rip/index.html'
files {
    'html/rip/*.html',
    'html/rip/*.css',
    'html/rip/*.js',
    'html/img/items/*.webp',
}

data_file 'DLC_ITYP_REQUEST' 'stream/parts/whip_pm_parts.ytyp'
