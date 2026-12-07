-- Per-workspace Quickshell dock (~/.config/quickshell/dock, qs-dock.service).
-- Loaded from hypr-user.lua via pcall(dofile, ...). Started by ~/.local/bin/caelestia-dock.
hl.layer_rule({
    name         = "caelestia-dock",
    match        = { namespace = "^caelestia-dock$" },
    blur         = true,
    ignore_alpha = 0.3,
})
