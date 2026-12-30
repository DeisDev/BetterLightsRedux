-- Turning single map lights off by looking at them.

local M = BLR.MapLights
local L = BLR.L
local on, off = Material("icon16/lightbulb.png"), Material("icon16/lightbulb_off.png")
local RANGE = 2000
-- How far from the crosshair a light can be and still be picked, in pixels.
local PICK_RADIUS = 60

local picking, aimed = false, nil

local function finish()
    picking = false
    hook.Remove("HUDPaint", "BLR_MapLightsPicker")
    hook.Remove("PlayerBindPress", "BLR_MapLightsPicker")
    BLR.UI.Open("maplights")
end

local function paint()
    local eye, cx, cy = EyePos(), ScrW() / 2, ScrH() / 2
    local nearest = PICK_RADIUS
    aimed = nil
    local shown = {}
    for _, light in ipairs(M.lights) do
        if light.pos:DistToSqr(eye) < RANGE * RANGE then
            local at = light.pos:ToScreen()
            if at.visible then
                shown[#shown + 1] = { light = light, x = at.x, y = at.y }
                local distance = math.Distance(at.x, at.y, cx, cy)
                if distance < nearest then aimed, nearest = light, distance end
            end
        end
    end
    for _, mark in ipairs(shown) do
        local size = mark.light == aimed and 32 or 16
        surface.SetMaterial(M.IsAllowed(mark.light) and on or off)
        surface.SetDrawColor(255, 255, 255)
        surface.DrawTexturedRect(math.Round(mark.x - size / 2), math.Round(mark.y - size / 2), size, size)
    end
    local text = L(aimed and (M.IsAllowed(aimed) and "blr.maplights.pick.off" or "blr.maplights.pick.on") or "blr.maplights.pick.none")
    draw.SimpleTextOutlined(text, "BLR.Title", cx, ScrH() * 0.8, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
    draw.SimpleTextOutlined(L("blr.maplights.pick.done"), "BLR.Title", cx, ScrH() * 0.8 + 24, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
end

local function press(_, bind, pressed)
    if string.find(bind, "+attack2", 1, true) then
        if pressed then finish() end
        return true
    elseif string.find(bind, "+attack", 1, true) then
        if pressed and aimed then M.Allow(aimed, not M.IsAllowed(aimed)) end
        return true
    end
end

--- Closes the window and lets the player pick lights in the world.
function M.Pick()
    if picking then return end
    M.Load()
    picking = true
    BLR.UI.Close()
    hook.Add("HUDPaint", "BLR_MapLightsPicker", paint)
    hook.Add("PlayerBindPress", "BLR_MapLightsPicker", press)
end
