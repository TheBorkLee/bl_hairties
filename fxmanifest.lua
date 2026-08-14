fx_version 'cerulean'
game 'gta5'

author 'Brock Lee'
description 'Temporary, session-only hair ties for freemode characters'
version '1.1.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_script 'client/main.lua'

dependencies {
    'ox_lib',
    'ox_inventory'
}
