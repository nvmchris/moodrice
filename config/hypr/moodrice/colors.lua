-- Noctalia's colours, or fixed ones until it has generated noctalia.lua.
local fallback = {
    primary = "rgb(89b4fa)",
    surface = "rgb(1e1e2e)",
    on_surface = "rgb(cdd6f4)",
    secondary = "rgb(f5c2e7)",
    on_secondary = "rgb(1e1e2e)",
    error = "rgb(f38ba8)",
    on_error = "rgb(1e1e2e)",
}

if package.searchpath("noctalia", package.path) then
    local ok, noctalia = pcall(require, "noctalia")
    if ok and type(noctalia) == "table" and noctalia.colors then
        return noctalia.colors
    end
end

return fallback
