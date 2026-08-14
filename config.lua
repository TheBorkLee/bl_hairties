Config = {}

-- Prints state changes and hairstyle values to the client F8 console.
Config.Debug = false

-- The ox_inventory item that triggers the hair tie export.
Config.ItemName = 'hairtie'

-- Title used for ox_lib notifications.
Config.NotificationTitle = 'Hair Tie'

-- Hair component drawable used to represent tied-up/hidden hair for each model.
-- Change these values if your clothing pack uses a different bald drawable.
Config.BaldHair = {
    [`mp_m_freemode_01`] = 0,
    [`mp_f_freemode_01`] = 0
}

-- Play a short animation before applying or restoring the hairstyle.
Config.Animation = true
Config.AnimationDictionary = 'mp_cp_stolen_tut'
Config.AnimationName = 'b_think'
-- Duration in milliseconds. Values are clamped between 0 and 5000.
Config.AnimationDuration = 1200

-- How often to check for ped or appearance changes while hair is tied.
-- Values below 500 milliseconds are clamped to avoid unnecessary client load.
Config.MonitorInterval = 1000
