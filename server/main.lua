-- vanta-jewelery server. It owns every display case at Vangelico: whether it's been smashed and until when,
-- who is smashing it, and the loot. Clients only ask to start smashing and say when they're done; the server
-- checks police on duty, distance, the weapon in hand (and in the inventory), timing and attempts, and rolls
-- the reward itself.

Core = exports['vanta-core']:GetCoreObject()
AddEventHandler('Vanta:Server:UpdateObject', function() Core = exports['vanta-core']:GetCoreObject() end)

local cases = {}       -- [i] = { robbedUntil = ms, busyBy = src }
local pending = {}     -- [src] = { case, startedAt, duration, weapon }
local lastTry = {}     -- [src] = ms
local resetAt = 0      -- when the current robbery's cases fill up again (0: no robbery going on)
local alertAt = nil

local JR = {}
Jewelery = JR -- for the tests

local function now() return GetGameTimer() end
local function inventory() return exports[Core.Config.Integrations and Core.Config.Integrations.Inventory or 'vanta-inventory'] end

local function notify(src, key, kind, subs)
    Core.Functions.Notify(src, Lang:t(key, subs), kind or 'primary')
end

for i in pairs(Config.Locations) do cases[i] = { robbedUntil = 0 } end

function JR.IsSmashed(i) return cases[i] ~= nil and cases[i].robbedUntil > now() end

local function near(src, i)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    return #(GetEntityCoords(ped) - Config.Locations[i].coords) <= Config.Distance + 1.0
end

--- The whitelisted weapon the player is holding and carrying, or nil.
local function weaponInHand(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    local held = GetSelectedPedWeapon(ped)
    for name in pairs(Config.WhitelistedWeapons) do
        if joaat(name) == held then
            local ok, has = pcall(function() return inventory():HasItem(src, name, 1) end)
            return (ok and has) and name or nil
        end
    end
    return nil
end

local function alert(src, i)
    local t = now()
    if alertAt and t - alertAt < Config.AlertCooldown then return end
    alertAt = t
    TriggerEvent(Config.PoliceAlertEvent, src, Lang:t('info.palert'), Config.Locations[i].coords)
end

--- Starts smashing case i. Returns how long it takes (ms), or nil if not allowed.
function JR.Start(src, i)
    i = tonumber(i)
    if not i or not Config.Locations[i] or pending[src] then return nil end
    if lastTry[src] and now() - lastTry[src] < Config.RetryDelay then return nil end
    if not near(src, i) then return nil end
    if JR.IsSmashed(i) then return notify(src, 'general.drawtextui_broken', 'error') end
    if cases[i].busyBy then return notify(src, 'error.in_use', 'error') end
    if Core.Functions.GetDutyCount(Config.PoliceJob) < Config.RequiredCops then
        return notify(src, 'error.minimum_police', 'error', { value = Config.RequiredCops })
    end
    local weapon = weaponInHand(src)
    if not weapon then return notify(src, 'error.wrong_weapon', 'error') end
    lastTry[src] = now()
    local duration = Config.WhitelistedWeapons[weapon].timeOut
    cases[i].busyBy = src
    pending[src] = { case = i, startedAt = now(), duration = duration, weapon = weapon }
    TriggerClientEvent('vanta-jewelery:client:Busy', -1, i, true)
    alert(src, i)
    return duration
end

local function rollReward()
    local roll, sum = math.random(), 0
    for _, reward in ipairs(Config.VitrineRewards) do
        sum = sum + reward.probability
        if roll <= sum then return reward end
    end
    return Config.VitrineRewards[#Config.VitrineRewards]
end

--- Finishes smashing: only after the time has passed, at the same case, still holding the weapon.
function JR.Finish(src)
    local p = pending[src]
    if not p then return false end
    pending[src] = nil
    local i = p.case
    if cases[i].busyBy == src then cases[i].busyBy = nil end
    TriggerClientEvent('vanta-jewelery:client:Busy', -1, i, false)
    if now() - p.startedAt < p.duration - 300 then return false end
    if not near(src, i) or JR.IsSmashed(i) or weaponInHand(src) ~= p.weapon then return false end
    if resetAt <= now() then -- the first case of a new robbery starts the store's cooldown
        resetAt = now() + Config.Cooldown * 60000
        TriggerEvent('qb-scoreboard:server:SetActivityBusy', 'jewellery', true)
    end
    cases[i].robbedUntil = resetAt
    TriggerClientEvent('vanta-jewelery:client:Smashed', -1, i, true)
    local reward = rollReward()
    local amount = math.random(reward.amount.min, reward.amount.max)
    local ok, added = pcall(function() return inventory():AddItem(src, reward.item, amount, false, false, 'vanta-jewelery') end)
    if ok and added then
        local item = Core.Shared.Items[reward.item]
        if item then TriggerClientEvent('vanta-inventory:client:ItemBox', src, item, 'add') end
    else
        notify(src, 'error.to_much', 'error')
    end
    return true
end

function JR.Cancel(src)
    local p = pending[src]
    pending[src] = nil
    if p and cases[p.case].busyBy == src then
        cases[p.case].busyBy = nil
        TriggerClientEvent('vanta-jewelery:client:Busy', -1, p.case, false)
    end
end

--- When the store's time is up, every case is full again.
function JR.Tick()
    if resetAt == 0 or resetAt > now() then return end
    resetAt = 0
    for i, c in pairs(cases) do
        if c.robbedUntil ~= 0 then
            c.robbedUntil = 0
            TriggerClientEvent('vanta-jewelery:client:Smashed', -1, i, false)
        end
    end
    TriggerEvent('qb-scoreboard:server:SetActivityBusy', 'jewellery', false)
end

function JR.Status()
    local smashed, busy = {}, {}
    for i, c in pairs(cases) do
        if JR.IsSmashed(i) then smashed[i] = true end
        if c.busyBy then busy[i] = true end
    end
    return { smashed = smashed, busy = busy }
end

CreateThread(function()
    while true do
        Wait(10000)
        JR.Tick()
    end
end)

-- ── Events ─────────────────────────────────────────────────────────────────

Core.Functions.CreateCallback('vanta-jewelery:server:Status', function(_, cb) cb(JR.Status()) end)

Core.Functions.CreateCallback('vanta-jewelery:server:Start', function(source, cb, i)
    cb(JR.Start(source, i))
end)

RegisterNetEvent('vanta-jewelery:server:Finish', function() JR.Finish(source) end)
RegisterNetEvent('vanta-jewelery:server:Cancel', function() JR.Cancel(source) end)

AddEventHandler('playerDropped', function()
    local src = source
    JR.Cancel(src)
    lastTry[src] = nil
end)
