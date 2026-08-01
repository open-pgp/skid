--[[
    VECTOR // FALLEN — full custom-GUI build
    Custom drawn menu (no menu.* tabs). INSERT toggles the menu.
]]

----------------------------------------------------------------
-- CONSTANTS
----------------------------------------------------------------

local VK = {
    LMB = 0x01, RMB = 0x02, MMB = 0x04,
    SHIFT = 0x10, CTRL = 0x11, ALT = 0x12, SPACE = 0x20,
    ESC = 0x1B, ENTER = 0x0D, BACK = 0x08, DEL = 0x2E, INSERT = 0x2D, TAB = 0x09,
    UP = 0x26, DOWN = 0x28, LEFT = 0x25, RIGHT = 0x27,
    PGUP = 0x21, PGDN = 0x22,
    F1 = 0x70, F2 = 0x71, F3 = 0x72, F4 = 0x73, F5 = 0x74,
}
for i = 0, 9 do VK["N" .. i] = 0x30 + i end
for i = 1, 26 do VK[string.char(64 + i)] = 0x40 + i end

local VK_LABELS = {
    [0x01] = "M1", [0x02] = "M2", [0x04] = "M3",
    [0x08] = "BS", [0x09] = "TAB", [0x0D] = "ENT", [0x10] = "SHF", [0x11] = "CTL",
    [0x12] = "ALT", [0x1B] = "ESC", [0x20] = "SPC", [0x2D] = "INS", [0x2E] = "DEL",
    [0x21] = "PGU", [0x22] = "PGD", [0x25] = "LFT", [0x26] = "UP", [0x27] = "RGT", [0x28] = "DWN",
}
for i = 0, 9 do VK_LABELS[0x30 + i] = tostring(i) end
for i = 1, 26 do VK_LABELS[0x40 + i] = string.char(64 + i) end
for i = 1, 12 do VK_LABELS[0x6F + i] = "F" .. i end

local function vk_label(vk)
    vk = tonumber(vk) or 0
    if vk <= 0 then return "none" end
    return VK_LABELS[vk] or string.format("%02X", vk)
end

local function clamp(v, a, b)
    if v < a then return a end
    if v > b then return b end
    return v
end

local function lerp(a, b, t) return a + (b - a) * t end

local function dist3(dx, dy, dz) return math.sqrt(dx * dx + dy * dy + dz * dz) end

local function vec_xyz(v)
    if not v then return nil end
    local x = v.X or v.x
    local y = v.Y or v.y
    local z = v.Z or v.z
    return x, y, z
end

----------------------------------------------------------------
-- STATE STORE (S)
----------------------------------------------------------------

local S = {}
S.values = {}
S.colors = {}
S.keys = {}
S.visible = {}

function S.define(id, default)
    if S.values[id] == nil then S.values[id] = default end
end

function S.get(id, default)
    local v = S.values[id]
    if v == nil then return default end
    return v
end

function S.set(id, value) S.values[id] = value end

function S.toggle(id)
    local v = not S.get(id, false)
    S.set(id, v)
    return v
end

function S.define_color(id, default)
    if S.colors[id] == nil then S.colors[id] = default end
end

function S.get_color(id, default)
    return S.colors[id] or default or { 1, 1, 1, 1 }
end

function S.set_color(id, c) S.colors[id] = c end

function S.get_key(id) return tonumber(S.keys[id]) or 0 end
function S.set_key(id, vk) S.keys[id] = tonumber(vk) or 0 end

function S.set_visible(id, v) S.visible[id] = v end
function S.is_visible(id)
    local v = S.visible[id]
    if v == nil then return true end
    return v
end

----------------------------------------------------------------
-- INPUT WRAPPER (I)
----------------------------------------------------------------

local I = { mx = 0, my = 0, lmb = false, rmb = false, lmb_click = false, rmb_click = false, lmb_release = false }
local _prev_lmb, _prev_rmb = false, false

function I.begin_frame()
    local mx, my = 0, 0
    if input and input.GetMousePosition then
        mx, my = input.GetMousePosition()
    end
    I.mx = tonumber(mx) or 0
    I.my = tonumber(my) or 0

    I.lmb = input and input.IsKeyDown and input.IsKeyDown(VK.LMB) or false
    I.rmb = input and input.IsKeyDown and input.IsKeyDown(VK.RMB) or false
    I.lmb_click = I.lmb and not _prev_lmb
    I.rmb_click = I.rmb and not _prev_rmb
    I.lmb_release = (not I.lmb) and _prev_lmb
    _prev_lmb = I.lmb
    _prev_rmb = I.rmb
end

function I.key_down(vk)
    if not input or not input.IsKeyDown or vk == 0 then return false end
    return input.IsKeyDown(vk)
end

local _key_prev = {}
function I.key_pressed(vk)
    local down = I.key_down(vk)
    local was = _key_prev[vk] == true
    _key_prev[vk] = down
    return down and not was
end

function I.hover(x, y, w, h)
    return I.mx >= x and I.my >= y and I.mx <= x + w and I.my <= y + h
end

function I.clicked(x, y, w, h)
    return I.lmb_click and I.hover(x, y, w, h)
end

function I.rclicked(x, y, w, h)
    return I.rmb_click and I.hover(x, y, w, h)
end

----------------------------------------------------------------
-- THEME (T)
----------------------------------------------------------------

local T = {
    BG = { 0.06, 0.06, 0.08, 0.95 },
    HEADER = { 0.09, 0.09, 0.12, 1 },
    PANEL = { 0.10, 0.10, 0.13, 0.92 },
    BORDER = { 1, 1, 1, 0.08 },
    ACCENT = { 0.15, 0.65, 1, 1 },
    TEXT = { 1, 1, 1, 0.95 },
    TEXT_DIM = { 0.7, 0.72, 0.78, 0.85 },
    CHECK_ON = { 0.15, 0.65, 1, 1 },
    CHECK_OFF = { 0.25, 0.25, 0.3, 1 },
    SLIDER_BG = { 0.2, 0.2, 0.25, 1 },
    SLIDER_FILL = { 0.15, 0.65, 1, 1 },
    BUTTON = { 0.16, 0.16, 0.2, 1 },
    BUTTON_HOVER = { 0.22, 0.22, 0.28, 1 },

    ROW_H = 22,
    SLIDER_H = 34,
    COMBO_H = 34,
    MULTI_LABEL_H = 18,
    MULTI_OPT_H = 16,
    COLOR_H = 32,
    BUTTON_H = 26,
    INPUT_H = 34,
    LABEL_H = 16,
    SEP_H = 8,
    GROUP_HEADER_H = 20,
    GROUP_PAD = 6,
    GAP = 3,
}

----------------------------------------------------------------
-- SCREEN
----------------------------------------------------------------

local function screen_size()
    if draw and draw.GetScreenSize then return draw.GetScreenSize() end
    return 1920, 1080
end

----------------------------------------------------------------
-- WIDGETS (W)
----------------------------------------------------------------
-- Fixed-height, popup-free widgets: combos step in place, multi-selects are
-- inline checkbox rows, colors are 4 inline RGBA mini-sliders. This keeps
-- every item's height static and layout a single top-to-bottom pass.

local W = {}
W.active_slider = nil
W.listening_key = nil

local function fit(text, maxw, size)
    text = tostring(text or "")
    if not draw or not draw.GetTextSize then return text end
    local tw = select(1, draw.GetTextSize(text, size))
    if tw <= maxw then return text end
    while #text > 0 and select(1, draw.GetTextSize(text .. "..", size)) > maxw do
        text = text:sub(1, -2)
    end
    return text .. ".."
end

function W.checkbox(x, y, w, id, label, default, color_default)
    S.define(id, default == true)
    local on = S.get(id, false)
    local h = T.ROW_H
    local box = 14
    local by = y + (h - box) * 0.5

    draw.RectFilled(x, by, box, box, T.CHECK_OFF, 2)
    if on then
        draw.RectFilled(x + 2, by + 2, box - 4, box - 4, T.CHECK_ON, 1)
    end
    draw.Rect(x, by, box, box, T.BORDER, 2)
    draw.Text(x + box + 8, y + 4, fit(label, w - box - 30, 13), on and T.TEXT or T.TEXT_DIM, 13)

    local has_color = color_default ~= nil
    if has_color then
        S.define_color(id, color_default)
        local c = S.get_color(id, color_default)
        local cx = x + w - 16
        draw.RectFilled(cx, by, 12, 12, c, 2)
        draw.Rect(cx, by, 12, 12, T.BORDER, 2)
    end

    if I.clicked(x, y, w, h) then
        S.toggle(id)
    end
    return h
end

function W.slider_int(x, y, w, id, label, minv, maxv, default)
    return W._slider(x, y, w, id, label, minv, maxv, default, false, "%d")
end

function W.slider_float(x, y, w, id, label, minv, maxv, default, fmt)
    return W._slider(x, y, w, id, label, minv, maxv, default, true, fmt or "%.2f")
end

function W._slider(x, y, w, id, label, minv, maxv, default, is_float, fmt)
    S.define(id, default)
    local val = tonumber(S.get(id, default)) or default
    local h = T.SLIDER_H

    local shown = string.format(fmt, val)
    draw.Text(x, y + 1, fit(label, w - 60, 12), T.TEXT_DIM, 12)
    local tw = select(1, draw.GetTextSize(shown, 12))
    draw.Text(x + w - tw, y + 1, shown, T.TEXT, 12)

    local sx, sy, sw, sh = x, y + 16, w, 10
    draw.RectFilled(sx, sy, sw, sh, T.SLIDER_BG, 3)
    local t = 0
    if maxv > minv then t = clamp((val - minv) / (maxv - minv), 0, 1) end
    if t > 0 then draw.RectFilled(sx, sy, math.max(2, sw * t), sh, T.SLIDER_FILL, 3) end
    draw.Rect(sx, sy, sw, sh, T.BORDER, 3)

    local hot = I.hover(sx, sy - 4, sw, sh + 8)
    if (I.lmb_click and hot) or (I.lmb and W.active_slider == id) then
        W.active_slider = id
        local nt = clamp((I.mx - sx) / sw, 0, 1)
        local nv = minv + (maxv - minv) * nt
        if not is_float then nv = math.floor(nv + 0.5) end
        S.set(id, nv)
    elseif W.active_slider == id and not I.lmb then
        W.active_slider = nil
    end
    return h
end

function W.combo(x, y, w, id, label, options, default_idx)
    S.define(id, default_idx or 0)
    local idx = tonumber(S.get(id, default_idx or 0)) or 0
    local h = T.COMBO_H
    draw.Text(x, y + 1, fit(label, w - 8, 12), T.TEXT_DIM, 12)

    local bx, by, bw, bh = x, y + 16, w, 16
    draw.RectFilled(bx, by, bw, bh, T.BUTTON, 3)
    draw.Rect(bx, by, bw, bh, T.BORDER, 3)
    local cur = options[idx + 1] or options[1] or "-"
    draw.Text(bx + 6, by + 2, fit(cur, bw - 40, 12), T.TEXT, 12)
    draw.Text(bx + bw - 14, by + 2, "<>", T.TEXT_DIM, 12)

    if I.clicked(bx, by, bw, bh) then
        idx = (idx + 1) % #options
        S.set(id, idx)
    elseif I.rclicked(bx, by, bw, bh) then
        idx = (idx - 1) % #options
        S.set(id, idx)
    end
    return h
end

function W.multi(x, y, w, id, label, options, defaults)
    local def = {}
    for i = 1, #options do def[i] = defaults and defaults[i] == true end
    S.define(id, def)
    local vals = S.get(id, def)
    if type(vals) ~= "table" then vals = def; S.set(id, vals) end

    draw.Text(x, y + 1, fit(label, w - 8, 12), T.TEXT_DIM, 12)
    local ry = y + T.MULTI_LABEL_H
    for i, opt in ipairs(options) do
        local on = vals[i] == true
        local box = 11
        draw.RectFilled(x + 6, ry + 2, box, box, T.CHECK_OFF, 2)
        if on then draw.RectFilled(x + 8, ry + 4, box - 4, box - 4, T.CHECK_ON, 1) end
        draw.Rect(x + 6, ry + 2, box, box, T.BORDER, 2)
        draw.Text(x + 6 + box + 6, ry + 1, fit(opt, w - box - 20, 11), on and T.TEXT or T.TEXT_DIM, 11)
        if I.clicked(x, ry, w, T.MULTI_OPT_H) then
            vals[i] = not on
            S.set(id, vals)
        end
        ry = ry + T.MULTI_OPT_H
    end
    return T.MULTI_LABEL_H + #options * T.MULTI_OPT_H
end

function W.multi_height(n) return T.MULTI_LABEL_H + n * T.MULTI_OPT_H end

function W.color(x, y, w, id, label, default)
    S.define_color(id, default)
    local c = S.get_color(id, default)
    local h = T.COLOR_H
    draw.Text(x, y + 1, fit(label, w - 8, 12), T.TEXT_DIM, 12)

    local names = { "R", "G", "B", "A" }
    local seg = (w - 4) / 4
    for i = 1, 4 do
        local sx = x + (i - 1) * seg
        local sw = seg - 4
        local sy = y + 16
        local val = c[i] or (i == 4 and 1 or 0)
        draw.RectFilled(sx, sy, sw, 10, T.SLIDER_BG, 2)
        draw.RectFilled(sx, sy, math.max(2, sw * clamp(val, 0, 1)), 10, { c[1], c[2], c[3], 1 }, 2)
        draw.Rect(sx, sy, sw, 10, T.BORDER, 2)
        draw.Text(sx, sy - 10, names[i], T.TEXT_DIM, 9)

        local hot = I.hover(sx, sy - 3, sw, 16)
        local slider_id = id .. "_c" .. i
        if (I.lmb_click and hot) or (I.lmb and W.active_slider == slider_id) then
            W.active_slider = slider_id
            c[i] = clamp((I.mx - sx) / sw, 0, 1)
            S.set_color(id, c)
        elseif W.active_slider == slider_id and not I.lmb then
            W.active_slider = nil
        end
    end
    return h
end

function W.button(x, y, w, label, callback)
    local h = T.BUTTON_H
    local hot = I.hover(x, y, w, h)
    draw.RectFilled(x, y, w, h, hot and T.BUTTON_HOVER or T.BUTTON, 3)
    draw.Rect(x, y, w, h, T.BORDER, 3)
    local tw = select(1, draw.GetTextSize(label, 12))
    draw.Text(x + (w - tw) * 0.5, y + 6, label, T.TEXT, 12)
    if I.clicked(x, y, w, h) then
        if callback then callback() end
    end
    return h
end

-- Feature keybind: checkbox (enable) + key chip (left click = listen) +
-- mode chip cycled by right-click on the key chip: Always / Hold / Toggle.
function W.keybind(x, y, w, id, label, default_on, default_vk)
    S.define(id, default_on == true)
    S.define(id .. "_mode", 2)
    if default_vk and default_vk ~= 0 and S.get_key(id) == 0 then
        S.set_key(id, default_vk)
    end

    local h = T.ROW_H
    local chip_w = 74
    W.checkbox(x, y, w - chip_w - 4, id, label, default_on)

    local kx = x + w - chip_w
    local ky = y + 2
    local listening = W.listening_key == id
    local mode = S.get(id .. "_mode", 2)
    local mode_name = ({ "ALW", "HLD", "TGL" })[mode + 1]
    local vk = S.get_key(id)
    local chip_text = (listening and "..." or vk_label(vk)) .. " " .. mode_name

    draw.RectFilled(kx, ky, chip_w, 16, listening and T.ACCENT or T.BUTTON, 3)
    draw.Rect(kx, ky, chip_w, 16, T.BORDER, 3)
    draw.Text(kx + 4, ky + 2, chip_text, T.TEXT, 10)

    if I.clicked(kx, ky, chip_w, 16) then
        W.listening_key = listening and nil or id
    elseif I.rclicked(kx, ky, chip_w, 16) then
        S.set(id .. "_mode", (mode + 1) % 3)
    end
    return h
end

function W.input(x, y, w, id, label, default)
    S.define(id, default or "")
    local val = tostring(S.get(id, default or ""))
    local h = T.INPUT_H
    draw.Text(x, y + 1, fit(label, w - 8, 12), T.TEXT_DIM, 12)

    local bx, by, bw, bh = x, y + 16, w, 16
    local focused = W.active_input == id
    draw.RectFilled(bx, by, bw, bh, T.BUTTON, 3)
    draw.Rect(bx, by, bw, bh, focused and T.ACCENT or T.BORDER, 3)
    local shown = val == "" and "click to edit" or val
    draw.Text(bx + 5, by + 2, fit(shown, bw - 10, 11), val == "" and T.TEXT_DIM or T.TEXT, 11)

    if I.clicked(bx, by, bw, bh) then
        W.active_input = id
        W.listening_key = nil
    end
    return h
end

function W.label(x, y, w, text)
    draw.Text(x, y + 1, fit(text, w, 12), T.TEXT_DIM, 12)
    return T.LABEL_H
end

function W.separator(x, y, w)
    draw.Line(x, y + T.SEP_H * 0.5, x + w, y + T.SEP_H * 0.5, T.BORDER, 1)
    return T.SEP_H
end

local INPUT_VKS = {}
for i = 0x30, 0x39 do INPUT_VKS[#INPUT_VKS + 1] = i end
for i = 0x41, 0x5A do INPUT_VKS[#INPUT_VKS + 1] = i end
INPUT_VKS[#INPUT_VKS + 1] = VK.SPACE

local function vk_to_char(vk)
    if vk >= 0x41 and vk <= 0x5A then
        return I.key_down(VK.SHIFT) and string.char(vk) or string.char(vk + 32)
    end
    if vk >= 0x30 and vk <= 0x39 then return string.char(vk) end
    if vk == VK.SPACE then return " " end
    return nil
end

function W.tick_text_input()
    if not W.active_input then return end
    if I.key_pressed(VK.ENTER) or I.key_pressed(VK.ESC) then
        W.active_input = nil
        return
    end
    if I.key_pressed(VK.BACK) then
        local v = tostring(S.get(W.active_input, ""))
        if #v > 0 then S.set(W.active_input, v:sub(1, -2)) end
        return
    end
    for _, vk in ipairs(INPUT_VKS) do
        if I.key_pressed(vk) then
            local ch = vk_to_char(vk)
            if ch then
                local v = tostring(S.get(W.active_input, ""))
                S.set(W.active_input, v .. ch)
            end
            return
        end
    end
    if I.lmb_click then
        W.active_input = nil
    end
end

local LISTEN_VKS = {}
for i = 0x01, 0x04 do if i ~= 0x03 then LISTEN_VKS[#LISTEN_VKS + 1] = i end end
for i = 0x08, 0x28 do LISTEN_VKS[#LISTEN_VKS + 1] = i end
for i = 0x30, 0x5A do LISTEN_VKS[#LISTEN_VKS + 1] = i end
for i = 0x70, 0x7B do LISTEN_VKS[#LISTEN_VKS + 1] = i end

function W.tick_key_listen()
    if not W.listening_key then return end
    if I.key_pressed(VK.ESC) then
        W.listening_key = nil
        return
    end
    for _, vk in ipairs(LISTEN_VKS) do
        if vk ~= VK.INSERT and I.key_pressed(vk) then
            S.set_key(W.listening_key, vk)
            W.listening_key = nil
            return
        end
    end
end

----------------------------------------------------------------
-- GAME / TARGETING HELPERS (G)
----------------------------------------------------------------

local G = {}

function G.is_player_visible(p)
    if not raycast or not raycast.IsPlayerVisible then return true end
    if not p.Character then return false end
    local ok, vis = pcall(raycast.IsPlayerVisible, p.Character)
    if ok then return vis end
    return true
end

-- allow_team=false filters out same-team players (only when both have a team).
function G.get_targets(allow_team)
    local lp = entity.GetLocalPlayer()
    if not lp then return {} end
    local out = {}
    for _, p in ipairs(entity.GetPlayers()) do
        if not p.IsLocal and p.IsAlive then
            local same_team = lp.HasTeam and p.HasTeam and p.Team == lp.Team
            if allow_team or not same_team then
                table.insert(out, p)
            end
        end
    end
    return out
end

function G.w2s(x, y, z)
    if draw and draw.WorldToScreen then
        return draw.WorldToScreen(x, y, z)
    end
    return 0, 0, false
end

function G.select_target(mode, fov, allow_team, visible_only, cx, cy)
    local best, best_score = nil, nil
    for _, p in ipairs(G.get_targets(allow_team)) do
        local bx, by, vis = p:GetBoneScreen("Head")
        if vis then
            local dx, dy = bx - cx, by - cy
            local screen_dist = math.sqrt(dx * dx + dy * dy)
            if screen_dist <= fov and (not visible_only or G.is_player_visible(p)) then
                local score
                if mode == 1 then
                    score = p:DistanceTo()
                elseif mode == 2 then
                    score = p.Health
                else
                    score = screen_dist
                end
                if best == nil or score < best_score then
                    best, best_score = p, score
                end
            end
        end
    end
    return best
end

function G.aim_point(p, bone_choice)
    if bone_choice == 1 then return p.Position end
    return p.HeadPosition or p.Position
end

function G.safe_call(fn, ...)
    local ok, r = pcall(fn, ...)
    if ok then return r end
    return nil
end

-- Finds a representative Part for an arbitrary workspace instance: Main,
-- HumanoidRootPart, first Part/MeshPart child, or the instance itself.
function G.find_main_part(inst)
    if not inst then return nil end
    local ok, pos = pcall(function() return inst.Position end)
    if ok and pos then return inst end

    local main = G.safe_call(function() return inst:FindFirstChild("Main") end)
    if main then return main end

    local hrp = G.safe_call(function() return inst:FindFirstChild("HumanoidRootPart") end)
    if hrp then return hrp end

    local part = G.safe_call(function() return inst:FindFirstChildOfClass("Part") end)
    if part then return part end

    local mesh = G.safe_call(function() return inst:FindFirstChildOfClass("MeshPart") end)
    if mesh then return mesh end

    return nil
end

function G.get_position(inst)
    local part = G.find_main_part(inst)
    if not part then return nil end
    local ok, pos = pcall(function() return part.Position end)
    if ok then return pos end
    return nil
end

-- Recursively scans a folder for children whose Name is a key in `names`
-- (or, if names is nil, every child counts). Descends into non-matching
-- containers up to `depth` levels.
function G.resolve_folder(path_parts)
    local ok, node = pcall(function() return game.Workspace end)
    if not ok or not node then return nil end
    for _, part_name in ipairs(path_parts) do
        if not node then return nil end
        node = G.safe_call(function() return node:FindFirstChild(part_name) end)
    end
    return node
end

function G.walk_folder(node, names, color, depth, out)
    if not node or depth < 0 then return end
    local ok, children = pcall(function() return node:GetChildren() end)
    if not ok or not children then return end
    for _, child in ipairs(children) do
        if names == nil then
            table.insert(out, { inst = child, label = child.Name, color = color })
        else
            local entry = names[child.Name]
            if entry then
                table.insert(out, { inst = child, label = entry.label, color = entry.color or color })
            elseif depth > 0 then
                G.walk_folder(child, names, color, depth - 1, out)
            end
        end
    end
end

function G.scan_category(cat)
    local out = {}
    for _, path_parts in ipairs(cat.paths) do
        local root = G.resolve_folder(path_parts)
        if root then
            G.walk_folder(root, cat.names, cat.color, cat.depth or 1, out)
        end
    end
    return out
end

-- mode: 0 Always (checkbox only), 1 Hold (key held), 2 Toggle (checkbox flipped by key edge)
function G.is_active(id)
    local mode = S.get(id .. "_mode", 2)
    local checked = S.get(id, false)
    if mode == 0 then return checked end
    local vk = S.get_key(id)
    if vk == 0 then return checked end
    if mode == 1 then return I.key_down(vk) end
    return checked
end

----------------------------------------------------------------
-- MENU CATALOG
----------------------------------------------------------------
-- Declarative tab/group/item data. BUTTON_ACTIONS[id] is filled in by each
-- feature module once it defines the callback the button should run.

local BUTTON_ACTIONS = {}
local ALL_KEYBIND_IDS = {}

local function item_height(item)
    local t = item.type
    if t == "checkbox" or t == "keybind" then return T.ROW_H end
    if t == "slider_int" or t == "slider_float" then return T.SLIDER_H end
    if t == "combo" then return T.COMBO_H end
    if t == "multi" then return W.multi_height(#item.options) end
    if t == "color" then return T.COLOR_H end
    if t == "button" then return T.BUTTON_H end
    if t == "input" then return T.INPUT_H end
    if t == "label" then return T.LABEL_H end
    if t == "separator" then return T.SEP_H end
    return T.ROW_H
end

local function item_visible(item)
    if item.gate and not G.is_active(item.gate) then return false end
    return true
end

local function draw_item(item, x, y, w)
    local t = item.type
    if t == "checkbox" then
        W.checkbox(x, y, w, item.id, item.label, item.default, item.color)
    elseif t == "keybind" then
        W.keybind(x, y, w, item.id, item.label, item.default, item.vk)
    elseif t == "slider_int" then
        W.slider_int(x, y, w, item.id, item.label, item.min, item.max, item.default)
    elseif t == "slider_float" then
        W.slider_float(x, y, w, item.id, item.label, item.min, item.max, item.default, item.fmt)
    elseif t == "combo" then
        W.combo(x, y, w, item.id, item.label, item.options, item.default)
    elseif t == "multi" then
        W.multi(x, y, w, item.id, item.label, item.options, item.defaults)
    elseif t == "color" then
        W.color(x, y, w, item.id, item.label, item.default)
    elseif t == "button" then
        W.button(x, y, w, item.label, BUTTON_ACTIONS[item.id])
    elseif t == "input" then
        W.input(x, y, w, item.id, item.label, item.default)
    elseif t == "label" then
        W.label(x, y, w, item.text)
    elseif t == "separator" then
        W.separator(x, y, w)
    end
end

local function group_content_height(group)
    local h = 0
    local n = 0
    for _, item in ipairs(group.items) do
        if item_visible(item) then
            h = h + item_height(item) + T.GAP
            n = n + 1
        end
    end
    return h, n
end

local CATALOG = {}

local function register_catalog(tabs)
    CATALOG = tabs
    for _, tab in ipairs(CATALOG) do
        for _, col in ipairs({ tab.left or {}, tab.right or {} }) do
            for _, group in ipairs(col) do
                for _, item in ipairs(group.items) do
                    if item.type == "keybind" then
                        table.insert(ALL_KEYBIND_IDS, item.id)
                        S.define(item.id, item.default == true)
                        S.define(item.id .. "_mode", item.mode == nil and 2 or item.mode)
                        if item.vk and item.vk ~= 0 and S.get_key(item.id) == 0 then
                            S.set_key(item.id, item.vk)
                        end
                    end
                end
            end
        end
    end
end

local _kb_last_down = {}
local function process_global_keybinds()
    for _, id in ipairs(ALL_KEYBIND_IDS) do
        local mode = S.get(id .. "_mode", 2)
        local vk = S.get_key(id)
        if mode == 2 and vk ~= 0 then
            local down = I.key_down(vk)
            if down and not _kb_last_down[id] then
                S.toggle(id)
            end
            _kb_last_down[id] = down
        end
    end
end

----------------------------------------------------------------
-- MENU LAYOUT ENGINE
----------------------------------------------------------------

local MENU = { open = true, tab = 1, win_w = 780, win_h = 520 }
local SCROLL = { left = 0, right = 0 }
local _dragging = false
local _drag_off_x, _drag_off_y = 0, 0

S.define("ui_win_x", 0)
S.define("ui_win_y", 0)

local function ensure_win_pos()
    if S.get("ui_win_x", 0) == 0 and S.get("ui_win_y", 0) == 0 then
        local sw, sh = screen_size()
        S.set("ui_win_x", math.floor((sw - MENU.win_w) * 0.5))
        S.set("ui_win_y", math.floor((sh - MENU.win_h) * 0.35))
    end
end

local function column_total_height(groups)
    local total = 0
    for _, group in ipairs(groups) do
        local ch = group_content_height(group)
        total = total + T.GROUP_HEADER_H + T.GROUP_PAD * 2 + ch + T.GROUP_PAD
    end
    return total
end

local function draw_column(groups, x, y, w, h, scroll_key)
    local total = column_total_height(groups)
    local max_scroll = math.max(0, total - h)
    SCROLL[scroll_key] = clamp(SCROLL[scroll_key], 0, max_scroll)

    if I.hover(x, y, w, h) then
        if I.my < y + 24 then
            SCROLL[scroll_key] = clamp(SCROLL[scroll_key] - 6, 0, max_scroll)
        elseif I.my > y + h - 24 then
            SCROLL[scroll_key] = clamp(SCROLL[scroll_key] + 6, 0, max_scroll)
        end
        if I.key_pressed(VK.PGUP) then SCROLL[scroll_key] = clamp(SCROLL[scroll_key] - 90, 0, max_scroll) end
        if I.key_pressed(VK.PGDN) then SCROLL[scroll_key] = clamp(SCROLL[scroll_key] + 90, 0, max_scroll) end
    end

    local cursor_y = y - SCROLL[scroll_key]
    for _, group in ipairs(groups) do
        local ch = group_content_height(group)
        local gh = T.GROUP_HEADER_H + T.GROUP_PAD * 2 + ch
        if cursor_y + gh > y and cursor_y < y + h then
            draw.RectFilled(x, math.max(cursor_y, y), w, math.min(gh, y + h - math.max(cursor_y, y)), T.PANEL, 4)
            if cursor_y >= y - 2 and cursor_y < y + h then
                draw.Text(x + 8, cursor_y + 3, group.title, T.TEXT, 13)
            end
            local iy = cursor_y + T.GROUP_HEADER_H + T.GROUP_PAD
            for _, item in ipairs(group.items) do
                if item_visible(item) then
                    local ih = item_height(item)
                    if iy + ih > y and iy < y + h then
                        draw_item(item, x + 8, iy, w - 16)
                    end
                    iy = iy + ih + T.GAP
                end
            end
        end
        cursor_y = cursor_y + gh + T.GROUP_PAD
    end

    if max_scroll > 0 then
        local track_h = h - 8
        local thumb_h = math.max(20, track_h * (h / total))
        local thumb_y = y + 4 + (track_h - thumb_h) * (SCROLL[scroll_key] / max_scroll)
        draw.RectFilled(x + w - 4, y + 4, 3, track_h, T.SLIDER_BG, 2)
        draw.RectFilled(x + w - 4, thumb_y, 3, thumb_h, T.ACCENT, 2)
    end
end

local TAB_NAMES = { "Combat", "Visuals", "World", "Radar", "Movement", "Guns", "Misc" }

local function draw_menu()
    if I.key_pressed(VK.INSERT) and not W.listening_key and not W.active_input then
        MENU.open = not MENU.open
    end
    if not MENU.open then return end
    ensure_win_pos()

    local x, y = S.get("ui_win_x", 0), S.get("ui_win_y", 0)
    local w, h = MENU.win_w, MENU.win_h

    draw.RectFilled(x, y, w, h, T.BG, 6)
    draw.Rect(x, y, w, h, T.BORDER, 6)

    local title_h = 30
    draw.RectFilled(x, y, w, title_h, T.HEADER, 6)
    draw.Text(x + 10, y + 8, "VECTOR // FALLEN", T.TEXT, 14)
    local hint = "INSERT to hide"
    local hw = select(1, draw.GetTextSize(hint, 11))
    draw.Text(x + w - hw - 10, y + 10, hint, T.TEXT_DIM, 11)

    if I.lmb_click and I.hover(x, y, w, title_h) and not W.listening_key then
        _dragging = true
        _drag_off_x = I.mx - x
        _drag_off_y = I.my - y
    end
    if _dragging then
        if I.lmb then
            S.set("ui_win_x", I.mx - _drag_off_x)
            S.set("ui_win_y", I.my - _drag_off_y)
        else
            _dragging = false
        end
    end

    local tab_y = y + title_h + 2
    local tab_h = 26
    local tab_w = math.floor((w - 8) / #TAB_NAMES)
    for i, name in ipairs(TAB_NAMES) do
        local tx = x + 4 + (i - 1) * tab_w
        local active = MENU.tab == i
        draw.RectFilled(tx, tab_y, tab_w - 2, tab_h, active and T.ACCENT or T.BUTTON, 3)
        local tw = select(1, draw.GetTextSize(name, 12))
        draw.Text(tx + (tab_w - 2 - tw) * 0.5, tab_y + 6, name, T.TEXT, 12)
        if I.clicked(tx, tab_y, tab_w - 2, tab_h) then
            MENU.tab = i
            SCROLL.left, SCROLL.right = 0, 0
        end
    end

    local body_y = tab_y + tab_h + 6
    local body_h = h - (body_y - y) - 8
    local col_w = math.floor((w - 24) * 0.5)

    local tab = CATALOG[MENU.tab]
    if tab then
        draw_column(tab.left or {}, x + 8, body_y, col_w, body_h, "left")
        draw_column(tab.right or {}, x + 16 + col_w, body_y, col_w, body_h, "right")
    end
end

----------------------------------------------------------------
-- FEATURE: COMBAT (Silent Aim, Ragebot, Camera Aimbot, Triggerbot, Camlock)
----------------------------------------------------------------

local Combat = {}
local _silent_hooked = false
local _fire_was_down = false
local _shot_allowed = true
local _last_rage_fire = 0
local _last_trigger = 0
local _camlock_active = false

local function combat_update_silent()
    local active = G.is_active("silent_enabled")
    if not active then
        if _silent_hooked then raycast.ClearSilentTarget() end
        return
    end
    local lp = entity.GetLocalPlayer()
    if not lp then return end

    local sw, sh = screen_size()
    local cx, cy = sw / 2, sh / 2
    local target = G.select_target(
        S.get("silent_target_mode", 0), S.get("silent_fov", 150),
        S.get("silent_teammates", false), S.get("silent_visible_only", true), cx, cy
    )
    if not target then
        if _silent_hooked then raycast.ClearSilentTarget() end
        return
    end

    if not _silent_hooked then
        _silent_hooked = raycast.EnableSilentHook()
    end
    if not _silent_hooked then return end

    local firing = I.key_down(VK.LMB)
    if firing and not _fire_was_down then
        local hc = S.get("silent_hitchance", 100)
        _shot_allowed = hc >= 100 or math.random(1, 100) <= hc
    elseif not firing then
        _shot_allowed = true
    end
    _fire_was_down = firing
    if not _shot_allowed then
        raycast.ClearSilentTarget()
        return
    end

    local origin = lp.HeadPosition or lp.Position
    local dest = G.aim_point(target, S.get("silent_bone", 0))
    if not origin or not dest then return end
    if S.get("silent_predict", false) and target.Velocity then
        dest = dest + target.Velocity * S.get("silent_predict_amt", 0.15)
    end
    raycast.SetSilentTarget(origin, dest - origin)
end

local function combat_update_rage()
    if not G.is_active("rage_enabled") then return end
    local lp = entity.GetLocalPlayer()
    if not lp then return end

    local sw, sh = screen_size()
    local target = G.select_target(
        S.get("rage_target_mode", 1), 999999,
        S.get("rage_teammates", false), S.get("rage_visible_only", false), sw / 2, sh / 2
    )
    if not target then return end

    if not _silent_hooked then _silent_hooked = raycast.EnableSilentHook() end
    if not _silent_hooked then return end

    local origin = lp.HeadPosition or lp.Position
    local dest = G.aim_point(target, S.get("rage_bone", 0))
    if not origin or not dest then return end
    if target:DistanceTo(origin) > S.get("rage_max_dist", 500) then return end

    raycast.SetSilentTarget(origin, dest - origin)
    if S.get("rage_autofire", true) then
        local now = utility.GetTime()
        if now - _last_rage_fire >= (S.get("rage_fire_delay", 80) / 1000) then
            _last_rage_fire = now
            utility.MouseClick("left")
        end
    end
end

local function combat_update_aim()
    if not G.is_active("aim_enabled") then return end
    local sw, sh = screen_size()
    local target = G.select_target(
        S.get("aim_target_mode", 0), S.get("aim_fov", 120),
        S.get("aim_teammates", false), S.get("aim_visible_only", true), sw / 2, sh / 2
    )
    if not target then return end
    local dest = G.aim_point(target, S.get("aim_bone", 0))
    if dest then
        camera.LookAt(dest.X or dest.x, dest.Y or dest.y, dest.Z or dest.z, S.get("aim_smooth", 8))
    end
end

local function combat_update_trigger()
    if not G.is_active("trigger_enabled") then return end
    local sw, sh = screen_size()
    local cx, cy = sw / 2, sh / 2
    local radius = S.get("trigger_radius", 8)
    local visible_only = S.get("trigger_visible_only", true)
    for _, p in ipairs(G.get_targets(false)) do
        local bx, by, vis = p:GetBoneScreen("Head")
        if vis then
            local dx, dy = bx - cx, by - cy
            if math.sqrt(dx * dx + dy * dy) <= radius and (not visible_only or G.is_player_visible(p)) then
                local now = utility.GetTime()
                if now - _last_trigger >= S.get("trigger_delay", 0.05) then
                    _last_trigger = now
                    utility.MouseClick("left")
                end
                return
            end
        end
    end
end

local function combat_update_camlock()
    local active = G.is_active("camlock_enabled")
    if not active then
        if _camlock_active then
            camera.StopTracking()
            _camlock_active = false
        end
        return
    end
    if _camlock_active then return end

    local sw, sh = screen_size()
    local target = G.select_target(0, 99999, false, false, sw / 2, sh / 2)
    if not target or not target.Character then return end
    local hrp = target.Character:FindFirstChild("HumanoidRootPart")
    local hum = target.Character:FindFirstChildOfClass("Humanoid")
    if hrp and hum then
        local key = S.get_key("camlock_enabled")
        camera.TrackTarget(hrp, hum, key ~= 0 and key or VK.MMB, S.get("camlock_max_dist", 500))
        _camlock_active = true
    end
end

function Combat.update(dt)
    combat_update_silent()
    combat_update_rage()
    combat_update_aim()
    combat_update_trigger()
    combat_update_camlock()
end

function Combat.draw()
    local sw, sh = screen_size()
    local cx, cy = sw / 2, sh / 2
    if G.is_active("silent_enabled") and S.get("silent_draw_fov", false) then
        draw.Circle(cx, cy, S.get("silent_fov", 150), S.get_color("silent_draw_fov", { 1, 1, 1, 0.35 }), 48, 1)
    end
    if G.is_active("aim_enabled") and S.get("aim_draw_fov", false) then
        draw.Circle(cx, cy, S.get("aim_fov", 120), S.get_color("aim_draw_fov", { 0.2, 1, 0.45, 0.35 }), 48, 1)
    end
end

local COMBAT_TAB = {
    left = {
        {
            title = "Silent Aim",
            items = {
                { type = "keybind", id = "silent_enabled", label = "Enable Silent Aim", default = false, vk = 0 },
                { type = "combo", id = "silent_target_mode", label = "Priority", options = { "Crosshair", "Distance", "Health" }, default = 0 },
                { type = "combo", id = "silent_bone", label = "Aim Point", options = { "Head", "Body" }, default = 0 },
                { type = "slider_int", id = "silent_fov", label = "FOV", min = 1, max = 999, default = 150 },
                { type = "checkbox", id = "silent_visible_only", label = "Visible Only", default = true },
                { type = "checkbox", id = "silent_teammates", label = "Target Teammates", default = false },
                { type = "slider_int", id = "silent_hitchance", label = "Hit Chance %", min = 1, max = 100, default = 100 },
                { type = "checkbox", id = "silent_draw_fov", label = "Draw FOV", default = true, color = { 1, 1, 1, 0.35 } },
                { type = "checkbox", id = "silent_predict", label = "Velocity Prediction", default = false },
                { type = "slider_float", id = "silent_predict_amt", label = "Prediction", min = 0, max = 1, default = 0.15 },
            },
        },
        {
            title = "Ragebot",
            items = {
                { type = "keybind", id = "rage_enabled", label = "Enable Ragebot", default = false, vk = 0 },
                { type = "combo", id = "rage_target_mode", label = "Priority", options = { "Crosshair", "Distance", "Health" }, default = 1 },
                { type = "combo", id = "rage_bone", label = "Aim Point", options = { "Head", "Body" }, default = 0 },
                { type = "slider_int", id = "rage_max_dist", label = "Max Distance", min = 50, max = 3000, default = 500 },
                { type = "checkbox", id = "rage_visible_only", label = "Visible Only", default = false },
                { type = "checkbox", id = "rage_teammates", label = "Target Teammates", default = false },
                { type = "checkbox", id = "rage_autofire", label = "Autofire", default = true },
                { type = "slider_int", id = "rage_fire_delay", label = "Fire Delay (ms)", min = 20, max = 500, default = 80 },
            },
        },
    },
    right = {
        {
            title = "Camera Aimbot",
            items = {
                { type = "keybind", id = "aim_enabled", label = "Enable Aimbot", default = false, vk = VK.RMB, mode = 1 },
                { type = "combo", id = "aim_target_mode", label = "Priority", options = { "Crosshair", "Distance", "Health" }, default = 0 },
                { type = "combo", id = "aim_bone", label = "Aim Point", options = { "Head", "Body" }, default = 0 },
                { type = "slider_int", id = "aim_fov", label = "FOV", min = 1, max = 999, default = 120 },
                { type = "slider_float", id = "aim_smooth", label = "Smoothness", min = 1, max = 30, default = 8, fmt = "%.0f" },
                { type = "checkbox", id = "aim_visible_only", label = "Visible Only", default = true },
                { type = "checkbox", id = "aim_teammates", label = "Target Teammates", default = false },
                { type = "checkbox", id = "aim_draw_fov", label = "Draw FOV", default = true, color = { 0.2, 1, 0.45, 0.35 } },
            },
        },
        {
            title = "Triggerbot",
            items = {
                { type = "keybind", id = "trigger_enabled", label = "Enable Triggerbot", default = false, vk = 0 },
                { type = "slider_int", id = "trigger_radius", label = "Radius (px)", min = 1, max = 60, default = 8 },
                { type = "slider_float", id = "trigger_delay", label = "Delay (s)", min = 0, max = 1, default = 0.05 },
                { type = "checkbox", id = "trigger_visible_only", label = "Visible Only", default = true },
            },
        },
        {
            title = "Camlock",
            items = {
                { type = "keybind", id = "camlock_enabled", label = "Enable Camlock", default = false, vk = VK.MMB, mode = 1 },
                { type = "slider_int", id = "camlock_max_dist", label = "Max Distance", min = 50, max = 3000, default = 500 },
            },
        },
    },
}

----------------------------------------------------------------
-- FEATURE: VISUALS (Player ESP, Chams, Crosshair)
----------------------------------------------------------------

local Visuals = {}

local SKELETON_LINKS = {
    { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}

local CHAM_PART_CLASSES = {
    Part = true, MeshPart = true, WedgePart = true,
    CornerWedgePart = true, TrussPart = true, UnionOperation = true,
}
local _chams_applied = {}

local function draw_skeleton(p, color)
    local bones = p:GetBonesScreen()
    if not bones then return end
    for _, link in ipairs(SKELETON_LINKS) do
        local a, b = bones[link[1]], bones[link[2]]
        if a and b then
            draw.Line(a[1], a[2], b[1], b[2], color, 1.0)
        end
    end
end

local function esp_color_for(p, base)
    if S.get("esp_visible_color", true) then
        if G.is_player_visible(p) then
            return S.get_color("esp_visible_c", { 0, 1, 0, 1 })
        end
        return S.get_color("esp_hidden_c", { 1, 0, 0, 1 })
    end
    return base
end

function Visuals.draw_esp()
    if not G.is_active("esp_enabled") then return end
    local show_team = S.get("esp_teammates", false)
    local max_dist = S.get("esp_max_dist", 5000)
    local box_color = S.get_color("esp_box_color", { 1, 1, 1, 1 })

    for _, p in ipairs(G.get_targets(show_team)) do
        local dist = p:DistanceTo()
        if dist <= max_dist then
            local b = p:GetBounds()
            if b and b.valid then
                if S.get("esp_box", true) then
                    local color = esp_color_for(p, box_color)
                    if S.get("esp_box_style", 0) == 0 then
                        draw.CornerBox(b.x, b.y, b.w, b.h, color)
                    else
                        draw.Box(b.x, b.y, b.w, b.h, color)
                    end
                end
                if S.get("esp_skeleton", false) then
                    draw_skeleton(p, S.get_color("esp_skeleton_color", { 1, 1, 0, 1 }))
                end
                if S.get("esp_health", true) then
                    draw.HealthBar(b.x - 6, b.y, b.h, p.Health, p.MaxHealth)
                end

                local above_y = b.y
                if S.get("esp_name", true) then
                    local tw, th = draw.GetTextSize(p.Name, 13)
                    above_y = above_y - th - 2
                    draw.Text(b.x + b.w / 2 - tw / 2, above_y, p.Name, { 1, 1, 1, 1 }, 13)
                end

                local below_y = b.y + b.h + 2
                if S.get("esp_distance", true) then
                    local text = string.format("%d studs", dist)
                    local tw, th = draw.GetTextSize(text, 12)
                    draw.Text(b.x + b.w / 2 - tw / 2, below_y, text, { 1, 1, 1, 1 }, 12)
                    below_y = below_y + th + 2
                end
                if S.get("esp_weapon", false) and p.ToolName and p.ToolName ~= "" then
                    local tw = select(1, draw.GetTextSize(p.ToolName, 12))
                    draw.Text(b.x + b.w / 2 - tw / 2, below_y, p.ToolName, { 1, 0.8, 0.2, 1 }, 12)
                end
            end
        end
    end
end

function Visuals.draw_chams()
    if not S.get("chams_enabled", false) or S.get("chams_method", 0) ~= 0 then return end
    local color = S.get_color("chams_color", { 1, 0, 0, 0.6 })
    local style = S.get("chams_style", 0)
    for _, p in ipairs(G.get_targets(S.get("chams_teammates", false))) do
        if S.get("chams_gradient", false) then
            draw.ChamsPlayer(p, color, S.get_color("chams_color2", { 0, 0, 1, 1 }), style)
        else
            draw.ChamsPlayer(p, color, style)
        end
    end
end

local function apply_native_chams(p)
    local char = p.Character
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if CHAM_PART_CLASSES[part.ClassName] and not _chams_applied[part.Address] then
            if exploits.ApplyChamsToInstance(part) then
                _chams_applied[part.Address] = true
            end
        end
    end
end

local function native_chams_tick()
    if not S.get("chams_enabled", false) or S.get("chams_method", 0) ~= 1 then return end
    exploits.SetChamsMode(S.get("chams_style", 0))
    for _, p in ipairs(G.get_targets(S.get("chams_teammates", false))) do
        apply_native_chams(p)
    end
end
thread.Create(native_chams_tick, 500)

local _chams_was_enabled = false
local function tick_chams_revert()
    local on = S.get("chams_enabled", false)
    if _chams_was_enabled and not on then
        exploits.RevertChams()
        _chams_applied = {}
    end
    _chams_was_enabled = on
end

function Visuals.draw_crosshair()
    if not S.get("crosshair_enabled", false) then return end
    local sw, sh = screen_size()
    local cx, cy = sw / 2, sh / 2
    local size = S.get("crosshair_size", 10)
    local thick = S.get("crosshair_thickness", 2)
    local color = S.get_color("crosshair_color", { 0, 1, 0, 1 })
    local style = S.get("crosshair_style", 0)

    if style == 1 then
        draw.Circle(cx, cy, size, color, 24, thick)
    elseif style == 2 then
        draw.CircleFilled(cx, cy, math.max(1, size * 0.3), color, 12)
    elseif style == 3 then
        draw.Line(cx - size, cy, cx + size, cy, color, thick)
        draw.Line(cx, cy - size, cx, cy + size, color, thick)
    else
        local gap = math.max(2, size * 0.3)
        draw.Line(cx - size, cy, cx - gap, cy, color, thick)
        draw.Line(cx + gap, cy, cx + size, cy, color, thick)
        draw.Line(cx, cy - size, cx, cy - gap, color, thick)
        draw.Line(cx, cy + gap, cx, cy + size, color, thick)
    end
end

function Visuals.update(dt)
    tick_chams_revert()
end

function Visuals.draw()
    Visuals.draw_chams()
    Visuals.draw_esp()
    Visuals.draw_crosshair()
end

BUTTON_ACTIONS["chams_revert_btn"] = function()
    exploits.RevertChams()
    _chams_applied = {}
    notify.Success("Chams reverted")
end

local VISUALS_TAB = {
    left = {
        {
            title = "Player ESP",
            items = {
                { type = "keybind", id = "esp_enabled", label = "Enable ESP", default = true, vk = VK.F2 },
                { type = "checkbox", id = "esp_box", label = "Boxes", default = true },
                { type = "combo", id = "esp_box_style", label = "Box Style", options = { "Corner", "Full" }, default = 0 },
                { type = "color", id = "esp_box_color", label = "Box Color", default = { 1, 1, 1, 1 } },
                { type = "checkbox", id = "esp_visible_color", label = "Color By Visibility", default = true },
                { type = "color", id = "esp_visible_c", label = "Visible Color", default = { 0, 1, 0, 1 } },
                { type = "color", id = "esp_hidden_c", label = "Hidden Color", default = { 1, 0, 0, 1 } },
                { type = "checkbox", id = "esp_skeleton", label = "Skeleton", default = false },
                { type = "color", id = "esp_skeleton_color", label = "Skeleton Color", default = { 1, 1, 0, 1 } },
                { type = "checkbox", id = "esp_health", label = "Health Bar", default = true },
                { type = "checkbox", id = "esp_name", label = "Name", default = true },
                { type = "checkbox", id = "esp_distance", label = "Distance", default = true },
                { type = "checkbox", id = "esp_weapon", label = "Weapon", default = false },
                { type = "checkbox", id = "esp_teammates", label = "Show Teammates", default = false },
                { type = "slider_int", id = "esp_max_dist", label = "Max Distance", min = 100, max = 20000, default = 5000 },
            },
        },
    },
    right = {
        {
            title = "Chams",
            items = {
                { type = "checkbox", id = "chams_enabled", label = "Enable Chams", default = false },
                { type = "combo", id = "chams_method", label = "Method", options = { "Draw", "Native (GPU)" }, default = 0 },
                { type = "combo", id = "chams_style", label = "Style", options = { "Filled", "Outline", "Glow" }, default = 0 },
                { type = "color", id = "chams_color", label = "Primary Color", default = { 1, 0, 0, 0.6 } },
                { type = "checkbox", id = "chams_gradient", label = "Gradient", default = false },
                { type = "color", id = "chams_color2", label = "Secondary Color", default = { 0, 0, 1, 1 } },
                { type = "checkbox", id = "chams_teammates", label = "Show Teammates", default = false },
                { type = "button", id = "chams_revert_btn", label = "Revert Native Chams" },
            },
        },
        {
            title = "Crosshair",
            items = {
                { type = "checkbox", id = "crosshair_enabled", label = "Custom Crosshair", default = false },
                { type = "combo", id = "crosshair_style", label = "Style", options = { "Cross", "Circle", "Dot", "Plus" }, default = 0 },
                { type = "slider_int", id = "crosshair_size", label = "Size", min = 1, max = 40, default = 10 },
                { type = "slider_int", id = "crosshair_thickness", label = "Thickness", min = 1, max = 8, default = 2 },
                { type = "color", id = "crosshair_color", label = "Color", default = { 0, 1, 0, 1 } },
            },
        },
    },
}

----------------------------------------------------------------
-- FEATURE: WORLD ESP (Resources, Loot, Base, NPCs)
-- Folder / instance names sourced from a verified working Fallen script.
----------------------------------------------------------------

local World = {}

local NODE_NAMES = {
    Stone_Node = { label = "Stone Node", color = { 0.6, 0.6, 0.6, 1 } },
    Metal_Node = { label = "Metal Node", color = { 0.75, 0.55, 0.35, 1 } },
    Phosphate_Node = { label = "Phosphate Node", color = { 0.3, 0.85, 0.3, 1 } },
}
local PLANT_NAMES = {
    ["Corn Plant"] = { label = "Corn Plant", color = { 1, 0.9, 0.3, 1 } },
    ["Tomato Plant"] = { label = "Tomato Plant", color = { 1, 0.4, 0.3, 1 } },
    ["Pumpkin Plant"] = { label = "Pumpkin Plant", color = { 1, 0.5, 0.1, 1 } },
    ["Lemon Plant"] = { label = "Lemon Plant", color = { 1, 0.95, 0.2, 1 } },
    ["Raspberry Plant"] = { label = "Raspberry Plant", color = { 0.9, 0.2, 0.4, 1 } },
    ["Blueberry Plant"] = { label = "Blueberry Plant", color = { 0.3, 0.4, 0.9, 1 } },
    ["Wool Plant"] = { label = "Wool Plant", color = { 0.85, 0.85, 0.9, 1 } },
}
local ANIMAL_NAMES = {
    Deer = { label = "Deer", color = { 0.6, 0.4, 0.2, 1 } },
    ["Wild Boar"] = { label = "Wild Boar", color = { 0.4, 0.3, 0.2, 1 } },
    Boar = { label = "Boar", color = { 0.4, 0.3, 0.2, 1 } },
    Wolf = { label = "Wolf", color = { 0.5, 0.5, 0.5, 1 } },
}
local CRATE_NAMES = {
    ["Wooden Crate"] = { label = "Wooden Crate", color = { 0.6, 0.4, 0.2, 1 } },
    ["Locked Wooden Crate"] = { label = "Locked Wooden Crate", color = { 0.6, 0.4, 0.2, 1 } },
    ["Locked Metal Crate"] = { label = "Locked Metal Crate", color = { 0.5, 0.5, 0.6, 1 } },
    ["Locked Steel Crate"] = { label = "Locked Steel Crate", color = { 0.7, 0.7, 0.8, 1 } },
    ["Food Crate"] = { label = "Food Crate", color = { 0.2, 0.8, 0.2, 1 } },
    ["Timed Crate"] = { label = "Timed Crate", color = { 1, 0.5, 0, 1 } },
    ["Care Package"] = { label = "Care Package", color = { 1, 0.2, 0.2, 1 } },
    ["Body Bag"] = { label = "Body Bag", color = { 0.3, 0.3, 0.3, 1 } },
    Sleeper = { label = "Sleeper", color = { 0.8, 0.4, 0.8, 1 } },
    ["Trash Can"] = { label = "Trash Can", color = { 0.45, 0.45, 0.45, 1 } },
    ["Oil Barrel"] = { label = "Oil Barrel", color = { 0.2, 0.2, 0.2, 1 } },
}
local BASE_NAMES = {
    ["Base Cabinet"] = { label = "Base Cabinet", color = { 1, 0.8, 0, 1 } },
    ["Storage Cabinet"] = { label = "Storage Cabinet", color = { 0.6, 0.4, 0.2, 1 } },
    ["Small Storage Box"] = { label = "Small Storage Box", color = { 0.55, 0.35, 0.15, 1 } },
    ["Large Storage Box"] = { label = "Large Storage Box", color = { 0.45, 0.3, 0.12, 1 } },
    ["Wooden Door"] = { label = "Wooden Door", color = { 0.5, 0.3, 0.1, 1 } },
    ["Wooden Double Door"] = { label = "Wooden Double Door", color = { 0.55, 0.32, 0.12, 1 } },
    ["Metal Door"] = { label = "Metal Door", color = { 0.5, 0.5, 0.6, 1 } },
    ["Metal Double Door"] = { label = "Metal Double Door", color = { 0.52, 0.52, 0.58, 1 } },
    ["Steel Door"] = { label = "Steel Door", color = { 0.65, 0.65, 0.72, 1 } },
    ["Steel Double Door"] = { label = "Steel Double Door", color = { 0.62, 0.62, 0.7, 1 } },
    ["Garage Door"] = { label = "Garage Door", color = { 0.4, 0.4, 0.42, 1 } },
    ["Trap Door"] = { label = "Trap Door", color = { 0.48, 0.38, 0.22, 1 } },
    ["Sleeping Bag"] = { label = "Sleeping Bag", color = { 0.8, 0.2, 0.2, 1 } },
    ["Auto Turret"] = { label = "Auto Turret", color = { 1, 0.2, 0.2, 1 } },
    ["Shotgun Turret"] = { label = "Shotgun Turret", color = { 1, 0.35, 0.2, 1 } },
    ["Small Battery"] = { label = "Small Battery", color = { 0.2, 0.75, 0.35, 1 } },
    ["Medium Battery"] = { label = "Medium Battery", color = { 0.15, 0.65, 0.3, 1 } },
    ["Large Battery"] = { label = "Large Battery", color = { 0.1, 0.55, 0.25, 1 } },
    ["Solar Panel"] = { label = "Solar Panel", color = { 0.2, 0.4, 0.85, 1 } },
    Windmill = { label = "Windmill", color = { 0.75, 0.85, 0.95, 1 } },
}
local NPC_COLORS = {
    Soldier = { 1, 0.3, 0.3, 1 }, Bruno = { 1, 0.5, 0.1, 1 },
    Boris = { 1, 0.5, 0.1, 1 }, Brutus = { 1, 0.5, 0.1, 1 },
    AttackHeli = { 0.85, 0.2, 0.25, 1 },
}

local NODE_CAT = { paths = { { "Nodes" } }, names = NODE_NAMES, depth = 1 }
local PLANT_CAT = { paths = { { "Plants" } }, names = PLANT_NAMES, depth = 1 }
local ANIMAL_CAT = { paths = { { "Animals" } }, names = ANIMAL_NAMES, depth = 1 }
local DROPS_CAT = { paths = { { "Drops" } }, names = nil, color = { 1, 0.85, 0.2, 1 }, depth = 1 }
local CRATE_CAT = { paths = { { "Military" }, { "Vegetation" }, { "Bases", "Loners" } }, names = CRATE_NAMES, depth = 3 }
local BASE_CAT = { paths = { { "Bases" } }, names = BASE_NAMES, depth = 3 }

local CACHE = { nodes = {}, plants = {}, animals = {}, drops = {}, crates = {}, base = {}, npcs = {} }

local function scan_npcs()
    local out = {}
    local roots = {}
    local mil = G.resolve_folder({ "Military" })
    local evs = G.resolve_folder({ "Events" })
    if mil then table.insert(roots, mil) end
    if evs then table.insert(roots, evs) end

    local function walk(node, depth)
        if not node or depth < 0 then return end
        local ok, children = pcall(function() return node:GetChildren() end)
        if not ok or not children then return end
        for _, child in ipairs(children) do
            if NPC_COLORS[child.Name] then
                local hum = G.safe_call(function() return child:FindFirstChildOfClass("Humanoid") end)
                if hum and hum.Health and hum.Health > 0 then
                    table.insert(out, { inst = child, label = child.Name, color = NPC_COLORS[child.Name], hum = hum })
                end
            else
                walk(child, depth - 1)
            end
        end
    end
    for _, r in ipairs(roots) do walk(r, 3) end
    return out
end

thread.Create(function() if S.get("world_nodes", false) then CACHE.nodes = G.scan_category(NODE_CAT) end end, 1500)
thread.Create(function() if S.get("world_plants", false) then CACHE.plants = G.scan_category(PLANT_CAT) end end, 1500)
thread.Create(function() if S.get("world_animals", false) then CACHE.animals = G.scan_category(ANIMAL_CAT) end end, 1500)
thread.Create(function() if S.get("loot_drops", false) then CACHE.drops = G.scan_category(DROPS_CAT) end end, 2000)
thread.Create(function() if S.get("loot_crates", false) then CACHE.crates = G.scan_category(CRATE_CAT) end end, 3000)
thread.Create(function() if S.get("base_enabled", false) then CACHE.base = G.scan_category(BASE_CAT) end end, 3000)
thread.Create(function() if S.get("npc_enabled", false) then CACHE.npcs = scan_npcs() end end, 1500)

local function draw_category_list(list, max_dist, show_name, show_dist)
    local lp = entity.GetLocalPlayer()
    local lpos = lp and lp.Position
    for _, entry in ipairs(list) do
        local ok, valid = pcall(function() return utility.IsValid(entry.inst) end)
        if ok and valid then
            local pos = G.get_position(entry.inst)
            if pos then
                local px, py, pz = vec_xyz(pos)
                local dist = 0
                local skip = false
                if lpos then
                    local lx, ly, lz = vec_xyz(lpos)
                    dist = dist3(px - lx, py - ly, pz - lz)
                    if dist > max_dist then skip = true end
                end
                if not skip then
                    local sx, sy, vis = G.w2s(px, py + 1, pz)
                    if vis then
                        local label = show_name and entry.label or ""
                        if show_dist then
                            label = label ~= "" and (label .. string.format(" [%dm]", math.floor(dist)))
                                or string.format("%dm", math.floor(dist))
                        end
                        if label ~= "" then
                            local tw = select(1, draw.GetTextSize(label, 12))
                            draw.Text(sx - tw / 2, sy, label, entry.color or { 1, 1, 1, 1 }, 12)
                        end
                        draw.CircleFilled(sx, sy + 12, 3, entry.color or { 1, 1, 1, 1 }, 8)
                    end
                end
            end
        end
    end
end

function World.draw()
    local show_name = S.get("world_show_name", true)
    local show_dist = S.get("world_show_dist", true)
    local max_dist = S.get("world_max_dist", 5000)

    if S.get("world_nodes", false) then draw_category_list(CACHE.nodes, max_dist, show_name, show_dist) end
    if S.get("world_plants", false) then draw_category_list(CACHE.plants, max_dist, show_name, show_dist) end
    if S.get("world_animals", false) then draw_category_list(CACHE.animals, max_dist, show_name, show_dist) end

    local loot_max = S.get("loot_max_dist", 3000)
    local loot_name = S.get("loot_show_name", true)
    if S.get("loot_drops", false) then draw_category_list(CACHE.drops, loot_max, loot_name, true) end
    if S.get("loot_crates", false) then draw_category_list(CACHE.crates, loot_max, loot_name, true) end

    if S.get("base_enabled", false) then
        draw_category_list(CACHE.base, S.get("base_max_dist", 1500), S.get("base_show_name", true), false)
    end

    if S.get("npc_enabled", false) then
        local npc_max = S.get("npc_max_dist", 5000)
        local npc_health = S.get("npc_health", true)
        local npc_name = S.get("npc_show_name", true)
        local lp = entity.GetLocalPlayer()
        local lpos = lp and lp.Position
        for _, entry in ipairs(CACHE.npcs) do
            local ok, valid = pcall(function() return utility.IsValid(entry.inst) end)
            if ok and valid and entry.hum and entry.hum.Health and entry.hum.Health > 0 then
                local pos = G.get_position(entry.inst)
                if pos then
                    local px, py, pz = vec_xyz(pos)
                    local dist = 0
                    if lpos then
                        local lx, ly, lz = vec_xyz(lpos)
                        dist = dist3(px - lx, py - ly, pz - lz)
                    end
                    if dist <= npc_max then
                        local sx, sy, vis = G.w2s(px, py + 2, pz)
                        if vis then
                            if npc_name then
                                local label = entry.label .. string.format(" [%dm]", math.floor(dist))
                                local tw = select(1, draw.GetTextSize(label, 12))
                                draw.Text(sx - tw / 2, sy - 14, label, entry.color, 12)
                            end
                            if npc_health then
                                draw.HealthBar(sx - 16, sy, 30, entry.hum.Health, entry.hum.MaxHealth or entry.hum.Health)
                            end
                            draw.CircleFilled(sx, sy, 4, entry.color, 10)
                        end
                    end
                end
            end
        end
    end
end

function World.update(dt) end

local WORLD_TAB = {
    left = {
        {
            title = "Resources",
            items = {
                { type = "checkbox", id = "world_nodes", label = "Ore Nodes", default = false },
                { type = "checkbox", id = "world_plants", label = "Plants", default = false },
                { type = "checkbox", id = "world_animals", label = "Animals", default = false },
                { type = "checkbox", id = "world_show_name", label = "Show Name", default = true },
                { type = "checkbox", id = "world_show_dist", label = "Show Distance", default = true },
                { type = "slider_int", id = "world_max_dist", label = "Max Distance", min = 100, max = 20000, default = 5000 },
            },
        },
        {
            title = "Loot",
            items = {
                { type = "checkbox", id = "loot_drops", label = "Dropped Items", default = false },
                { type = "checkbox", id = "loot_crates", label = "Crates / Sleepers", default = false },
                { type = "checkbox", id = "loot_show_name", label = "Show Name", default = true },
                { type = "slider_int", id = "loot_max_dist", label = "Max Distance", min = 100, max = 10000, default = 3000 },
            },
        },
    },
    right = {
        {
            title = "Base",
            items = {
                { type = "checkbox", id = "base_enabled", label = "Base ESP", default = false },
                { type = "checkbox", id = "base_show_name", label = "Show Name", default = true },
                { type = "slider_int", id = "base_max_dist", label = "Max Distance", min = 100, max = 5000, default = 1500 },
            },
        },
        {
            title = "NPCs",
            items = {
                { type = "checkbox", id = "npc_enabled", label = "NPC ESP", default = false },
                { type = "checkbox", id = "npc_show_name", label = "Show Name", default = true },
                { type = "checkbox", id = "npc_health", label = "Health Bar", default = true },
                { type = "slider_int", id = "npc_max_dist", label = "Max Distance", min = 100, max = 20000, default = 5000 },
            },
        },
    },
}

----------------------------------------------------------------
-- FEATURE: RADAR (Tactical Minimap + Waypoints)
----------------------------------------------------------------

local Radar = {}
local WAYPOINTS = {}

local function get_camera_yaw()
    if not camera or not camera.GetLookVector then return 0 end
    local look = camera.GetLookVector()
    if not look then return 0 end
    local lx, lz = look.X or look.x or 0, look.Z or look.z or 0
    if math.abs(lx) < 1e-5 and math.abs(lz) < 1e-5 then return 0 end
    return math.atan2(lx, lz)
end

local function world_to_map(wx, wz, vx, vz, cx, cy, zoom, yaw)
    local dx, dz = wx - vx, wz - vz
    local fx, fz = math.sin(yaw), math.cos(yaw)
    local rx, rz = -math.cos(yaw), math.sin(yaw)
    local fwd = dx * fx + dz * fz
    local right = dx * rx + dz * rz
    return cx + right * zoom, cy - fwd * zoom
end

function Radar.draw_map()
    if not S.get("map_enabled", false) then return end
    local sw, sh = screen_size()
    local size = S.get("map_size", 220)
    local x, y = sw - size - 16, 16
    local cx, cy = x + size / 2, y + size / 2
    local radius = size / 2 - 10
    local zoom = S.get("map_zoom", 1.0)

    draw.RectFilled(x, y, size, size, { 0.05, 0.05, 0.07, 0.85 }, 6)
    draw.Rect(x, y, size, size, T.BORDER, 6)
    draw.Circle(cx, cy, radius, { 0.2, 0.6, 1, 0.4 }, 32, 1)

    local lp = entity.GetLocalPlayer()
    if not lp or not lp.Position then return end
    local vx, vy, vz = vec_xyz(lp.Position)
    local yaw = get_camera_yaw()

    local function blip(wx, wz, color, r)
        local mx, my = world_to_map(wx, wz, vx, vz, cx, cy, zoom, yaw)
        local dx, dy = mx - cx, my - cy
        local d = math.sqrt(dx * dx + dy * dy)
        if d > radius and d > 0 then
            local s = radius / d
            mx, my = cx + dx * s, cy + dy * s
        end
        draw.CircleFilled(mx, my, r or 3, color, 8)
    end

    if S.get("map_show_players", true) then
        for _, p in ipairs(G.get_targets(false)) do
            if p.Position then
                local px, _, pz = vec_xyz(p.Position)
                blip(px, pz, { 1, 0.25, 0.25, 1 }, 3)
            end
        end
    end
    if S.get("map_show_npcs", false) then
        for _, entry in ipairs(CACHE.npcs) do
            local pos = G.get_position(entry.inst)
            if pos then
                local px, _, pz = vec_xyz(pos)
                blip(px, pz, entry.color, 3)
            end
        end
    end
    if S.get("map_show_loot", false) then
        for _, entry in ipairs(CACHE.drops) do
            local pos = G.get_position(entry.inst)
            if pos then local px, _, pz = vec_xyz(pos); blip(px, pz, { 1, 0.85, 0.2, 1 }, 2) end
        end
        for _, entry in ipairs(CACHE.crates) do
            local pos = G.get_position(entry.inst)
            if pos then local px, _, pz = vec_xyz(pos); blip(px, pz, entry.color, 2) end
        end
    end
    if S.get("map_show_world", false) then
        for _, entry in ipairs(CACHE.nodes) do
            local pos = G.get_position(entry.inst)
            if pos then local px, _, pz = vec_xyz(pos); blip(px, pz, entry.color, 2) end
        end
    end
    if S.get("map_show_base", false) then
        for _, entry in ipairs(CACHE.base) do
            local pos = G.get_position(entry.inst)
            if pos then local px, _, pz = vec_xyz(pos); blip(px, pz, entry.color, 2) end
        end
    end
    if S.get("map_show_waypoints", true) then
        for _, wp in pairs(WAYPOINTS) do
            if wp then blip(wp.pos.x, wp.pos.z, { 0.2, 1, 0.8, 1 }, 4) end
        end
    end

    draw.CircleFilled(cx, cy, 4, { 1, 1, 1, 1 }, 10)
end

function Radar.draw_waypoints()
    if not S.get("wp_enabled", false) then return end
    local lp = entity.GetLocalPlayer()
    local lpos = lp and lp.Position
    for _, wp in pairs(WAYPOINTS) do
        if wp then
            local sx, sy, vis = G.w2s(wp.pos.x, wp.pos.y + 3, wp.pos.z)
            if vis then
                local label = wp.name
                if S.get("wp_show_dist", true) and lpos then
                    local lx, ly, lz = vec_xyz(lpos)
                    local d = dist3(wp.pos.x - lx, wp.pos.y - ly, wp.pos.z - lz)
                    label = label .. string.format(" [%dm]", math.floor(d))
                end
                local tw = select(1, draw.GetTextSize(label, 13))
                draw.Text(sx - tw / 2, sy, label, { 0.2, 1, 0.8, 1 }, 13)
                draw.CircleFilled(sx, sy + 16, 4, { 0.2, 1, 0.8, 1 }, 10)
            end
        end
    end
end

function Radar.update(dt) end

function Radar.draw()
    Radar.draw_map()
    Radar.draw_waypoints()
end

BUTTON_ACTIONS["wp_set"] = function()
    local slot = S.get("wp_slot", 1)
    local lp = entity.GetLocalPlayer()
    if lp and lp.Position then
        local x, y, z = vec_xyz(lp.Position)
        WAYPOINTS[slot] = { name = "Waypoint " .. slot, pos = { x = x, y = y, z = z } }
        notify.Success("Waypoint " .. slot .. " set")
    end
end
BUTTON_ACTIONS["wp_clear"] = function()
    WAYPOINTS[S.get("wp_slot", 1)] = nil
end
BUTTON_ACTIONS["wp_clear_all"] = function()
    for k in pairs(WAYPOINTS) do WAYPOINTS[k] = nil end
    notify.Warning("Waypoints cleared")
end

local RADAR_TAB = {
    left = {
        {
            title = "Tactical Map",
            items = {
                { type = "checkbox", id = "map_enabled", label = "Enable Radar", default = false },
                { type = "checkbox", id = "map_show_players", label = "Show Players", default = true },
                { type = "checkbox", id = "map_show_npcs", label = "Show NPCs", default = false },
                { type = "checkbox", id = "map_show_loot", label = "Show Loot", default = false },
                { type = "checkbox", id = "map_show_world", label = "Show Resources", default = false },
                { type = "checkbox", id = "map_show_base", label = "Show Base", default = false },
                { type = "checkbox", id = "map_show_waypoints", label = "Show Waypoints", default = true },
                { type = "slider_int", id = "map_size", label = "Radar Size", min = 140, max = 400, default = 220 },
                { type = "slider_float", id = "map_zoom", label = "Zoom", min = 0.2, max = 3, default = 1.0 },
            },
        },
    },
    right = {
        {
            title = "Waypoints",
            items = {
                { type = "checkbox", id = "wp_enabled", label = "Enable Waypoints", default = false },
                { type = "checkbox", id = "wp_show_dist", label = "Show Distance", default = true },
                { type = "slider_int", id = "wp_slot", label = "Active Slot", min = 1, max = 5, default = 1 },
                { type = "button", id = "wp_set", label = "Set Active Waypoint" },
                { type = "button", id = "wp_clear", label = "Clear Active Waypoint" },
                { type = "button", id = "wp_clear_all", label = "Clear All Waypoints" },
            },
        },
    },
}

----------------------------------------------------------------
-- FEATURE: MOVEMENT (Fly, Slowfall, Fake Duck, Desync)
----------------------------------------------------------------

local Movement = {}
local _desync_was_active = false

local function fly_tick()
    if not G.is_active("fly_enabled") then return end
    local lp = entity.GetLocalPlayer()
    if not lp then return end
    local look = camera.GetLookVector()
    if not look then return end
    local lx, lz = look.X or look.x or 0, look.Z or look.z or 0
    local flen = math.sqrt(lx * lx + lz * lz)
    local fx, fz = 0, 1
    if flen > 0.001 then fx, fz = lx / flen, lz / flen end
    local rx, rz = fz, -fx

    local mx, mz, my = 0, 0, 0
    if I.key_down(VK.W) then mx = mx + fx; mz = mz + fz end
    if I.key_down(VK.S) then mx = mx - fx; mz = mz - fz end
    if I.key_down(VK.A) then mx = mx - rx; mz = mz - rz end
    if I.key_down(VK.D) then mx = mx + rx; mz = mz + rz end
    if I.key_down(VK.SPACE) then my = my + 1 end
    if I.key_down(VK.CTRL) then my = my - 1 end

    local mag = math.sqrt(mx * mx + mz * mz)
    if mag > 0.001 then mx, mz = mx / mag, mz / mag end
    local speed = S.get("fly_speed", 60)
    lp.Velocity = Vector3.New(mx * speed, my * speed, mz * speed)
end

local function slowfall_tick()
    if not G.is_active("slowfall_enabled") then return end
    local lp = entity.GetLocalPlayer()
    if not lp or not lp.Velocity then return end
    local cap = -(1 + S.get("slowfall_strength", 10) * 0.2)
    local vx, vy, vz = vec_xyz(lp.Velocity)
    if vy and vy < cap then
        lp.Velocity = Vector3.New(vx, cap, vz)
    end
end

local function duck_tick()
    if not G.is_active("duck_enabled") then return end
    local lp = entity.GetLocalPlayer()
    if not lp then return end
    lp.HipHeight = S.get("duck_height", 0.1)
end

local function desync_tick()
    if not fflag then return end
    local active = G.is_active("desync_enabled")
    if active then
        fflag.SetValue("S2PhysicsSenderRate", 0)
        fflag.SetValue("PhysicsSenderMaxBandwidthBps", 0)
        fflag.SetValue("DataSenderRate", 60)
    elseif _desync_was_active then
        fflag.ResetValue("S2PhysicsSenderRate")
        fflag.ResetValue("PhysicsSenderMaxBandwidthBps")
        fflag.ResetValue("DataSenderRate")
    end
    _desync_was_active = active
end

function Movement.update(dt)
    fly_tick()
    slowfall_tick()
    duck_tick()
    desync_tick()
end

function Movement.draw()
    local sw, sh = screen_size()
    local y = sh - 90
    local labels = {}
    if G.is_active("fly_enabled") then table.insert(labels, "FLY") end
    if G.is_active("slowfall_enabled") then table.insert(labels, "SLOWFALL") end
    if G.is_active("duck_enabled") then table.insert(labels, "DUCK") end
    if G.is_active("desync_enabled") then table.insert(labels, "DESYNC") end
    for i, l in ipairs(labels) do
        draw.Text(20, y - (i - 1) * 16, l, { 0.2, 1, 0.6, 1 }, 13)
    end
end

local MOVEMENT_TAB = {
    left = {
        {
            title = "Fly",
            items = {
                { type = "keybind", id = "fly_enabled", label = "Enable Fly", default = false, vk = 0 },
                { type = "slider_int", id = "fly_speed", label = "Fly Speed", min = 10, max = 300, default = 60 },
                { type = "label", text = "WASD + Space/Ctrl to steer while held." },
            },
        },
        {
            title = "Slowfall",
            items = {
                { type = "keybind", id = "slowfall_enabled", label = "Enable Slowfall", default = false, vk = 0 },
                { type = "slider_int", id = "slowfall_strength", label = "Strength", min = 1, max = 50, default = 10 },
            },
        },
    },
    right = {
        {
            title = "Fake Duck",
            items = {
                { type = "keybind", id = "duck_enabled", label = "Enable Fake Duck", default = false, vk = 0 },
                { type = "slider_float", id = "duck_height", label = "Duck Height", min = 0.01, max = 1.5, default = 0.1 },
            },
        },
        {
            title = "Desync",
            items = {
                { type = "keybind", id = "desync_enabled", label = "Enable Desync", default = false, vk = 0 },
                { type = "label", text = "Drops network send-rate fflags to 0." },
            },
        },
    },
}

----------------------------------------------------------------
-- FEATURE: GUNS (GC-based gun mods)
----------------------------------------------------------------

local Guns = {}

local function pct_to_neg_mult(pct)
    pct = clamp(pct, 0, 100)
    if pct >= 100 then return -1 end
    return -(pct / 100)
end

local function fire_rate_mult(slider)
    slider = clamp(slider, 1, 3)
    local t = (slider - 1) / 2
    return 0.12 + t * (0.99 - 0.12)
end

function Guns.update(dt)
    if not S.get("gm_enabled", false) then return end
    if not applygc then return end

    local mods = {}
    if S.get("gm_recoil", false) then
        mods.RecoilMult = pct_to_neg_mult(S.get("gm_recoil_pct", 100))
    end
    if S.get("gm_spread", false) then
        local m = pct_to_neg_mult(S.get("gm_spread_pct", 100))
        mods.AimSpreadMult = m
        mods.HipSpreadMult = m
    end
    if S.get("gm_sway", false) then
        mods.SwayMult = -1
    end
    if S.get("gm_firerate", false) then
        mods.FireRateMult = fire_rate_mult(S.get("gm_firerate_mult", 1.5))
    end
    if S.get("gm_speed", false) then
        mods.SpeedMult = S.get("gm_speed_mult", 100)
    end
    if S.get("gm_range", false) then
        mods.RangeMult = S.get("gm_range_mult", 10)
    end
    if next(mods) then
        applygc(mods)
    end
end

function Guns.draw() end

local GUNS_TAB = {
    left = {
        {
            title = "Gun Mods",
            items = {
                { type = "checkbox", id = "gm_enabled", label = "Enable Gun Mods", default = false },
                { type = "checkbox", id = "gm_recoil", label = "No Recoil", default = false },
                { type = "slider_int", id = "gm_recoil_pct", label = "Recoil Reduction %", min = 0, max = 100, default = 100 },
                { type = "checkbox", id = "gm_spread", label = "No Spread", default = false },
                { type = "slider_int", id = "gm_spread_pct", label = "Spread Reduction %", min = 0, max = 100, default = 100 },
                { type = "checkbox", id = "gm_sway", label = "No Sway", default = false },
            },
        },
    },
    right = {
        {
            title = "Fire Rate / Ballistics",
            items = {
                { type = "checkbox", id = "gm_firerate", label = "Fire Rate", default = false },
                { type = "slider_float", id = "gm_firerate_mult", label = "Fire Rate Mult", min = 1, max = 3, default = 1.5 },
                { type = "checkbox", id = "gm_speed", label = "Bullet Speed", default = false },
                { type = "slider_int", id = "gm_speed_mult", label = "Speed Mult", min = 1, max = 100, default = 100 },
                { type = "checkbox", id = "gm_range", label = "Gun Range", default = false },
                { type = "slider_int", id = "gm_range_mult", label = "Range Mult", min = 1, max = 20, default = 10 },
            },
        },
    },
}

----------------------------------------------------------------
-- FEATURE: MISC (Anti-AFK, Mod Checker, Keybind Viewer, Config, Watermark)
----------------------------------------------------------------

local Misc = {}
local _last_afk = 0
local _modcheck_cache = {}
local _modcheck_queue = {}
local _modcheck_queued = {}
local _modcheck_notified = {}

local function afk_tick()
    if not S.get("afk_enabled", false) then return end
    local now = utility.GetTime()
    if now - _last_afk < 600 then return end
    _last_afk = now
    if utility.MouseMove then
        utility.MouseMove(1, 0)
        utility.MouseMove(-1, 0)
    end
end

local function parse_user_group_role(body, group_id_str, min_rank)
    if not body then return nil end
    local gid = tostring(group_id_str)
    local pos = 1
    while true do
        local gs = body:find('"group"', pos, true)
        if not gs then break end
        local chunk = body:sub(gs, math.min(#body, gs + 420))
        local group_id = chunk:match('"id":%s*(%d+)')
        if group_id == gid then
            local role_chunk = chunk:match('"role":%s*{(.-)%}')
            if role_chunk then
                local rank = tonumber(role_chunk:match('"rank":%s*(%d+)'))
                local name = role_chunk:match('"name":%s*"([^"]+)"')
                if rank and name then
                    if rank >= min_rank then return name end
                    return false
                end
            end
            return nil
        end
        pos = gs + 7
    end
    return nil
end

local function modcheck_lookup(uid)
    if not utility or not utility.HttpGet then return end
    local url = string.format("https://groups.roblox.com/v2/users/%d/groups/roles", uid)
    local ok, body = pcall(utility.HttpGet, url)
    if not ok or not body then return end
    local role = parse_user_group_role(body, S.get("modcheck_group_id", "1154360"), S.get("modcheck_min_rank", 6))
    _modcheck_cache[uid] = role or false
    if role and not _modcheck_notified[uid] then
        _modcheck_notified[uid] = true
        notify.Warning("Staff detected", role, 6)
    end
end

thread.Create(function()
    if not S.get("modcheck_enabled", false) then return end
    if #_modcheck_queue == 0 then
        local ok, players = pcall(entity.GetPlayers)
        if ok and players then
            for _, p in ipairs(players) do
                if not p.IsLocal and p.UserId and p.UserId ~= 0
                    and _modcheck_cache[p.UserId] == nil and not _modcheck_queued[p.UserId] then
                    _modcheck_queued[p.UserId] = true
                    table.insert(_modcheck_queue, p.UserId)
                end
            end
        end
    end
    local uid = table.remove(_modcheck_queue, 1)
    if uid then
        modcheck_lookup(uid)
        _modcheck_queued[uid] = nil
    end
end, 1500)

local function config_path(slot)
    local ok, base = pcall(function() return os.getenv("LOCALAPPDATA") end)
    if not ok or not base or base == "" then return nil end
    return base .. "\\Project Vector\\Scripts\\VectorFallen_Slot" .. tostring(slot) .. ".txt"
end

local function config_save(slot)
    if not io or not io.open then
        notify.Error("Config save failed", "io unavailable")
        return
    end
    local path = config_path(slot)
    if not path then
        notify.Error("Config save failed", "no LOCALAPPDATA")
        return
    end
    local ok, f = pcall(io.open, path, "w")
    if not ok or not f then
        notify.Error("Config save failed")
        return
    end
    local lines = {}
    for id, v in pairs(S.values) do
        if type(v) == "boolean" then
            table.insert(lines, id .. "=" .. (v and "true" or "false"))
        elseif type(v) == "number" then
            table.insert(lines, id .. "=" .. tostring(v))
        elseif type(v) == "string" then
            table.insert(lines, id .. "=" .. v)
        end
    end
    for id, c in pairs(S.colors) do
        table.insert(lines, "@color:" .. id .. "=" .. c[1] .. "," .. c[2] .. "," .. c[3] .. "," .. (c[4] or 1))
    end
    for id, k in pairs(S.keys) do
        table.insert(lines, "@key:" .. id .. "=" .. tostring(k))
    end
    f:write(table.concat(lines, "\n"))
    f:close()
    notify.Success("Config saved", "slot " .. slot)
end

local function config_load(slot)
    if not io or not io.open then
        notify.Error("Config load failed", "io unavailable")
        return
    end
    local path = config_path(slot)
    if not path then return end
    local ok, f = pcall(io.open, path, "r")
    if not ok or not f then
        notify.Error("Config load failed", "slot empty?")
        return
    end
    for line in f:lines() do
        local key, val = line:match("^([^=]+)=(.+)$")
        if key and val then
            if key:sub(1, 7) == "@color:" then
                local r, g, b, a = val:match("([^,]+),([^,]+),([^,]+),([^,]+)")
                S.set_color(key:sub(8), { tonumber(r) or 1, tonumber(g) or 1, tonumber(b) or 1, tonumber(a) or 1 })
            elseif key:sub(1, 5) == "@key:" then
                S.set_key(key:sub(6), tonumber(val) or 0)
            elseif val == "true" then
                S.set(key, true)
            elseif val == "false" then
                S.set(key, false)
            elseif tonumber(val) then
                S.set(key, tonumber(val))
            else
                S.set(key, val)
            end
        end
    end
    f:close()
    notify.Success("Config loaded", "slot " .. slot)
end

BUTTON_ACTIONS["cfg_save"] = function() config_save(S.get("cfg_slot", 1)) end
BUTTON_ACTIONS["cfg_load"] = function() config_load(S.get("cfg_slot", 1)) end

local function draw_staff_badges()
    if not S.get("modcheck_enabled", false) then return end
    for _, p in ipairs(entity.GetPlayers()) do
        if not p.IsLocal and p.UserId and _modcheck_cache[p.UserId] then
            local bx, by, vis = p:GetBoneScreen("Head")
            if vis then
                local text = "[" .. _modcheck_cache[p.UserId] .. "]"
                local tw = select(1, draw.GetTextSize(text, 12))
                draw.Text(bx - tw / 2, by - 30, text, { 1, 0.3, 0.3, 1 }, 12)
            end
        end
    end
end

local function draw_keybind_viewer()
    if not S.get("kbv_enabled", false) then return end
    local x, y = 16, 16
    local rows = {}
    for _, id in ipairs(ALL_KEYBIND_IDS) do
        local vk = S.get_key(id)
        if vk ~= 0 then
            table.insert(rows, id .. ": [" .. vk_label(vk) .. "]" .. (S.get(id, false) and " ON" or ""))
        end
    end
    local h = 24 + #rows * 16
    draw.RectFilled(x, y, 220, h, { 0.05, 0.05, 0.07, 0.85 }, 6)
    draw.Rect(x, y, 220, h, T.BORDER, 6)
    draw.Text(x + 8, y + 6, "KEYBINDS", T.TEXT, 12)
    for i, r in ipairs(rows) do
        draw.Text(x + 8, y + 22 + (i - 1) * 16, r, T.TEXT_DIM, 11)
    end
end

local function draw_watermark()
    if not S.get("watermark_enabled", true) then return end
    local sw, _ = screen_size()
    local text = string.format("vector.lua | fallen | %d fps", math.floor(utility.GetFPS()))
    local tw = select(1, draw.GetTextSize(text, 14))
    draw.Text(sw - tw - 10, 10, text, { 1, 1, 1, 1 }, 14)
end

function Misc.update(dt)
    afk_tick()
end

function Misc.draw()
    draw_staff_badges()
    draw_keybind_viewer()
    draw_watermark()
end

local MISC_TAB = {
    left = {
        {
            title = "Utility",
            items = {
                { type = "checkbox", id = "afk_enabled", label = "Anti-AFK", default = false },
                { type = "checkbox", id = "watermark_enabled", label = "Watermark", default = true },
                { type = "checkbox", id = "kbv_enabled", label = "Keybind Viewer", default = false },
            },
        },
        {
            title = "Config",
            items = {
                { type = "slider_int", id = "cfg_slot", label = "Slot", min = 1, max = 5, default = 1 },
                { type = "button", id = "cfg_save", label = "Save Config" },
                { type = "button", id = "cfg_load", label = "Load Config" },
            },
        },
    },
    right = {
        {
            title = "Mod / Staff Checker",
            items = {
                { type = "checkbox", id = "modcheck_enabled", label = "Enable Staff Checker", default = false },
                { type = "input", id = "modcheck_group_id", label = "Group ID", default = "1154360" },
                { type = "slider_int", id = "modcheck_min_rank", label = "Min Rank", min = 1, max = 255, default = 6 },
            },
        },
    },
}

----------------------------------------------------------------
-- WIRING / MAIN LOOP
----------------------------------------------------------------

register_catalog({ COMBAT_TAB, VISUALS_TAB, WORLD_TAB, RADAR_TAB, MOVEMENT_TAB, GUNS_TAB, MISC_TAB })

OnFrame = function()
    I.begin_frame()
    process_global_keybinds()
    W.tick_key_listen()
    W.tick_text_input()

    local dt = (utility and utility.GetDeltaTime and utility.GetDeltaTime()) or 0.016

    Combat.update(dt)
    Visuals.update(dt)
    World.update(dt)
    Radar.update(dt)
    Movement.update(dt)
    Guns.update(dt)
    Misc.update(dt)

    Combat.draw()
    Visuals.draw()
    World.draw()
    Radar.draw()
    Movement.draw()
    Guns.draw()
    Misc.draw()

    draw_menu()
end

OnPlayerAdded = function(player)
    notify.Warning(player.Name, "joined the server", 2)
end

OnPlayerRemoved = function(player)
    notify.Warning(player.Name, "left the server", 2)
end

notify.Success("Vector loaded", "fallen — INSERT for menu", 4)
