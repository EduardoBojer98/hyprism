-- Accessibility: the colour filter over every screen and the zoom at the pointer (Settings > Accessibility).
-- settings/access.lua is written by the Settings app; ACCESS and the functions are global for `hyprctl eval`.
ACCESS = { filter = "none" }
local ok, saved = pcall(require, "settings.access")
if ok and type(saved) == "table" then for k, v in pairs(saved) do ACCESS[k] = v end end

local filters = { grey = true, invert = true, protan = true, deutan = true, tritan = true }
function apply_access()
    local f = filters[ACCESS.filter] and os.getenv("HOME") .. "/.config/hypr/shaders/" .. ACCESS.filter .. ".frag" or ""
    hl.config({ decoration = { screen_shader = f } })
end
apply_access()

-- the zoom isn't saved: a reload or a new login starts at the real size
local zoom = 1
function zoom_to(n)
    zoom = math.max(1, math.min(8, n))
    hl.config({ cursor = { zoom_factor = zoom } })
end
function zoom_by(n) zoom_to(zoom * n) end
