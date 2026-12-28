-- FashionHouseMarker: Registers a persistent Clothing icon on the world map & minimap
-- at the Fashion House Personal Stylist studio in Downtown, City Center.

local STUDIO_POS = { x = -2337.35, y = 14.90, z = 14.50 }

local studioPinID = nil
local pendingSetup = false
local settleFrames = 0

local function unregisterStudioPin()
    if studioPinID ~= nil then
        pcall(function()
            local ms = Game.GetMappinSystem()
            if ms then
                ms:UnregisterMappin(studioPinID)
            end
        end)
        studioPinID = nil
    end
end

local function registerStudioPin()
    if studioPinID ~= nil then return end
    local ok, err = pcall(function()
        local ms = Game.GetMappinSystem()
        if not ms then return end

        local data = MappinData.new()
        data.mappinType = TweakDBID.new("Mappins.DefaultStaticMappin")
        data.variant = gamedataMappinVariant.ServicePointClothesVariant
        data.visibleThroughWalls = false

        local pos = Vector4.new(STUDIO_POS.x, STUDIO_POS.y, STUDIO_POS.z, 1.0)
        studioPinID = ms:RegisterMappin(data, pos)
    end)
    if not ok then
        print("[FashionHouseMarker] RegisterMappin error: " .. tostring(err))
    end
end

local function scheduleSetup(frames)
    pendingSetup = true
    settleFrames = frames or 45
end

registerForEvent("onInit", function()
    Observe("PlayerPuppet", "OnGameAttached", function()
        studioPinID = nil
        scheduleSetup(45)
    end)

    Observe("PlayerPuppet", "OnDetach", function()
        unregisterStudioPin()
        pendingSetup = false
    end)

    -- Handle CET "Reload All Mods" while already in-game
    local ok, player = pcall(Game.GetPlayer)
    if ok and player ~= nil then
        scheduleSetup(15)
    end
end)

registerForEvent("onUpdate", function()
    if not pendingSetup then return end
    if settleFrames > 0 then
        settleFrames = settleFrames - 1
        return
    end
    local ok, player = pcall(Game.GetPlayer)
    if not ok or player == nil then return end

    pendingSetup = false
    registerStudioPin()
end)

registerForEvent("onShutdown", function()
    unregisterStudioPin()
end)
