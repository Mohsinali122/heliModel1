Config = {}

-- ============================================
--            إعدادات المركبة
-- ============================================
Config.VehicleModel = 'conada'
Config.VehicleHash  = 0xE384DD25 -- GetHashKey('conada')

-- ============================================
--            إعدادات السرعة
-- ============================================
Config.SpeedMultiplier = 2.2

Config.Boost = {
    enabled       = true,
    key           = 32,      -- Control 32 = INPUT_MOVE_UP_ONLY (W)
    forceAmount   = 2.5,      
    maxSpeedCap   = 220.0,    
    onlyWhenFlying = true     
}

-- ============================================
--            إعدادات المحرك
-- ============================================
Config.Engine = {
    toggleKey     = 'U',
    preventAutoOff = true,
    notifications = {
        on  = '~g~تم تشغيل المحرك',
        off = '~r~تم إيقاف المحرك'
    }
}

-- ============================================
--            إعدادات الانغماس (Immersion)
-- ============================================
Config.Immersion = {
    enabled          = true,
    disableRadio     = true,
    disableFlightMusic = true,
    reduceAmbientSound = true
}

-- ============================================
--            نظام التحويم التلقائي (Auto Hover)
-- ============================================
Config.AutoHover = {
    enabled              = true,
    speedThreshold        = 2.0,   
    altitudeCorrectionGain = 1.5,   
    maxVerticalCorrection  = 3.0,   
    dampFactor            = 0.85,  
    levelSpeed            = 0.06,  
    inputControls = { 32, 33, 34, 35, 22, 36 }
}

-- ============================================
--            إعدادات الإخراج والبوت (على الأرض)
-- ============================================
Config.Platform = {
    -- نقطة إخراج الهليكوبتر على الأرض (الإحداثيات والفرة المطلوبة)
    main = { x = -475.1964, y = 5988.8623, z = 33.4104, h = 316.7751 },

    -- مسافة الاختفاء والتحميل للبوت عن اللاعب
    despawnDistance = 2000.0,

    -- موديل البوت (تم تغييره إلى طيار/ميكانيكي هليكوبتر بدلاً من البدلة الرسمية)
    npcModel = 's_m_m_helicopter_01',

    -- إحداثيات البوت الثابتة على الأرض
    npcCoords = { x = -470.3812, y = 5998.2700, z = 31.3104, h = 284.8782 },

    repairOnSpawn = true,

    -- نصوص القوائم والتفاعلات
    targetSpawnLabel  = 'إخراج هليكوبتر',
    targetDeleteLabel = 'إرجاع المركبة',
    targetIcon        = 'fas fa-helicopter',
    targetDeleteIcon  = 'fas fa-trash-alt',
    targetDistance    = 2.5
}

-- ============================================
--            رسائل عامة
-- ============================================
Config.Notify = function(message)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(message)
    EndTextCommandThefeedPostTicker(false, true)
end