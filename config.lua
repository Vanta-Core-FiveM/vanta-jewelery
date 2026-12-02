Config = {}

-- vanta-target is used when it's installed (set the UseTarget convar to false for [E] prompts instead)
Config.UseTarget = GetConvar('UseTarget', 'true') ~= 'false' and GetResourceState('vanta-target') ~= 'missing'

Config.RequiredCops = 2                -- police on duty needed (counted on the server)
Config.PoliceJob = 'police'
-- Sent on the server as TriggerEvent(Config.PoliceAlertEvent, source, message, coords) (vanta-policejob listens)
Config.PoliceAlertEvent = 'vanta-policejob:server:Alert'
Config.AlertCooldown = 5 * 60 * 1000   -- ms: at most one alert per this time

Config.Cooldown = 60                   -- minutes from the first smashed case until every case in the store is full again
Config.Distance = 1.5                  -- how close to a case you must stand (the server allows a little more for lag)
Config.RetryDelay = 2000               -- ms between attempts per player

Config.JewelleryLocation = {
    ['coords'] = vector3(-630.5, -237.13, 38.08),
}

-- Weapons that can smash a case (you must hold it and carry it), and how long it takes in ms
Config.WhitelistedWeapons = {
    weapon_assaultrifle = { timeOut = 10000 },
    weapon_carbinerifle = { timeOut = 10000 },
    weapon_pumpshotgun = { timeOut = 10000 },
    weapon_sawnoffshotgun = { timeOut = 10000 },
    weapon_compactrifle = { timeOut = 10000 },
    weapon_microsmg = { timeOut = 10000 },
    weapon_autoshotgun = { timeOut = 10000 },
    weapon_pistol = { timeOut = 10000 },
    weapon_pistol_mk2 = { timeOut = 10000 },
    weapon_combatpistol = { timeOut = 10000 },
    weapon_appistol = { timeOut = 10000 },
    weapon_pistol50 = { timeOut = 10000 },
}

-- One of these per case, picked by probability (they add up to 1)
Config.VitrineRewards = {
    { item = 'rolex',         amount = { min = 1, max = 4 }, probability = 0.4 },
    { item = 'diamond_ring',  amount = { min = 1, max = 4 }, probability = 0.3 },
    { item = 'goldchain',     amount = { min = 1, max = 4 }, probability = 0.2 },
    { item = 'tenkgoldchain', amount = { min = 1, max = 4 }, probability = 0.1 },
}

-- The display cases
Config.Locations = {
    [1] = { coords = vector3(-626.83, -235.35, 38.05) },
    [2] = { coords = vector3(-625.81, -234.7, 38.05) },
    [3] = { coords = vector3(-626.95, -233.14, 38.05) },
    [4] = { coords = vector3(-628.0, -233.86, 38.05) },
    [5] = { coords = vector3(-625.7, -237.8, 38.05) },
    [6] = { coords = vector3(-626.7, -238.58, 38.05) },
    [7] = { coords = vector3(-624.55, -231.06, 38.05) },
    [8] = { coords = vector3(-623.13, -232.94, 38.05) },
    [9] = { coords = vector3(-620.29, -234.44, 38.05) },
    [10] = { coords = vector3(-619.15, -233.66, 38.05) },
    [11] = { coords = vector3(-620.19, -233.44, 38.05) },
    [12] = { coords = vector3(-617.63, -230.58, 38.05) },
    [13] = { coords = vector3(-618.33, -229.55, 38.05) },
    [14] = { coords = vector3(-619.7, -230.33, 38.05) },
    [15] = { coords = vector3(-620.95, -228.6, 38.05) },
    [16] = { coords = vector3(-619.79, -227.6, 38.05) },
    [17] = { coords = vector3(-620.42, -226.6, 38.05) },
    [18] = { coords = vector3(-623.94, -227.18, 38.05) },
    [19] = { coords = vector3(-624.91, -227.87, 38.05) },
    [20] = { coords = vector3(-623.94, -228.05, 38.05) },
}
