-- M9K never tells clients that a suppressor was fitted: not other players in
-- multiplayer, and not even the owner in singleplayer.

hook.Add("InitPostEntity", "BLR_M9K", function()
    local base = weapons.GetStored("bobs_gun_base")
    local toggle = base and base.Silencer
    if not toggle then return end
    base.Silencer = function(wep)
        toggle(wep)
        wep:SetNW2Bool("BLR_Silenced", wep.Silenced)
    end
end)
