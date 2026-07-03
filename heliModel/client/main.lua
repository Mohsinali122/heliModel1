--[[
    Conada Enhanced Flight System
    الملف الرئيسي - كشف المركبة + نظام السرعة والدفع
]]

-- جدول حالة مشترك بين كل ملفات الكلاينت (متاح global داخل هذا الـ resource فقط)
State = {
    currentVehicle   = nil,
    isConada         = false,
    handlingApplied  = false,
    engineForcedOn   = false
}

-- التحقق إن كانت المركبة هي conada
local function IsConadaVehicle(veh)
    if veh == 0 or veh == nil then return false end
    return GetEntityModel(veh) == Config.VehicleHash
end

-- تطبيق تحسينات السرعة مرة واحدة فقط لكل مركبة
local function ApplyHandlingBoost(veh)
    if State.handlingApplied then return end

    -- رفع السرعة القصوى للطيران الأمامي
    local baseVel = GetVehicleHandlingFloat(veh, 'CHandlingData', 'fInitialDriveMaxFlatVel')
    if baseVel and baseVel > 0 then
        SetVehicleHandlingFloat(veh, 'CHandlingData', 'fInitialDriveMaxFlatVel', baseVel * Config.SpeedMultiplier)
    end

    -- تحسين استجابة المحرك (تسارع أسرع بدون كسر الفيزياء الافتراضية)
    SetVehicleEnginePowerMultiplier(veh, Config.SpeedMultiplier - 1.0)
    SetVehicleEngineTorqueMultiplier(veh, 1.2)

    State.handlingApplied = true
end

-- إعادة الضبط عند الخروج من المركبة (بحيث تُطبّق مجدداً بشكل نظيف عند الدخول لاحقاً)
local function ResetHandlingFlag()
    State.handlingApplied = false
end

CreateThread(function()
    while true do
        local sleep = 800
        local ped = PlayerPedId()

        if IsPedInAnyVehicle(ped, false) then
            local veh = GetVehiclePedIsIn(ped, false)

            if veh ~= State.currentVehicle then
                -- تغيّرت المركبة
                State.currentVehicle = veh
                State.isConada = IsConadaVehicle(veh)
                State.handlingApplied = false
                State.engineForcedOn = false

                if State.isConada then
                    TriggerEvent('conada:enteredVehicle', veh)
                end
            end

            if State.isConada and GetPedInVehicleSeat(veh, -1) == ped then
                sleep = 0 -- تحديث سريع للسائق فقط لضمان استجابة الدفع

                if not State.handlingApplied then
                    ApplyHandlingBoost(veh)
                end

                -- نظام الدفع الأمامي (Boost) عند الضغط المطول على W
                if Config.Boost.enabled then
                    local isFlying = GetEntityHeightAboveGround(veh) > 1.5
                    local canBoost = Config.Boost.onlyWhenFlying and isFlying or true

                    if canBoost and IsControlPressed(0, Config.Boost.key) then
                        local speed = GetEntitySpeed(veh)
                        if speed < Config.Boost.maxSpeedCap then
                            local fwd = GetEntityForwardVector(veh)
                            local force = Config.Boost.forceAmount
                            ApplyForceToEntity(veh, 1,
                                fwd.x * force, fwd.y * force, fwd.z * (force * 0.05),
                                0.0, 0.0, 0.0, 0, false, true, true, false, true)
                        end
                    end
                end
            end
        else
            if State.currentVehicle ~= nil then
                if State.isConada then
                    TriggerEvent('conada:leftVehicle', State.currentVehicle)
                end
                ResetHandlingFlag()
                State.currentVehicle = nil
                State.isConada = false
            end
        end

        Wait(sleep)
    end
end)
