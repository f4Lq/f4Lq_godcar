ESX = nil

local godcarEnabled = false
local godcarVehicle = 0

Citizen.CreateThread(function()
    while ESX == nil do
        TriggerEvent('esx:getSharedObject', function(obj) ESX = obj end)
        Citizen.Wait(0)
    end
end)

local function notifyGodcar(message)
    if not Config.Notify.Enabled then
        return
    end

    TriggerEvent(
        'f4LqNotify:Alert',
        Config.Notify.Title,
        message,
        Config.Notify.Duration,
        Config.Notify.Type
    )
end

local function requestVehicleControl(vehicle)
    if NetworkHasControlOfEntity and NetworkRequestControlOfEntity and not NetworkHasControlOfEntity(vehicle) then
        NetworkRequestControlOfEntity(vehicle)
    end
end

local function isVehicleAnimationBusy(vehicle)
    local playerPed = PlayerPedId()

    if IsPedGettingIntoAVehicle(playerPed) then
        return true
    end

    if GetVehiclePedIsTryingToEnter(playerPed) == vehicle then
        return true
    end

    for doorIndex = 0, 7 do
        if GetVehicleDoorAngleRatio(vehicle, doorIndex) > 0.01 then
            return true
        end
    end

    return false
end

local function fixVehicleIfSafe(vehicle)
    if not Config.KeepVehicleFullyFixed or isVehicleAnimationBusy(vehicle) then
        return
    end

    SetVehicleFixed(vehicle)
    SetVehicleDeformationFixed(vehicle)
    SetVehicleEngineHealth(vehicle, 1000.0)
    SetVehicleBodyHealth(vehicle, 1000.0)
    SetVehiclePetrolTankHealth(vehicle, 1000.0)
    SetVehicleUndriveable(vehicle, false)
    SetVehicleEngineOn(vehicle, true, true, false)
end

local function enableVehicleGodmode(vehicle)
    if vehicle == 0 or not DoesEntityExist(vehicle) then
        return
    end

    requestVehicleControl(vehicle)

    SetEntityInvincible(vehicle, true)
    SetEntityProofs(vehicle, true, true, true, true, true, true, true, true)
    SetEntityCanBeDamaged(vehicle, false)
    SetVehicleCanBeVisiblyDamaged(vehicle, false)
    SetVehicleCanBreak(vehicle, false)
    SetVehicleTyresCanBurst(vehicle, false)
    SetVehicleWheelsCanBreak(vehicle, false)
    SetVehicleEngineCanDegrade(vehicle, false)
    SetDisableVehiclePetrolTankDamage(vehicle, true)
    SetDisableVehiclePetrolTankFires(vehicle, true)
    SetVehicleDirtLevel(vehicle, 0.0)
    WashDecalsFromVehicle(vehicle, 1.0)

    if SetVehicleStrong then
        SetVehicleStrong(vehicle, true)
    end

    if SetVehicleExplodesOnHighExplosionDamage then
        SetVehicleExplodesOnHighExplosionDamage(vehicle, false)
    end

    if SetVehicleHasStrongAxles then
        SetVehicleHasStrongAxles(vehicle, true)
    end

    if SetVehicleCanDeformWheels then
        SetVehicleCanDeformWheels(vehicle, false)
    end

    if SetVehicleTyreFixed then
        for wheelIndex = 0, 7 do
            SetVehicleTyreFixed(vehicle, wheelIndex)
        end
    end

    if SetVehicleDoorCanBreak then
        for doorIndex = 0, 7 do
            SetVehicleDoorCanBreak(vehicle, doorIndex, false)
        end
    end

    if SetVehicleWindowFixed then
        for windowIndex = 0, 7 do
            SetVehicleWindowFixed(vehicle, windowIndex)
        end
    end

    fixVehicleIfSafe(vehicle)
end

local function disableVehicleGodmode(vehicle)
    if vehicle == 0 or not DoesEntityExist(vehicle) then
        return
    end

    SetEntityInvincible(vehicle, false)
    SetEntityProofs(vehicle, false, false, false, false, false, false, false, false)
    SetEntityCanBeDamaged(vehicle, true)
    SetVehicleCanBeVisiblyDamaged(vehicle, true)
    SetVehicleCanBreak(vehicle, true)
    SetVehicleTyresCanBurst(vehicle, true)
    SetVehicleWheelsCanBreak(vehicle, true)
    SetVehicleEngineCanDegrade(vehicle, true)
    SetDisableVehiclePetrolTankDamage(vehicle, false)
    SetDisableVehiclePetrolTankFires(vehicle, false)

    if SetVehicleStrong then
        SetVehicleStrong(vehicle, false)
    end

    if SetVehicleCanDeformWheels then
        SetVehicleCanDeformWheels(vehicle, true)
    end
end

RegisterCommand("godcar", function(source)
    godcar()
end, false)

function godcar()
    ESX.TriggerServerCallback('f4Lq_godcar:getUsergroup', function(group)
        playergroup = group

        if playergroup == 'admin' or playergroup == 'superadmin' or playergroup == 'mod' or playergroup == '_dev' then
            local playerPed = GetPlayerPed(-1)
            local vehicle = GetVehiclePedIsIn(playerPed, false)

            if vehicle == 0 then
                notifyGodcar(Config.Notify.NotInVehicleMessage)
                return
            end

            if godcarEnabled and godcarVehicle == vehicle then
                disableVehicleGodmode(godcarVehicle)
                godcarEnabled = false
                godcarVehicle = 0
                notifyGodcar(Config.Notify.DisabledMessage)
                return
            end

            if godcarEnabled then
                disableVehicleGodmode(godcarVehicle)
            end

            godcarVehicle = vehicle
            godcarEnabled = true
            enableVehicleGodmode(godcarVehicle)
            notifyGodcar(Config.Notify.EnabledMessage)
        else
            notifyGodcar(Config.Notify.NoPermissionMessage)
        end
    end)
end

TriggerEvent('chat:addSuggestion', '/godcar', 'Włącz/wyłącz godmode aktualnego pojazdu przez Admina')

Citizen.CreateThread(function()
    while true do
        if godcarEnabled then
            if DoesEntityExist(godcarVehicle) then
                enableVehicleGodmode(godcarVehicle)
            else
                godcarEnabled = false
                godcarVehicle = 0
            end
        end

        Citizen.Wait(Config.CheckInterval)
    end
end)
