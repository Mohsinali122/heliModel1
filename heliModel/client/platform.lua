--[[
    Conada Enhanced Flight System
    نظام منصة الهبوط - إضاءة + NPC + ox_target + اختفاء عند البعد

    يعتمد على: ox_target (لازم يكون مشغّل قبل هذا المصدر)
]]

local created = false
local padObjects = {}
local lightThread = nil
local npc = nil
local platformVehicle = nil

-- ============================================
--        دوال مساعدة لحساب الإحداثيات
-- ============================================

-- تحويل إزاحة (يمين/أمام) نسبةً لاتجاه heading إلى إحداثيات عالمية
local function OffsetByHeading(x, y, h, right, forward)
    local rad = math.rad(h)
    local rightX, rightY   = math.cos(rad), math.sin(rad)
    local forwardX, forwardY = -math.sin(rad), math.cos(rad)

    return x + (rightX * right) + (forwardX * forward),
           y + (rightY * right) + (forwardY * forward)
end

-- ============================================
--        إنشاء منصة هبوط (prop) واحدة
-- ============================================
local function CreatePad(x, y, z, h)
    local hash = GetHashKey('prop_helipad_01')
    RequestModel(hash)
    local timeout = 0
    while not HasModelLoaded(hash) and timeout < 200 do
        Wait(10)
        timeout = timeout + 1
    end

    local obj = CreateObject(hash, x, y, z - 1.0, false, false, false)
    SetEntityHeading(obj, h)
    FreezeEntityPosition(obj, true)
    SetEntityInvincible(obj, true)
    SetModelAsNoLongerNeeded(hash)

    return obj
end

-- ============================================
--        تسبيت الهليكوبتر بمركز المنصة الرئيسية مع إصلاح كامل
-- ============================================
local function SpawnPlatformHeli()
    local main = Config.Platform.main

    if platformVehicle and DoesEntityExist(platformVehicle) then
        DeleteEntity(platformVehicle)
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

    local veh = CreateVehicle(Config.VehicleHash, main.x, main.y, main.z + 0.5, main.h, true, false)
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
    Config.Notify('~g~تم تسبيت الهليكوبتر بمركز المنصة')
end

-- ============================================
--        إنشاء الـ NPC + ربط ox_target
-- ============================================
local function CreatePlatformNPC()
    local main = Config.Platform.main
    local off = Config.Platform.npcOffset
    local nx, ny = OffsetByHeading(main.x, main.y, main.h, off.right, off.forward)

    local hash = GetHashKey(Config.Platform.npcModel)
    RequestModel(hash)
    local timeout = 0
    while not HasModelLoaded(hash) and timeout < 200 do
        Wait(10)
        timeout = timeout + 1
    end

    local ped = CreatePed(4, hash, nx, ny, main.z, main.h + 180.0, false, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_CLIPBOARD', 0, true)
    SetModelAsNoLongerNeeded(hash)

    if exports.ox_target then
        exports.ox_target:addLocalEntity(ped, {
            {
                name = 'conada_platform_spawn',
                icon = Config.Platform.targetIcon,
                label = Config.Platform.targetLabel,
                distance = Config.Platform.targetDistance,
                onSelect = function()
                    SpawnPlatformHeli()
                end
            }
        })
    end

    return ped
end

-- ============================================
--        إضاءة محيطة + إضاءة سطح المبنى
-- ============================================
local function StartLighting()
    local main = Config.Platform.main
    local roof = Config.Platform.roofLight

    lightThread = CreateThread(function()
        while created do
            Wait(0)

            -- إضاءة محيطة حول حواف المنصة الرئيسية (4 زوايا)
            local corners = {
                OffsetByHeading(main.x, main.y, main.h, 7.0, 7.0),
                OffsetByHeading(main.x, main.y, main.h, -7.0, 7.0),
                OffsetByHeading(main.x, main.y, main.h, 7.0, -7.0),
                OffsetByHeading(main.x, main.y, main.h, -7.0, -7.0)
            }
            for i = 1, 4, 2 do
                DrawLightWithRange(corners[i], corners[i + 1], main.z + 0.5, 0, 150, 255, 12.0, 2.0)
            end

            -- إضاءة المنصات الإضافية
            for _, pad in ipairs(Config.Platform.additional) do
                DrawLightWithRange(pad.x, pad.y, pad.z + 1.0, 0, 150, 255, 20.0, 1.5)
            end

            -- إضاءة سقف المبنى فوق المنصة
            DrawLightWithRange(roof.x, roof.y, roof.z, 255, 200, 120, 30.0, 2.5)
        end
    end)
end

-- ============================================
--        إنشاء/حذف كامل المنصة (للتحكم بالاختفاء عن بعد)
-- ============================================
local function SetupPlatform()
    if created then return end
    created = true

    local main = Config.Platform.main
    padObjects[#padObjects + 1] = CreatePad(main.x, main.y, main.z, main.h)

    for _, pad in ipairs(Config.Platform.additional) do
        padObjects[#padObjects + 1] = CreatePad(pad.x, pad.y, pad.z, pad.h)
    end

    npc = CreatePlatformNPC()
    StartLighting()
end

local function TeardownPlatform()
    if not created then return end
    created = false -- يوقف حلقة الإضاءة تلقائياً

    for _, obj in ipairs(padObjects) do
        if DoesEntityExist(obj) then DeleteEntity(obj) end
    end
    padObjects = {}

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
--        مراقبة المسافة (Culling) لتوفير الأداء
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
