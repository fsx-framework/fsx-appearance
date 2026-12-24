-- SPDX-License-Identifier: Apache-2.0
-- fsx_appearance: how characters look. One editor for new characters,
-- clothing shops, barbers, tattoo parlours, surgeons, saved outfits and
-- work clothes.
fx_version 'cerulean'
game 'gta5'

version '0.1.0'
fsx_sdk '>=1.0.0 <2.0.0'
description 'FSX appearance'

-- What this package may do, approved by the server owner with
-- `fsx-server resources sync`:
--   profile.read, groups.read  who may use a shop, and work outfits
--   data.read, data.write      the look and the outfits of each character
--   data.*_shared              work and starter outfits saved in the game
--   money.charge               prices
--   operation.*                the outcome of a request without an answer
-- fsx_data_read: looks that fsx_characters saved before this package ran.
fsx_requires { 'identity', 'groups', 'economy' }
fsx_grants {
    'profile.read', 'groups.read', 'data.read', 'data.write',
    'data.read_shared', 'data.write_shared', 'money.charge',
    'operation.read', 'operation.resolve',
}
fsx_data_read { 'fsx_characters' }

-- The look screen of a new character opens inside the scene of the
-- character script (docs/scripting.md).
fsx_looks 'scene'

-- fsx_core cannot be a `dependency` here: it is server only, and this
-- package has client scripts. Ensure it before this one in server.cfg.
dependency 'fsx_lib'
nui_callback_strict_mode 'true'

fsx_settings 'settings.json'
shared_script 'config.lua'
shared_script '@fsx_lib/modules/options/shared.lua'
shared_script '@fsx_lib/modules/base/shared.lua'
shared_script 'shared/pieces.lua'
shared_script 'shared/look.lua'
shared_script 'shared/bill.lua'
shared_script 'shared/rules.lua'
shared_script 'shared/marks.lua'

server_script '@fsx_core/server/sdk.lua'
server_script '@fsx_lib/modules/ui/server.lua'
server_script '@fsx_lib/modules/base/server.lua'
server_script 'server/ops.lua'
server_script 'server/store.lua'
server_script 'server/gate.lua'
server_script 'server/outfits.lua'
server_script 'server/uniforms.lua'
server_script 'server/visit.lua'
server_script 'server/requests.lua'
server_script 'server/api.lua'
server_script 'server/pictures.lua'

client_script '@fsx_core/client/sdk.lua'
client_script '@fsx_core/client/lib.lua'
client_script '@fsx_lib/modules/base/client.lua'
client_script '@fsx_lib/modules/points/client.lua'
client_script '@fsx_lib/modules/keys/client.lua'
client_script '@fsx_lib/modules/style/theme.lua'
client_script 'client/load.lua'
client_script 'client/packs.lua'
client_script 'client/dress.lua'
client_script 'client/styles.lua'
client_script 'client/layer.lua'
client_script 'client/catalog.lua'
client_script 'client/camera.lua'
client_script 'client/stand.lua'
client_script 'client/page.lua'
client_script 'client/editor.lua'
client_script 'client/wheel.lua'
client_script 'client/shops.lua'
client_script 'client/api.lua'
client_script 'client/pictures.lua'

ui_page 'html/index.html'

files {
    'settings.json',
    'locales/*.json',
    'data/*.json',
    'pictures/*.json',
    'pictures/*.webp',
    'html/index.html',
    'html/css/*.css',
    'html/app.js',
    'html/lib/*.js',
    'html/ui/*.js',
}
