local MALE_FREEMODE = `mp_m_freemode_01`
local FEMALE_FREEMODE = `mp_f_freemode_01`
local HAIR_COMPONENT = 2
local IDLE_MONITOR_INTERVAL = 5000

local hairTied = false
local savedHair = nil
local tiedPed = nil
local busy = false

local function debugPrint(ped)
    if not Config.Debug then return end

    ped = ped or PlayerPedId()
    local primaryColor, highlightColor = GetPedHairColor(ped), GetPedHairHighlightColor(ped)

    print(('[bl_hairties] drawable=%s texture=%s color=%s highlight=%s model=%s tied=%s'):format(
        GetPedDrawableVariation(ped, HAIR_COMPONENT),
        GetPedTextureVariation(ped, HAIR_COMPONENT),
        primaryColor,
        highlightColor,
        GetEntityModel(ped),
        hairTied
    ))
end

local function notify(description, notificationType)
    lib.notify({
        title = Config.NotificationTitle or 'Hair Tie',
        description = description,
        type = notificationType
    })
end

local function isFreemodeModel(model)
    return model == MALE_FREEMODE or model == FEMALE_FREEMODE
end

local function clearState(reason)
    hairTied = false
    savedHair = nil
    tiedPed = nil
    busy = false

    if Config.Debug and reason then
        print(('[bl_hairties] temporary state cleared: %s'):format(reason))
    end
end

local function playAnimation(ped)
    if not Config.Animation then return true end

    local dictionary = Config.AnimationDictionary
    local animationName = Config.AnimationName
    local duration = math.min(5000, math.max(0, tonumber(Config.AnimationDuration) or 1200))

    if type(dictionary) ~= 'string' or dictionary == '' or type(animationName) ~= 'string' or animationName == '' then
        print('[bl_hairties] animation skipped because its dictionary or name is invalid')
        return false
    end

    RequestAnimDict(dictionary)

    local timeout = GetGameTimer() + 5000
    while not HasAnimDictLoaded(dictionary) do
        if GetGameTimer() >= timeout then
            RemoveAnimDict(dictionary)
            print(('[bl_hairties] failed to load animation dictionary: %s'):format(dictionary))
            return false
        end
        Wait(50)
    end

    TaskPlayAnim(ped, dictionary, animationName, 3.0, 3.0, duration, 48, 0.0, false, false, false)
    Wait(duration)
    StopAnimTask(ped, dictionary, animationName, 1.0)
    RemoveAnimDict(dictionary)
    return true
end

local function tieHair(ped, model)
    local baldDrawable = Config.BaldHair[model]
    if type(baldDrawable) ~= 'number' then
        notify('No bald hairstyle is configured for this character model.', 'error')
        return
    end

    local drawableCount = GetNumberOfPedDrawableVariations(ped, HAIR_COMPONENT)
    if baldDrawable < 0 or baldDrawable >= drawableCount then
        notify('The configured bald hairstyle is not valid for this character model.', 'error')
        return
    end

    local drawable = GetPedDrawableVariation(ped, HAIR_COMPONENT)
    local texture = GetPedTextureVariation(ped, HAIR_COMPONENT)
    local primaryColor = GetPedHairColor(ped)
    local highlightColor = GetPedHairHighlightColor(ped)

    savedHair = {
        drawable = drawable,
        texture = texture,
        primaryColor = primaryColor,
        highlightColor = highlightColor
    }
    tiedPed = ped
    hairTied = true

    SetPedComponentVariation(ped, HAIR_COMPONENT, baldDrawable, 0, 0)
    SetPedHairTint(ped, primaryColor, highlightColor)
    debugPrint(ped)
    notify('You tied your hair up.', 'success')
end

local function restoreHair(ped)
    if not savedHair or ped ~= tiedPed then
        clearState('restore requested for a different ped')
        notify('Your temporary hairstyle could not be restored safely.', 'error')
        return
    end

    SetPedComponentVariation(ped, HAIR_COMPONENT, savedHair.drawable, savedHair.texture, 0)
    SetPedHairTint(ped, savedHair.primaryColor, savedHair.highlightColor)
    clearState()
    debugPrint(ped)
    notify('You let your hair back down.', 'success')
end

local function restoreForCleanup(reason)
    local ped = PlayerPedId()

    if hairTied and savedHair and ped == tiedPed then
        local model = GetEntityModel(ped)
        local expectedDrawable = Config.BaldHair[model]

        if isFreemodeModel(model)
            and GetPedDrawableVariation(ped, HAIR_COMPONENT) == expectedDrawable
            and GetPedTextureVariation(ped, HAIR_COMPONENT) == 0
            and GetPedHairColor(ped) == savedHair.primaryColor
            and GetPedHairHighlightColor(ped) == savedHair.highlightColor then
            SetPedComponentVariation(ped, HAIR_COMPONENT, savedHair.drawable, savedHair.texture, 0)
            SetPedHairTint(ped, savedHair.primaryColor, savedHair.highlightColor)
        end
    end

    clearState(reason)
end

local function toggleHairTie()
    if busy then return end
    busy = true

    local ped = PlayerPedId()
    local model = GetEntityModel(ped)

    if not isFreemodeModel(model) then
        clearState('unsupported ped model')
        notify('Hair ties can only be used by freemode characters.', 'error')
        return
    end

    playAnimation(ped)

    -- Re-check after the animation in case another resource replaced the ped.
    ped = PlayerPedId()
    model = GetEntityModel(ped)
    if not isFreemodeModel(model) then
        clearState('ped model changed during animation')
        notify('Your character model changed before the hair tie could be used.', 'error')
        return
    end

    if hairTied then
        restoreHair(ped)
    else
        tieHair(ped, model)
    end

    busy = false
end

-- This export is intentionally the only item-use entry point. Configure it on the
-- hairtie item in ox_inventory; no client or server event accepts arbitrary data.
exports('useHairTie', function(data)
    if type(data) ~= 'table' or data.name ~= Config.ItemName then
        if Config.Debug then
            print('[bl_hairties] rejected an item export call without a valid hairtie payload')
        end
        return
    end

    toggleHairTie()
end)

AddEventHandler('playerSpawned', function()
    restoreForCleanup('player spawned')
end)

RegisterNetEvent('qbx_core:client:playerLoggedOut', function()
    clearState('Qbox character logout')
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        restoreForCleanup('resource stopped')
    end
end)

CreateThread(function()
    while true do
        local configuredInterval = tonumber(Config.MonitorInterval) or 1000
        local activeInterval = math.max(500, configuredInterval)
        Wait(hairTied and activeInterval or math.max(IDLE_MONITOR_INTERVAL, activeInterval))

        if hairTied then
            local ped = PlayerPedId()
            local model = GetEntityModel(ped)
            local expectedDrawable = Config.BaldHair[model]

            if ped ~= tiedPed or not isFreemodeModel(model) then
                clearState('ped or model changed')
            elseif GetPedDrawableVariation(ped, HAIR_COMPONENT) ~= expectedDrawable
                or GetPedTextureVariation(ped, HAIR_COMPONENT) ~= 0
                or GetPedHairColor(ped) ~= savedHair.primaryColor
                or GetPedHairHighlightColor(ped) ~= savedHair.highlightColor then
                -- Appearance editors commonly change component 2. Discard the
                -- snapshot so their selection is never overwritten later.
                clearState('hair changed by another resource')
            end
        end
    end
end)
