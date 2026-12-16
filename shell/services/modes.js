.pragma library

// Modos de uso: expresiones Lua para Hyprland (vía `hyprctl eval`) y comandos asociados.
// Devuelven datos puros para poder probarlos sin Hyprland.

var LUA_GAME = 'hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, shadow = { enabled = false } }, general = { gaps_in = 0, gaps_out = 0 } })';
var LUA_GLASS_OFF = 'if hl.plugin.hyprglass then hl.plugin.hyprglass.config({ enabled = false }) end';
var LUA_GLASS_ON = 'if hl.plugin.hyprglass then hl.plugin.hyprglass.config({ enabled = true }) end';
var LUA_PRESENTATION = 'hl.config({ animations = { enabled = false } })';

function plan(mode) {
    switch (mode) {
    case "game":
        return {
            lua: [LUA_GAME, LUA_GLASS_OFF],
            power: "performance",
            dnd: true,
            inhibitIdle: true,
            hideWidgets: true
        };
    case "presentation":
        return {
            lua: [LUA_PRESENTATION],
            power: null,
            dnd: true,
            inhibitIdle: true,
            hideWidgets: true
        };
    default:
        return { lua: [LUA_GLASS_ON], reload: true, power: "restore", dnd: "restore", inhibitIdle: false, hideWidgets: false };
    }
}

function valid(mode) { return mode === "off" || mode === "game" || mode === "presentation"; }
