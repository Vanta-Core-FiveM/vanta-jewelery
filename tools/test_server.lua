-- Tests for vanta-jewelery's server, run with stock Lua 5.4 against fake natives and a fake Vanta Core.
-- Usage (from the repo root): lua tools/test_server.lua
local failures, passes = 0, 0
local realPrint = print
local function check(name, cond, detail)
    if cond then passes = passes + 1 else
        failures = failures + 1
        realPrint('FAIL ' .. name .. (detail ~= nil and (': ' .. tostring(detail)) or ''))
    end
end
print = function() end

local function loadFile(path)
    local f = assert(io.open(path, 'rb'))
    local src = f:read('a'):gsub('`([^`\n]*)`', "joaat('%1')"):gsub('([%w_%.%[%]\'"]+)%s*([%+%-%*/])=%s*', '%1 = %1 %2 ')
    f:close()
    assert(load(src, '@' .. path, 't', _G))()
end

-- ── natives ──
local V = {}
V.__sub = function(a, b) return setmetatable({ x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }, V) end
V.__len = function(v) return math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z) end
function vector3(x, y, z) return setmetatable({ x = x, y = y, z = z }, V) end
function joaat(s) local h = 0 for i = 1, #s do h = (h * 31 + s:lower():byte(i)) % 4294967296 end return h end
local now = 100000
function GetGameTimer() return now end
function CreateThread() end
function SetTimeout(_, fn) fn() end
function GetConvar(_, d) return d end
local rolls = {}
math.random = function(a, b)
    if a and b then return b end              -- amounts: always the maximum
    local r = table.remove(rolls, 1)
    return r or 0.5
end

local positions, weapons = {}, {}
function GetPlayerPed(id) return positions[tonumber(id)] and (1000 + tonumber(id)) or 0 end
function GetEntityCoords(ped) return positions[ped - 1000] end
function GetSelectedPedWeapon(ped) return weapons[ped - 1000] or joaat('weapon_unarmed') end

local sent, alerts, net, callbacks, events = {}, {}, {}, {}, {}
function TriggerClientEvent(name, target, ...) sent[#sent + 1] = { name = name, target = target, args = { ... } } end
function TriggerEvent(name, ...)
    if name == 'vanta-policejob:server:Alert' then alerts[#alerts + 1] = { ... } end
    events[#events + 1] = name
end
function RegisterNetEvent(name, fn) net[name] = fn end
function AddEventHandler() end
function GetResourceState() return 'missing' end

-- ── fake core and inventory ──
local players, notes, items = {}, {}, {}
local police = 0
local full = false
local inventory = {
    HasItem = function(_, src, name, n) return ((items[src] or {})[name] or 0) >= (n or 1) end,
    AddItem = function(_, src, name, n)
        if full then return false end
        items[src][name] = (items[src][name] or 0) + n
        return true
    end,
}
local Core = {
    Functions = {}, Config = { Integrations = { Inventory = 'vanta-inventory' } },
    Shared = { Items = setmetatable({}, { __index = function(_, k) return { name = k } end }) },
}
function Core.Functions.GetPlayer(id) return players[id] end
function Core.Functions.GetDutyCount(job) return job == 'police' and police or 0 end
function Core.Functions.Notify(id, text, kind) notes[#notes + 1] = { id = id, text = text, kind = kind } end
function Core.Functions.CreateCallback(name, fn) callbacks[name] = fn end
exports = setmetatable({}, {
    __call = function() end,
    __index = function(_, name)
        if name == 'vanta-core' then return { GetCoreObject = function() return Core end } end
        if name == 'vanta-inventory' then return inventory end
    end,
})

local function join(id, pos)
    players[id] = { PlayerData = { citizenid = 'C' .. id } }
    positions[id] = pos
    items[id] = {}
end

local function from(src, name, ...) _G.source = src net[name](...) _G.source = nil end
local function call(src, name, ...)
    local r
    callbacks[name](src, function(v) r = v end, ...)
    return r
end
local function lastNote(id) for i = #notes, 1, -1 do if notes[i].id == id then return notes[i].text end end end
local function total(id) local n = 0 for k, v in pairs(items[id]) do if not k:find('^weapon_') then n = n + v end end return n end

loadFile('../vanta-core/shared/locale.lua')
loadFile('locales/en.lua')
loadFile('config.lua')
loadFile('server/main.lua')
local JR = Jewelery

local CASE = Config.Locations[1].coords
join(1, CASE)
join(2, Config.Locations[2].coords)
join(3, vector3(0, 0, 0))
local TIME = Config.WhitelistedWeapons.weapon_pistol.timeOut

-- ── the old holes ──
for _, name in ipairs({ 'qb-jewellery:server:vitrineReward', 'qb-jewellery:server:setVitrineState', 'qb-jewellery:server:setTimeout' }) do
    check('no client event ' .. name .. ' (qb paid out or changed case state on the client\'s word)', net[name] == nil)
end
for name in pairs(net) do check('only vanta events: ' .. name, name:find('^vanta%-jewelery:server:') ~= nil) end
check('no police count callback to cache and replay', callbacks['qb-jewellery:server:getCops'] == nil)

-- ── smashing ──
check('no police on duty, no robbery (qb used a count the client fetched earlier)', call(1, 'vanta-jewelery:server:Start', 1) == nil and lastNote(1) == Lang:t('error.minimum_police', { value = Config.RequiredCops }))
police = 2
now = now + 5000
check('bare hands can\'t smash a case (qb checked the weapon on the client)', call(1, 'vanta-jewelery:server:Start', 1) == nil and lastNote(1) == Lang:t('error.wrong_weapon'))
weapons[1] = joaat('weapon_pistol')
now = now + 5000
check('holding a weapon you don\'t carry is refused', call(1, 'vanta-jewelery:server:Start', 1) == nil)
items[1].weapon_pistol = 1
items[3].weapon_pistol, weapons[3] = 1, joaat('weapon_pistol')
now = now + 5000
check('not from across the store (qb allowed 25 m)', call(3, 'vanta-jewelery:server:Start', 1) == nil)
weapons[2], items[2].weapon_knife = joaat('weapon_knife'), 1
check('a weapon that isn\'t whitelisted is refused', call(2, 'vanta-jewelery:server:Start', 2) == nil)
check('a case that doesn\'t exist', call(1, 'vanta-jewelery:server:Start', 99) == nil)
now = now + 5000
check('with a pistol, police on duty, at the case: the server sets the time', call(1, 'vanta-jewelery:server:Start', 1) == TIME)
check('police are alerted from the server with the case\'s coords', #alerts == 1 and alerts[1][3] == CASE)
from(1, 'vanta-jewelery:server:Finish')
check('finishing early pays nothing (qb paid whenever the client asked)', total(1) == 0 and not JR.IsSmashed(1))

now = now + 5000
call(1, 'vanta-jewelery:server:Start', 1)
positions[2] = CASE
weapons[2], items[2].weapon_pistol = joaat('weapon_pistol'), 1
now = now + 5000
check('someone else can\'t smash the same case meanwhile', call(2, 'vanta-jewelery:server:Start', 1) == nil and lastNote(2) == Lang:t('error.in_use'))
now = now + TIME
rolls = { 0.5 } -- 0.4 < 0.5 <= 0.7: a diamond ring
from(1, 'vanta-jewelery:server:Finish')
check('after the time: the reward is rolled on the server', items[1].diamond_ring == Config.VitrineRewards[2].amount.max)
check('the case is smashed for everyone', JR.IsSmashed(1))
from(1, 'vanta-jewelery:server:Finish')
check('finishing twice pays once', items[1].diamond_ring == Config.VitrineRewards[2].amount.max)
now = now + 5000
check('a smashed case can\'t be smashed again', call(2, 'vanta-jewelery:server:Start', 1) == nil and lastNote(2) == Lang:t('general.drawtextui_broken'))
local serverSrc = assert(io.open('server/main.lua', 'rb')):read('a')
check('nobody is banned or kicked for losing a race to a case (qb permanently banned them)', not serverSrc:find('DropPlayer') and not serverSrc:find('bans'))

-- holding a different weapon at the end
positions[1] = Config.Locations[3].coords
now = now + 5000
call(1, 'vanta-jewelery:server:Start', 3)
weapons[1] = joaat('weapon_unarmed')
now = now + TIME
from(1, 'vanta-jewelery:server:Finish')
check('putting the weapon away before the end pays nothing', not JR.IsSmashed(3))
weapons[1] = joaat('weapon_pistol')

-- walking off
now = now + 5000
call(1, 'vanta-jewelery:server:Start', 3)
positions[1] = vector3(0, 0, 0)
now = now + TIME
from(1, 'vanta-jewelery:server:Finish')
check('walking off before the end pays nothing', not JR.IsSmashed(3))
positions[1] = Config.Locations[3].coords

-- cancelling frees the case
now = now + 5000
call(1, 'vanta-jewelery:server:Start', 3)
from(1, 'vanta-jewelery:server:Cancel')
positions[2] = Config.Locations[3].coords
now = now + 5000
check('a cancelled smash frees the case', call(2, 'vanta-jewelery:server:Start', 3) == TIME)
now = now + TIME
full = true
from(2, 'vanta-jewelery:server:Finish')
check('full pockets: told so', lastNote(2) == Lang:t('error.to_much'))
full = false

-- retry delay
positions[1] = Config.Locations[4].coords
now = now + 5000
call(1, 'vanta-jewelery:server:Start', 4)
from(1, 'vanta-jewelery:server:Cancel')
check('one try every few seconds', call(1, 'vanta-jewelery:server:Start', 4) == nil)

-- every case resets together
local status = call(3, 'vanta-jewelery:server:Status')
check('the status lists smashed cases', status.smashed[1] and status.smashed[3])
now = now + Config.Cooldown * 60000
JR.Tick()
check('after the cooldown every case is full again', not JR.IsSmashed(1) and not JR.IsSmashed(3))
local resets = 0
for _, s in ipairs(sent) do if s.name == 'vanta-jewelery:client:Smashed' and s.args[2] == false then resets = resets + 1 end end
check('and every client hears about each case once', resets == 2)
local scoreboard = 0
for _, e in ipairs(events) do if e == 'qb-scoreboard:server:SetActivityBusy' then scoreboard = scoreboard + 1 end end
check('the scoreboard is told once when it starts and once when it ends (qb sent the end 20 times)', scoreboard == 2)

-- the probabilities fall through to the last reward
rolls = { 0.99 }
positions[1] = Config.Locations[5].coords
now = now + 5000
call(1, 'vanta-jewelery:server:Start', 5)
now = now + TIME
from(1, 'vanta-jewelery:server:Finish')
check('a high roll gives the rarest reward', items[1].tenkgoldchain == Config.VitrineRewards[4].amount.max)

-- ── the client files at least parse (they need the game to run) ──
for _, file in ipairs({ 'client/main.lua', 'lib/client.lua', 'lib/zones.lua', 'fxmanifest.lua' }) do
    local f = assert(io.open(file, 'rb'))
    local ok, err = load(f:read('a'), '@' .. file)
    f:close()
    check('syntax ' .. file, ok ~= nil, err)
end

-- ── every text key exists ──
for _, file in ipairs({ 'server/main.lua', 'client/main.lua', 'lib/client.lua' }) do
    local f = assert(io.open(file, 'rb'))
    local src = f:read('a')
    f:close()
    for key in src:gmatch("Lang:t%('([%w_%.]+)'") do
        if key:sub(-1) ~= '.' then check('English has ' .. key, Lang:t(key) ~= key) end
    end
end

realPrint(('%d passed, %d failed'):format(passes, failures))
os.exit(failures == 0 and 0 or 1)
