-- vanta-jewelery client: smashing the display cases at Vangelico. The server decides everything (police on
-- duty, the weapon, distance, timing, loot); this side shows the prompts, the animation and the progress bar.

local smashed = {} -- [i] = true while smashed (the server tells us)
local busyCases = {}
local smashing = false

local function refresh()
    Core.Functions.TriggerCallback('vanta-jewelery:server:Status', function(status)
        smashed = status and status.smashed or {}
        busyCases = status and status.busy or {}
    end)
end

RegisterNetEvent('Vanta:Client:OnPlayerLoaded', refresh)
AddEventHandler('onResourceStart', function(name)
    if name == GetCurrentResourceName() and LocalPlayer.state.isLoggedIn then refresh() end
end)

RegisterNetEvent('vanta-jewelery:client:Smashed', function(i, state) smashed[i] = state or nil end)
RegisterNetEvent('vanta-jewelery:client:Busy', function(i, state) busyCases[i] = state or nil end)

local function validWeapon()
    local weapon = GetSelectedPedWeapon(PlayerPedId())
    for name in pairs(Config.WhitelistedWeapons) do
        if joaat(name) == weapon then return true end
    end
    return false
end

local function loadParticle()
    RequestNamedPtfxAsset('scr_jewelheist')
    local timeout = GetGameTimer() + 3000
    while not HasNamedPtfxAssetLoaded('scr_jewelheist') and GetGameTimer() < timeout do Wait(0) end
    SetPtfxAssetNextCall('scr_jewelheist')
end

local function smash(i)
    if smashing then return end
    if not validWeapon() then return Util.Notify(Lang:t('error.wrong_weapon'), 'error') end
    smashing = true
    local duration = Core.Functions.TriggerCallback('vanta-jewelery:server:Start', i)
    if not duration then smashing = false return end

    local ped = PlayerPedId()
    local front = GetOffsetFromEntityInWorldCoords(ped, 0, 0.6, 0)
    local gloves = Core.Functions.IsWearingGloves()
    if (not gloves and math.random() <= 0.8) or (gloves and math.random() <= 0.05) then
        TriggerServerEvent('evidence:server:CreateFingerDrop', front)
        if gloves then Util.Notify(Lang:t('error.fingerprints'), 'error') end
    end

    -- the smash animation, sound and glass, looped while the bar runs
    local animDict = 'missheist_jewel'
    CreateThread(function()
        while smashing do
            if Util.LoadAnimDict(animDict) then TaskPlayAnim(ped, animDict, 'smash_case', 3.0, 3.0, -1, 2, 0, false, false, false) end
            Wait(500)
            TriggerServerEvent('InteractSound_SV:PlayOnSource', 'breaking_vitrine_glass', 0.25)
            loadParticle()
            StartParticleFxLoopedAtCoord('scr_jewel_cab_smash', front.x, front.y, front.z, 0.0, 0.0, 0.0, 1.0, false, false, false, false)
            Wait(2500)
        end
    end)

    Util.Progress({
        name = 'smash_vitrine',
        label = Lang:t('info.progressbar'),
        duration = duration,
        disableMovement = true,
        disableCarMovement = true,
    }, function()
        smashing = false
        TriggerServerEvent('vanta-jewelery:server:Finish')
        TaskPlayAnim(ped, animDict, 'exit', 3.0, 3.0, -1, 2, 0, false, false, false)
    end, function()
        smashing = false
        TriggerServerEvent('vanta-jewelery:server:Cancel')
        TaskPlayAnim(ped, animDict, 'exit', 3.0, 3.0, -1, 2, 0, false, false, false)
    end)
end

CreateThread(function()
    local c = Config.JewelleryLocation.coords
    local blip = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipSprite(blip, 617)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, 0.7)
    SetBlipAsShortRange(blip, true)
    SetBlipColour(blip, 3)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName('Vangelico Jewelry')
    EndTextCommandSetBlipName(blip)
end)

CreateThread(function()
    if Config.UseTarget then while GetResourceState('vanta-target') ~= 'started' do Wait(100) end end -- target points need it running
    for i, v in pairs(Config.Locations) do
        if Config.UseTarget then
            exports['vanta-target']:AddBoxZone('vanta_jewelcase' .. i, v.coords, 1, 1, { name = 'vanta_jewelcase' .. i, heading = 40, minZ = v.coords.z - 1, maxZ = v.coords.z + 1 }, {
                options = { {
                    icon = 'fas fa-hand',
                    label = Lang:t('general.target_label'),
                    action = function() CreateThread(function() smash(i) end) end,
                    canInteract = function() return not smashed[i] and not busyCases[i] and not smashing end,
                } },
                distance = Config.Distance,
            })
        else
            local function show(zone)
                if smashed[i] or busyCases[i] then return exports['vanta-core']:DrawText(Lang:t('general.drawtextui_broken'), 'left') end
                Util.ShowPrompt(Lang:t('general.drawtextui_grab'), function()
                    smash(i)
                    while smashing do Wait(100) end
                    if zone.inside then show(zone) end -- still here: show the prompt (or "broken") again
                end)
            end
            Zones.AddBox(v.coords, 1, 1, { heading = 40, minZ = v.coords.z - 1, maxZ = v.coords.z + 1 }, show, Util.HidePrompt)
        end
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    if Config.UseTarget and GetResourceState('vanta-target') == 'started' then
        for i in pairs(Config.Locations) do exports['vanta-target']:RemoveZone('vanta_jewelcase' .. i) end
    end
end)
