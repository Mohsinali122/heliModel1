--[[
    Conada Enhanced Flight System
    أمر تجريبي لتسبيت (Spawn) الهليكوبتر بسرعة للتجربة
]]

local spawnedVehicle = nil

RegisterCommand('conada', function()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    -- حذف النسخة القديمة إذا كانت موجودة (تفادي تكديس مركبات)
    if spawnedVehicle and DoesEntityExist(spawnedVehicle) then
        DeleteEntity(spawnedVehicle)
        spawnedVehicle = nil
    end

    RequestModel(Config.VehicleHash)
    local timeout = 0
    while not HasModelLoaded(Config.VehicleHash) and timeout < 500 do
        Wait(10)
        timeout = timeout + 1
    end

    if not HasModelLoaded(Config.VehicleHash) then
        Config.Notify('~r~تعذّر تحميل موديل conada، تأكد أنه مضاف على السيرفر (stream)')
        return
    end

    -- رفع نقطة السبون قليلاً لتفادي الاصطدام بالأرض
    local spawnCoords = vector3(coords.x, coords.y, coords.z + 3.0)
    local veh = CreateVehicle(Config.VehicleHash, spawnCoords.x, spawnCoords.y, spawnCoords.z, heading, true, false)

    SetVehicleOnGroundProperly(veh)
    SetVehicleEngineOn(veh, true, true, false)
    SetVehicleDoorsLocked(veh, 1)
    SetModelAsNoLongerNeeded(Config.VehicleHash)

    -- إركاب اللاعب مباشرة كسائق
    TaskWarpPedIntoVehicle(ped, veh, -1)

    spawnedVehicle = veh
    Config.Notify('~g~تم تسبيت طائرة conada')
end, false)

-- أمر لحذف آخر مركبة تم تسبيتها بالأمر أعلاه (تنظيف بعد التجربة)
RegisterCommand('conada_del', function()
    if spawnedVehicle and DoesEntityExist(spawnedVehicle) then
        DeleteEntity(spawnedVehicle)
        spawnedVehicle = nil
        Config.Notify('~y~تم حذف طائرة conada')
    end
end, false)
