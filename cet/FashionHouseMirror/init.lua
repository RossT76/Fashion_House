-- FashionHouseMirror: decides between the bathroom mirror and the tap under it.
-- Native Interactions Framework only checks which way V's body faces, not whether V looks up or down,
-- and its mirror prompt hides the tap's. So the mirror is a project of its own ("FashionHouse_Mirror"),
-- switched off while V looks down at the basin and on again when V looks up.

local BASIN = { x = -2321.985, y = 29.85, z = 12.84 }
local RANGE = 3.0          -- metres: only checked this close
local LOOK_DOWN = -0.32    -- camera direction z: below this V looks at the tap (about 19 degrees down)
local LOOK_UP = -0.22      -- above this V looks at the mirror (about 13 degrees down)

local inited = false
local timer = 0
local mirrorOn = true

local function setMirror(state)
    if mirrorOn == state then return end
    local nif = GetMod("nativeInteractions")
    if not nif or not nif.api then return end
    nif.api.toggleProject("FashionHouse_Mirror", state)
    mirrorOn = state
end

local function check()
    local player = Game.GetPlayer()
    if not player then return end
    local pos = player:GetWorldPosition()
    local dx, dy, dz = pos.x - BASIN.x, pos.y - BASIN.y, pos.z - BASIN.z
    if dx * dx + dy * dy > RANGE * RANGE or math.abs(dz) > 2.0 then
        setMirror(true)
        return
    end
    -- Never switch while V is using the mirror, shower or a seat
    if Game.GetQuestsSystem():GetFactStr("nif_scene_active") > 0 then return end
    local look = Game.GetCameraSystem():GetActiveCameraForward()
    if look.z < LOOK_DOWN then
        setMirror(false)
    elseif look.z > LOOK_UP then
        setMirror(true)
    end
end

registerForEvent("onInit", function() inited = true end)

registerForEvent("onUpdate", function(dt)
    if not inited then return end
    timer = timer + dt
    if timer < 0.1 then return end
    timer = 0
    pcall(check)
end)

registerForEvent("onShutdown", function() pcall(setMirror, true) end)
