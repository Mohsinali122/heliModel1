--[[
    Conada Enhanced Flight System
    نظام التحويم التلقائي (Auto Hover)

    يعمل تلقائياً بدون أي مفتاح: إذا كانت سرعة الطائرة منخفضة ولا يوجد أي إدخال
    من اللاعب (لا حركة تحكم)، يبدأ النظام بتثبيت الارتفاع ومنع الانجراف/الهبوط،
    ويُلغى فوراً بمجرد أن يلمس اللاعب أي عنصر تحكم بالطيران.
]]

local hovering = false
local hoverZ = 0.0

local function IsAnyFlightInputPressed()
    for _, control in ipairs(Config.AutoHover.inputControls) do
        if IsControlPressed(0, control) then
            return true
        end
    end
    return false
end

CreateThread(function()
    while true do
        local sleep = 500

        if Config.AutoHover.enabled and State.isConada and State.currentVehicle
           and DoesEntityExist(State.currentVehicle) then

            local veh = State.currentVehicle
            local ped = PlayerPedId()

            if GetPedInVehicleSeat(veh, -1) == ped then
                sleep = 0

                local speed      = GetEntitySpeed(veh)
                local inAir      = IsEntityInAir(veh) or GetEntityHeightAboveGround(veh) > 3.0
                local anyInput   = IsAnyFlightInputPressed()

                if inAir and (not anyInput) and speed < Config.AutoHover.speedThreshold then
                    if not hovering then
                        hovering = true
                        hoverZ = GetEntityCoords(veh).z
                    end

                    -- تخميد الانجراف الأفقي + تثبيت الارتفاع عند نفس النقطة
                    local vel    = GetEntityVelocity(veh)
                    local coords = GetEntityCoords(veh)
                    local zError = hoverZ - coords.z
                    local vz     = math.max(-Config.AutoHover.maxVerticalCorrection,
                                    math.min(Config.AutoHover.maxVerticalCorrection,
                                    zError * Config.AutoHover.altitudeCorrectionGain))

                    SetEntityVelocity(veh,
                        vel.x * Config.AutoHover.dampFactor,
                        vel.y * Config.AutoHover.dampFactor,
                        vz)

                    -- تسوية تدريجية لميلان الطائرة (pitch/roll) مع الحفاظ على اتجاهها (heading)
                    local rot  = GetEntityRotation(veh, 2)
                    local newX = rot.x + (0.0 - rot.x) * Config.AutoHover.levelSpeed
                    local newY = rot.y + (0.0 - rot.y) * Config.AutoHover.levelSpeed
                    SetEntityRotation(veh, newX, newY, rot.z, 2, true)
                else
                    -- أي إدخال من اللاعب أو سرعة أعلى من الحد -> إلغاء التحويم فوراً
                    hovering = false
                end
            else
                hovering = false
            end
        else
            hovering = false
        end

        Wait(sleep)
    end
end)
