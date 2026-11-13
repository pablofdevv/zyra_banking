author 'Zyra Store'
description 'Zyra Bank - A banking system for your server'
version '1.1.0'
fx_version 'cerulean'
game 'gta5'
lua54 'yes'

-- UI facturas: org-menu (recomendado)

shared_scripts {
    '@ox_lib/init.lua',
    'init.lua',
    'config/*.lua',
    'custom/shared/*.lua'
}

client_scripts {
    'client/open.lua',
    'client/main.lua',
    'client/nui.lua',
    'client/classes/*.lua',
    'client/atms.lua',
    'client/invoices.lua',
    'client/cards.lua',
    'custom/client/*.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'custom/server/*.lua',
    'server/classes/*.lua',
    'server/debug.lua',
    'server/accounts.lua',
    'server/banks.lua',
    'server/hooks.lua',
    'server/testing.lua',
    'server/cbs.lua',
    'server/invoices.lua',
}

files {
    'ui/index.html',
    'ui/assets/*.*',
}

ui_page 'ui/index.html'
