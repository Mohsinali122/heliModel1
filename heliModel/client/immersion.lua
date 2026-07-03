--[[
    Conada Enhanced Flight System
    نظام الانغماس الصوتي - إحساس مقصورة أكثر واقعية

    ملاحظة: FiveM لا يوفر تحكماً كاملاً بمزج الصوت الخارجي/الداخلي عبر natives
    عامة، لذلك هذا النظام يستخدم أفضل الأدوات المتاحة (أعلام الصوت + الراديو)
    وهو قابل للتوسعة لاحقاً بإضافة ملفات صوتية مخصصة عبر xsound أو mumble.
]]

local immersionActive = false

local function EnableImmersion(veh)
    if not Config.Immersion.enabled or immersionActive then return end
    immersionActive = true

    if Config.Immersion.disableRadio then
        SetVehicleRadioEnabled(veh, false)
    end

    if Config.Immersion.disableFlightMusic then
        SetAudioFlag('DisableFlightMusic', true)
    end

    if Config.Immersion.reduceAmbientSound then
        -- تقليل تأثير أصوات المحيط العامة أثناء التواجد داخل المقصورة
        SetAudioFlag('MobileRadioInGame', false)
        SetAudioFlag('PoliceScannerDisabled', true)
    end
end

local function DisableImmersion()
    if not immersionActive then return end
    immersionActive = false

    SetAudioFlag('DisableFlightMusic', false)
    SetAudioFlag('MobileRadioInGame', true)
    SetAudioFlag('PoliceScannerDisabled', false)
end

AddEventHandler('conada:enteredVehicle', function(veh)
    EnableImmersion(veh)
end)

AddEventHandler('conada:leftVehicle', function(veh)
    DisableImmersion()
end)

-- أمان إضافي: تأكد من إعادة الأعلام لوضعها الطبيعي عند إيقاف تشغيل الـ resource
AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        DisableImmersion()
    end
end)
