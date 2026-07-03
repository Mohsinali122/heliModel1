-- [[
--     Conada Enhanced Flight System
--     نظام إخراج الهليكوبتر - بوت ميكانيكي/طيار + نظام منع تداخل المركبات
-- ]]

local created = false
local npc = nil
local platformVehicle = nil

-- ============================================
--        تسبيت الهليكوبتر مع فحص وجود مركبة سابقة
-- ============================================
local function SpawnPlatformHeli()
    local main = Config.Platform.main

    -- فحص التنبيه: إذا كانت المركبة السابقة موجودة وقريبة من نقطة الاستخراج
    if platformVehicle and DoesEntityExist(platformVehicle) then
        local vehCoords = GetEntityCoords(platformVehicle)
        local distToSpawn = #(vehCoords - vector3(main.x, main.y, main.z))
        
        -- إذا كانت المسافة أقل من 10 أمتار من النقطة، نمنع الإخراج ونظهر التنبيه
        if distToSpawn < 10.0 then
            Config.Notify('~r~هناك مركبة بالفعل في مكان الاستخراج!')
            return
        end
        
        -- إذا كانت بعيدة (اللاعب حركها)، نقوم بمسح تتبعها القديم لإنشاء واحدة جديدة بأمان
        platformVehicle = nil
    end

    RequestModel(Config.VehicleHash)
    local timeout = 0
    while not HasModelLoaded(Config.VehicleHash) and timeout < 500 do
        Wait(10)
        timeout = timeout + 1
    end

    if not HasModelLoaded(Config.VehicleHash) then
        Config.Notify('~r~تعذّر تحميل موديل conada')
        return
    end

    -- الإنشاء مباشرة على الأرض بدون رفع زائد أو منصات مجسمة
    local veh = CreateVehicle(Config.VehicleHash, main.x, main.y, main.z, main.h, true, false)
    SetModelAsNoLongerNeeded(Config.VehicleHash)
    SetVehicleOnGroundProperly(veh)

    if Config.Platform.repairOnSpawn then
        SetVehicleFixed(veh)
        SetVehicleDeformationFixed(veh)
        SetVehicleEngineHealth(veh, 1000.0)
        SetVehicleBodyHealth(veh, 1000.0)
        SetVehicleDirtLevel(veh, 0.0)
        SetVehicleUndriveable(veh, false)
    end

    SetVehicleEngineOn(veh, true, true, false)
    SetVehicleDoorsLocked(veh, 1)

    local ped = PlayerPedId()
    TaskWarpPedIntoVehicle(ped, veh, -1)

    platformVehicle = veh
    Config.Notify('~g~تم إخراج الهليكوبتر بنجاح')
end

-- ============================================
--        إرجاع وحذف المركبة المستخرجة
-- ============================================
local function DeletePlatformHeli()
    if platformVehicle and DoesEntityExist(platformVehicle) then
        DeleteEntity(platformVehicle)
        platformVehicle = nil
        Config.Notify('~y~تم إرجاع وحذف الهليكوبتر بنجاح')
    else
        Config.Notify('~r~لا توجد مركبة مستخرجة لإرجاعها')
    end
end

-- ============================================
--        إنشاء الـ NPC (ثياب طيار ميكانيكي) + ربط ox_target
-- ============================================
local function CreatePlatformNPC()
    local npcCfg = Config.Platform.npcCoords
    local hash = GetHashKey(Config.Platform.npcModel)
    
    RequestModel(hash)
    local timeout = 0
    while not HasModelLoaded(hash) and timeout < 200 do
        Wait(10)
        timeout = timeout + 1
    end

    local ped = CreatePed(4, hash, npcCfg.x, npcCfg.y, npcCfg.z, npcCfg.h, false, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)
    -- جعل الميكانيكي يقوم بحركة تفقد اللوحة الورقية لتناسب طبيعة عمله
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_CLIPBOARD', 0, true)
    SetModelAsNoLongerNeeded(hash)

    if exports.ox_target then
        exports.ox_target:addLocalEntity(ped, {
            {
                name = 'conada_platform_spawn',
                icon = Config.Platform.targetIcon,
                label = Config.Platform.targetSpawnLabel,
                distance = Config.Platform.targetDistance,
                onSelect = function()
                    SpawnPlatformHeli()
                end
            },
            {
                name = 'conada_platform_delete',
                icon = Config.Platform.targetDeleteIcon,
                label = Config.Platform.targetDeleteLabel,
                distance = Config.Platform.targetDistance,
                canInteract = function()
                    -- يظهر الخيار فقط إذا كانت الطائرة موجودة ولم تُحذف بعد
                    return platformVehicle and DoesEntityExist(platformVehicle)
                end,
                onSelect = function()
                    DeletePlatformHeli()
                end
            }
        })
    end

    return ped
end

-- ============================================
--        إنشاء وحذف عناصر البوت تلقائياً بحسب المسافة
-- ============================================
local function SetupPlatform()
    if created then return end
    created = true

    npc = CreatePlatformNPC()
end

local function TeardownPlatform()
    if not created then return end
    created = false

    if npc and DoesEntityExist(npc) then
        if exports.ox_target then
            exports.ox_target:removeLocalEntity(npc)
        end
        DeleteEntity(npc)
    end
    npc = nil

    if platformVehicle and DoesEntityExist(platformVehicle) then
        DeleteEntity(platformVehicle)
    end
    platformVehicle = nil
end

-- ============================================
--        مراقبة المسافة (Culling) للأداء
-- ============================================
CreateThread(function()
    local main = Config.Platform.main
    while true do
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)
        local dist = #(coords - vector3(main.x, main.y, main.z))

        if dist <= Config.Platform.despawnDistance then
            SetupPlatform()
        else
            TeardownPlatform()
        end

        Wait(3000)
    end
end)