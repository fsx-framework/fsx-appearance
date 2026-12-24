-- SPDX-License-Identifier: Apache-2.0
-- Shops, prices, outfits and rules of fsx_appearance. What settings.json
-- lists can be set in settings.cfg without editing this file. Prices are in
-- whole dollars, distances in metres, headings in degrees.
--
-- Several entries below can be limited to some players:
--   groups = { police = 0 }       members of a group, from this grade on
--   duty = true                   only while on duty in it
--   ace = 'my.permission'         players with this permission
--   citizens = { 'K7M2P9QX' }     characters, by their public number
-- One that fits is enough. Without any of these, everybody may.
Config = {
    -- What each kind of place offers. Tabs: body, parents, face, hair,
    -- makeup, skin, clothes, tattoos, outfits, uniforms.
    -- `prices = false` makes it free. Else a price is `total` (for the
    -- whole purchase, instead of all others), `visit` (once, on top of the
    -- others), `piece` (for each changed part without its own price), or
    -- the price of one part:
    --   top undershirt legs shoes neck bag vest mask decals
    --   hat glasses ears watch bracelet
    --   parents face eyes hair beard brows chest makeup blush lipstick
    --   blemishes ageing complexion sundamage freckles bodymarks
    --   tattoo (each new one), untattoo (each one removed)
    -- `radius` is how far from its place the shop can be used. From more
    -- than 3 metres the player must be in the same building. `marker = true`
    -- shows a marker at the place. `ped` puts somebody there: the name of a
    -- ped, or { model = 's_f_m_shop_high', x = 0.0, y = 0.0, z = 0.0,
    -- heading = 0.0 } at a place, for a spot of its own.
    shops = {
        clothing = {
            label = 'shop.clothing', use = 'use.clothing', tabs = { 'clothes', 'outfits' },
            prices = { piece = 25, top = 45, shoes = 40, legs = 40 },
            blip = { sprite = 73, colour = 47, scale = 0.7 }, radius = 18.0,
        },
        barber = {
            label = 'shop.barber', use = 'use.barber', tabs = { 'hair', 'makeup' },
            prices = { piece = 20, hair = 35 },
            blip = { sprite = 71, colour = 47, scale = 0.7 }, radius = 12.0,
        },
        tattoo = {
            label = 'shop.tattoo', use = 'use.tattoo', tabs = { 'tattoos' },
            prices = { tattoo = 120, untattoo = 200 },
            blip = { sprite = 75, colour = 1, scale = 0.7 }, radius = 8.0,
        },
        surgeon = {
            label = 'shop.surgeon', use = 'use.surgeon', tabs = { 'parents', 'face', 'skin' },
            prices = { visit = 2500 },
            blip = { sprite = 102, colour = 4, scale = 0.7 }, radius = 3.0, marker = true,
        },
    },

    -- Where the shops are. An entry can change what its shop says: `label`,
    -- `tabs`, `prices`, `blip`, `radius`, `marker`, `ped` (false for none),
    -- and who may use it.
    stores = {
        { shop = 'clothing', x = 1693.20, y = 4828.11, z = 42.07, heading = 188.7 },
        { shop = 'clothing', x = -705.50, y = -149.22, z = 37.42, heading = 122.0 },
        { shop = 'clothing', x = -1192.61, y = -768.40, z = 17.32, heading = 216.6 },
        { shop = 'clothing', x = 425.91, y = -801.03, z = 29.49, heading = 177.8 },
        { shop = 'clothing', x = -168.73, y = -301.41, z = 39.73, heading = 238.7 },
        { shop = 'clothing', x = 75.39, y = -1398.28, z = 29.38, heading = 6.7 },
        { shop = 'clothing', x = -827.39, y = -1075.93, z = 11.33, heading = 294.3 },
        { shop = 'clothing', x = -1445.86, y = -240.78, z = 49.82, heading = 36.2 },
        { shop = 'clothing', x = 9.22, y = 6515.74, z = 31.88, heading = 131.3 },
        { shop = 'clothing', x = 615.35, y = 2762.72, z = 42.09, heading = 170.5 },
        { shop = 'clothing', x = 1191.61, y = 2710.91, z = 38.22, heading = 270.0 },
        { shop = 'clothing', x = -3171.32, y = 1043.56, z = 20.86, heading = 334.3 },
        { shop = 'clothing', x = -1105.52, y = 2707.79, z = 19.11, heading = 317.2 },
        { shop = 'clothing', x = -1119.24, y = -1440.60, z = 5.23, heading = 300.5, radius = 6.0 },
        { shop = 'clothing', x = 124.82, y = -224.36, z = 54.56, heading = 335.4 },
        { shop = 'barber', x = -814.22, y = -183.70, z = 37.57, heading = 116.9 },
        { shop = 'barber', x = 136.78, y = -1708.40, z = 29.29, heading = 144.2 },
        { shop = 'barber', x = -1282.57, y = -1116.84, z = 6.99, heading = 89.2 },
        { shop = 'barber', x = 1931.41, y = 3729.73, z = 32.84, heading = 212.1 },
        { shop = 'barber', x = 1212.80, y = -472.90, z = 65.20, heading = 60.9 },
        { shop = 'barber', x = -32.90, y = -152.30, z = 56.10, heading = 335.2 },
        { shop = 'barber', x = -278.10, y = 6228.50, z = 30.70, heading = 49.3 },
        { shop = 'tattoo', x = 1322.60, y = -1651.90, z = 51.20, heading = 42.5 },
        { shop = 'tattoo', x = -1154.01, y = -1425.31, z = 4.95, heading = 23.2 },
        { shop = 'tattoo', x = 322.62, y = 180.34, z = 103.59, heading = 156.2 },
        { shop = 'tattoo', x = -3169.52, y = 1074.86, z = 20.83, heading = 253.3 },
        { shop = 'tattoo', x = 1864.10, y = 3747.91, z = 33.03, heading = 17.2 },
        { shop = 'tattoo', x = -294.24, y = 6200.12, z = 31.49, heading = 195.7 },
        { shop = 'surgeon', x = 298.78, y = -572.81, z = 43.26, heading = 114.3 },
    },

    -- Money: how it is written, and the accounts that pay, in this order.
    -- The first one with enough pays all of it.
    money = { symbol = '$', digits = 2, accounts = { 'cash', 'bank' } },
    prices = {
        enabled = true, -- false: everything is free
        -- Prices of single clothes, before those of the shop. The first
        -- entry that fits counts. `piece` is a name from above, or a list;
        -- `drawables` are numbers and { first, last }. Optional: `body`
        -- (male, female), `textures`, `shop`. 0 is free.
        --   { piece = 'top', body = 'male', drawables = { 4, { 20, 25 } }, price = 350 },
        --   { piece = 'hat', drawables = { 46 }, textures = { 2 }, price = 0 },
        items = {},
    },

    -- `radius` counts for places that do not say their own.
    store = { blips = true, radius = 3.0, key = 'E' },

    -- An open menu closes, without saving, once the player is `distance`
    -- metres from where it was opened. 0 leaves it open.
    leave = { distance = 5.0 },

    -- Rooms where players change into their saved outfits, without paying.
    --   { label = 'Apartment', x = 0.0, y = 0.0, z = 0.0, citizens = { 'K7M2P9QX' } },
    wardrobes = {},
    -- Outfits of a character: how many, and whether they can be handed to a
    -- player nearby. `hair`: an outfit also keeps hair and make-up.
    outfits = { max = 30, share = true, distance = 5.0, hair = false },

    -- Rooms with the clothes of a group. Its members see the outfits of
    -- their grade; from `boss` on they can also save and delete them there.
    lockers = {
        { label = 'use.locker', group = 'police', boss = 2, x = 454.91, y = -990.89, z = 30.69 },
        { label = 'use.locker', group = 'medic', boss = 2, x = 300.0, y = -597.8, z = 43.28 },
    },
    -- Outfits of a group from this grade on, besides those saved in the
    -- game. `wear` names pieces: { drawable, texture }. -1 takes one off.
    uniforms = {
        police = {
            { label = 'Patrol', grade = 0, body = 'male', wear = { top = { 55, 0 }, undershirt = { 58, 0 }, arms = { 0, 0 }, legs = { 35, 0 }, shoes = { 25, 0 }, hat = { 46, 0 } } },
            { label = 'Patrol', grade = 0, body = 'female', wear = { top = { 48, 0 }, undershirt = { 35, 0 }, arms = { 14, 0 }, legs = { 34, 0 }, shoes = { 25, 0 }, hat = { 45, 0 } } },
        },
    },
    uniform = { duty = true }, -- only while on duty

    -- Outfits a new character can choose from. Staff can add more in the
    -- game (/appearance, Outfits).
    starters = {
        male = {
            { label = 'outfit.street', wear = { arms = { 0, 0 }, legs = { 0, 0 }, shoes = { 1, 0 }, undershirt = { 15, 0 }, top = { 0, 0 } } },
            { label = 'outfit.casual', wear = { arms = { 1, 0 }, legs = { 1, 0 }, shoes = { 1, 1 }, undershirt = { 1, 0 }, top = { 3, 0 } } },
            { label = 'outfit.smart', wear = { arms = { 4, 0 }, legs = { 10, 0 }, shoes = { 10, 0 }, undershirt = { 10, 0 }, top = { 4, 0 } } },
            { label = 'outfit.sport', wear = { arms = { 5, 0 }, legs = { 5, 0 }, shoes = { 2, 6 }, undershirt = { 15, 0 }, top = { 5, 0 } } },
        },
        female = {
            { label = 'outfit.street', wear = { arms = { 0, 0 }, legs = { 0, 0 }, shoes = { 1, 0 }, undershirt = { 14, 0 }, top = { 0, 0 } } },
            { label = 'outfit.casual', wear = { arms = { 5, 0 }, legs = { 1, 0 }, shoes = { 1, 1 }, undershirt = { 0, 0 }, top = { 1, 0 } } },
            { label = 'outfit.smart', wear = { arms = { 5, 0 }, legs = { 6, 0 }, shoes = { 0, 0 }, undershirt = { 13, 0 }, top = { 7, 0 } } },
            { label = 'outfit.sport', wear = { arms = { 4, 0 }, legs = { 2, 0 }, shoes = { 4, 0 }, undershirt = { 14, 0 }, top = { 5, 0 } } },
        },
    },

    -- The screen of a new character. With `clothes` the player picks every
    -- piece, else one of the outfits above.
    creation = { tabs = { 'body', 'parents', 'face', 'hair', 'makeup', 'skin', 'clothes' }, clothes = true },

    -- Clothes that only some may wear: `piece` (a name from above, or a
    -- list), `drawables` (numbers and { first, last }), and who may.
    -- Optional: `body` (male, female), `textures`, `shop` (only there),
    -- `only = true` (nothing else of the piece is offered).
    --   { piece = 'vest', body = 'male', drawables = { { 1, 12 }, 15 }, groups = { police = 0 } },
    rules = {},
    -- Buttons above the clothes that show only some of a piece:
    --   { label = 'Summer', body = 'male', piece = 'top', drawables = { 0, 1, { 5, 9 } } },
    sets = {},
    -- Other bodies than male and female, for new characters and /pedmenu. Only
    -- players who fit an entry see them. `models = 'all'` is the list in
    -- data/peds.json.
    peds = {
        { models = 'all', ace = 'appearance.peds' },
    },

    -- Arms that fit the top. Tops the game has no arms for can be named:
    --   arms = { male = { [430] = 4 }, female = {} }
    fit = { enabled = true, arms = { male = {}, female = {} } },

    -- Some colours of the game's first clothes have no texture and show black
    -- and white squares. The screen leaves them out. With a pack that brings
    -- those textures, set `all`.
    colours = { all = false },

    -- The tiles count 1, 2, 3. With `game` they show the numbers of the game,
    -- which the entries of this file use.
    numbers = { game = false },

    -- Pictures of the clothes. `address` empty uses those in pictures/;
    -- otherwise {body} {group} {id} {drawable} {texture} are filled in:
    --   https://example.com/{body}/{group}_{id}_{drawable}.webp
    pictures = { enabled = true, address = '' },

    -- Commands, with the permission command.<name>. '' turns one off.
    -- `staffAliases`: more names of the first, with the same permission.
    commands = { staff = 'pedmenu', staffAliases = { 'appearance' }, reload = 'reloadlook', pictures = 'clothingpictures' },
    reload = { wait = 20 }, -- seconds between two uses

    -- The wheel to take clothes off and put them on again. Nothing of it is
    -- saved, and it never changes what a character owns.
    wheel = {
        enabled = true, -- false: no wheel, no key and no commands, for a server with another script for it
        key = 'Y',
        mode = 'hold', -- hold: open while the key is down. press: until the next press
        place = 'right', -- left, centre or right
        size = 100,
        vehicle = true, -- also in a vehicle
        moves = true, -- the character moves for it
        stay = false, -- hats and glasses stay on when somebody is hit
        -- What is on it, clockwise from the top. Remove what players may
        -- not take off.
        pieces = {
            'hat', 'glasses', 'ears', 'neck', 'top', 'undershirt', 'vest', 'bag', 'shoes', 'legs', 'bracelet', 'watch', 'gloves', 'mask', 'hair',
        },
        -- Those of them that can only be worn another way: { 'top' } allows
        -- to open a jacket, but not to take it off.
        fixed = {},
        -- What "Take off" in the middle takes off. {} removes the button.
        undress = { 'hat', 'glasses', 'mask', 'top', 'vest', 'bag', 'gloves', 'neck', 'legs', 'shoes' },
        -- Pieces that can be worn another way, where the game has one: a
        -- jacket open, a hood up, a visor open, a cap turned round, trousers
        -- over the boots.
        styles = { 'top', 'hat', 'legs', 'shoes', 'neck' },
        -- Commands for a piece, a style or everything. '' turns one off.
        commands = {
            hat = 'hat', glasses = 'glasses', ears = 'ears', neck = 'neck', top = 'top', undershirt = 'undershirt', vest = 'vest', bag = 'bag',
            shoes = 'shoes', legs = 'pants', bracelet = 'bracelet', watch = 'watch', gloves = 'gloves', mask = 'mask', hair = 'hair',
        },
        styleCommands = { top = 'jacket', hat = 'visor' },
        allCommand = 'clothes', -- everything on again, or off when all is on
        -- What a body wears where a piece is off, for packs that replace the
        -- game's own: bare = { male = { legs = 61 } }.
        bare = { male = {}, female = {} },
        -- Hair: the styles that can be tied, and the tied one.
        tied = { male = 7, female = 4 },
        long = {
            male = { 13, 14, 15, 16, 17, 20, 22, 49, 50, 51, 52, 53, 56, 58, 78, 80 },
            female = { 2, 7, 10, 15, 18, 20, 21, 23, 37, 40, 45, 48, 53, 56, 58, 59, 61, 74, 81, 82, 84, 85 },
        },
        -- The move for a piece: the game's animation, how long it plays, and
        -- when the clothes change, both in milliseconds. `still`: the player
        -- stops for it, except in a vehicle.
        clips = {
            hat = { 'missheist_agency2ahelmet', 'take_off_helmet_stand', 1200, 750 },
            hat_on = { 'mp_masks@standard_car@ds@', 'put_on_mask', 800, 500 },
            glasses = { 'clothingspecs', 'take_off', 1400, 900 },
            ears = { 'mp_cp_stolen_tut', 'b_think', 900, 500 },
            neck = { 'clothingtie', 'try_tie_positive_a', 2100, 1500 },
            top = { 'clothingshirt', 'try_shirt_positive_d', 1600, 1000 },
            undershirt = { 'clothingshirt', 'try_shirt_positive_d', 1600, 1000 },
            vest = { 'clothingtie', 'try_tie_negative_a', 1200, 700 },
            bag = { 'clothingtie', 'try_tie_negative_a', 1200, 700 },
            shoes = { 'random@domestic', 'pickup_low', 1200, 700, still = true },
            legs = { 're@construction', 'out_of_breath', 1300, 800 },
            bracelet = { 'nmt_3_rcm-10', 'cs_nigel_dual-10', 1200, 700 },
            watch = { 'nmt_3_rcm-10', 'cs_nigel_dual-10', 1200, 700 },
            gloves = { 'nmt_3_rcm-10', 'cs_nigel_dual-10', 1200, 700 },
            mask = { 'mp_masks@standard_car@ds@', 'put_on_mask', 800, 500 },
            hair = { 'clothingtie', 'check_out_a', 2000, 1400 },
            style = { 'missmic4', 'michael_tux_fidget', 1500, 1000 },
            all = { 'missmic4', 'michael_tux_fidget', 1800, 1200 },
        },
    },

    -- The page. Players change these for themselves.
    screen = { accent = '', size = 100, opacity = 92, motion = true, side = 'left' },
    sound = { enabled = true, volume = 30 },

    -- Requests per player: a bucket of `burst` that refills `perSecond`.
    rate = { burst = 8, perSecond = 2 },
    -- Waits between two attempts to learn the outcome of a request that the
    -- core did not answer, in milliseconds.
    settleMs = { 500, 1000, 2000, 4000, 8000 },
    limits = { model = 8000 },
    fadeMs = 350,
}
