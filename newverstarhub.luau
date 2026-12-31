if not game:IsLoaded() then game.Loaded:Wait() end

local _origPcall = pcall
local function pcall(fn, ...)
    local res = table.pack(_origPcall(fn, ...))
    if not res[1] then
        warn("[AimLock_Starlight]", res[2])
    end
    return table.unpack(res, 1, res.n)
end

local _fixId = function() end
local require = require
do
    if not getgenv()._KETY_OrigRequire then
        getgenv()._KETY_OrigRequire = require
    end
    local _origRequire = getgenv()._KETY_OrigRequire
    if not getgenv()._KETY_ReqCache then
        getgenv()._KETY_ReqCache = {}
    end
    local _reqCache = getgenv()._KETY_ReqCache
    local _si = setthreadidentity or set_thread_identity or setidentity or (syn and syn.set_thread_identity)
    _fixId = function()
        if _si then pcall(_si, 8) end
    end
    _fixId()
    require = function(mod, ...)
        if mod ~= nil and _reqCache[mod] ~= nil then
            return _reqCache[mod]
        end
        _fixId()
        local res = table.pack(pcall(_origRequire, mod, ...))
        _fixId()
        if not res[1] then
            error(res[2], 2)
        end
        if mod ~= nil and res[2] ~= nil then
            _reqCache[mod] = res[2]
        end
        return table.unpack(res, 2, res.n)
    end
end

if getgenv()._AimLockSL_Cleanup then
    pcall(getgenv()._AimLockSL_Cleanup)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if type(getconnections) == "function" then
    pcall(function()
        local ls = game:GetService("LogService")
        for _, c in ipairs(getconnections(ls.MessageOut)) do
            pcall(function() c:Disable() end)
        end
    end)
    pcall(function()
        local sc = game:GetService("ScriptContext")
        for _, c in ipairs(getconnections(sc.Error)) do
            pcall(function() c:Disable() end)
        end
    end)
end
local lp = Players.LocalPlayer or Players.PlayerAdded:Wait()
do
    local pg = lp:FindFirstChild("PlayerGui") or lp:WaitForChild("PlayerGui", 5)
    if pg and pg:FindFirstChild("LoadingScreen") then
        repeat task.wait(0.05) until not pg:FindFirstChild("LoadingScreen")
    end
end

-- ========== LOAD STARLIGHT ==========
local Starlight = (function()
    local Players = game:GetService("Players")
    local UIS = game:GetService("UserInputService")
    local GuiService = game:GetService("GuiService")
    local CoreGui = game:GetService("CoreGui")
    local LP = Players.LocalPlayer

    local C = {
        Bg = Color3.fromRGB(13, 13, 15), Side = Color3.fromRGB(17, 18, 21), Top = Color3.fromRGB(17, 18, 21),
        Group = Color3.fromRGB(21, 22, 26), Elem = Color3.fromRGB(27, 29, 34), ElemHover = Color3.fromRGB(34, 37, 44),
        Stroke = Color3.fromRGB(45, 47, 55), Light = Color3.fromRGB(255, 255, 255), Med = Color3.fromRGB(165, 165, 165),
        Dark = Color3.fromRGB(77, 77, 77), Accent = Color3.fromRGB(176, 120, 255),
    }
    local FONT = Enum.Font.GothamMedium
    local FONTB = Enum.Font.GothamBold

    local function setProps(o, p)
        if not o or not o.Parent then return end
        for k, v in pairs(p) do o[k] = v end
    end
    local function getEnv()
        if type(getgenv) == "function" then local ok, e = pcall(getgenv); if ok and type(e) == "table" then return e end end
        return _G
    end
    local function guiParent()
        if type(gethui) == "function" then local ok, h = pcall(gethui); if ok and typeof(h) == "Instance" then return h end end
        if pcall(function() return CoreGui.Name end) then return CoreGui end
        return LP:WaitForChild("PlayerGui")
    end
    local function new(cls, props, parent)
        local o = Instance.new(cls)
        for k, v in pairs(props) do o[k] = v end
        if parent then o.Parent = parent end
        return o
    end
    local function corner(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r or 6) }, o) end
    local function stroke(o, col, th) return new("UIStroke", { Color = col or C.Stroke, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) end
    local function label(parent, text, size, col, font, xa)
        return new("TextLabel", {
            BackgroundTransparency = 1, Text = tostring(text or ""), TextSize = size or 13, TextColor3 = col or C.Light,
            Font = font or FONT, TextXAlignment = xa or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, parent)
    end

    local Starlight = {
        WindowKeybind = "K", Minimized = false, Maximized = false, Instance = nil, Window = nil,
        CurrentTheme = { Foregrounds = { Light = C.Light, Medium = C.Med, Dark = C.Dark } },
    }
    local _conns = {}
    local function track(c) _conns[#_conns + 1] = c; return c end

    function Starlight:Destroy()
        for i = #_conns, 1, -1 do local c = _conns[i]; _conns[i] = nil; if c and c.Connected then c:Disconnect() end end
        if self.Instance and self.Instance.Parent then self.Instance:Destroy() end
        self.Instance = nil; self.Window = nil
    end

    function Starlight:CreateWindow(cfg)
        cfg = cfg or {}
        local parent = guiParent()
        for _, ch in ipairs(parent:GetChildren()) do
            if ch:IsA("ScreenGui") and ch.Name == "Starlight V2" then ch:Destroy() end
        end
        local gui = new("ScreenGui", { Name = "Starlight V2", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50 })
        Starlight.Instance = gui; Starlight.Minimized = false; Starlight.Maximized = false

        local baseW, baseH = 760, 470
        if typeof(cfg.DefaultSize) == "UDim2" and cfg.DefaultSize.X.Offset > 0 then baseW, baseH = cfg.DefaultSize.X.Offset, cfg.DefaultSize.Y.Offset end
        local main = new("Frame", { Name = "MainWindow", Size = UDim2.fromOffset(baseW, baseH), BackgroundColor3 = C.Bg, BorderSizePixel = 0, ClipsDescendants = true }, gui)
        corner(main, 8); stroke(main)
        Starlight.Window = { Instance = main }

        local popups = new("Frame", { Name = "PopupOverlay", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 100 }, gui)

        local side = new("Frame", { Name = "Sidebar", Size = UDim2.new(0, 170, 1, 0), BackgroundColor3 = C.Side, BorderSizePixel = 0 }, main)
        local title = label(side, cfg.Name or "Starlight", 17, C.Light, FONTB)
        title.Size = UDim2.new(1, -24, 0, 40); title.Position = UDim2.fromOffset(14, 6)
        local nav = new("ScrollingFrame", { Name = "Navigation", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -112), ScrollBarThickness = 0, CanvasSize = UDim2.new() }, side)
        local navLay = new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, nav)
        navLay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() nav.CanvasSize = UDim2.fromOffset(0, navLay.AbsoluteContentSize.Y + 6) end)
        local plr = new("Frame", { Name = "Player", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -58), Size = UDim2.new(1, 0, 0, 58) }, side)
        local pn = label(plr, LP.DisplayName, 13, C.Light, FONTB); pn.Position = UDim2.fromOffset(14, 12); pn.Size = UDim2.new(1, -22, 0, 16)
        local pu = label(plr, "@" .. LP.Name, 11, C.Med); pu.Position = UDim2.fromOffset(14, 29); pu.Size = UDim2.new(1, -22, 0, 14)

        local top = new("Frame", { Name = "Topbar", Position = UDim2.fromOffset(170, 0), Size = UDim2.new(1, -170, 0, 40), BackgroundColor3 = C.Top, BorderSizePixel = 0 }, main)
        local sub = label(top, cfg.Subtitle or "", 13, C.Med); sub.Position = UDim2.fromOffset(14, 0); sub.Size = UDim2.new(1, -130, 1, 0)
        local function ctl(txt, x)
            local b = new("TextButton", { Text = txt, Font = FONTB, TextSize = 16, TextColor3 = C.Med, BackgroundTransparency = 1, Size = UDim2.fromOffset(34, 40), Position = UDim2.new(1, x, 0, 0), AutoButtonColor = false }, top)
            b.MouseEnter:Connect(function() b.TextColor3 = C.Light end)
            b.MouseLeave:Connect(function() b.TextColor3 = C.Med end)
            return b
        end
        local bClose, bMax, bMin = ctl("×", -36), ctl("□", -70), ctl("–", -104)

        local pages = new("Frame", { Name = "Elements", BackgroundTransparency = 1, Position = UDim2.fromOffset(180, 46), Size = UDim2.new(1, -190, 1, -56) }, main)

        local mobile = new("TextButton", { Name = "MobileToggle", Text = "≡", Font = FONTB, TextSize = 24, TextColor3 = C.Light, BackgroundColor3 = C.Side, Size = UDim2.fromOffset(44, 44), Position = UDim2.new(0, 14, 0.5, -22), Visible = UIS.TouchEnabled, AutoButtonColor = false, ZIndex = 60 }, gui)
        corner(mobile, 22); stroke(mobile, C.Accent)

        local pMove, pEnd
        track(UIS.InputChanged:Connect(function(i)
            if pMove and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then pMove(i.Position) end
        end))
        track(UIS.InputEnded:Connect(function(i)
            if (pMove or pEnd) and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
                local e = pEnd; pMove = nil; pEnd = nil; if e then e() end
            end
        end))
        local function isDown(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end

        local function vp() local c = workspace.CurrentCamera; return c and c.ViewportSize or Vector2.new(1280, 720) end
        local function inset() local ok, v = pcall(function() return GuiService:GetGuiInset().Y end); return ok and v or 0 end
        local savedSize, savedPos
        local function fit(center)
            local v, iy = vp(), inset()
            if Starlight.Maximized then return end
            local w = math.min(main.Size.X.Offset, math.max(320, v.X - 24))
            local h = math.min(main.Size.Y.Offset, math.max(240, v.Y - iy - 30))
            main.Size = UDim2.fromOffset(w, h)
            if center then main.Position = UDim2.fromOffset(math.floor((v.X - w) / 2), math.floor(iy + (v.Y - iy - h) / 2))
            else main.Position = UDim2.fromOffset(math.clamp(main.Position.X.Offset, 0, math.max(0, v.X - w)), math.clamp(main.Position.Y.Offset, iy, math.max(iy, v.Y - h))) end
            savedSize, savedPos = main.Size, main.Position
        end
        fit(true)
        local function hookCam()
            local c = workspace.CurrentCamera
            if c then track(c:GetPropertyChangedSignal("ViewportSize"):Connect(function() fit(false) end)) end
        end
        hookCam(); track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hookCam))

        local function setMax(m, fromDrag)
            if m == Starlight.Maximized then return end
            Starlight.Maximized = m
            if m then
                savedSize, savedPos = main.Size, main.Position
                main.Size = UDim2.new(1, -2, 1, -(inset() + 2))
                main.Position = UDim2.fromOffset(1, inset() + 1)
            else
                main.Size = savedSize
                if not fromDrag then main.Position = savedPos end
            end
        end
        local ddPop, cpPop, ddOwner, cpAnchor
        local function closeDd() if ddPop and ddPop.Visible then ddPop.Visible = false; ddOwner = nil end end
        local function setMin(h)
            h = not not h; Starlight.Minimized = h
            closeDd(); if cpPop then cpPop.Visible = false end
            if h then
                main.Visible = false; mobile.Visible = true
            else
                main.Visible = true; if not UIS.TouchEnabled then mobile.Visible = false end
            end
        end
        bClose.MouseButton1Click:Connect(function() Starlight:Destroy() end)
        bMin.MouseButton1Click:Connect(function() setMin(true) end)
        bMax.MouseButton1Click:Connect(function() setMax(not Starlight.Maximized, false) end)

        local function dragHandle(h)
            h.InputBegan:Connect(function(i)
                if not isDown(i) then return end
                if Starlight.Maximized then setMax(false, true) end
                local s0, p0 = i.Position, main.Position
                pMove = function(p) local d = p - s0; main.Position = UDim2.new(p0.X.Scale, p0.X.Offset + d.X, p0.Y.Scale, p0.Y.Offset + d.Y); savedPos = main.Position end
            end)
        end
        dragHandle(top); dragHandle(side)

        local rs = new("TextButton", { Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(24, 24), ZIndex = 20 }, main)
        new("TextLabel", { Text = "◢", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), TextColor3 = C.Dark, TextSize = 12, Font = FONT, ZIndex = 21 }, rs)
        rs.InputBegan:Connect(function(i)
            if not isDown(i) or Starlight.Maximized then return end
            local s0, z0 = i.Position, main.AbsoluteSize
            pMove = function(p)
                local v, d = vp(), p - s0
                main.Size = UDim2.fromOffset(math.clamp(math.floor(z0.X + d.X), 380, math.max(380, v.X - 8)), math.clamp(math.floor(z0.Y + d.Y), 260, math.max(260, v.Y - 20)))
                savedSize = main.Size
            end
        end)

        mobile.InputBegan:Connect(function(i)
            if not isDown(i) then return end
            local s0, p0, moved = i.Position, mobile.Position, false
            pMove = function(p) local d = p - s0; if d.Magnitude > 8 then moved = true end if moved then mobile.Position = UDim2.new(p0.X.Scale, p0.X.Offset + d.X, p0.Y.Scale, p0.Y.Offset + d.Y) end end
            pEnd = function() if not moved then setMin(not Starlight.Minimized) end end
        end)

        track(UIS.InputBegan:Connect(function(i, gp)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                local p = i.Position
                local function inside(o) local a, s = o.AbsolutePosition, o.AbsoluteSize; return p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y end
                if cpPop and cpPop.Visible and not inside(cpPop) and not (cpAnchor and cpAnchor.Parent and inside(cpAnchor)) then cpPop.Visible = false end
                if ddPop and ddPop.Visible and not inside(ddPop) and not (ddOwner and ddOwner.Parent and inside(ddOwner)) then closeDd() end
            end
            if gp or getEnv()._ALSL_PickingMenuKey then return end
            local kb = Starlight.WindowKeybind
            if type(kb) == "string" and kb ~= "" then
                local kc = Enum.KeyCode[kb]
                if kc and i.KeyCode == kc then setMin(not Starlight.Minimized) end
            end
        end))

        ddPop = new("ScrollingFrame", { Name = "DropdownPopup", Visible = false, BackgroundColor3 = C.Group, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.Accent, CanvasSize = UDim2.new(), ZIndex = 120, ClipsDescendants = true }, popups)
        corner(ddPop, 6); stroke(ddPop)
        local ddLay = new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, ddPop)
        new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, ddPop)
        ddLay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() ddPop.CanvasSize = UDim2.fromOffset(0, ddLay.AbsoluteContentSize.Y + 8) end)

        cpPop = new("Frame", { Name = "SharedColorPicker", Visible = false, Size = UDim2.fromOffset(220, 196), BackgroundColor3 = C.Group, BorderSizePixel = 0, ZIndex = 130 }, popups)
        corner(cpPop, 8); stroke(cpPop)
        local sv = new("TextButton", { Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(172, 134), BackgroundColor3 = Color3.fromHSV(0, 1, 1), BorderSizePixel = 0, ZIndex = 131 }, cpPop)
        corner(sv, 5)
        local so = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 132 }, sv); corner(so, 5)
        new("UIGradient", { Transparency = NumberSequence.new(0, 1) }, so)
        local vo = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 133 }, sv); corner(vo, 5)
        new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }, vo)
        local dot = new("Frame", { Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 135 }, sv)
        corner(dot, 5); stroke(dot, Color3.new(0, 0, 0), 1.5)
        local hue = new("TextButton", { Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(192, 10), Size = UDim2.fromOffset(18, 134), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 131 }, cpPop)
        corner(hue, 5)
        new("UIGradient", { Rotation = 90, Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)), ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
            ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 255)),
            ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)), ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)) }) }, hue)
        local hind = new("Frame", { Size = UDim2.new(1, 2, 0, 4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 135 }, hue)
        local hex = new("TextBox", { Position = UDim2.fromOffset(10, 154), Size = UDim2.fromOffset(200, 30), BackgroundColor3 = C.Elem, BorderSizePixel = 0, Font = FONT, TextSize = 13, TextColor3 = C.Light, ClearTextOnFocus = false, Text = "", ZIndex = 132 }, cpPop)
        corner(hex, 5)
        local cp = { h = 0, s = 1, v = 1, cb = nil }
        local function cpSync(fire)
            local col = Color3.fromHSV(cp.h, cp.s, cp.v)
            sv.BackgroundColor3 = Color3.fromHSV(cp.h, 1, 1)
            dot.Position = UDim2.fromScale(cp.s, 1 - cp.v); hind.Position = UDim2.fromScale(0.5, cp.h)
            hex.Text = string.format("#%02X%02X%02X", math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5))
            if fire and cp.cb then cp.cb(col) end
        end
        local function svUpd(p) local a, s = sv.AbsolutePosition, sv.AbsoluteSize; if s.X <= 0 then return end cp.s = math.clamp((p.X - a.X) / s.X, 0, 1); cp.v = math.clamp(1 - (p.Y - a.Y) / s.Y, 0, 1); cpSync(true) end
        local function huUpd(p) local a, s = hue.AbsolutePosition, hue.AbsoluteSize; if s.Y <= 0 then return end cp.h = math.clamp((p.Y - a.Y) / s.Y, 0, 1); cpSync(true) end
        sv.InputBegan:Connect(function(i) if isDown(i) then svUpd(i.Position); pMove = svUpd end end)
        hue.InputBegan:Connect(function(i) if isDown(i) then huUpd(i.Position); pMove = huUpd end end)
        hex.FocusLost:Connect(function()
            local r = hex.Text:gsub("#", ""):gsub("%s+", "")
            if #r == 6 then
                local a, b, c = tonumber(r:sub(1, 2), 16), tonumber(r:sub(3, 4), 16), tonumber(r:sub(5, 6), 16)
                if a and b and c then cp.h, cp.s, cp.v = Color3.fromRGB(a, b, c):ToHSV(); cpSync(true); return end
            end
            cpSync(false)
        end)
        local function openCp(btn, col, cb)
            if cpPop.Visible and cpAnchor == btn then cpPop.Visible = false; return end
            closeDd(); cpAnchor = btn; cp.cb = cb; cp.h, cp.s, cp.v = col:ToHSV(); cpSync(false)
            local bp, bs, v = btn.AbsolutePosition, btn.AbsoluteSize, vp()
            cpPop.Position = UDim2.fromOffset(math.clamp(bp.X - 200, 8, math.max(8, v.X - 228)), math.clamp(bp.Y + bs.Y + 6, 8, math.max(8, v.Y - 204)))
            cpPop.Visible = true
        end

        local Window = { Instance = main }
        local tabs, active = {}, nil
        local function paintTab(t, on)
            setProps(t.btn, { BackgroundTransparency = on and 0.5 or 1 })
            setProps(t.txt, { TextColor3 = on and C.Light or C.Med })
            setProps(t.bar, { BackgroundTransparency = on and 0 or 1 })
        end
        local function select(t)
            if active == t then return end
            closeDd(); cpPop.Visible = false; active = t
            for _, x in ipairs(tabs) do x.Active = (x == t); x.page.Visible = (x == t); paintTab(x, x == t) end
        end

        local secOrder = 0
        function Window:CreateTabSection(name, showHeader)
            secOrder += 1
            local sec = new("Frame", { Name = "Section_" .. tostring(name), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = secOrder }, nav)
            new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, sec)
            if showHeader ~= false and name and name ~= "" then
                local h = label(sec, string.upper(tostring(name)), 10, C.Dark, FONTB); h.Size = UDim2.new(1, -24, 0, 20); h.LayoutOrder = 0
                new("UIPadding", { PaddingLeft = UDim.new(0, 14) }, h)
            end
            local TS = { Instance = sec }
            local tabN = 0
            function TS:CreateTab(tc, idx)
                tc = tc or {}; tabN += 1
                local cols = tonumber(tc.Columns) or 2
                local btn = new("TextButton", { Name = "TAB_" .. tostring(idx or tc.Name), Text = "", AutoButtonColor = false, Size = UDim2.new(1, -16, 0, 32), BackgroundColor3 = C.Elem, BackgroundTransparency = 1, LayoutOrder = tabN }, sec)
                corner(btn, 6)
                local bar = new("Frame", { Size = UDim2.fromOffset(3, 16), Position = UDim2.new(0, 0, 0.5, -8), BackgroundColor3 = C.Accent, BackgroundTransparency = 1, BorderSizePixel = 0 }, btn); corner(bar, 2)
                local txt = label(btn, tc.Name or "Tab", 13, C.Med); txt.Position = UDim2.fromOffset(14, 0); txt.Size = UDim2.new(1, -20, 1, 0)
                local page = new("Frame", { Name = "PAGE_" .. tostring(idx or tc.Name), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, pages)
                local colFrames = {}
                for c = 1, cols do
                    local sf = new("ScrollingFrame", { Name = "Column_" .. c, BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.Dark,
                        Position = UDim2.new((c - 1) / cols, c == 1 and 0 or 4, 0, 0), Size = UDim2.new(1 / cols, -4, 1, 0), CanvasSize = UDim2.new() }, page)
                    local ll = new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, sf)
                    ll:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() sf.CanvasSize = UDim2.fromOffset(0, ll.AbsoluteContentSize.Y + 12) end)
                    colFrames[c] = sf
                end
                local T = { Active = false, btn = btn, bar = bar, txt = txt, page = page, Instances = { Button = btn, Page = page } }
                tabs[#tabs + 1] = T
                btn.MouseButton1Click:Connect(function() select(T) end)
                btn.MouseEnter:Connect(function() if not T.Active then txt.TextColor3 = C.Light end end)
                btn.MouseLeave:Connect(function() if not T.Active then txt.TextColor3 = C.Med end end)
                if #tabs == 1 then select(T) end

                local gbN = 0
                function T:CreateGroupbox(gc, gidx)
                    gc = gc or {}; gbN += 1
                    local col = colFrames[math.clamp(tonumber(gc.Column) or 1, 1, cols)]
                    local gb = new("Frame", { Name = "GB_" .. tostring(gidx or gc.Name), BackgroundColor3 = C.Group, BorderSizePixel = 0, Size = UDim2.new(1, -6, 0, 40), LayoutOrder = gbN }, col)
                    corner(gb, 6); stroke(gb)
                    local hd = label(gb, gc.Name or "", 13, C.Light, FONTB); hd.Position = UDim2.fromOffset(12, 0); hd.Size = UDim2.new(1, -24, 0, 30)
                    local body = new("Frame", { Name = "PART_Content", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 30), Size = UDim2.new(1, -16, 0, 0) }, gb)
                    local bl = new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, body)
                    local lastH = -1
                    local function sync()
                        local h = math.floor(bl.AbsoluteContentSize.Y)
                        if h == lastH then return end
                        lastH = h; body.Size = UDim2.new(1, -16, 0, h); gb.Size = UDim2.new(1, -6, 0, h + 40)
                    end
                    bl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(sync)
                    local G = { Instance = gb }
                    local ord = 0
                    local function row(h)
                        ord += 1
                        return new("Frame", { BackgroundColor3 = C.Elem, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, h or 30), LayoutOrder = ord }, body)
                    end
                    local function elemContainer(r)
                        local ec = new("Frame", { Name = "ElementContainer", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -52, 0.5, 0), Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X }, r)
                        new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center }, ec)
                        return ec
                    end

                    local function addColor(r, ccfg, cidx)
                        ccfg = ccfg or {}
                        local colr = typeof(ccfg.CurrentValue) == "Color3" and ccfg.CurrentValue or Color3.new(1, 1, 1)
                        local b = new("TextButton", { Name = "SWATCH_" .. tostring(cidx or "CP"), Text = "", AutoButtonColor = false, BackgroundColor3 = colr, Size = UDim2.fromOffset(20, 20) }, r:FindFirstChild("ElementContainer") or elemContainer(r))
                        corner(b, 5); stroke(b)
                        local o = { Instance = b, Values = ccfg }
                        local function apply(c, fire) colr = c; ccfg.CurrentValue = c; b.BackgroundColor3 = c; if fire and ccfg.Callback then ccfg.Callback(c) end end
                        b.MouseButton1Click:Connect(function() openCp(b, colr, function(c) apply(c, true) end) end)
                        function o:Set(n) if type(n) == "table" and typeof(n.CurrentValue) == "Color3" then apply(n.CurrentValue, false) end end
                        return o
                    end

                    function G:CreateToggle(ec, eidx)
                        ec = ec or {}
                        local val = not not ec.CurrentValue
                        local r = row(30); r.Name = "TOGGLE_" .. tostring(eidx or ec.Name)
                        local hl = label(r, ec.Name or "Toggle", 13, C.Light); hl.Position = UDim2.fromOffset(6, 0); hl.Size = UDim2.new(1, -70, 1, 0)
                        local sw = new("Frame", { Name = "Switch", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(40, 20), BackgroundColor3 = C.Accent, BackgroundTransparency = 1, BorderSizePixel = 0 }, r)
                        corner(sw, 10); local st = stroke(sw, C.Med)
                        local kn = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = C.Med, BorderSizePixel = 0 }, sw); corner(kn, 7)
                        local hit = new("TextButton", { Name = "Interact", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, r)
                        local function paint()
                            if val then
                                sw.BackgroundTransparency = 0; st.Color = C.Accent
                                kn.Position = UDim2.new(0, 23, 0.5, 0); kn.BackgroundColor3 = C.Light
                            else
                                sw.BackgroundTransparency = 1; st.Color = C.Med
                                kn.Position = UDim2.new(0, 3, 0.5, 0); kn.BackgroundColor3 = C.Med
                            end
                        end
                        paint()
                        local function set(v, fire) v = not not v; if v == val then return end val = v; ec.CurrentValue = v; paint(); if fire and ec.Callback then ec.Callback(v) end end
                        hit.MouseButton1Click:Connect(function() set(not val, true) end)
                        local o = { Instance = r, Values = ec }
                        function o:Set(n) if type(n) ~= "table" then return end if n.Name then ec.Name = n.Name; hl.Text = tostring(n.Name) end if n.CurrentValue ~= nil then set(n.CurrentValue, false) end end
                        function o:AddColorPicker(c, ci) return addColor(r, c, ci) end
                        return o
                    end

                    function G:CreateSlider(ec, eidx)
                        ec = ec or {}
                        local rg = ec.Range or { 0, 100 }
                        local mn, mx, inc = tonumber(rg[1]) or 0, tonumber(rg[2]) or 100, tonumber(ec.Increment) or 1
                        local val = math.clamp(tonumber(ec.CurrentValue) or mn, mn, mx)
                        local r = row(44); r.Name = "SLIDER_" .. tostring(eidx or ec.Name)
                        local hl = label(r, ec.Name or "Slider", 13, C.Light); hl.Position = UDim2.fromOffset(6, 0); hl.Size = UDim2.new(1, -100, 0, 22)
                        local vb = new("TextBox", { Name = "input", BackgroundTransparency = 1, Text = tostring(val), Font = FONT, TextSize = 12, TextColor3 = C.Med, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.fromOffset(80, 22) }, r)
                        local bk = new("Frame", { Name = "PART_Backdrop", BackgroundColor3 = C.Elem, BorderSizePixel = 0, Position = UDim2.fromOffset(6, 28), Size = UDim2.new(1, -12, 0, 8) }, r); corner(bk, 4)
                        local pg = new("Frame", { Name = "PART_Progress", BackgroundColor3 = C.Accent, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, bk); corner(pg, 4)
                        local kn = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = C.Light, BorderSizePixel = 0 }, pg); corner(kn, 6)
                        local hit = new("TextButton", { Name = "Interact", Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 22) }, r)
                        local function snap(n) local s = mn + math.floor((n - mn) / inc + 0.5) * inc; if inc < 1 then s = math.floor(s * 1000 + 0.5) / 1000 end return math.clamp(s, mn, mx) end
                        local function paint()
                            local a = (mx > mn) and (val - mn) / (mx - mn) or 0
                            pg.Size = UDim2.fromScale(a, 1)
                            vb.Text = tostring(val)
                        end
                        paint()
                        local function set(n, fire) local v = snap(n); if math.abs(v - val) < 1e-6 then paint() return end val = v; ec.CurrentValue = v; paint(); if fire and ec.Callback then ec.Callback(v) end end
                        local function fromPos(p) local a, s = bk.AbsolutePosition, bk.AbsoluteSize; if s.X <= 0 then return end set(mn + math.clamp((p.X - a.X) / s.X, 0, 1) * (mx - mn), true) end
                        hit.InputBegan:Connect(function(i) if isDown(i) then fromPos(i.Position); pMove = fromPos end end)
                        vb.FocusLost:Connect(function() local n = tonumber(vb.Text); if n then set(n, true) else paint() end end)
                        local o = { Instance = r, Values = ec }
                        function o:Set(n) if type(n) ~= "table" then return end if n.Name then ec.Name = n.Name; hl.Text = tostring(n.Name) end if n.CurrentValue ~= nil then local x = tonumber(n.CurrentValue); if x then set(x, false) end end end
                        return o
                    end

                    function G:CreateButton(ec, eidx)
                        ec = ec or {}
                        local r = row(30); r.Name = "BTN_" .. tostring(eidx or ec.Name)
                        local bd = new("Frame", { Name = "PART_Backdrop", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.Elem, BorderSizePixel = 0 }, r)
                        corner(bd, 6); local st = stroke(bd)
                        local hw = new("Frame", { Name = "Header", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, bd)
                        local hl = label(hw, ec.Name or "Button", 13, C.Light, FONT, Enum.TextXAlignment.Center); hl.Name = "Header"; hl.Size = UDim2.fromScale(1, 1)
                        local hit = new("TextButton", { Name = "Interact", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, r)
                        local hov = false
                        hit.MouseEnter:Connect(function() hov = true; bd.BackgroundColor3 = C.ElemHover; st.Color = C.Dark end)
                        hit.MouseLeave:Connect(function() hov = false; bd.BackgroundColor3 = C.Elem; st.Color = C.Stroke end)
                        hit.MouseButton1Down:Connect(function() bd.BackgroundColor3 = C.Stroke end)
                        hit.MouseButton1Up:Connect(function() bd.BackgroundColor3 = hov and C.ElemHover or C.Elem end)
                        hit.MouseButton1Click:Connect(function() if ec.Callback then ec.Callback() end end)
                        local o = { Instance = r, Values = ec }
                        function o:Set(n) if type(n) == "table" and n.Name then ec.Name = n.Name; hl.Text = tostring(n.Name) end end
                        return o
                    end

                    function G:CreateLabel(ec, eidx)
                        ec = ec or {}
                        local r = row(30); r.Name = "LBL_" .. tostring(eidx or ec.Name)
                        local hl = label(r, ec.Name or "", 13, C.Light); hl.Name = "Header"; hl.Position = UDim2.fromOffset(6, 0); hl.Size = UDim2.new(1, -140, 1, 0)
                        local o = { Instance = r, Values = ec }
                        function o:Set(n) if type(n) == "table" and n.Name then ec.Name = n.Name; hl.Text = tostring(n.Name) end end
                        function o:AddColorPicker(c, ci) return addColor(r, c, ci) end
                        function o:AddDropdown(dc, didx)
                            dc = dc or {}
                            local opts = dc.Options or {}
                            local multi = not not dc.MultipleOptions
                            local cur = {}
                            if type(dc.CurrentOption) == "table" then for _, v in ipairs(dc.CurrentOption) do cur[#cur + 1] = v end elseif dc.CurrentOption ~= nil then cur[1] = dc.CurrentOption end
                            hl.Size = UDim2.new(1, -140, 1, 0)
                            local dd = new("TextButton", { Name = "Dropdown", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), Size = UDim2.fromOffset(128, 24), BackgroundColor3 = C.Elem, BorderSizePixel = 0 }, r)
                            corner(dd, 5); local st = stroke(dd)
                            local dh = label(dd, "", 12, C.Light); dh.Name = "Header"; dh.Position = UDim2.fromOffset(8, 0); dh.Size = UDim2.new(1, -24, 1, 0)
                            new("TextLabel", { BackgroundTransparency = 1, Text = "▾", TextColor3 = C.Med, TextSize = 12, Font = FONT, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(12, 12) }, dd)
                            local function head() dh.Text = (#cur == 0) and tostring(dc.Placeholder or "--") or table.concat(cur, ", ") end
                            head()
                            local function sel(v) return table.find(cur, v) ~= nil end
                            dd.MouseEnter:Connect(function() st.Color = C.Dark end)
                            dd.MouseLeave:Connect(function() st.Color = C.Stroke end)
                            local function paintOpt(b, on)
                                b.BackgroundTransparency = on and 0.5 or 1
                                b.TextColor3 = on and C.Light or C.Med
                            end
                            dd.MouseButton1Click:Connect(function()
                                if ddPop.Visible and ddOwner == dd then closeDd() return end
                                cpPop.Visible = false; ddOwner = dd
                                for _, c in ipairs(ddPop:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
                                for n, o2 in ipairs(opts) do
                                    local b = new("TextButton", { Name = "OPTION_" .. tostring(o2), Text = "   " .. tostring(o2), AutoButtonColor = false, Font = FONT, TextSize = 12, TextColor3 = C.Med, TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = C.Elem, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = n, ZIndex = 121 }, ddPop)
                                    corner(b, 4); paintOpt(b, sel(o2))
                                    b.MouseButton1Click:Connect(function()
                                        if multi then
                                            local f = table.find(cur, o2); if f then table.remove(cur, f) else cur[#cur + 1] = o2 end
                                            paintOpt(b, sel(o2))
                                        else cur = { o2 }; closeDd() end
                                        dc.CurrentOption = cur; head()
                                        if dc.Callback then dc.Callback(cur) end
                                    end)
                                end
                                local h = math.clamp(#opts * 28 + 8, 36, 180)
                                local a, s, v = dd.AbsolutePosition, dd.AbsoluteSize, vp()
                                local w = math.max(140, math.ceil(s.X))
                                local py = a.Y + s.Y + 4; if py + h > v.Y - 8 then py = math.max(8, a.Y - h - 4) end
                                ddPop.Position = UDim2.fromOffset(math.clamp(a.X, 8, math.max(8, v.X - w - 8)), py)
                                ddPop.Size = UDim2.fromOffset(w, h); ddPop.Visible = true
                            end)
                            local d = { Instance = dd, Values = dc }
                            function d:Set(n)
                                if type(n) ~= "table" then return end
                                if type(n.Options) == "table" then opts = n.Options; dc.Options = opts end
                                if n.CurrentOption ~= nil then cur = {}; if type(n.CurrentOption) == "table" then for _, v in ipairs(n.CurrentOption) do cur[#cur + 1] = v end else cur[1] = n.CurrentOption end dc.CurrentOption = cur end
                                head(); if ddOwner == dd then closeDd() end
                            end
                            return d
                        end
                        return o
                    end

                    function G:CreateInput(ec, eidx)
                        ec = ec or {}
                        local r = row(52); r.Name = "INPUT_" .. tostring(eidx or ec.Name)
                        local hl = label(r, ec.Name or "Input", 13, C.Light); hl.Position = UDim2.fromOffset(6, 0); hl.Size = UDim2.new(1, -12, 0, 20)
                        local bd = new("Frame", { Name = "PART_Backdrop", Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = C.Elem, BorderSizePixel = 0 }, r)
                        corner(bd, 5); local st = stroke(bd)
                        local bx = new("TextBox", { Name = "PART_Input", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0), Font = FONT, TextSize = 12, TextColor3 = C.Light, PlaceholderColor3 = C.Dark, PlaceholderText = tostring(ec.PlaceholderText or ""), Text = tostring(ec.CurrentValue or ""), TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = not not ec.RemoveTextOnFocus }, bd)
                        bx.Focused:Connect(function() st.Color = C.Accent end)
                        if not ec.Enter then bx:GetPropertyChangedSignal("Text"):Connect(function() ec.CurrentValue = bx.Text; if ec.Callback then ec.Callback(bx.Text) end end) end
                        bx.FocusLost:Connect(function(ent)
                            st.Color = C.Stroke
                            if not ec.Enter or ent then ec.CurrentValue = bx.Text; if ec.Callback then ec.Callback(bx.Text) end end
                            if ec.RemoveTextAfterFocusLost then bx.Text = "" end
                        end)
                        local o = { Instance = r, Values = ec }
                        function o:Set(n) if type(n) ~= "table" then return end if n.Name then ec.Name = n.Name; hl.Text = tostring(n.Name) end if n.CurrentValue ~= nil then ec.CurrentValue = tostring(n.CurrentValue); bx.Text = ec.CurrentValue end end
                        return o
                    end

                    function G:CreateDivider()
                        local r = row(9); r.Name = "Divider"
                        new("Frame", { Name = "PART_Line", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.Stroke, BorderSizePixel = 0 }, r)
                        return { Instance = r }
                    end
                    return G
                end
                return T
            end
            return TS
        end

        gui.Parent = parent
        return Window
    end

    return Starlight
end)()

-- ========== RIVALS CONTROLLERS & HELPERS ==========
local FighterController = nil
local CameraController = nil
local SpectateController = nil

pcall(function()
    local ctrl = lp:WaitForChild("PlayerScripts", 5):WaitForChild("Controllers", 5)
    local fc = ctrl:FindFirstChild("FighterController")
    if fc then FighterController = require(fc) end
    local cc = ctrl:FindFirstChild("CameraController")
    if cc then CameraController = require(cc) end
    local sc = ctrl:FindFirstChild("SpectateController")
    if sc then SpectateController = require(sc) end
end)
_fixId()

local AimLockSettings = {
    Enabled = false,
    TeamCheck = false,
    VisibleCheck = false,
    AliveCheck = true,
    StickyAim = false,
    Distance = 500,
    TargetPart = "HitboxHead",
    Prediction = false,
    PredX = 10,
    PredY = 10,
    Smoothing = false,
    SmoothX = 0,
    SmoothY = 0,
    Sensitivity = 1,
    FovEnabled = false,
    FovSize = 150,
    FovShape = "Circle",
    FovStyle = "Smooth",
    FovGlow = false,
    FovFilled = false,
    FovFillTransparency = 0.85,
    FovColor = Color3.fromRGB(255, 255, 255),
    FovColor2 = Color3.fromRGB(0, 170, 255),
    FovGradient = false,
    FovThickness = 1.5,
    FovTransparency = 0,
}

getgenv().SilentConfig = {
    Enabled = false,
    SilentFOV = 100,
    SilentHitChance = 100,
    SilentTargetPart = "HitboxHead",
    WallCheck = false,
    TeamCheck = false,
}

local _parts = {
    "HitboxHead", "HitboxHeadSmall", "HitboxBody", "HitboxBodySmall",
    "Head", "UpperTorso", "LowerTorso", "HumanoidRootPart",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
}
local _targetPartValues = { "HitboxHead", "HitboxHeadSmall", "HitboxBody", "HitboxBodySmall", "Random", "Closest" }
for i = 5, #_parts do table.insert(_targetPartValues, _parts[i]) end

local function isEnemy(plr, teamCheckEnabled)
    if not teamCheckEnabled then return true end
    if not plr or plr == lp then return false end
    if SpectateController then
        local duel = SpectateController.CurrentDuelSubject
        if duel then
            local byPlr = rawget(duel, "_duelers_by_player")
            if byPlr then
                local localDueler = byPlr[lp]
                local targetDueler = byPlr[plr]
                if localDueler and targetDueler then
                    local lt = localDueler:Get("TeamID")
                    if lt ~= nil then
                        return targetDueler:Get("TeamID") ~= lt
                    end
                elseif localDueler then
                    return false
                end
            end
            local localDueler = duel:GetDueler(lp)
            local localTeam = localDueler and localDueler:Get("TeamID") or nil
            if localTeam and duel.Duelers then
                for _, dueler in next, duel.Duelers do
                    if dueler.Player == plr then
                        return dueler:Get("TeamID") ~= localTeam
                    end
                end
                return false
            end
        end
    end
    local myID, theirID = lp:GetAttribute("TeamID"), plr:GetAttribute("TeamID")
    if myID == nil or theirID == nil then return false end
    return myID ~= theirID
end

local _wallParams = RaycastParams.new()
_wallParams.FilterType = Enum.RaycastFilterType.Exclude
_wallParams.IgnoreWater = true

local _wallIgnore = {}

local function isBehindWall(targetPos, targetChar, wallCheckEnabled, ignoreTransparent)
    if not wallCheckEnabled then return false end
    local cam = workspace.CurrentCamera
    if not cam or not targetPos then return false end
    table.clear(_wallIgnore)
    _wallIgnore[1] = cam
    if lp.Character then _wallIgnore[#_wallIgnore + 1] = lp.Character end
    if targetChar then _wallIgnore[#_wallIgnore + 1] = targetChar end
    _wallParams.FilterDescendantsInstances = _wallIgnore
    local origin = cam.CFrame.Position
    local ok, result = pcall(workspace.Raycast, workspace, origin, targetPos - origin, _wallParams)
    if not (ok and result and result.Instance) then return false end
    if ignoreTransparent and result.Instance.Transparency >= 0.8 then return false end
    return true
end

local function resolveTargetPart(char, mode)
    if not char then return nil end
    local fallback = char:FindFirstChild("HitboxHead") or char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    if mode == "Random" then
        local valid = {}
        for _, n in ipairs(_parts) do
            local p = char:FindFirstChild(n)
            if p and p:IsA("BasePart") then table.insert(valid, p) end
        end
        return valid[math.random(1, math.max(#valid, 1))] or fallback
    elseif mode == "Closest" then
        local cam = workspace.CurrentCamera
        local mousePos = UserInputService:GetMouseLocation()
        local best, bestDist = nil, math.huge
        for _, n in ipairs(_parts) do
            local p = char:FindFirstChild(n)
            if p and p:IsA("BasePart") and cam then
                local sp, on = cam:WorldToViewportPoint(p.Position)
                if on and sp.Z > 0 then
                    local d = (Vector2.new(sp.X, sp.Y) - mousePos).Magnitude
                    if d < bestDist then bestDist, best = d, p end
                end
            end
        end
        return best or fallback
    end
    return char:FindFirstChild(mode) or fallback
end

-- ========== AIMLOCK LOGIC ==========
local AL_LockedTarget = nil
local AL_LockedFighter = nil

local function getHealth(entity)
    if type(entity.GetHealth) == "function" then
        local ok, h = pcall(entity.GetHealth, entity)
        return ok and tonumber(h) or 0
    elseif entity.Health ~= nil then
        return tonumber(entity.Health) or 0
    elseif entity.Humanoid then
        return entity.Humanoid.Health or 0
    end
    return 0
end

local function getTarget()
    if not AimLockSettings.Enabled then return nil, nil end
    local camera = workspace.CurrentCamera
    if not camera then return nil, nil end
    local screenCenter = camera.ViewportSize / 2

    if AL_LockedTarget and not AimLockSettings.StickyAim then
        AL_LockedTarget = nil
        AL_LockedFighter = nil
    end

    if AL_LockedTarget then
        local fighter = AL_LockedFighter
        if not fighter and FighterController and type(FighterController.Objects) == "table" then
            for _, f in pairs(FighterController.Objects) do
                if f and f.Entity and f.Entity.Model and (f.Entity.Model:IsAncestorOf(AL_LockedTarget) or f.Entity.Model == AL_LockedTarget.Parent) then
                    fighter = f; break
                end
            end
        end
        local isAlive = fighter and fighter.Entity and (getHealth(fighter.Entity) > 0)
        if not AimLockSettings.AliveCheck then isAlive = true end
        local ok = fighter and fighter.Player and fighter.Entity and isAlive
        local wallFailed = false
        if ok then
            wallFailed = isBehindWall(AL_LockedTarget.Position, fighter.Entity.Model, AimLockSettings.VisibleCheck, true) and true or false
        end

        local outOfRange = false
        if ok and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") and fighter.Entity.Model and fighter.Entity.Model:FindFirstChild("HumanoidRootPart") then
            if (fighter.Entity.Model.HumanoidRootPart.Position - lp.Character.HumanoidRootPart.Position).Magnitude > AimLockSettings.Distance then
                outOfRange = true
            end
        end

        local sp, onScreen = camera:WorldToViewportPoint(AL_LockedTarget.Position)
        local outOfFov = false
        if AimLockSettings.FovEnabled then
            local sDist = (AimLockSettings.FovShape == "Square")
                and math.max(math.abs(sp.X - screenCenter.X), math.abs(sp.Y - screenCenter.Y))
                or (Vector2.new(sp.X, sp.Y) - screenCenter).Magnitude
            if sDist > AimLockSettings.FovSize then
                outOfFov = true
            end
        end

        if not ok or wallFailed or outOfRange or not onScreen or outOfFov then
            AL_LockedTarget = nil
            AL_LockedFighter = nil
        end
    end

    if not AL_LockedTarget then
        local best, bestFighter = nil, nil
        local bestDist = AimLockSettings.FovEnabled and AimLockSettings.FovSize or math.huge
        if not FighterController or type(FighterController.Objects) ~= "table" then return nil, nil end
        for _, fighter in pairs(FighterController.Objects) do
            local isAlive = fighter.Entity and (getHealth(fighter.Entity) > 0)
            if not AimLockSettings.AliveCheck then isAlive = true end
            if fighter ~= FighterController.LocalFighter and fighter.Entity and isAlive and isEnemy(fighter.Player, AimLockSettings.TeamCheck) then
                local char = fighter.Entity.Model
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") then
                    local worldDist = (hrp.Position - lp.Character.HumanoidRootPart.Position).Magnitude
                    if worldDist <= AimLockSettings.Distance then
                        local part = resolveTargetPart(char, AimLockSettings.TargetPart)
                        if part then
                            local sp, onScreen = camera:WorldToViewportPoint(part.Position)
                            if onScreen and not isBehindWall(part.Position, char, AimLockSettings.VisibleCheck, true) then
                                local mouseDist = (AimLockSettings.FovShape == "Square")
                                    and math.max(math.abs(sp.X - screenCenter.X), math.abs(sp.Y - screenCenter.Y))
                                    or (Vector2.new(sp.X, sp.Y) - screenCenter).Magnitude
                                if mouseDist <= bestDist then
                                    bestDist = mouseDist
                                    best = part
                                    bestFighter = fighter
                                end
                            end
                        end
                    end
                end
            end
        end
        AL_LockedTarget = best
        AL_LockedFighter = bestFighter
    end

    return AL_LockedTarget, AL_LockedFighter
end

pcall(function() RunService:UnbindFromRenderStep("AimLockLate") end)
if CameraController and CameraController.Rotation then
    RunService:BindToRenderStep("AimLockLate", Enum.RenderPriority.Last.Value, function()
        if CameraController.IsFrozen or not AimLockSettings.Enabled then return end
        local _now = os.clock()
        if _now - (getgenv()._ALSL_alT or 0) >= 0.05 or not (getgenv()._ALSL_alTarget and getgenv()._ALSL_alTarget.Parent) then
            getgenv()._ALSL_alT = _now
            local t, f = getTarget()
            getgenv()._ALSL_alTarget, getgenv()._ALSL_alFighter = t, f
        end
        local target, targetFighter = getgenv()._ALSL_alTarget, getgenv()._ALSL_alFighter
        if not target then return end

        local camera = workspace.CurrentCamera
        if not camera then return end
        local targetPos = target.Position
        if AimLockSettings.Prediction then
            local mdl = targetFighter and targetFighter.Entity and targetFighter.Entity.Model
            local root = mdl and mdl:FindFirstChild("HumanoidRootPart") or target
            local vel = root.AssemblyLinearVelocity
            local dx = math.max(AimLockSettings.PredX, 1)
            local dy = math.max(AimLockSettings.PredY, 1)
            targetPos = targetPos + Vector3.new(vel.X / dx, vel.Y / dy, vel.Z / dx)
        end

        local camOrigin = camera.CFrame.Position
        local offset = targetPos - camOrigin
        if offset.Magnitude < 0.001 then return end
        local dir = offset.Unit
        local targetRot = Vector2.new(math.asin(math.clamp(dir.Y, -1, 1)), math.atan2(-dir.X, -dir.Z))
        local current = CameraController.Rotation
        local diffYaw = (targetRot.Y - current.Y + math.pi) % (2 * math.pi) - math.pi
        local diffPitch = math.clamp(targetRot.X, -1.5690509975429023, 1.5690509975429023) - current.X

        local stepYaw, stepPitch = diffYaw, diffPitch
        if AimLockSettings.Smoothing then
            local sens = math.clamp(AimLockSettings.Sensitivity, 0, 2)
            stepYaw = diffYaw * math.clamp(sens / (1 + AimLockSettings.SmoothX), 0, 1)
            stepPitch = diffPitch * math.clamp(sens / (1 + AimLockSettings.SmoothY), 0, 1)
        end

        local newRot = Vector2.new(math.clamp(current.X + stepPitch, -1.5690509975429023, 1.5690509975429023), current.Y + stepYaw)
        local oldCF = CFrame.Angles(0, current.Y, 0) * CFrame.Angles(current.X, 0, 0)
        local newCF = CFrame.Angles(0, newRot.Y, 0) * CFrame.Angles(newRot.X, 0, 0)
        local delta = newCF * oldCF:Inverse()
        camera.CFrame = CFrame.new(camOrigin) * (delta * camera.CFrame.Rotation)
        CameraController.Rotation = newRot
    end)
end

-- ========== SILENT AIM (Raycast Hook - NewModpack) ==========
if type(getgenv()._KETY_NCChains) == "table" then
    table.clear(getgenv()._KETY_NCChains)
    getgenv()._SilentNCHooked = false
end
if not getgenv()._KETY_NCChains and hookmetamethod and newcclosure then
    local chains = {}
    getgenv()._KETY_NCChains = chains
    local realOld
    local installed = false
    local function callReal(self, ...) return realOld(self, ...) end
    getgenv().KETY_HookNamecall = function(methods, make)
        if not installed then
            installed = true
            realOld = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                local ch = chains[getnamecallmethod()]
                if ch then return ch(self, ...) end
                return realOld(self, ...)
            end))
        end
        for i = 1, #methods do
            local m = methods[i]
            chains[m] = make(chains[m] or callReal)
        end
    end
end

local saConn = nil
do
    local isInsideRaycastHook = false

    local function checkTeam(plr)
        if not plr or plr == lp then return false end
        local cfg = getgenv().SilentConfig
        if not (cfg and cfg.TeamCheck) then return true end
        return isEnemy(plr, true)
    end

    local function getClosestTarget(maxFOV, partMode)
        local cfg = getgenv().SilentConfig
        local closest, closestDist = nil, (maxFOV == 100 and 500 or (maxFOV or 300))
        local mousePos = UserInputService:GetMouseLocation()
        local curCam = workspace.CurrentCamera
        if not curCam then return nil end

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp and checkTeam(p) then
                local char = p.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local root = char and char:FindFirstChild("HumanoidRootPart")

                if char and hum and hum.Health > 0 and root then
                    local hitPart = resolveTargetPart(char, partMode) or root
                    if cfg and cfg.WallCheck and hitPart and isBehindWall(hitPart.Position, char, true, false) then
                        continue
                    end
                    local scrPos, onScreen = curCam:WorldToViewportPoint(hitPart.Position)
                    if onScreen and scrPos.Z > 0 then
                        local fovDist = (Vector2.new(scrPos.X, scrPos.Y) - mousePos).Magnitude
                        if fovDist <= closestDist then
                            closest = hitPart
                            closestDist = fovDist
                        end
                    end
                end
            end
        end
        return closest
    end

    local saCurrentTarget = nil
    local lastSaTargetUpdate = 0
    saConn = RunService.Heartbeat:Connect(function()
        local cfg = getgenv().SilentConfig
        if not cfg or not cfg.Enabled then
            saCurrentTarget = nil
            return
        end
        local now = tick()
        if now - lastSaTargetUpdate < 0.05 then return end
        lastSaTargetUpdate = now

        local target = getClosestTarget(cfg.SilentFOV, cfg.SilentTargetPart)
        if target then
            local tModel = target:IsA("Model") and target or target:FindFirstAncestorOfClass("Model")
            local tPlr = tModel and Players:GetPlayerFromCharacter(tModel)
            if tPlr and not checkTeam(tPlr) then
                saCurrentTarget = nil
                return
            end
        end
        saCurrentTarget = target
    end)

    getgenv()._ALSL_InstallSilent = function()
    if getgenv().KETY_HookNamecall and checkcaller and not getgenv()._SilentNCHooked then
        getgenv()._SilentNCHooked = true
        getgenv().KETY_HookNamecall({"Raycast", "raycast"}, function(old)
            return function(self, ...)
                local cfg = getgenv().SilentConfig
                if self ~= workspace or not cfg or not cfg.Enabled or not saCurrentTarget or isInsideRaycastHook or checkcaller() then
                    return old(self, ...)
                end
                local origin, direction = ...
                if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then
                    return old(self, ...)
                end
                if math.abs(direction.X) < 0.01 and math.abs(direction.Z) < 0.01 and direction.Y < -5 then
                    return old(self, ...)
                end
                local mag = direction.Magnitude
                if mag < 15 or not saCurrentTarget.Parent then
                    return old(self, ...)
                end
                if math.random(1, 100) <= (cfg.SilentHitChance or 100) then
                    local delta = saCurrentTarget.Position - origin
                    if delta.Magnitude > 0.001 then
                        local resultDir = delta.Unit * mag
                        return old(self, origin, resultDir, select(3, ...))
                    end
                end
                return old(self, ...)
            end
        end)
    end
    end
end

-- ========== ESP LOGIC (NewModpack) ==========
local DeflectingPlayers = {}
getgenv().DeflectingPlayers = DeflectingPlayers
local function isPlayerParrying(player)
    if not player then return false end
    local endTime = DeflectingPlayers[player]
    return endTime and tick() < endTime
end
getgenv()._isPlayerParrying = isPlayerParrying

local function getPlayerFromObj(obj)
    local char = obj:FindFirstAncestorOfClass("Model")
    return char and Players:GetPlayerFromCharacter(char)
end

getgenv()._KETY_OnEmit = function(self)
    local espCfg = getgenv().espSettings
    local rageCfg = getgenv().RageSettings
    local wantKatana = (espCfg and espCfg.MasterEnabled and espCfg.Katana) or (rageCfg and rageCfg.Enabled and rageCfg.AntiKatana)
    if not wantKatana then return end
    if typeof(self) == "Instance" and self.Name == "bigstar" then
        local p = getPlayerFromObj(self)
        if p then
            if not getgenv().DeflectingStartTimes then getgenv().DeflectingStartTimes = {} end
            local now = tick()
            if not DeflectingPlayers[p] or DeflectingPlayers[p] <= now then
                getgenv().DeflectingStartTimes[p] = now
            end
            DeflectingPlayers[p] = now + 1
        end
    end
end

getgenv()._KETY_OnClear = function(self)
    local espCfg = getgenv().espSettings
    local rageCfg = getgenv().RageSettings
    local wantKatana = (espCfg and espCfg.MasterEnabled and espCfg.Katana) or (rageCfg and rageCfg.Enabled and rageCfg.AntiKatana)
    if not wantKatana then return end
    if typeof(self) == "Instance" and self.Name == "bigstar" then
        local p = getPlayerFromObj(self)
        if p then DeflectingPlayers[p] = 0 end
    end
end

getgenv()._ALSL_EnsureParticleHook = function()
    if getgenv().ParticleHooked or not hookfunction then return end
    getgenv().ParticleHooked = true
    local _wrap = newcclosure or function(f) return f end
    local _tempPE = Instance.new("ParticleEmitter")
    local oldEmit; oldEmit = hookfunction(_tempPE.Emit, _wrap(function(self, count)
        local fn = getgenv()._KETY_OnEmit
        if fn then fn(self) end
        return oldEmit(self, count)
    end))
    local oldClear; oldClear = hookfunction(_tempPE.Clear, _wrap(function(self)
        local fn = getgenv()._KETY_OnClear
        if fn then fn(self) end
        return oldClear(self)
    end))
    _tempPE:Destroy()
end

local SeasonLibrary = nil
task.delay(0.8, function()
    pcall(function()
        SeasonLibrary = require(ReplicatedStorage.Modules:WaitForChild("SeasonLibrary", 5))
    end)
end)

local function getESPContainerParent()
    local success, hui = pcall(function() return gethui() end)
    if success and hui then return hui end
    if CoreGui then return CoreGui end
    return lp:WaitForChild("PlayerGui")
end

if getgenv().MyKETYESP then
    getgenv().MyKETYESP:Destroy()
end
local espScreenGui = Instance.new("ScreenGui")
espScreenGui.Name = "KETY_ESP_UI"
espScreenGui.ResetOnSpawn = false
espScreenGui.IgnoreGuiInset = true
espScreenGui.Parent = getESPContainerParent()
getgenv().MyKETYESP = espScreenGui

local espContainer = Instance.new("Frame")
espContainer.Name = "ESP_Container"
espContainer.Size = UDim2.new(1, 0, 1, 0)
espContainer.BackgroundTransparency = 1
espContainer.Parent = espScreenGui

local _espFont = (Drawing and Drawing.Fonts and Drawing.Fonts.UI) or Enum.Font.Code
local espCache = {}

local espSettings = {
    MasterEnabled = false,
    Box = false, BoxColor = Color3.fromRGB(255, 255, 255), BoxType = "Full",
    BoxFill = false, BoxFillColor = Color3.fromRGB(255, 255, 255), BoxFillImage = false, BoxFillImageID = "",
    Distance = false, DistanceColor = Color3.fromRGB(255, 255, 255),
    Weapon = false, WeaponColor = Color3.fromRGB(255, 255, 255),
    Ammo = false, AmmoColor = Color3.fromRGB(255, 255, 255),
    Rank = false,
    Katana = false, KatanaColor = Color3.fromRGB(255, 255, 255),
    Bone = false, BoneColor = Color3.fromRGB(255, 255, 255),
    Tracer = false, TracerColor = Color3.fromRGB(255, 255, 255),
    Name = false, NameColor = Color3.fromRGB(255, 255, 255),
    HP = false, HPColor = Color3.fromRGB(50, 255, 50),
    TextStrokeColor = Color3.fromRGB(0, 0, 0),
    WallESP = false,
    WallESPColor = Color3.fromRGB(255, 80, 80),
    WallESPNoWallColor = Color3.fromRGB(80, 255, 80),
    WallESPTransparency = 0.5,
}
getgenv().espSettings = espSettings
getgenv().ESPSettings_TeamCheck = false

local teamEspCache = {}
local teamEspSettings = {
    Enabled = false,
    Box = true, BoxColor = Color3.fromRGB(0, 200, 255), BoxType = "Full",
    Name = true, NameColor = Color3.fromRGB(0, 200, 255),
    HP = false, HPColor = Color3.fromRGB(50, 255, 50),
    Tracer = false, TracerColor = Color3.fromRGB(0, 200, 255),
    TextStrokeColor = Color3.fromRGB(0, 0, 0),
}

local _strokeCache = setmetatable({}, { __mode = "k" })
local function safeSetStrokeColor(target, color)
    if typeof(target) == "Instance" then
        local s = _strokeCache[target]
        if s == nil then
            s = target:FindFirstChildOfClass("UIStroke") or false
            _strokeCache[target] = s
        end
        if s and s.Color ~= color then
            s.Color = color
        end
    end
end

local function createEspLine()
    local line = Instance.new("Frame")
    line.BorderSizePixel = 0
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.ZIndex = 0
    line.Visible = false
    line.Parent = espContainer
    local stroke = Instance.new("UIStroke")
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Color = Color3.new(0, 0, 0)
    stroke.Thickness = 1
    stroke.Parent = line
    return line
end

local function drawEspLine(frame, p1, p2, color)
    local dir = p2 - p1
    frame.Position = UDim2.new(0, (p1.X + p2.X) / 2, 0, (p1.Y + p2.Y) / 2)
    frame.Size = UDim2.new(0, dir.Magnitude, 0, 1)
    frame.Rotation = math.deg(math.atan2(dir.Y, dir.X))
    frame.BackgroundColor3 = color
    frame.Visible = true
end

local function createPlayerEsp(p)
    if espCache[p] then return end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "WeaponInfo"
    billboard.Size = UDim2.new(0, 200, 0, 60)
    billboard.StudsOffset = Vector3.new(0, -4.5, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 5000
    billboard.Enabled = false
    billboard.Parent = espScreenGui

    local ammoText = Instance.new("TextLabel")
    ammoText.Size = UDim2.new(0, 200, 0, 16)
    ammoText.AnchorPoint = Vector2.new(0.5, 1)
    ammoText.BackgroundTransparency = 1
    ammoText.TextStrokeTransparency = 1
    ammoText.TextSize = 8
    ammoText.Font = _espFont
    ammoText.RichText = true
    ammoText.Visible = false
    ammoText.Parent = espContainer
    Instance.new("UIStroke", ammoText)

    local rankIcon = Instance.new("ImageLabel")
    rankIcon.BackgroundTransparency = 1
    rankIcon.Size = UDim2.new(0, 30, 0, 30)
    rankIcon.AnchorPoint = Vector2.new(0.5, 1)
    rankIcon.Visible = false
    rankIcon.Parent = espContainer

    local weaponText = Instance.new("TextLabel")
    weaponText.Size = UDim2.new(1, 0, 0.5, 0)
    weaponText.Position = UDim2.new(0, 0, 0.5, 0)
    weaponText.BackgroundTransparency = 1
    weaponText.TextStrokeTransparency = 1
    weaponText.TextSize = 8
    weaponText.Font = _espFont
    weaponText.RichText = true
    weaponText.Visible = false
    weaponText.Parent = billboard
    Instance.new("UIStroke", weaponText)

    local hpBarBg = Instance.new("Frame")
    hpBarBg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    hpBarBg.BorderSizePixel = 1
    hpBarBg.BorderColor3 = Color3.new(0, 0, 0)
    hpBarBg.Visible = false
    hpBarBg.Parent = espContainer
    local hpBarFill = Instance.new("Frame")
    hpBarFill.BorderSizePixel = 0
    hpBarFill.Parent = hpBarBg

    espCache[p] = {
        NameTag = Instance.new("TextLabel"),
        DistanceTag = Instance.new("TextLabel"),
        BoxLines = {
            TL_H = createEspLine(), TL_V = createEspLine(),
            TR_H = createEspLine(), TR_V = createEspLine(),
            BL_H = createEspLine(), BL_V = createEspLine(),
            BR_H = createEspLine(), BR_V = createEspLine()
        },
        BoxFill = Instance.new("ImageLabel"),
        Tracer = createEspLine(),
        WeaponBillboard = billboard,
        WeaponText = weaponText,
        AmmoText = ammoText,
        RankIcon = rankIcon,
        HPBarBg = hpBarBg,
        HPBarFill = hpBarFill,
        lastChar = nil,
        boneRefs = {},
        Bones = {
            Head_Torso = createEspLine(),
            Torso_LArm = createEspLine(),
            Torso_RArm = createEspLine(),
            Torso_LLeg = createEspLine(),
            Torso_RLeg = createEspLine()
        }
    }

    local c = espCache[p]
    c.NameTag.BackgroundTransparency = 1; c.NameTag.Font = _espFont; c.NameTag.TextSize = 8; c.NameTag.TextStrokeTransparency = 1; c.NameTag.Visible = false; c.NameTag.Size = UDim2.new(0, 200, 0, 16); c.NameTag.AnchorPoint = Vector2.new(0.5, 1); c.NameTag.Parent = espContainer
    Instance.new("UIStroke", c.NameTag)
    c.DistanceTag.BackgroundTransparency = 1; c.DistanceTag.Font = _espFont; c.DistanceTag.TextSize = 8; c.DistanceTag.TextStrokeTransparency = 1; c.DistanceTag.Visible = false; c.DistanceTag.Size = UDim2.new(0, 200, 0, 16); c.DistanceTag.AnchorPoint = Vector2.new(0.5, 0); c.DistanceTag.Parent = espContainer
    Instance.new("UIStroke", c.DistanceTag)

    c.BoxFill.BackgroundTransparency = 0.5; c.BoxFill.BorderSizePixel = 0; c.BoxFill.Visible = false; c.BoxFill.Parent = espContainer
end

local function clearPlayerEsp(p)
    if espCache[p] then
        local c = espCache[p]
        if c.NameTag then c.NameTag:Destroy() end
        if c.DistanceTag then c.DistanceTag:Destroy() end
        if c.BoxFill then c.BoxFill:Destroy() end
        for _, l in pairs(c.BoxLines or {}) do l:Destroy() end
        if c.Tracer then c.Tracer:Destroy() end
        if c.WeaponBillboard then c.WeaponBillboard:Destroy() end
        if c.AmmoText then c.AmmoText:Destroy() end
        if c.RankIcon then c.RankIcon:Destroy() end
        if c.HPBarBg then c.HPBarBg:Destroy() end
        for _, b in pairs(c.Bones) do b:Destroy() end
        espCache[p] = nil
    end
    if teamEspCache[p] then
        local t = teamEspCache[p]
        if t.NameTag then t.NameTag:Destroy() end
        if t.BoxFill then t.BoxFill:Destroy() end
        if t.Tracer then t.Tracer:Destroy() end
        if t.HPBarBg then t.HPBarBg:Destroy() end
        for _, l in pairs(t.BoxLines or {}) do l:Destroy() end
        teamEspCache[p] = nil
    end
end

local function createTeamPlayerEsp(p)
    if teamEspCache[p] then return end
    local c = {}
    c.NameTag = Instance.new("TextLabel")
    c.NameTag.BackgroundTransparency = 1
    c.NameTag.Font = _espFont
    c.NameTag.TextSize = 8
    c.NameTag.TextStrokeTransparency = 1
    c.NameTag.Visible = false
    c.NameTag.Size = UDim2.new(0, 200, 0, 16)
    c.NameTag.AnchorPoint = Vector2.new(0.5, 1)
    c.NameTag.Parent = espContainer
    Instance.new("UIStroke", c.NameTag)

    c.BoxLines = {
        TL_H = createEspLine(), TL_V = createEspLine(),
        TR_H = createEspLine(), TR_V = createEspLine(),
        BL_H = createEspLine(), BL_V = createEspLine(),
        BR_H = createEspLine(), BR_V = createEspLine()
    }

    c.BoxFill = Instance.new("ImageLabel")
    c.BoxFill.BackgroundTransparency = 0.7
    c.BoxFill.BorderSizePixel = 0
    c.BoxFill.Visible = false
    c.BoxFill.Parent = espContainer

    c.Tracer = createEspLine()

    c.HPBarBg = Instance.new("Frame")
    c.HPBarBg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    c.HPBarBg.BorderSizePixel = 1
    c.HPBarBg.BorderColor3 = Color3.new(0, 0, 0)
    c.HPBarBg.Visible = false
    c.HPBarBg.Parent = espContainer
    c.HPBarFill = Instance.new("Frame")
    c.HPBarFill.BorderSizePixel = 0
    c.HPBarFill.Parent = c.HPBarBg

    teamEspCache[p] = c
end

local _espConns = {}
_espConns[#_espConns + 1] = Players.PlayerRemoving:Connect(clearPlayerEsp)
for _, p in pairs(Players:GetPlayers()) do
    if p ~= lp then
        _espConns[#_espConns + 1] = p.CharacterAdded:Connect(function() clearPlayerEsp(p) end)
    end
end
_espConns[#_espConns + 1] = Players.PlayerAdded:Connect(function(p)
    _espConns[#_espConns + 1] = p.CharacterAdded:Connect(function() clearPlayerEsp(p) end)
end)

local function getBonePos(ref, cam)
    if ref and cam then
        local pos, onScreen = cam:WorldToViewportPoint(ref.Position)
        if onScreen then return Vector2.new(pos.X, pos.Y) end
    end
    return nil
end

local function updateBoneRefs(cache, char)
    if cache.lastChar == char then return end
    cache.lastChar = char
    cache.boneRefs = {
        Head = char:FindFirstChild("Head"),
        Torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart"),
        LArm = char:FindFirstChild("LeftLowerArm") or char:FindFirstChild("Left Arm"),
        RArm = char:FindFirstChild("RightLowerArm") or char:FindFirstChild("Right Arm"),
        LLeg = char:FindFirstChild("LeftLowerLeg") or char:FindFirstChild("Left Leg"),
        RLeg = char:FindFirstChild("RightLowerLeg") or char:FindFirstChild("Right Leg"),
    }
end

local function isPlayerBehindWall(char)
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    return isBehindWall(root.Position, char, true, false)
end

local wallEspHighlightCache = {}

local function getOrCreateHighlight(p, char)
    local h = wallEspHighlightCache[p]
    if h and h.Parent == char then return h end
    if h then h:Destroy() end
    local nh = Instance.new("Highlight")
    nh.Name = "KETY_WallESP"
    nh.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    nh.FillTransparency = espSettings.WallESPTransparency
    nh.OutlineTransparency = espSettings.WallESPTransparency
    nh.Parent = char
    wallEspHighlightCache[p] = nh
    return nh
end

local function clearHighlight(p)
    local h = wallEspHighlightCache[p]
    if h then
        h:Destroy()
        wallEspHighlightCache[p] = nil
    end
end

local function hidePlayerEspCache(c)
    if not c or c._isHidden then return end
    c._isHidden = true
    c.NameTag.Visible = false
    c.DistanceTag.Visible = false
    if c.BoxFill then c.BoxFill.Visible = false end
    for _, l in pairs(c.BoxLines or {}) do l.Visible = false end
    c.Tracer.Visible = false
    c.WeaponBillboard.Enabled = false
    if c.AmmoText then c.AmmoText.Visible = false end
    if c.RankIcon then c.RankIcon.Visible = false end
    if c.HPBarBg then c.HPBarBg.Visible = false end
    for _, b in pairs(c.Bones) do b.Visible = false end
end

local _wallCheckCache = {}
local _espLastTime = 0
local _espWasDisabled = true
_espConns[#_espConns + 1] = RunService.Heartbeat:Connect(function()
    if not espSettings.MasterEnabled then
        if not _espWasDisabled then
            _espWasDisabled = true
            for p, c in pairs(espCache) do
                hidePlayerEspCache(c)
                clearHighlight(p)
            end
            for p in pairs(wallEspHighlightCache) do clearHighlight(p) end
        end
        return
    end
    _espWasDisabled = false

    local now = tick()
    if now - _espLastTime < 0.03 then return end
    _espLastTime = now

    local cam = workspace.CurrentCamera
    if not cam then return end

    for _, p in pairs(Players:GetPlayers()) do
        if p == lp then continue end

        local char = p.Character
        local hum = char and char:FindFirstChild("Humanoid")
        local rootPart = char and char:FindFirstChild("HumanoidRootPart")
        local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HitboxHead") or rootPart)

        if not char or not hum or hum.Health <= 0 or not rootPart or not head or not isEnemy(p, getgenv().ESPSettings_TeamCheck) then
            hidePlayerEspCache(espCache[p])
            clearHighlight(p)
            continue
        end

        if espSettings.WallESP then
            local hl = getOrCreateHighlight(p, char)
            local wc = _wallCheckCache[p]
            if not wc or now - wc.t > 0.15 then
                wc = { t = now, v = isPlayerBehindWall(char) }
                _wallCheckCache[p] = wc
            end
            local targetColor = wc.v and espSettings.WallESPColor or espSettings.WallESPNoWallColor
            local targetTrans = espSettings.WallESPTransparency
            if not hl.Enabled then hl.Enabled = true end
            if hl.FillColor ~= targetColor then
                hl.FillColor = targetColor
                hl.OutlineColor = targetColor
            end
            if hl.FillTransparency ~= targetTrans then
                hl.FillTransparency = targetTrans
                hl.OutlineTransparency = targetTrans
            end
        else
            clearHighlight(p)
        end

        createPlayerEsp(p)
        local cache = espCache[p]
        cache._isHidden = false

        local rootPos, onScreen = cam:WorldToViewportPoint(rootPart.Position)
        local distance = math.floor((cam.CFrame.Position - rootPart.Position).Magnitude)

        if espSettings.Weapon or espSettings.Ammo then
            cache.WeaponBillboard.Adornee = rootPart
            cache.WeaponBillboard.Enabled = true

            local fighter = nil
            if FighterController and typeof(FighterController.GetFighter) == "function" then
                fighter = FighterController:GetFighter(p)
            end

            if espSettings.Weapon then
                cache.WeaponText.TextColor3 = espSettings.WeaponColor
                safeSetStrokeColor(cache.WeaponText, espSettings.TextStrokeColor or Color3.fromRGB(0, 0, 0))
                local weaponName = "None"
                if fighter and fighter.EquippedItem then
                    weaponName = fighter.EquippedItem.Name
                end
                cache.WeaponText.Text = weaponName
                cache.WeaponText.Visible = true
            else
                cache.WeaponText.Visible = false
            end

            if espSettings.Ammo then
                cache.AmmoText.TextColor3 = espSettings.AmmoColor
                safeSetStrokeColor(cache.AmmoText, espSettings.TextStrokeColor or Color3.fromRGB(0, 0, 0))
                local ammoStr = ""
                if fighter and fighter.EquippedItem then
                    local ammo = fighter.EquippedItem:Get("Ammo")
                    local reserve = fighter.EquippedItem:Get("AmmoReserve")
                    if ammo then
                        ammoStr = string.format("Ammo: %d / %s", ammo, reserve or "0")
                    end
                end
                if ammoStr ~= "" then
                    cache.AmmoText.Text = ammoStr
                    cache.AmmoText.Visible = true
                else
                    cache.AmmoText.Visible = false
                end
            else
                cache.AmmoText.Visible = false
            end
        else
            cache.WeaponBillboard.Enabled = false
            cache.AmmoText.Visible = false
        end

        if onScreen then
            local headWorld = rootPart.Position + Vector3.new(0, 3.2, 0)
            local feetWorld = rootPart.Position + Vector3.new(0, -3.2, 0)
            local headScreen = cam:WorldToViewportPoint(headWorld)
            local feetScreen = cam:WorldToViewportPoint(feetWorld)
            local height = math.abs(headScreen.Y - feetScreen.Y)
            local width = height / 1.7

            local topPos = Vector2.new(rootPos.X, headScreen.Y)
            local botPos = Vector2.new(rootPos.X, feetScreen.Y)
            local currentTopY = topPos.Y - 5

            if espSettings.Name then
                local text = p.Name
                local color = espSettings.NameColor
                if espSettings.Katana and isPlayerParrying(p) then
                    text = text .. " [Parrying]"
                    color = espSettings.KatanaColor
                end
                cache.NameTag.Text = text
                cache.NameTag.TextColor3 = color
                safeSetStrokeColor(cache.NameTag, espSettings.TextStrokeColor or Color3.fromRGB(0, 0, 0))
                cache.NameTag.Position = UDim2.new(0, topPos.X, 0, currentTopY)
                cache.NameTag.Visible = true
                currentTopY = currentTopY - 10
            else
                cache.NameTag.Visible = false
            end

            if cache.AmmoText.Visible then
                cache.AmmoText.Position = UDim2.new(0, topPos.X, 0, currentTopY)
                currentTopY = currentTopY - 10
            end

            if espSettings.Rank and SeasonLibrary then
                local eloStat = p:FindFirstChild("CustomLeaderstats") and p.CustomLeaderstats:FindFirstChild("Current ELO")
                if eloStat and eloStat.Value then
                    local elo = eloStat.Value
                    if cache._lastElo ~= elo then
                        cache._lastElo = elo
                        local lbRank = nil
                        pcall(function() lbRank = SeasonLibrary:GetHighestELOLeaderboardRanking(elo, p.UserId) end)
                        local rankName = nil
                        pcall(function() rankName = SeasonLibrary:GetRank(elo, p.UserId, lbRank) end)
                        local rankInfo = rankName and SeasonLibrary.CurrentSeason.RankProfile.Ranks[rankName]
                        cache._cachedRankImage = rankInfo and rankInfo.Image or false
                    end
                    if cache._cachedRankImage then
                        cache.RankIcon.Image = cache._cachedRankImage
                        cache.RankIcon.Position = UDim2.new(0, topPos.X, 0, currentTopY)
                        cache.RankIcon.Visible = true
                    else
                        cache.RankIcon.Visible = false
                    end
                else
                    cache.RankIcon.Visible = false
                end
            else
                cache.RankIcon.Visible = false
            end

            if espSettings.Box then
                local tl = Vector2.new(topPos.X - (width / 2), topPos.Y)
                local tr = Vector2.new(topPos.X + (width / 2), topPos.Y)
                local bl = Vector2.new(topPos.X - (width / 2), botPos.Y)
                local br = Vector2.new(topPos.X + (width / 2), botPos.Y)

                if espSettings.BoxType == "Corner" then
                    local len = math.min(width, height) / 3
                    drawEspLine(cache.BoxLines.TL_H, tl, tl + Vector2.new(len, 0), espSettings.BoxColor)
                    drawEspLine(cache.BoxLines.TL_V, tl, tl + Vector2.new(0, len), espSettings.BoxColor)
                    drawEspLine(cache.BoxLines.TR_H, tr - Vector2.new(len, 0), tr, espSettings.BoxColor)
                    drawEspLine(cache.BoxLines.TR_V, tr, tr + Vector2.new(0, len), espSettings.BoxColor)
                    drawEspLine(cache.BoxLines.BL_H, bl, bl + Vector2.new(len, 0), espSettings.BoxColor)
                    drawEspLine(cache.BoxLines.BL_V, bl - Vector2.new(0, len), bl, espSettings.BoxColor)
                    drawEspLine(cache.BoxLines.BR_H, br - Vector2.new(len, 0), br, espSettings.BoxColor)
                    drawEspLine(cache.BoxLines.BR_V, br - Vector2.new(0, len), br, espSettings.BoxColor)
                else
                    drawEspLine(cache.BoxLines.TL_H, tl, tr, espSettings.BoxColor)
                    drawEspLine(cache.BoxLines.BL_H, bl, br, espSettings.BoxColor)
                    drawEspLine(cache.BoxLines.TL_V, tl, bl, espSettings.BoxColor)
                    drawEspLine(cache.BoxLines.TR_V, tr, br, espSettings.BoxColor)
                    cache.BoxLines.TR_H.Visible = false
                    cache.BoxLines.BL_V.Visible = false
                    cache.BoxLines.BR_H.Visible = false
                    cache.BoxLines.BR_V.Visible = false
                end

                local strokeColor = espSettings.TextStrokeColor or Color3.fromRGB(0, 0, 0)
                for _, l in pairs(cache.BoxLines) do
                    safeSetStrokeColor(l, strokeColor)
                end

                if espSettings.BoxFill then
                    if espSettings.BoxFillImage and espSettings.BoxFillImageID ~= "" then
                        cache.BoxFill.Image = "rbxassetid://" .. espSettings.BoxFillImageID
                        cache.BoxFill.ImageColor3 = Color3.new(1, 1, 1)
                        cache.BoxFill.BackgroundColor3 = espSettings.BoxFillColor
                        cache.BoxFill.BackgroundTransparency = 1
                        cache.BoxFill.ImageTransparency = 0.5
                    else
                        cache.BoxFill.Image = ""
                        cache.BoxFill.BackgroundColor3 = espSettings.BoxFillColor
                        cache.BoxFill.BackgroundTransparency = 0.5
                    end
                    cache.BoxFill.Size = UDim2.new(0, width, 0, height)
                    cache.BoxFill.Position = UDim2.new(0, topPos.X - (width / 2), 0, topPos.Y)
                    cache.BoxFill.Visible = true
                else
                    cache.BoxFill.Visible = false
                end
            else
                for _, line in pairs(cache.BoxLines) do line.Visible = false end
                if cache.BoxFill then cache.BoxFill.Visible = false end
            end

            if espSettings.HP and cache.HPBarBg then
                local hpW = 2
                cache.HPBarBg.Size = UDim2.new(0, hpW, 0, height)
                cache.HPBarBg.Position = UDim2.new(0, topPos.X - (width / 2) - hpW - 4, 0, topPos.Y)
                local hpPct = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
                cache.HPBarFill.Size = UDim2.new(1, 0, hpPct, 0)
                cache.HPBarFill.Position = UDim2.new(0, 0, 1 - hpPct, 0)
                cache.HPBarFill.BackgroundColor3 = Color3.new(1 - hpPct, hpPct, 0)
                cache.HPBarBg.BorderColor3 = espSettings.TextStrokeColor or Color3.fromRGB(0, 0, 0)
                cache.HPBarBg.Visible = true
                cache.HPBarFill.Visible = true
            elseif cache.HPBarBg then
                cache.HPBarBg.Visible = false
            end

            if espSettings.Distance then
                local hpPctInt = math.floor((hum.Health / hum.MaxHealth) * 100)
                cache.DistanceTag.Text = string.format("[ %dm ] [ %d%% ]", distance, hpPctInt)
                cache.DistanceTag.TextColor3 = espSettings.DistanceColor
                safeSetStrokeColor(cache.DistanceTag, espSettings.TextStrokeColor or Color3.fromRGB(0, 0, 0))
                cache.DistanceTag.Position = UDim2.new(0, topPos.X, 0, botPos.Y + 2)
                cache.DistanceTag.Visible = true

                if cache.WeaponBillboard.Enabled then
                    cache.WeaponBillboard.StudsOffset = Vector3.new(0, -4.5 - ((botPos.Y - topPos.Y) / 100), 0)
                end
            else
                cache.DistanceTag.Visible = false
            end

            if espSettings.Tracer then
                local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
                drawEspLine(cache.Tracer, center, botPos, espSettings.TracerColor)
            else
                cache.Tracer.Visible = false
            end

            if espSettings.Bone then
                updateBoneRefs(cache, char)
                local br = cache.boneRefs
                local h = getBonePos(br.Head, cam)
                local t = getBonePos(br.Torso, cam)
                local la = getBonePos(br.LArm, cam)
                local ra = getBonePos(br.RArm, cam)
                local ll = getBonePos(br.LLeg, cam)
                local rl = getBonePos(br.RLeg, cam)

                if h and t then drawEspLine(cache.Bones.Head_Torso, h, t, espSettings.BoneColor) else cache.Bones.Head_Torso.Visible = false end
                if t and la then drawEspLine(cache.Bones.Torso_LArm, t, la, espSettings.BoneColor) else cache.Bones.Torso_LArm.Visible = false end
                if t and ra then drawEspLine(cache.Bones.Torso_RArm, t, ra, espSettings.BoneColor) else cache.Bones.Torso_RArm.Visible = false end
                if t and ll then drawEspLine(cache.Bones.Torso_LLeg, t, ll, espSettings.BoneColor) else cache.Bones.Torso_LLeg.Visible = false end
                if t and rl then drawEspLine(cache.Bones.Torso_RLeg, t, rl, espSettings.BoneColor) else cache.Bones.Torso_RLeg.Visible = false end
            else
                for _, b in pairs(cache.Bones) do b.Visible = false end
            end
        else
            hidePlayerEspCache(cache)
        end
    end
end)

-- ========== TEAM ESP LOOP (NewModpack) ==========
local _teamEspLastTime = 0
local _teamEspWasDisabled = false
_espConns[#_espConns + 1] = RunService.Heartbeat:Connect(function()
    if not teamEspSettings.Enabled then
        if not _teamEspWasDisabled then
            _teamEspWasDisabled = true
            for _, c in pairs(teamEspCache) do
                c.NameTag.Visible = false
                c.BoxFill.Visible = false
                c.Tracer.Visible = false
                c.HPBarBg.Visible = false
                for _, l in pairs(c.BoxLines or {}) do l.Visible = false end
            end
        end
        return
    end

    local now = tick()
    if now - _teamEspLastTime < 0.03 then return end
    _teamEspLastTime = now

    local cam = workspace.CurrentCamera
    if not cam then return end

    local myID = lp:GetAttribute("TeamID")
    if not myID then
        if not _teamEspWasDisabled then
            _teamEspWasDisabled = true
            for _, c in pairs(teamEspCache) do
                c.NameTag.Visible = false
                c.BoxFill.Visible = false
                c.Tracer.Visible = false
                c.HPBarBg.Visible = false
                for _, l in pairs(c.BoxLines or {}) do l.Visible = false end
            end
        end
        return
    end
    _teamEspWasDisabled = false

    for _, p in pairs(Players:GetPlayers()) do
        if p == lp then continue end

        local theirID = p:GetAttribute("TeamID")
        local isSameTeam = theirID ~= nil and theirID == myID

        local char = p.Character
        local hum = char and char:FindFirstChild("Humanoid")
        local rootPart = char and char:FindFirstChild("HumanoidRootPart")

        if not isSameTeam or not char or not hum or hum.Health <= 0 or not rootPart then
            if teamEspCache[p] then
                local c = teamEspCache[p]
                c.NameTag.Visible = false
                c.BoxFill.Visible = false
                c.Tracer.Visible = false
                c.HPBarBg.Visible = false
                for _, l in pairs(c.BoxLines or {}) do l.Visible = false end
            end
            continue
        end

        createTeamPlayerEsp(p)
        local c = teamEspCache[p]

        local rootPos, onScreen = cam:WorldToViewportPoint(rootPart.Position)
        if not onScreen then
            c.NameTag.Visible = false
            c.BoxFill.Visible = false
            c.Tracer.Visible = false
            c.HPBarBg.Visible = false
            for _, l in pairs(c.BoxLines or {}) do l.Visible = false end
            continue
        end

        local headWorld = rootPart.Position + Vector3.new(0, 3.2, 0)
        local feetWorld = rootPart.Position + Vector3.new(0, -3.2, 0)
        local headScreen = cam:WorldToViewportPoint(headWorld)
        local feetScreen = cam:WorldToViewportPoint(feetWorld)
        local height = math.abs(headScreen.Y - feetScreen.Y)
        local width = height / 1.7

        local topPos = Vector2.new(rootPos.X, headScreen.Y)
        local botPos = Vector2.new(rootPos.X, feetScreen.Y)
        local currentTopY = topPos.Y - 5

        if teamEspSettings.Name then
            c.NameTag.Text = "[TEAM] " .. p.Name
            c.NameTag.TextColor3 = teamEspSettings.NameColor
            safeSetStrokeColor(c.NameTag, teamEspSettings.TextStrokeColor or Color3.fromRGB(0, 0, 0))
            c.NameTag.Position = UDim2.new(0, topPos.X, 0, currentTopY)
            c.NameTag.Visible = true
            currentTopY = currentTopY - 10
        else
            c.NameTag.Visible = false
        end

        if teamEspSettings.Box then
            local tl = Vector2.new(topPos.X - width / 2, topPos.Y)
            local tr = Vector2.new(topPos.X + width / 2, topPos.Y)
            local bl = Vector2.new(topPos.X - width / 2, botPos.Y)
            local br = Vector2.new(topPos.X + width / 2, botPos.Y)

            if teamEspSettings.BoxType == "Corner" then
                local len = math.min(width, height) / 3
                drawEspLine(c.BoxLines.TL_H, tl, tl + Vector2.new(len, 0), teamEspSettings.BoxColor)
                drawEspLine(c.BoxLines.TL_V, tl, tl + Vector2.new(0, len), teamEspSettings.BoxColor)
                drawEspLine(c.BoxLines.TR_H, tr - Vector2.new(len, 0), tr, teamEspSettings.BoxColor)
                drawEspLine(c.BoxLines.TR_V, tr, tr + Vector2.new(0, len), teamEspSettings.BoxColor)
                drawEspLine(c.BoxLines.BL_H, bl, bl + Vector2.new(len, 0), teamEspSettings.BoxColor)
                drawEspLine(c.BoxLines.BL_V, bl - Vector2.new(0, len), bl, teamEspSettings.BoxColor)
                drawEspLine(c.BoxLines.BR_H, br - Vector2.new(len, 0), br, teamEspSettings.BoxColor)
                drawEspLine(c.BoxLines.BR_V, br - Vector2.new(0, len), br, teamEspSettings.BoxColor)
            else
                drawEspLine(c.BoxLines.TL_H, tl, tr, teamEspSettings.BoxColor)
                drawEspLine(c.BoxLines.BL_H, bl, br, teamEspSettings.BoxColor)
                drawEspLine(c.BoxLines.TL_V, tl, bl, teamEspSettings.BoxColor)
                drawEspLine(c.BoxLines.TR_V, tr, br, teamEspSettings.BoxColor)
                c.BoxLines.TR_H.Visible = false
                c.BoxLines.BL_V.Visible = false
                c.BoxLines.BR_H.Visible = false
                c.BoxLines.BR_V.Visible = false
            end
            c.BoxFill.BackgroundColor3 = teamEspSettings.BoxColor
            c.BoxFill.Size = UDim2.new(0, width, 0, height)
            c.BoxFill.Position = UDim2.new(0, topPos.X - width / 2, 0, topPos.Y)
            c.BoxFill.Visible = false
        else
            for _, l in pairs(c.BoxLines) do l.Visible = false end
            c.BoxFill.Visible = false
        end

        if teamEspSettings.HP then
            local hpPct = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
            local hpW = 2
            c.HPBarBg.Size = UDim2.new(0, hpW, 0, height)
            c.HPBarBg.Position = UDim2.new(0, topPos.X - width / 2 - hpW - 4, 0, topPos.Y)
            c.HPBarFill.Size = UDim2.new(1, 0, hpPct, 0)
            c.HPBarFill.Position = UDim2.new(0, 0, 1 - hpPct, 0)
            c.HPBarFill.BackgroundColor3 = Color3.new(1 - hpPct, hpPct, 0)
            c.HPBarBg.Visible = true
        else
            c.HPBarBg.Visible = false
        end

        if teamEspSettings.Tracer then
            local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
            drawEspLine(c.Tracer, center, botPos, teamEspSettings.TracerColor)
        else
            c.Tracer.Visible = false
        end
    end
end)

-- ========== FOV OVERLAY ==========
local fovGui = Instance.new("ScreenGui")
fovGui.Name = "AimLock_FOV_Gui"
fovGui.ResetOnSpawn = false
fovGui.IgnoreGuiInset = true
fovGui.DisplayOrder = 999999
pcall(function() fovGui.Parent = (gethui and gethui()) or CoreGui end)
if not fovGui.Parent then fovGui.Parent = lp:WaitForChild("PlayerGui") end

local fovMainFrame = Instance.new("Frame")
fovMainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
fovMainFrame.BorderSizePixel = 0
fovMainFrame.Visible = false
fovMainFrame.ZIndex = 5
fovMainFrame.Parent = fovGui

local fovCorner = Instance.new("UICorner")
fovCorner.CornerRadius = UDim.new(1, 0)
fovCorner.Parent = fovMainFrame

local fovStroke = Instance.new("UIStroke")
fovStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
fovStroke.Thickness = 1.5
fovStroke.Color = Color3.fromRGB(255, 255, 255)
fovStroke.Parent = fovMainFrame

local fovStrokeGradient = Instance.new("UIGradient")
fovStrokeGradient.Parent = fovStroke

local fovFillGradient = Instance.new("UIGradient")
fovFillGradient.Parent = fovMainFrame

local glowLayers = {}
for _, cfg in ipairs({
    { Thickness = 3,  Transparency = 0.50 },
    { Thickness = 7,  Transparency = 0.70 },
    { Thickness = 13, Transparency = 0.85 },
    { Thickness = 20, Transparency = 0.94 },
}) do
    local gf = Instance.new("Frame")
    gf.AnchorPoint = Vector2.new(0.5, 0.5)
    gf.BackgroundTransparency = 1
    gf.BorderSizePixel = 0
    gf.Visible = false
    gf.ZIndex = 4
    gf.Parent = fovGui

    local gc = Instance.new("UICorner")
    gc.CornerRadius = UDim.new(1, 0)
    gc.Parent = gf

    local gs = Instance.new("UIStroke")
    gs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    gs.Thickness = cfg.Thickness
    gs.Transparency = cfg.Transparency
    gs.Color = Color3.fromRGB(255, 255, 255)
    gs.Parent = gf

    local gg = Instance.new("UIGradient")
    gg.Parent = gs

    table.insert(glowLayers, { Frame = gf, Corner = gc, Stroke = gs, Gradient = gg, BaseTrans = cfg.Transparency })
end

local _fovWasVisible = false
local _lastFovGrad, _lastFovC1, _lastFovC2, _cachedFovSeq = nil, nil, nil, nil
local fovConn = RunService.RenderStepped:Connect(function()
    if not (AimLockSettings.Enabled and AimLockSettings.FovEnabled) then
        if _fovWasVisible then
            _fovWasVisible = false
            fovMainFrame.Visible = false
            for _, g in ipairs(glowLayers) do g.Frame.Visible = false end
        end
        return
    end

    local camera = workspace.CurrentCamera
    if not camera then return end
    _fovWasVisible = true

    local center = camera.ViewportSize / 2
    local baseSize = AimLockSettings.FovSize or 150
    local currentRadius = baseSize
    local style = AimLockSettings.FovStyle or "Smooth"
    local shape = AimLockSettings.FovShape or "Circle"
    local gradRot = 0
    local shapeRot = 0
    local col1 = AimLockSettings.FovColor
    local col2 = AimLockSettings.FovColor2

    if style == "Smooth" then
        currentRadius = baseSize + math.sin(tick() * 2.5) * (baseSize * 0.025)
        gradRot = (tick() * 50) % 360
    elseif style == "Pulse" then
        currentRadius = baseSize + math.sin(tick() * 6) * (baseSize * 0.08)
        gradRot = (tick() * 100) % 360
    elseif style == "Rotate" then
        gradRot = (tick() * 150) % 360
        shapeRot = math.rad((tick() * 60) % 360)
    elseif style == "Rainbow" then
        col1 = Color3.fromHSV((tick() * 0.2) % 1, 0.85, 1)
        col2 = Color3.fromHSV(((tick() * 0.2) + 0.33) % 1, 0.85, 1)
        gradRot = (tick() * 60) % 360
    end

    local isGradient = AimLockSettings.FovGradient or (style == "Rainbow")
    if isGradient ~= _lastFovGrad or col1 ~= _lastFovC1 or col2 ~= _lastFovC2 then
        _lastFovGrad, _lastFovC1, _lastFovC2 = isGradient, col1, col2
        _cachedFovSeq = isGradient and ColorSequence.new({
            ColorSequenceKeypoint.new(0, col1),
            ColorSequenceKeypoint.new(1, col2)
        }) or ColorSequence.new(col1)
    end
    local colorSeq = _cachedFovSeq

    local thickness = AimLockSettings.FovThickness or 1.5
    local trans = AimLockSettings.FovTransparency or 0
    local isCircle = (shape == "Circle")
    local cornerRad = isCircle and UDim.new(1, 0) or UDim.new(0, 0)
    local frameRot = isCircle and 0 or math.deg(shapeRot)

    fovMainFrame.Visible = true
    fovMainFrame.Size = UDim2.new(0, currentRadius * 2, 0, currentRadius * 2)
    fovMainFrame.Position = UDim2.new(0, center.X, 0, center.Y)
    fovMainFrame.Rotation = frameRot
    fovCorner.CornerRadius = cornerRad
    fovStroke.Thickness = thickness
    fovStroke.Transparency = trans

    if isGradient then
        fovStroke.Color = Color3.fromRGB(255, 255, 255)
        fovStrokeGradient.Enabled = true
        fovStrokeGradient.Color = colorSeq
        fovStrokeGradient.Rotation = gradRot
    else
        fovStroke.Color = col1
        fovStrokeGradient.Enabled = false
    end

    if AimLockSettings.FovFilled then
        fovMainFrame.BackgroundTransparency = math.clamp(AimLockSettings.FovFillTransparency or 0.85, 0, 1)
        if isGradient then
            fovMainFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            fovFillGradient.Enabled = true
            fovFillGradient.Color = colorSeq
            fovFillGradient.Rotation = gradRot
        else
            fovMainFrame.BackgroundColor3 = col1
            fovFillGradient.Enabled = false
        end
    else
        fovMainFrame.BackgroundTransparency = 1
        fovFillGradient.Enabled = false
    end

    for _, g in ipairs(glowLayers) do
        if AimLockSettings.FovGlow then
            g.Frame.Visible = true
            g.Frame.Size = UDim2.new(0, currentRadius * 2, 0, currentRadius * 2)
            g.Frame.Position = UDim2.new(0, center.X, 0, center.Y)
            g.Frame.Rotation = frameRot
            g.Corner.CornerRadius = cornerRad
            g.Stroke.Transparency = math.clamp(g.BaseTrans + trans * 0.3, 0, 1)
            if isGradient then
                g.Stroke.Color = Color3.fromRGB(255, 255, 255)
                g.Gradient.Enabled = true
                g.Gradient.Color = colorSeq
                g.Gradient.Rotation = gradRot
            else
                g.Stroke.Color = col1
                g.Gradient.Enabled = false
            end
        else
            g.Frame.Visible = false
        end
    end
end)

-- ========== STARLIGHT UI (AIMLOCK ONLY) ==========
local Window = Starlight:CreateWindow({
    Name = "AimLock",
    Subtitle = "Starlight",
    LoadingEnabled = false,
    BuildWarnings = false,
    InterfaceAdvertisingPrompts = false,
    NotifyOnCallbackError = false,
})

local TabSection  = Window:CreateTabSection("COMBAT", true)
local CombatTab   = TabSection:CreateTab({ Name = "AimLock", Columns = 2 }, "AimLockTab")
local SilentTab   = TabSection:CreateTab({ Name = "Silent Aim", Columns = 1 }, "SilentAimTab")
local VisualsTab  = TabSection:CreateTab({ Name = "Visuals", Columns = 2 }, "VisualsTab")
local MovementTab = TabSection:CreateTab({ Name = "Movement", Columns = 2 }, "MovementTab")
local MiscTab     = TabSection:CreateTab({ Name = "Misc", Columns = 2 }, "MiscTab")
local SettingTab  = TabSection:CreateTab({ Name = "Setting", Columns = 2 }, "SettingTab")

local _syncAllDepsRef = nil
local _lazyTabQueues = {}
local function makeLazyBox(tab, boxCfg, boxIdx)
    local ops = {}
    local realBox = nil
    local boxProxy = {}
    local function addOp(method, cfg, idx)
        local proxy = { _isLazy = true, Values = cfg or {}, _real = nil, _children = {}, _onMountCbs = {} }
        function proxy:Set(newCfg, ...)
            if type(newCfg) == "table" then
                for k, v in pairs(newCfg) do self.Values[k] = v end
            end
            if self._real and self._real.Set then
                return self._real:Set(newCfg, ...)
            end
        end
        function proxy:_onMount(fn)
            if self._real then fn(self._real) else self._onMountCbs[#self._onMountCbs + 1] = fn end
        end
        function proxy:AddDropdown(ddCfg, ddIdx)
            if self._real and self._real.AddDropdown then
                return self._real:AddDropdown(ddCfg, ddIdx)
            end
            local child = { _isLazy = true, Values = ddCfg or {}, _real = nil }
            function child:Set(newCfg, ...)
                if type(newCfg) == "table" then
                    for k, v in pairs(newCfg) do self.Values[k] = v end
                end
                if self._real and self._real.Set then
                    return self._real:Set(newCfg, ...)
                end
            end
            proxy._children[#proxy._children + 1] = { method = "AddDropdown", cfg = child.Values, idx = ddIdx, child = child }
            return child
        end
        function proxy:AddColorPicker(cpCfg, cpIdx)
            if self._real and self._real.AddColorPicker then
                return self._real:AddColorPicker(cpCfg, cpIdx)
            end
            local child = { _isLazy = true, Values = cpCfg or {}, _real = nil }
            function child:Set(newCfg, ...)
                if type(newCfg) == "table" then
                    for k, v in pairs(newCfg) do self.Values[k] = v end
                end
                if self._real and self._real.Set then
                    return self._real:Set(newCfg, ...)
                end
            end
            proxy._children[#proxy._children + 1] = { method = "AddColorPicker", cfg = child.Values, idx = cpIdx, child = child }
            return child
        end
        ops[#ops + 1] = { method = method, idx = idx, proxy = proxy }
        return proxy
    end
    for _, m in ipairs({ "CreateToggle", "CreateSlider", "CreateButton", "CreateLabel", "CreateInput", "CreateDivider" }) do
        boxProxy[m] = function(_, cfg, idx)
            if realBox then return realBox[m](realBox, cfg, idx) end
            return addOp(m, cfg, idx)
        end
    end
    local function mountBox()
        if realBox then return end
        realBox = tab:CreateGroupbox(boxCfg, boxIdx)
        for _, op in ipairs(ops) do
            local realObj = (op.method == "CreateDivider")
                and realBox:CreateDivider()
                or realBox[op.method](realBox, op.proxy.Values, op.idx)
            op.proxy._real = realObj
            op.proxy.Instance = realObj and realObj.Instance or nil
            for _, ch in ipairs(op.proxy._children) do
                local realChild = realObj[ch.method](realObj, ch.child.Values, ch.idx)
                ch.child._real = realChild
                ch.child.Instance = realChild and realChild.Instance or nil
            end
            for _, cb in ipairs(op.proxy._onMountCbs) do
                cb(realObj)
            end
        end
        if _syncAllDepsRef then _syncAllDepsRef() end
    end
    local q = _lazyTabQueues[tab]
    if not q then
        q = { mounted = false, fns = {} }
        _lazyTabQueues[tab] = q
        local btn = tab and tab.Instances and tab.Instances.Button
        local inter = btn and btn:FindFirstChild("Interact")
        if inter then
            inter.MouseButton1Click:Connect(function()
                if q.mounted then return end
                q.mounted = true
                for _, fn in ipairs(q.fns) do fn() end
            end)
        end
    end
    q.fns[#q.fns + 1] = mountBox
    return boxProxy
end

local MainBox        = CombatTab:CreateGroupbox({ Name = "AimLock", Column = 1, Style = 1 }, "AL_Main")
local FovBox         = CombatTab:CreateGroupbox({ Name = "FOV", Column = 2, Style = 1 }, "AL_Fov")
local SilentBox      = makeLazyBox(SilentTab, { Name = "Silent Aim", Column = 1, Style = 1 }, "SA_Main")
local EspBox         = makeLazyBox(VisualsTab, { Name = "ESP", Column = 1, Style = 1 }, "VIS_ESP")
local TeamEspBox     = makeLazyBox(VisualsTab, { Name = "Team ESP", Column = 2, Style = 1 }, "VIS_TeamESP")
local ResBox         = makeLazyBox(VisualsTab, { Name = "Resolution", Column = 2, Style = 1 }, "VIS_Res")
local FlyBox         = makeLazyBox(MovementTab, { Name = "Fly", Column = 1, Style = 1 }, "MOV_Fly")
local NoclipBox      = makeLazyBox(MovementTab, { Name = "Noclip", Column = 2, Style = 1 }, "MOV_Noclip")
local GunModsBox     = makeLazyBox(MiscTab, { Name = "Gun Mods", Column = 1, Style = 1 }, "MISC_GunMods")
local UnlockAllBox   = makeLazyBox(MiscTab, { Name = "Unlock All", Column = 1, Style = 1 }, "MISC_UnlockAll")
local AutoWeponBox   = makeLazyBox(MiscTab, { Name = "AutoWepon", Column = 2, Style = 1 }, "MISC_AutoWepon")
local SettingMenuBox = makeLazyBox(SettingTab, { Name = "Menu", Column = 1, Style = 1 }, "SET_Menu")
local CfgBox         = makeLazyBox(SettingTab, { Name = "Configuration", Column = 2, Style = 1 }, "SET_Cfg")

-- ========== CONFIG REGISTRY HELPERS ==========
local _cfgItems = {}

local function _colorToHex(col)
    local r = math.clamp(math.floor(col.R * 255 + 0.5), 0, 255)
    local g = math.clamp(math.floor(col.G * 255 + 0.5), 0, 255)
    local b = math.clamp(math.floor(col.B * 255 + 0.5), 0, 255)
    return string.format("%02x%02x%02x", r, g, b)
end

local function _hexToColor(hex)
    if type(hex) ~= "string" then return nil end
    local s = hex:gsub("#", ""):gsub("%s+", "")
    if #s ~= 6 then return nil end
    local r, g, b = tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16)
    if r and g and b then return Color3.fromRGB(r, g, b) end
    return nil
end

local function mkToggle(box, name, idx, defVal, onChange)
    local val = not not defVal
    local suppress = false
    local obj = box:CreateToggle({
        Name = name,
        CurrentValue = val,
        Style = 2,
        Callback = function(v)
            if suppress then return end
            val = not not v
            onChange(val)
        end,
    }, idx)
    _cfgItems[idx] = {
        kind = "bool",
        get = function() return val end,
        set = function(v)
            local b = not not v
            if b == val then return end
            val = b
            onChange(val)
            if obj and obj.Set then
                suppress = true
                obj:Set({ CurrentValue = val })
                suppress = false
            end
        end,
    }
    return obj
end

local function mkSlider(box, name, idx, minV, maxV, inc, defVal, onChange)
    local val = defVal
    local suppress = false
    local obj = box:CreateSlider({
        Name = name,
        Range = { minV, maxV },
        Increment = inc,
        CurrentValue = defVal,
        Callback = function(v)
            if suppress then return end
            local n = tonumber(v)
            if not n then return end
            val = n
            onChange(val)
        end,
    }, idx)
    _cfgItems[idx] = {
        kind = "number",
        get = function() return val end,
        set = function(v)
            local n = tonumber(v)
            if not n then return end
            n = math.clamp(n, minV, maxV)
            if math.abs(n - val) < 1e-6 then return end
            val = n
            onChange(val)
            if obj and obj.Set then
                suppress = true
                obj:Set({ CurrentValue = n })
                suppress = false
            end
        end,
    }
    return obj
end

local function mkDropdown(box, labelName, lblIdx, ddIdx, opts, defOpt, onChange)
    local val = defOpt
    local suppressUntil = 0
    local lbl = box:CreateLabel({ Name = labelName }, lblIdx)
    local dd = lbl:AddDropdown({
        Options = opts,
        CurrentOption = { defOpt },
        MultipleOptions = false,
        Callback = function(opt)
            if os.clock() < suppressUntil then return end
            local pick = (type(opt) == "table" and opt[1]) or opt or defOpt
            val = pick
            onChange(val)
        end,
    }, ddIdx)
    _cfgItems[ddIdx] = {
        kind = "string",
        get = function() return val end,
        set = function(v)
            if type(v) ~= "string" or v == "" or v == val then return end
            val = v
            onChange(val)
            local curOpts = dd and dd.Values and dd.Values.Options
            if dd and dd.Set and (type(curOpts) ~= "table" or table.find(curOpts, val)) then
                suppressUntil = os.clock() + 0.15
                dd:Set({ CurrentOption = { val } })
            end
        end,
    }
    return dd, lbl
end

local _allDepGroups = {}
local function makeDepGroup(isVisibleFn)
    local items = {}
    local function sync(force)
        if not force and getgenv()._ALSL_BatchDepSync then return end
        local vis = not not isVisibleFn()
        for _, item in ipairs(items) do
            if item and item.Instance and typeof(item.Instance) == "Instance" then
                if item.Instance.Visible ~= vis then
                    item.Instance.Visible = vis
                end
            end
        end
    end
    local grp = { items = items, sync = sync }
    function grp:add(...)
        for i = 1, select("#", ...) do
            local el = select(i, ...)
            if el then items[#items + 1] = el end
        end
        sync()
        return grp
    end
    _allDepGroups[#_allDepGroups + 1] = grp
    return grp
end

local function syncAllDeps()
    for _, grp in ipairs(_allDepGroups) do
        grp.sync(true)
    end
end
_syncAllDepsRef = syncAllDeps

local function mkColor(parentToggle, cpIdx, defCol, onChange)
    local val = defCol
    local suppress = false
    local cp = nil
    local swatch = nil

    local function attachRealPicker(openNow)
        if cp then return end
        if swatch then
            swatch:Destroy()
            swatch = nil
        end
        cp = parentToggle:AddColorPicker({
            CurrentValue = val,
            Callback = function(v)
                if suppress or typeof(v) ~= "Color3" then return end
                val = v
                onChange(val)
            end,
        }, cpIdx)
        if openNow then
            task.defer(function()
                local gui = Starlight and Starlight.Instance
                local pop = gui and gui:FindFirstChild("PopupOverlay") and gui.PopupOverlay:FindFirstChild("COLORPICKER_" .. cpIdx)
                if pop then
                    pop.Visible = true
                    pop.Size = UDim2.fromOffset(320, 245)
                    if pop:FindFirstChild("Container") then pop.Container.Visible = true end
                    if pop:FindFirstChild("TabSelector") then pop.TabSelector.Visible = true end
                    if pop:FindFirstChild("Buttons") then pop.Buttons.Visible = true end
                    local c
                    c = UserInputService.InputBegan:Connect(function(i)
                        if i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
                        if not pop or not pop.Parent or not pop.Visible then
                            c:Disconnect()
                            return
                        end
                        local p, pos, sz = i.Position, pop.AbsolutePosition, pop.AbsoluteSize
                        if not (p.X >= pos.X and p.X <= pos.X + sz.X and p.Y >= pos.Y and p.Y <= pos.Y + sz.Y) then
                            pop.Visible = false
                            c:Disconnect()
                        end
                    end)
                end
            end)
        end
    end

    local function mountSwatch(realToggle)
        local pInst = realToggle and realToggle.Instance
        local container = pInst and pInst:FindFirstChild("ElementContainer")
        if container then
            local btn = Instance.new("TextButton")
            btn.Name = "SWATCH_" .. cpIdx
            btn.Size = UDim2.fromOffset(20, 20)
            btn.BackgroundColor3 = val
            btn.BorderSizePixel = 0
            btn.Text = ""
            btn.AutoButtonColor = false
            btn.Parent = container
            local cr = Instance.new("UICorner")
            cr.CornerRadius = UDim.new(0, 5)
            cr.Parent = btn
            local st = Instance.new("UIStroke")
            st.Color = Color3.fromRGB(65, 69, 77)
            st.Thickness = 1
            st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            st.Parent = btn
            swatch = btn
            btn.MouseButton1Click:Connect(function()
                attachRealPicker(true)
            end)
        else
            attachRealPicker(false)
        end
    end
    if parentToggle and parentToggle._onMount then
        parentToggle:_onMount(mountSwatch)
    else
        mountSwatch(parentToggle)
    end

    _cfgItems[cpIdx] = {
        kind = "color",
        get = function() return _colorToHex(val) end,
        set = function(hex)
            if type(hex) ~= "string" then return end
            local norm = hex:gsub("#", ""):gsub("%s+", ""):lower()
            if norm == _colorToHex(val) then return end
            local c = _hexToColor(norm)
            if not c then return end
            val = c
            onChange(val)
            if swatch then
                swatch.BackgroundColor3 = c
            elseif cp and cp.Set then
                suppress = true
                cp:Set({ CurrentValue = c }, nil, true)
                suppress = false
            end
        end,
    }
    return {
        Set = function(_, t)
            if type(t) == "table" and typeof(t.CurrentValue) == "Color3" then
                val = t.CurrentValue
                if swatch then
                    swatch.BackgroundColor3 = val
                elseif cp and cp.Set then
                    cp:Set(t)
                end
            end
        end,
    }
end

-- ========== KEYBIND MENU & BIND LOGIC ==========
local _conns = {}
local _kbShowMenu = true
local _pickingEntry = nil
local _bindEntries = {}

local kbFrame = Instance.new("Frame")
kbFrame.Name = "AimLock_KeybindMenu"
kbFrame.Size = UDim2.new(0, 200, 0, 48)
kbFrame.Position = UDim2.new(0, 18, 0.5, -40)
kbFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
kbFrame.BackgroundTransparency = 0.12
kbFrame.BorderSizePixel = 0
kbFrame.Visible = false
kbFrame.ZIndex = 40
kbFrame.Parent = fovGui
Instance.new("UICorner", kbFrame).CornerRadius = UDim.new(0, 8)
local kbStroke = Instance.new("UIStroke", kbFrame)
kbStroke.Color = Color3.fromRGB(70, 68, 86)
kbStroke.Thickness = 1

local kbHeader = Instance.new("TextLabel", kbFrame)
kbHeader.Size = UDim2.new(1, -16, 0, 20)
kbHeader.Position = UDim2.new(0, 8, 0, 4)
kbHeader.BackgroundTransparency = 1
kbHeader.Font = Enum.Font.GothamBold
kbHeader.TextSize = 11
kbHeader.TextColor3 = Color3.fromRGB(240, 240, 245)
kbHeader.TextXAlignment = Enum.TextXAlignment.Left
kbHeader.Text = "Keybinds"
kbHeader.ZIndex = 41

local kbList = Instance.new("Frame", kbFrame)
kbList.Size = UDim2.new(1, -16, 0, 0)
kbList.Position = UDim2.new(0, 8, 0, 24)
kbList.BackgroundTransparency = 1
kbList.AutomaticSize = Enum.AutomaticSize.Y
kbList.ZIndex = 41
local kbLayout = Instance.new("UIListLayout", kbList)
kbLayout.SortOrder = Enum.SortOrder.LayoutOrder
kbLayout.Padding = UDim.new(0, 2)

local kbEmptyLbl = Instance.new("TextLabel", kbList)
kbEmptyLbl.Size = UDim2.new(1, 0, 0, 18)
kbEmptyLbl.BackgroundTransparency = 1
kbEmptyLbl.Font = Enum.Font.Gotham
kbEmptyLbl.TextSize = 11
kbEmptyLbl.TextColor3 = Color3.fromRGB(145, 145, 160)
kbEmptyLbl.TextXAlignment = Enum.TextXAlignment.Left
kbEmptyLbl.Text = "None"
kbEmptyLbl.Visible = true
kbEmptyLbl.ZIndex = 41

do
    local dragging, dragStart, startPos = false, nil, nil
    kbFrame.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = inp.Position
            startPos = kbFrame.Position
        end
    end)
    _conns[#_conns + 1] = UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    _conns[#_conns + 1] = UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local delta = inp.Position - dragStart
            kbFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
end

local function setButtonText(btnObj, txt)
    if btnObj and btnObj.Values then
        btnObj.Values.Name = txt
    end
    local inst = btnObj and btnObj.Instance
    if inst then
        local bd = inst:FindFirstChild("PART_Backdrop")
        local hdr = bd and bd:FindFirstChild("Header")
        local lbl = hdr and hdr:FindFirstChild("Header")
        if lbl then
            lbl.Text = txt
        end
    end
end

local _suppressKBUpdate = false
local function updateKeybindMenu()
    if _suppressKBUpdate then return end
    if not _kbShowMenu then
        kbFrame.Visible = false
        return
    end
    local count = 0
    local maxW = 176
    for _, entry in ipairs(_bindEntries) do
        local on = entry.getState()
        local hasKey = (entry.key ~= nil and entry.key ~= "" and entry.key ~= "None")
        if on or hasKey then
            entry.hudLabel.Text = hasKey
                and string.format("[%s] %s (%s)", tostring(entry.key), entry.label, tostring(entry.mode))
                or string.format("%s (Always)", entry.label)
            entry.hudLabel.TextColor3 = on and Color3.fromRGB(147, 255, 239) or Color3.fromRGB(160, 160, 175)
            entry.hudLabel.Visible = true
            count = count + 1
            maxW = math.max(maxW, #entry.hudLabel.Text * 7 + 24)
        else
            entry.hudLabel.Visible = false
        end
    end
    kbEmptyLbl.Visible = (count == 0)
    local rows = math.max(count, 1)
    kbFrame.Visible = true
    kbFrame.Size = UDim2.new(0, maxW, 0, 28 + rows * 20)
end

local function createBindFeature(box, prefix, labelText, getState, setState)
    local hudLabel = Instance.new("TextLabel", kbList)
    hudLabel.Size = UDim2.new(1, 0, 0, 18)
    hudLabel.BackgroundTransparency = 1
    hudLabel.Font = Enum.Font.GothamMedium
    hudLabel.TextSize = 11
    hudLabel.TextColor3 = Color3.fromRGB(147, 255, 239)
    hudLabel.TextXAlignment = Enum.TextXAlignment.Left
    hudLabel.Text = ""
    hudLabel.Visible = false
    hudLabel.ZIndex = 41

    local entry = {
        label = labelText,
        key = "None",
        mode = "Toggle",
        held = false,
        getState = getState,
        hudLabel = hudLabel,
    }
    local suppressCb = false

    local depGroup = makeDepGroup(getState)

    local toggleObj = box:CreateToggle({
        Name = "Enabled",
        CurrentValue = false,
        Style = 2,
        Callback = function(v)
            if suppressCb then return end
            setState(v)
            depGroup.sync()
            updateKeybindMenu()
        end,
    }, prefix .. "_Enabled")

    function entry.applyState(state)
        state = not not state
        if getState() == state then return end
        setState(state)
        if toggleObj and toggleObj.Set then
            suppressCb = true
            toggleObj:Set({ CurrentValue = state })
            suppressCb = false
        end
        depGroup.sync()
        updateKeybindMenu()
    end

    local keyBtn = nil
    keyBtn = box:CreateButton({
        Name = "Keybind: None",
        Style = 2,
        Callback = function()
            if _pickingEntry == entry then
                _pickingEntry = nil
                entry.key = "None"
                entry.held = false
                setButtonText(keyBtn, "Keybind: None")
                updateKeybindMenu()
                return
            end
            _pickingEntry = nil
            setButtonText(keyBtn, "Keybind: [...] (Press Key / Mouse)")
            task.delay(0.15, function()
                _pickingEntry = entry
            end)
        end,
    }, prefix .. "_KeyBtn")
    entry.keyBtn = keyBtn

    local holdObj = box:CreateToggle({
        Name = "Hold Mode",
        CurrentValue = false,
        Style = 2,
        Callback = function(isHold)
            entry.mode = isHold and "Hold" or "Toggle"
            entry.held = false
            if entry.mode == "Hold" and entry.key ~= "None" then
                entry.applyState(false)
            end
            updateKeybindMenu()
        end,
    }, prefix .. "_HoldMode")
    entry.holdObj = holdObj
    entry.depGroup = depGroup
    depGroup:add(keyBtn, holdObj)

    _cfgItems[prefix .. "_Enabled"] = {
        kind = "bool",
        isBindEnabled = true,
        get = function() return getState() end,
        set = function(v)
            if entry.mode == "Hold" and entry.key ~= "None" then
                entry.applyState(false)
            else
                entry.applyState(v)
            end
        end,
    }
    _cfgItems[prefix .. "_Key"] = {
        kind = "string",
        get = function() return entry.key end,
        set = function(v)
            local k = (type(v) == "string" and v ~= "") and v or "None"
            if entry.key == k then return end
            entry.key = k
            entry.held = false
            setButtonText(keyBtn, "Keybind: " .. k)
            if entry.mode == "Hold" and k ~= "None" then
                entry.applyState(false)
            end
            updateKeybindMenu()
        end,
    }
    _cfgItems[prefix .. "_HoldMode"] = {
        kind = "bool",
        get = function() return entry.mode == "Hold" end,
        set = function(v)
            local isHold = not not v
            if (entry.mode == "Hold") == isHold then return end
            entry.mode = isHold and "Hold" or "Toggle"
            entry.held = false
            if holdObj and holdObj.Set then
                holdObj:Set({ CurrentValue = isHold })
            end
            if entry.mode == "Hold" and entry.key ~= "None" then
                entry.applyState(false)
            end
            updateKeybindMenu()
        end,
    }

    _bindEntries[#_bindEntries + 1] = entry
    return entry
end

local alPredDep, alSmoothDep
local alBindEntry = createBindFeature(
    MainBox,
    "AL",
    "AimLock",
    function() return AimLockSettings.Enabled end,
    function(v)
        AimLockSettings.Enabled = v
        if not v then
            AL_LockedTarget = nil
            AL_LockedFighter = nil
        end
        if alPredDep then alPredDep.sync() end
        if alSmoothDep then alSmoothDep.sync() end
    end
)

local saBindEntry = createBindFeature(
    SilentBox,
    "SA",
    "Silent Aim",
    function() return getgenv().SilentConfig.Enabled end,
    function(v)
        getgenv().SilentConfig.Enabled = v
        if v and getgenv()._ALSL_InstallSilent then getgenv()._ALSL_InstallSilent() end
    end
)

local espDep, espFillDep, espWallDep
mkToggle(EspBox, "Enabled", "ESP_Enabled", false, function(v)
    espSettings.MasterEnabled = v
    if espDep then espDep.sync() end
    if espFillDep then espFillDep.sync() end
    if espWallDep then espWallDep.sync() end
end)

local tespDep
mkToggle(TeamEspBox, "Enabled", "TESP_Enabled", false, function(v)
    teamEspSettings.Enabled = v
    if tespDep then tespDep.sync() end
end)

mkToggle(SettingMenuBox, "KeyBindMenu", "CFG_ShowKBMenu", true, function(v)
    _kbShowMenu = v
    updateKeybindMenu()
end)

mkSlider(SettingMenuBox, "Menu transparency", "CFG_KBTrans", 0, 1, 0.05, 0.12, function(v)
    local t = math.clamp(tonumber(v) or 0.12, 0, 1)
    kbFrame.BackgroundTransparency = t
    kbStroke.Transparency = t
end)

local _menuKeyBtn = nil
local function _setMenuKey(kName)
    if type(kName) ~= "string" or kName == "" or not Enum.KeyCode[kName] then return end
    if Starlight then Starlight.WindowKeybind = kName end
    setButtonText(_menuKeyBtn, "Menu Keybind: " .. kName)
end
_menuKeyBtn = SettingMenuBox:CreateButton({
    Name = "Menu Keybind: " .. tostring((Starlight and Starlight.WindowKeybind) or "K"),
    Style = 2,
    Callback = function()
        if getgenv()._ALSL_PickingMenuKey then
            getgenv()._ALSL_PickingMenuKey = false
            setButtonText(_menuKeyBtn, "Menu Keybind: " .. tostring((Starlight and Starlight.WindowKeybind) or "K"))
            return
        end
        _pickingEntry = nil
        getgenv()._ALSL_PickingMenuKey = true
        setButtonText(_menuKeyBtn, "Menu Keybind: [...] (Press Key)")
    end,
}, "CFG_MenuKeyBtn")
_cfgItems["CFG_MenuKey"] = {
    kind = "string",
    get = function() return (Starlight and Starlight.WindowKeybind) or "K" end,
    set = function(v) _setMenuKey(v) end,
}

-- ========== CONFIGURATION (SETTING TAB) ==========
local _runAutoLoad = nil
do
    local CFG_ROOT = "AimLock_Starlight"
    local CFG_DIR = CFG_ROOT .. "/configs"
    local AUTOLOAD_FILE = CFG_DIR .. "/autoload.txt"

    local function ensureCfgDir()
        if type(isfolder) == "function" and type(makefolder) == "function" then
            if not isfolder(CFG_ROOT) then pcall(makefolder, CFG_ROOT) end
            if not isfolder(CFG_DIR) then pcall(makefolder, CFG_DIR) end
        end
    end

    local function cleanCfgName(s)
        s = tostring(s or ""):gsub("[\\/:*?\"<>|]", ""):match("^%s*(.-)%s*$") or ""
        return s
    end

    local function listConfigs()
        local out = {}
        if type(listfiles) ~= "function" then return out end
        ensureCfgDir()
        local ok, files = pcall(listfiles, CFG_DIR)
        if not ok or type(files) ~= "table" then return out end
        for _, f in ipairs(files) do
            local name = tostring(f):match("([^/\\]+)%.json$")
            if name then out[#out + 1] = name end
        end
        table.sort(out)
        return out
    end

    local function getAutoloadName()
        if type(isfile) ~= "function" or type(readfile) ~= "function" then return "None" end
        if not isfile(AUTOLOAD_FILE) then return "None" end
        local ok, txt = pcall(readfile, AUTOLOAD_FILE)
        if not ok or type(txt) ~= "string" then return "None" end
        txt = txt:gsub("[\r\n]", ""):match("^%s*(.-)%s*$")
        return (txt and txt ~= "") and txt or "None"
    end

    local function saveConfig(name)
        name = cleanCfgName(name)
        if name == "" or type(writefile) ~= "function" then return false end
        ensureCfgDir()
        local data = {}
        for idx, item in pairs(_cfgItems) do
            data[idx] = item.get()
        end
        local okE, encoded = pcall(function() return HttpService:JSONEncode(data) end)
        if not okE then return false end
        local okW = pcall(writefile, CFG_DIR .. "/" .. name .. ".json", encoded)
        return okW
    end

    local function loadConfig(name)
        name = cleanCfgName(name)
        if name == "" or type(isfile) ~= "function" or type(readfile) ~= "function" then return false end
        local path = CFG_DIR .. "/" .. name .. ".json"
        if not isfile(path) then return false end
        local okR, raw = pcall(readfile, path)
        if not okR then return false end
        local okD, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
        if not okD or type(decoded) ~= "table" then return false end
        if getgenv()._ALSL_Loading then return false end
        getgenv()._ALSL_Loading = true
        _suppressKBUpdate = true
        getgenv()._ALSL_FastUI = true
        getgenv()._ALSL_BatchDepSync = true
        if decoded["UnlockAll_State"] ~= nil and _cfgItems["UnlockAll_State"] then
            _cfgItems["UnlockAll_State"].set(decoded["UnlockAll_State"])
        end
        for pass = 1, 2 do
            for idx, item in pairs(_cfgItems) do
                if idx ~= "UnlockAll_State" and (pass == 2) == (item.isBindEnabled == true) and decoded[idx] ~= nil then
                    item.set(decoded[idx])
                end
            end
        end
        getgenv()._ALSL_BatchDepSync = false
        _suppressKBUpdate = false
        updateKeybindMenu()
        syncAllDeps()
        getgenv()._ALSL_FastUI = false
        getgenv()._ALSL_Loading = false
        return true
    end

    local cfgInputName = ""
    local selectedConfig = nil
    local suppressList = false

    CfgBox:CreateInput({
        Name = "Config Name",
        CurrentValue = "",
        PlaceholderText = "Config name",
        RemoveTextAfterFocusLost = false,
        RemoveTextOnFocus = false,
        Enter = false,
        Callback = function(txt)
            cfgInputName = tostring(txt or "")
        end,
    }, "CFG_Name")

    local cfgListLbl = CfgBox:CreateLabel({ Name = "Config List" }, "CFG_ListLbl")
    local initList = listConfigs()
    local initOpts = (#initList > 0) and initList or { "None" }
    selectedConfig = (#initList > 0) and initList[1] or nil

    local cfgListDD = cfgListLbl:AddDropdown({
        Options = initOpts,
        CurrentOption = { initOpts[1] },
        MultipleOptions = false,
        Callback = function(opt)
            if suppressList then return end
            local pick = (type(opt) == "table" and opt[1]) or opt
            selectedConfig = (pick and pick ~= "None") and pick or nil
        end,
    }, "CFG_List")

    local function refreshList(selectName)
        local items = listConfigs()
        local opts = (#items > 0) and items or { "None" }
        local pick = (selectName and table.find(items, selectName)) and selectName or ((#items > 0) and items[1] or "None")
        selectedConfig = (pick ~= "None") and pick or nil
        if cfgListDD and cfgListDD.Set then
            suppressList = true
            cfgListDD:Set({ Options = opts, CurrentOption = { pick } })
            suppressList = false
        end
    end

    local autoLbl = nil
    local function setAutoLabel(name)
        local text = "Current Autoload: " .. tostring((name and name ~= "") and name or "None")
        if autoLbl and autoLbl.Set then
            autoLbl:Set({ Name = text })
        elseif autoLbl and autoLbl.Instance and autoLbl.Instance:FindFirstChild("Header") then
            autoLbl.Instance.Header.Text = text
        end
    end

    CfgBox:CreateButton({
        Name = "Create Config",
        Style = 2,
        Callback = function()
            local name = cleanCfgName(cfgInputName)
            if name == "" then return end
            if saveConfig(name) then
                refreshList(name)
            end
        end,
    }, "CFG_Create")

    CfgBox:CreateButton({
        Name = "Load Config",
        Style = 2,
        Callback = function()
            if selectedConfig then loadConfig(selectedConfig) end
        end,
    }, "CFG_Load")

    CfgBox:CreateButton({
        Name = "Overwrite Config",
        Style = 2,
        Callback = function()
            if selectedConfig then saveConfig(selectedConfig) end
        end,
    }, "CFG_Overwrite")

    CfgBox:CreateButton({
        Name = "Delete Config",
        Style = 2,
        Callback = function()
            if not selectedConfig or type(delfile) ~= "function" or type(isfile) ~= "function" then return end
            local path = CFG_DIR .. "/" .. selectedConfig .. ".json"
            if isfile(path) then pcall(delfile, path) end
            refreshList(nil)
        end,
    }, "CFG_Delete")

    CfgBox:CreateButton({
        Name = "Refresh List",
        Style = 2,
        Callback = function()
            refreshList(selectedConfig)
        end,
    }, "CFG_Refresh")

    CfgBox:CreateButton({
        Name = "Set Autoload",
        Style = 2,
        Callback = function()
            if not selectedConfig or type(writefile) ~= "function" then return end
            ensureCfgDir()
            if pcall(writefile, AUTOLOAD_FILE, selectedConfig) then
                setAutoLabel(selectedConfig)
            end
        end,
    }, "CFG_SetAuto")

    CfgBox:CreateButton({
        Name = "Remove Autoload",
        Style = 2,
        Callback = function()
            if type(isfile) == "function" and type(delfile) == "function" and isfile(AUTOLOAD_FILE) then
                pcall(delfile, AUTOLOAD_FILE)
            end
            setAutoLabel("None")
        end,
    }, "CFG_DelAuto")

    autoLbl = CfgBox:CreateLabel({ Name = "Current Autoload: " .. getAutoloadName() }, "CFG_AutoLbl")

    _runAutoLoad = function()
        local auto = getAutoloadName()
        if auto ~= "None" then
            loadConfig(auto)
        end
    end
end

local function isPointInObj(obj, pos)
    if not obj or not obj.Visible then return false end
    local ap, as = obj.AbsolutePosition, obj.AbsoluteSize
    if as.X <= 0 or as.Y <= 0 then return false end
    return pos.X >= ap.X and pos.X <= ap.X + as.X and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y
end

local function isMouseOverStarlightUI(pos)
    if Starlight and not Starlight.Minimized then
        local mainWin = Starlight.Window and Starlight.Window.Instance
        if mainWin and isPointInObj(mainWin, pos) then
            return true
        end
    end
    local gui = Starlight and Starlight.Instance
    if gui then
        local mt = gui:FindFirstChild("MobileToggle")
        if mt and isPointInObj(mt, pos) then
            return true
        end
    end
    if kbFrame.Visible and isPointInObj(kbFrame, pos) then
        return true
    end
    return false
end

local function inputToKeyName(inp)
    local u = inp.UserInputType
    if u == Enum.UserInputType.MouseButton1 then return "MB1"
    elseif u == Enum.UserInputType.MouseButton2 then return "MB2"
    elseif u == Enum.UserInputType.MouseButton3 then return "MB3"
    elseif u == Enum.UserInputType.Keyboard then
        local kc = inp.KeyCode
        if kc and kc ~= Enum.KeyCode.Unknown then return kc.Name end
    end
    return nil
end

local function releaseHold()
    for _, entry in ipairs(_bindEntries) do
        if entry.mode == "Hold" and entry.held then
            entry.held = false
            entry.applyState(false)
        end
    end
end

_conns[#_conns + 1] = UserInputService.WindowFocusReleased:Connect(releaseHold)
_conns[#_conns + 1] = UserInputService.TextBoxFocused:Connect(releaseHold)

_conns[#_conns + 1] = UserInputService.InputBegan:Connect(function(inp)
    if getgenv()._ALSL_PickingMenuKey then
        if inp.UserInputType == Enum.UserInputType.Keyboard then
            local kc = inp.KeyCode
            if kc == Enum.KeyCode.Escape then
                setButtonText(_menuKeyBtn, "Menu Keybind: " .. tostring((Starlight and Starlight.WindowKeybind) or "K"))
                task.defer(function() getgenv()._ALSL_PickingMenuKey = false end)
            elseif kc ~= Enum.KeyCode.Unknown then
                _setMenuKey(kc.Name)
                task.defer(function() getgenv()._ALSL_PickingMenuKey = false end)
            end
        end
        return
    end
    if _pickingEntry then
        local entry = _pickingEntry
        local u = inp.UserInputType
        local newKey = nil
        if u == Enum.UserInputType.MouseButton1 then
            local btnInst = entry.keyBtn and entry.keyBtn.Instance
            if btnInst and isPointInObj(btnInst, inp.Position) then
                return
            end
            newKey = "MB1"
        elseif u == Enum.UserInputType.MouseButton2 then
            newKey = "MB2"
        elseif u == Enum.UserInputType.MouseButton3 then
            newKey = "MB3"
        elseif u == Enum.UserInputType.Keyboard then
            local kc = inp.KeyCode
            if kc == Enum.KeyCode.Escape or kc == Enum.KeyCode.Backspace or kc == Enum.KeyCode.Delete then
                newKey = "None"
            elseif kc ~= Enum.KeyCode.Unknown then
                newKey = kc.Name
            end
        end
        if newKey then
            _pickingEntry = nil
            entry.key = newKey
            entry.held = false
            setButtonText(entry.keyBtn, "Keybind: " .. newKey)
            if entry.mode == "Hold" and newKey ~= "None" then
                entry.applyState(false)
            end
            updateKeybindMenu()
        end
        return
    end

    if UserInputService:GetFocusedTextBox() then return end
    local keyName = inputToKeyName(inp)
    if not keyName then return end

    if (keyName == "MB1" or keyName == "MB2") and isMouseOverStarlightUI(inp.Position) then
        return
    end

    for _, entry in ipairs(_bindEntries) do
        if entry.key == keyName then
            if entry.mode == "Toggle" then
                entry.applyState(not entry.getState())
            elseif entry.mode == "Hold" and not entry.held then
                entry.held = true
                entry.applyState(true)
            end
        end
    end
end)

_conns[#_conns + 1] = UserInputService.InputEnded:Connect(function(inp)
    if _pickingEntry then return end
    local keyName = inputToKeyName(inp)
    if not keyName then return end
    for _, entry in ipairs(_bindEntries) do
        if entry.mode == "Hold" and entry.key == keyName and entry.held then
            entry.held = false
            entry.applyState(false)
        end
    end
end)

updateKeybindMenu()

do
    local saDiv1 = SilentBox:CreateDivider()
    local _, saPartLbl = mkDropdown(SilentBox, "Target Part", "SA_PartLbl", "SA_Part", _targetPartValues, "HitboxHead", function(v)
        getgenv().SilentConfig.SilentTargetPart = v
    end)
    saBindEntry.depGroup:add(
        saDiv1,
        saPartLbl,
        mkSlider(SilentBox, "Hit Chance (%)", "SA_Chance", 1, 100, 1, 100, function(v) getgenv().SilentConfig.SilentHitChance = v end),
        mkSlider(SilentBox, "FOV", "SA_FOV", 10, 1000, 1, 100, function(v) getgenv().SilentConfig.SilentFOV = v end),
        mkToggle(SilentBox, "Wall Check", "SA_Wall", false, function(v) getgenv().SilentConfig.WallCheck = v end),
        mkToggle(SilentBox, "Team Check", "SA_Team", false, function(v) getgenv().SilentConfig.TeamCheck = v end)
    )
end

do
    local alDiv1 = MainBox:CreateDivider()
    local alTeam   = mkToggle(MainBox, "TeamCheck", "AL_Team", false, function(v) AimLockSettings.TeamCheck = v end)
    local alVis    = mkToggle(MainBox, "VisibleCheck", "AL_Vis", false, function(v) AimLockSettings.VisibleCheck = v end)
    local alAlive  = mkToggle(MainBox, "AliveCheck", "AL_Alive", true, function(v) AimLockSettings.AliveCheck = v end)
    local alSticky = mkToggle(MainBox, "StickyAim", "AL_Sticky", false, function(v) AimLockSettings.StickyAim = v end)
    local alDist   = mkSlider(MainBox, "Distance", "AL_Dist", 1, 5000, 1, 500, function(v) AimLockSettings.Distance = v end)
    local _, alPartLbl = mkDropdown(MainBox, "Target Part", "AL_PartLbl", "AL_Part", _targetPartValues, "HitboxHead", function(v)
        AimLockSettings.TargetPart = v
    end)

    local alDiv2 = MainBox:CreateDivider()
    alPredDep = makeDepGroup(function() return AimLockSettings.Enabled and AimLockSettings.Prediction end)
    local alPred = mkToggle(MainBox, "Prediction", "AL_Pred", false, function(v)
        AimLockSettings.Prediction = v
        alPredDep.sync()
    end)
    alPredDep:add(
        mkSlider(MainBox, "Pred X (Division)", "AL_PredX", 1, 50, 0.1, 10, function(v) AimLockSettings.PredX = v end),
        mkSlider(MainBox, "Pred Y (Division)", "AL_PredY", 1, 50, 0.1, 10, function(v) AimLockSettings.PredY = v end)
    )

    local alDiv3 = MainBox:CreateDivider()
    alSmoothDep = makeDepGroup(function() return AimLockSettings.Enabled and AimLockSettings.Smoothing end)
    local alSmooth = mkToggle(MainBox, "Smoothing", "AL_Smooth", false, function(v)
        AimLockSettings.Smoothing = v
        alSmoothDep.sync()
    end)
    alSmoothDep:add(
        mkSlider(MainBox, "Smoothness X", "AL_SmoothX", 0, 50, 0.1, 0, function(v) AimLockSettings.SmoothX = v end),
        mkSlider(MainBox, "Smoothness Y", "AL_SmoothY", 0, 50, 0.1, 0, function(v) AimLockSettings.SmoothY = v end),
        mkSlider(MainBox, "Sensitivity", "AL_Sens", 0, 2, 0.01, 1, function(v) AimLockSettings.Sensitivity = v end)
    )
    alBindEntry.depGroup:add(alDiv1, alTeam, alVis, alAlive, alSticky, alDist, alPartLbl, alDiv2, alPred, alDiv3, alSmooth)
end

do
    local fovDep = makeDepGroup(function() return AimLockSettings.FovEnabled end)
    local FovToggle = mkToggle(FovBox, "FOV Enabled", "AL_FovOn", false, function(v)
        AimLockSettings.FovEnabled = v
        fovDep.sync()
    end)
    mkColor(FovToggle, "AL_FovCol1", AimLockSettings.FovColor, function(v) AimLockSettings.FovColor = v end)
    mkColor(FovToggle, "AL_FovCol2", AimLockSettings.FovColor2, function(v) AimLockSettings.FovColor2 = v end)

    local fovSize = mkSlider(FovBox, "Size", "AL_FovSize", 20, 1000, 1, 150, function(v) AimLockSettings.FovSize = v end)
    local _, fovShapeLbl = mkDropdown(FovBox, "Shape", "AL_ShapeLbl", "AL_Shape", { "Circle", "Square" }, "Circle", function(v)
        AimLockSettings.FovShape = v
    end)
    local _, fovStyleLbl = mkDropdown(FovBox, "Style", "AL_StyleLbl", "AL_Style", { "Smooth", "Static", "Pulse", "Rainbow", "Rotate" }, "Smooth", function(v)
        AimLockSettings.FovStyle = v
    end)
    fovDep:add(
        fovSize, fovShapeLbl, fovStyleLbl,
        mkToggle(FovBox, "Filled", "AL_FovFill", false, function(v) AimLockSettings.FovFilled = v end),
        mkToggle(FovBox, "Glow", "AL_FovGlow", false, function(v) AimLockSettings.FovGlow = v end),
        mkToggle(FovBox, "Gradient", "AL_FovGrad", false, function(v) AimLockSettings.FovGradient = v end),
        mkSlider(FovBox, "Thickness", "AL_FovThick", 1, 10, 0.1, 1.5, function(v) AimLockSettings.FovThickness = v end),
        mkSlider(FovBox, "Transparency", "AL_FovTrans", 0, 1, 0.01, 0, function(v) AimLockSettings.FovTransparency = v end)
    )
end

-- ========== ESP UI (NewModpack) ==========
task.wait()
do
    espDep     = makeDepGroup(function() return espSettings.MasterEnabled end)
    espFillDep = makeDepGroup(function() return espSettings.MasterEnabled and espSettings.BoxFill end)
    espWallDep = makeDepGroup(function() return espSettings.MasterEnabled and espSettings.WallESP end)

    local espDiv1 = EspBox:CreateDivider()
    local EspBoxTgl = mkToggle(EspBox, "Box", "ESP_Box", false, function(v) espSettings.Box = v end)
    mkColor(EspBoxTgl, "ESP_Box_Color", espSettings.BoxColor, function(v) espSettings.BoxColor = v end)
    local _, espBoxTypeLbl = mkDropdown(EspBox, "Box Type", "ESP_BoxTypeLbl", "ESP_Box_Type", { "Full", "Corner" }, "Full", function(v) espSettings.BoxType = v end)

    local EspBoxFillTgl = mkToggle(EspBox, "Box fill", "ESP_BoxFill", false, function(v)
        espSettings.BoxFill = v
        espFillDep.sync()
    end)
    mkColor(EspBoxFillTgl, "ESP_BoxFill_Color", espSettings.BoxFillColor, function(v) espSettings.BoxFillColor = v end)
    local espFillImgTgl = mkToggle(EspBox, "Use Image Fill", "ESP_BoxFillImage", false, function(v) espSettings.BoxFillImage = v end)
    local imgIn
    do
        local imgSuppress = false
        imgIn = EspBox:CreateInput({
            Name = "Image ID",
            CurrentValue = "",
            PlaceholderText = "e.g. 123456789",
            RemoveTextAfterFocusLost = false,
            RemoveTextOnFocus = false,
            Enter = false,
            Callback = function(v)
                if imgSuppress then return end
                espSettings.BoxFillImageID = (type(v) == "string" and v:gsub("%D", "")) or (type(v) == "number" and tostring(v)) or ""
            end,
        }, "ESP_BoxFillImageID")
        _cfgItems["ESP_BoxFillImageID"] = {
            kind = "string",
            get = function() return espSettings.BoxFillImageID end,
            set = function(v)
                local s = (type(v) == "string" and v:gsub("%D", "")) or ""
                if s == espSettings.BoxFillImageID then return end
                espSettings.BoxFillImageID = s
                if imgIn and imgIn.Set then
                    imgSuppress = true
                    imgIn:Set({ CurrentValue = s })
                    imgSuppress = false
                end
            end,
        }
    end
    espFillDep:add(espFillImgTgl, imgIn)

    local EspDistTgl = mkToggle(EspBox, "DistanceEsp", "ESP_Distance", false, function(v) espSettings.Distance = v end)
    mkColor(EspDistTgl, "ESP_Distance_Color", espSettings.DistanceColor, function(v) espSettings.DistanceColor = v end)

    local EspWeapTgl = mkToggle(EspBox, "WeaponESP", "ESP_Weapon", false, function(v) espSettings.Weapon = v end)
    mkColor(EspWeapTgl, "ESP_Weapon_Color", espSettings.WeaponColor, function(v) espSettings.WeaponColor = v end)

    local EspAmmoTgl = mkToggle(EspBox, "AmmoESP", "ESP_Ammo", false, function(v) espSettings.Ammo = v end)
    mkColor(EspAmmoTgl, "ESP_Ammo_Color", espSettings.AmmoColor, function(v) espSettings.AmmoColor = v end)

    local espRankTgl = mkToggle(EspBox, "RankESP", "ESP_Rank", false, function(v) espSettings.Rank = v end)

    local EspKatanaTgl = mkToggle(EspBox, "KatanaESP", "ESP_Katana", false, function(v)
        espSettings.Katana = v
        if v and getgenv()._ALSL_EnsureParticleHook then getgenv()._ALSL_EnsureParticleHook() end
    end)
    mkColor(EspKatanaTgl, "ESP_Katana_Color", espSettings.KatanaColor, function(v) espSettings.KatanaColor = v end)

    local EspBoneTgl = mkToggle(EspBox, "BoneESP", "ESP_Bone", false, function(v) espSettings.Bone = v end)
    mkColor(EspBoneTgl, "ESP_Bone_Color", espSettings.BoneColor, function(v) espSettings.BoneColor = v end)

    local EspTracerTgl = mkToggle(EspBox, "TracerESP", "ESP_Tracer", false, function(v) espSettings.Tracer = v end)
    mkColor(EspTracerTgl, "ESP_Tracer_Color", espSettings.TracerColor, function(v) espSettings.TracerColor = v end)

    local EspNameTgl = mkToggle(EspBox, "NameESP", "ESP_Name", false, function(v) espSettings.Name = v end)
    mkColor(EspNameTgl, "ESP_Name_Color", espSettings.NameColor, function(v) espSettings.NameColor = v end)
    mkColor(EspNameTgl, "ESP_TextStroke_Color", espSettings.TextStrokeColor, function(v) espSettings.TextStrokeColor = v end)

    local EspHpTgl = mkToggle(EspBox, "HP Bar", "ESP_HP", false, function(v) espSettings.HP = v end)
    mkColor(EspHpTgl, "ESP_HP_Color", espSettings.HPColor, function(v) espSettings.HPColor = v end)

    local espTeamChkTgl = mkToggle(EspBox, "Team Check", "ESP_TeamCheck", false, function(v) getgenv().ESPSettings_TeamCheck = v end)

    local EspWallTgl = mkToggle(EspBox, "Wall ESP", "WallESP_Enabled", false, function(v)
        espSettings.WallESP = v
        if not v then
            for _, p in pairs(Players:GetPlayers()) do
                clearHighlight(p)
            end
        end
        espWallDep.sync()
    end)
    mkColor(EspWallTgl, "WallESP_WallColor", espSettings.WallESPColor, function(v) espSettings.WallESPColor = v end)
    mkColor(EspWallTgl, "WallESP_NoWallColor", espSettings.WallESPNoWallColor, function(v) espSettings.WallESPNoWallColor = v end)
    espWallDep:add(mkSlider(EspBox, "Wall ESP Transparency", "WallESP_Transparency", 0, 100, 1, 50, function(v) espSettings.WallESPTransparency = v / 100 end))

    espDep:add(
        espDiv1, EspBoxTgl, espBoxTypeLbl, EspBoxFillTgl,
        EspDistTgl, EspWeapTgl, EspAmmoTgl, espRankTgl,
        EspKatanaTgl, EspBoneTgl, EspTracerTgl, EspNameTgl,
        EspHpTgl, espTeamChkTgl, EspWallTgl
    )

    tespDep = makeDepGroup(function() return teamEspSettings.Enabled end)
    local tespDiv1 = TeamEspBox:CreateDivider()
    local TEspBoxTgl = mkToggle(TeamEspBox, "Box", "TeamESP_Box", true, function(v) teamEspSettings.Box = v end)
    mkColor(TEspBoxTgl, "TeamESP_Box_Color", teamEspSettings.BoxColor, function(v) teamEspSettings.BoxColor = v end)
    local _, tespBoxTypeLbl = mkDropdown(TeamEspBox, "Box Type", "TeamESP_BoxTypeLbl", "TeamESP_Box_Type", { "Full", "Corner" }, "Full", function(v) teamEspSettings.BoxType = v end)

    local TEspNameTgl = mkToggle(TeamEspBox, "Name", "TeamESP_Name", true, function(v) teamEspSettings.Name = v end)
    mkColor(TEspNameTgl, "TeamESP_Name_Color", teamEspSettings.NameColor, function(v) teamEspSettings.NameColor = v end)

    local tespHpTgl = mkToggle(TeamEspBox, "HP Bar", "TeamESP_HP", false, function(v) teamEspSettings.HP = v end)

    local TEspTracerTgl = mkToggle(TeamEspBox, "Tracer", "TeamESP_Tracer", false, function(v) teamEspSettings.Tracer = v end)
    mkColor(TEspTracerTgl, "TeamESP_Tracer_Color", teamEspSettings.TracerColor, function(v) teamEspSettings.TracerColor = v end)
    tespDep:add(tespDiv1, TEspBoxTgl, tespBoxTypeLbl, TEspNameTgl, tespHpTgl, TEspTracerTgl)
end

-- ========== RESOLUTION (VISUALS) ==========
do
    local resEnabled = false
    local resRatio = 0.65
    local resDep = makeDepGroup(function() return resEnabled end)
    mkToggle(ResBox, "Enabled", "VIS_ResEnabled", false, function(v)
        resEnabled = v
        resDep.sync()
    end)
    local resSlider = mkSlider(ResBox, "Resolution", "VIS_ResRatio", 0.1, 1.5, 0.01, 0.65, function(v) resRatio = v end)
    resDep:add(resSlider)
    _conns[#_conns + 1] = RunService.RenderStepped:Connect(function()
        if not resEnabled then return end
        local cam = workspace.CurrentCamera
        if not cam then return end
        cam.CFrame = cam.CFrame * CFrame.new(
            0, 0, 0,
            1, 0, 0,
            0, resRatio, 0,
            0, 0, 1
        )
    end)
end

-- ========== GUN MODS & AUTO WEPON (MISC) ==========
task.wait()
local _gmRestoreWeaponStats = nil
local _awDisable = nil
do
    getgenv().RageSettings = {
        Enabled = false,
        NoRecoil = false,
        NoSpread = false,
        RapidFire = false,
        AntiKatana = false,
        AntiKatanaDelay = 0.0,
        InstantScope = false,
        EquipFaster = false,
    }

    local originalEquipCooldowns = {}
    local _lastEquipFasterApplied = nil
    local function UpdateWeaponMods()
        local isEnabled = not not (getgenv().RageSettings and getgenv().RageSettings.Enabled and getgenv().RageSettings.EquipFaster)
        if isEnabled == _lastEquipFasterApplied then return end
        _lastEquipFasterApplied = isEnabled
        local itemModule = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("ItemLibrary")
        if not itemModule then return end
        local itemLib = require(itemModule)
        if not (itemLib and itemLib.Items) then return end

        for name, item in pairs(itemLib.Items) do
            if type(item) == "table" and item.EquipCooldown ~= nil then
                if not originalEquipCooldowns[name] then
                    originalEquipCooldowns[name] = item.EquipCooldown
                end
                local orig = originalEquipCooldowns[name]
                if isEnabled then
                    item.EquipCooldown = 0.01
                else
                    item.EquipCooldown = orig
                end
            end
        end
    end

    local function RestoreWeaponStats()
        local itemModule = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("ItemLibrary")
        if not itemModule then return end
        local itemLib = require(itemModule)
        if not (itemLib and itemLib.Items) then return end

        for name, orig in pairs(originalEquipCooldowns) do
            local item = itemLib.Items[name]
            if type(item) == "table" then
                item.EquipCooldown = orig
            end
        end
    end
    _gmRestoreWeaponStats = RestoreWeaponStats

    task.spawn(function()
        local OriginalStats = {}
        local PlayerScripts = lp and lp:WaitForChild("PlayerScripts", 10)
        if not PlayerScripts then return end

        local okCI, clientItemModule = pcall(function()
            local mods = PlayerScripts:WaitForChild("Modules", 5)
            local crc = mods and mods:WaitForChild("ClientReplicatedClasses", 5)
            local cf = crc and crc:WaitForChild("ClientFighter", 5)
            local ci = cf and cf:WaitForChild("ClientItem", 5)
            return ci and require(ci)
        end)
        if not okCI then return end

        if type(clientItemModule) == "table" then
            local originalEquip = clientItemModule.Equip
            if type(originalEquip) == "function" and not clientItemModule._isEquipHooked then
                clientItemModule._isEquipHooked = true
                clientItemModule.Equip = function(self, ...)
                    if not self._isNoSpreadHooked then
                        self._isNoSpreadHooked = true
                        local originalIsFullyAiming = self.IsFullyAiming
                        if type(originalIsFullyAiming) == "function" then
                            self.IsFullyAiming = function(weaponSelf, ...)
                                if getgenv().RageSettings.Enabled and getgenv().RageSettings.NoSpread then return true end
                                return originalIsFullyAiming(weaponSelf, ...)
                            end
                        else
                            self.IsFullyAiming = function() return getgenv().RageSettings.Enabled and getgenv().RageSettings.NoSpread end
                        end
                    end

                    local origSS = self.StartShooting
                    if type(origSS) == "function" and not self._isAntiKatanaSSHooked then
                        self._isAntiKatanaSSHooked = true
                        self.StartShooting = function(gunSelf, ...)
                            if getgenv().RageSettings.Enabled and getgenv().RageSettings.AntiKatana then
                                local now = tick()
                                local cam = workspace.CurrentCamera
                                local delay = getgenv().RageSettings.AntiKatanaDelay or 0
                                for p, endTime in pairs(DeflectingPlayers) do
                                    local startTime = (getgenv().DeflectingStartTimes and getgenv().DeflectingStartTimes[p]) or (endTime - 1)
                                    if now < endTime and now >= (startTime + delay) and p ~= lp and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                                        local _, onScreen = cam:WorldToScreenPoint(p.Character.HumanoidRootPart.Position)
                                        if onScreen then return false end
                                    end
                                end
                            end
                            return origSS(gunSelf, ...)
                        end
                    end

                    if self.Shot and not self._isAntiKatanaShotHooked then
                        self._isAntiKatanaShotHooked = true
                        local origShotFire = self.Shot.Fire
                        self.Shot.Fire = function(sig, ...)
                            if getgenv().RageSettings.Enabled and getgenv().RageSettings.AntiKatana then
                                local now = tick()
                                local cam = workspace.CurrentCamera
                                local delay = getgenv().RageSettings.AntiKatanaDelay or 0
                                for p, endTime in pairs(DeflectingPlayers) do
                                    local startTime = (getgenv().DeflectingStartTimes and getgenv().DeflectingStartTimes[p]) or (endTime - 1)
                                    if now < endTime and now >= (startTime + delay) and p ~= lp and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                                        local _, onScreen = cam:WorldToViewportPoint(p.Character.HumanoidRootPart.Position)
                                        if onScreen then return end
                                    end
                                end
                            end
                            return origShotFire(sig, ...)
                        end
                    end

                    return originalEquip(self, ...)
                end
            end
        end

        if type(clientItemModule.Input) == "function" then
            if not clientItemModule._origInput then
                clientItemModule._origInput = clientItemModule.Input
            end
            local inputFunc = clientItemModule._origInput
            clientItemModule._isInputHooked = true
            clientItemModule.Input = function(self, ...)
                local rs = getgenv().RageSettings
                if not (rs and rs.Enabled) then
                    return inputFunc(self, ...)
                end
                if type(self) == "table" then
                    local info = rawget(self, "Info") or self.Info
                    if info then
                        local gunName = rawget(self, "Name") or self.Name or tostring(self)
                        local orig = OriginalStats[gunName]
                        if not orig then
                            orig = {
                                ShootRecoil = info.ShootRecoil,
                                ShootSpread = info.ShootSpread,
                                ShootCooldown = info.ShootCooldown,
                                QuickShotCooldown = info.QuickShotCooldown,
                                ShootBurstCooldown = info.ShootBurstCooldown,
                                AttackCooldown = info.AttackCooldown,
                                SwingCooldown = info.SwingCooldown,
                                MeleeCooldown = info.MeleeCooldown,
                                Cooldown = info.Cooldown,
                                RecoveryTime = info.RecoveryTime,
                                ResetTime = info.ResetTime,
                            }
                            OriginalStats[gunName] = orig
                        end
                        if not rawget(self, "_isStatsHooked") then
                            rawset(self, "_isStatsHooked", true)
                            if setreadonly then pcall(setreadonly, info, false) end
                        end

                        local rec = rs.NoRecoil and 0 or orig.ShootRecoil
                        if orig.ShootRecoil ~= nil and info.ShootRecoil ~= rec then info.ShootRecoil = rec end
                        local spr = rs.NoSpread and 0 or orig.ShootSpread
                        if orig.ShootSpread ~= nil and info.ShootSpread ~= spr then info.ShootSpread = spr end

                        local rapid = rs.RapidFire and 0.001 or nil
                        local v
                        v = rapid or orig.ShootCooldown; if orig.ShootCooldown ~= nil and info.ShootCooldown ~= v then info.ShootCooldown = v end
                        v = rapid or orig.QuickShotCooldown; if orig.QuickShotCooldown ~= nil and info.QuickShotCooldown ~= v then info.QuickShotCooldown = v end
                        v = rapid or orig.ShootBurstCooldown; if orig.ShootBurstCooldown ~= nil and info.ShootBurstCooldown ~= v then info.ShootBurstCooldown = v end
                        v = rapid or orig.AttackCooldown; if orig.AttackCooldown ~= nil and info.AttackCooldown ~= v then info.AttackCooldown = v end
                        v = rapid or orig.SwingCooldown; if orig.SwingCooldown ~= nil and info.SwingCooldown ~= v then info.SwingCooldown = v end
                        v = rapid or orig.MeleeCooldown; if orig.MeleeCooldown ~= nil and info.MeleeCooldown ~= v then info.MeleeCooldown = v end
                        v = rapid or orig.Cooldown; if orig.Cooldown ~= nil and info.Cooldown ~= v then info.Cooldown = v end
                        v = rapid or orig.RecoveryTime; if orig.RecoveryTime ~= nil and info.RecoveryTime ~= v then info.RecoveryTime = v end
                        v = rapid or orig.ResetTime; if orig.ResetTime ~= nil and info.ResetTime ~= v then info.ResetTime = v end
                    end
                end
                return inputFunc(self, ...)
            end
        end
    end)

    do
        local gmDep = makeDepGroup(function() return getgenv().RageSettings.Enabled end)
        local gmKatanaDep = makeDepGroup(function() return getgenv().RageSettings.Enabled and getgenv().RageSettings.AntiKatana end)

        mkToggle(GunModsBox, "Enabled", "GM_Enabled", false, function(v)
            getgenv().RageSettings.Enabled = v
            UpdateWeaponMods()
            gmDep.sync()
            gmKatanaDep.sync()
        end)
        local gmDiv1 = GunModsBox:CreateDivider()
        gmDep:add(
            gmDiv1,
            mkToggle(GunModsBox, "No Spread", "GunMods_NoSpread", false, function(v) getgenv().RageSettings.NoSpread = v end),
            mkToggle(GunModsBox, "No Recoil", "GunMods_NoRecoil", false, function(v) getgenv().RageSettings.NoRecoil = v end),
            mkToggle(GunModsBox, "Rapid Fire", "GunMods_RapidFire", false, function(v) getgenv().RageSettings.RapidFire = v end),
            mkToggle(GunModsBox, "Equip Faster", "GunMods_EquipFaster", false, function(v)
                getgenv().RageSettings.EquipFaster = v
                UpdateWeaponMods()
            end),
            mkToggle(GunModsBox, "Anti Katana", "GunMods_AntiKatana", false, function(v)
                getgenv().RageSettings.AntiKatana = v
                if v and getgenv()._ALSL_EnsureParticleHook then getgenv()._ALSL_EnsureParticleHook() end
                gmKatanaDep.sync()
            end)
        )
        gmKatanaDep:add(mkSlider(GunModsBox, "Anti Katana Delay (sec)", "GunMods_AntiKatanaDelay", 0.0, 1.0, 0.01, 0.0, function(v)
            getgenv().RageSettings.AntiKatanaDelay = v
        end))
        gmDep:add(
            mkToggle(GunModsBox, "Instant Scope", "GunMods_InstantScope", false, function(v) getgenv().RageSettings.InstantScope = v end)
        )
    end

    local cameraControllerCache = CameraController
    _conns[#_conns + 1] = RunService.RenderStepped:Connect(function()
        if getgenv().RageSettings and getgenv().RageSettings.Enabled and getgenv().RageSettings.InstantScope then
            if not cameraControllerCache then
                local ps = lp:FindFirstChild("PlayerScripts")
                local ctrl = ps and ps:FindFirstChild("Controllers")
                local cc = ctrl and ctrl:FindFirstChild("CameraController")
                if cc then cameraControllerCache = require(cc) end
            end
            if cameraControllerCache and type(cameraControllerCache) == "table" then
                local wSpring = cameraControllerCache._fov_weapons_spring
                local gSpring = cameraControllerCache._fov_gameplay_spring
                if wSpring and gSpring then
                    wSpring.Speed = 9999
                    wSpring.Value = wSpring.Target
                    gSpring.Speed = 9999
                    gSpring.Value = gSpring.Target
                end
            end
        end
    end)

    -- ========== AUTO WEPON ==========
    local autoLoadoutEnabled = false
    _awDisable = function() autoLoadoutEnabled = false end
    local ChosenWeapons = {}
    local WeaponLists = {}

    local AutoLoadout_ItemLibrary = nil
    local AutoLoadout_FighterController = FighterController
    local AutoLoadout_DuelController = nil

    local function refreshWeapons()
        _fixId()
        if not AutoLoadout_ItemLibrary then
            local Modules = ReplicatedStorage:FindFirstChild("Modules")
            if Modules and Modules:FindFirstChild("ItemLibrary") then
                AutoLoadout_ItemLibrary = require(Modules.ItemLibrary)
            end
        end
        if not AutoLoadout_FighterController then
            local ps = lp:FindFirstChild("PlayerScripts")
            local Controllers = ps and ps:FindFirstChild("Controllers")
            if Controllers and Controllers:FindFirstChild("FighterController") then
                AutoLoadout_FighterController = require(Controllers.FighterController)
            end
        end
        if not AutoLoadout_DuelController then
            local ps = lp:FindFirstChild("PlayerScripts")
            local Controllers = ps and ps:FindFirstChild("Controllers")
            if Controllers and Controllers:FindFirstChild("DuelController") then
                AutoLoadout_DuelController = require(Controllers.DuelController)
            end
        end
        _fixId()
        if not AutoLoadout_ItemLibrary then return end

        local localFighter = AutoLoadout_FighterController and AutoLoadout_FighterController.LocalFighter
        local maxSlots = (localFighter and type(localFighter.GetMaxEquippableWeapons) == "function" and localFighter:GetMaxEquippableWeapons()) or 4
        for slotIndex = 1, maxSlots do
            local weapons = {}
            local classData = AutoLoadout_ItemLibrary.SlotToClass and AutoLoadout_ItemLibrary.SlotToClass[slotIndex]
            local className = classData and classData.Name
            if className then
                local weaponPool = (localFighter and type(localFighter.Get) == "function" and localFighter:Get("WeaponPool")) or {}
                local filterType = (localFighter and type(localFighter.Get) == "function" and localFighter:Get("WeaponPoolFilterType")) or ""
                local itemsList = AutoLoadout_ItemLibrary.ItemsAlphabetized or {}
                for _, itemName in ipairs(itemsList) do
                    local itemData = AutoLoadout_ItemLibrary.Items and AutoLoadout_ItemLibrary.Items[itemName]
                    if itemData and itemData.Class == className then
                        local isBlacklisted = (filterType == "Blacklist") and table.find(weaponPool, itemName)
                        local canUse = localFighter and type(localFighter.CanUseWeapon) == "function" and localFighter:CanUseWeapon(itemName)
                        if (canUse or isBlacklisted) or (not localFighter) then
                            table.insert(weapons, itemName)
                        end
                    end
                end
            end
            if #weapons > 0 then
                WeaponLists[slotIndex] = weapons
            elseif not WeaponLists[slotIndex] or #WeaponLists[slotIndex] == 0 then
                WeaponLists[slotIndex] = { "None" }
            end
            if ChosenWeapons[slotIndex] == nil or ChosenWeapons[slotIndex] == "None" then
                if localFighter and WeaponLists[slotIndex] and WeaponLists[slotIndex][1] and WeaponLists[slotIndex][1] ~= "None" then
                    ChosenWeapons[slotIndex] = WeaponLists[slotIndex][1]
                end
            end
        end
        _fixId()
    end

    local enforceAutoLoadout
    local awDep = makeDepGroup(function() return autoLoadoutEnabled end)
    mkToggle(AutoWeponBox, "Enabled", "AW_Enabled", false, function(v)
        autoLoadoutEnabled = v
        if v and enforceAutoLoadout then
            enforceAutoLoadout()
        end
        awDep.sync()
    end)
    local awDiv1 = AutoWeponBox:CreateDivider()

    local list1 = { "None" }
    local list2 = { "None" }
    local list3 = { "None" }
    local list4 = { "None" }
    ChosenWeapons[1] = "None"
    ChosenWeapons[2] = "None"
    ChosenWeapons[3] = "None"
    ChosenWeapons[4] = "None"

    local PriDropObj, PriLblObj = mkDropdown(AutoWeponBox, "Primary", "AW_PriLbl", "PriDrop", list1, ChosenWeapons[1], function(v) ChosenWeapons[1] = v end)
    local SecDropObj, SecLblObj = mkDropdown(AutoWeponBox, "Secondary", "AW_SecLbl", "SecDrop", list2, ChosenWeapons[2], function(v) ChosenWeapons[2] = v end)
    local MelDropObj, MelLblObj = mkDropdown(AutoWeponBox, "Melee", "AW_MelLbl", "MelDrop", list3, ChosenWeapons[3], function(v) ChosenWeapons[3] = v end)
    local UtiDropObj, UtiLblObj = mkDropdown(AutoWeponBox, "Utility", "AW_UtiLbl", "UtiDrop", list4, ChosenWeapons[4], function(v) ChosenWeapons[4] = v end)

    local dropObjs = { PriDropObj, SecDropObj, MelDropObj, UtiDropObj }
    local dropIds  = { "PriDrop", "SecDrop", "MelDrop", "UtiDrop" }
    local _lastWeaponListKey = {
        table.concat(list1, "\0"),
        table.concat(list2, "\0"),
        table.concat(list3, "\0"),
        table.concat(list4, "\0"),
    }

    local function updateWeaponLabels(force)
        _fixId()
        for i = 1, 4 do
            local drop = dropObjs[i]
            local list = WeaponLists[i]
            if drop and list and #list > 0 then
                local key = table.concat(list, "\0")
                if force or _lastWeaponListKey[i] ~= key then
                    _lastWeaponListKey[i] = key
                    local cfgItem = _cfgItems[dropIds[i]]
                    local current = cfgItem and cfgItem.get() or ChosenWeapons[i]
                    local targetVal = nil
                    if current and current ~= "None" and table.find(list, current) then
                        targetVal = current
                    elseif ChosenWeapons[i] and ChosenWeapons[i] ~= "None" and table.find(list, ChosenWeapons[i]) then
                        targetVal = ChosenWeapons[i]
                    else
                        targetVal = list[1]
                    end
                    ChosenWeapons[i] = targetVal
                    if drop.Set then
                        drop:Set({ Options = list, CurrentOption = { targetVal } })
                    end
                end
            end
        end
    end

    local awRefreshBtn = AutoWeponBox:CreateButton({
        Name = "Refresh Weapons Data",
        Style = 2,
        Callback = function()
            refreshWeapons()
            updateWeaponLabels(true)
        end,
    }, "AW_RefreshBtn")
    awDep:add(awDiv1, PriLblObj, SecLblObj, MelLblObj, UtiLblObj, awRefreshBtn)

    local lastAutoLoadoutTime = 0
    local function triggerAutoLoadout()
        if not autoLoadoutEnabled then return end
        if os.clock() - lastAutoLoadoutTime < 1 then return end
        lastAutoLoadoutTime = os.clock()

        local validLoadout = {}
        local maxSlots = AutoLoadout_FighterController and AutoLoadout_FighterController.LocalFighter and AutoLoadout_FighterController.LocalFighter:GetMaxEquippableWeapons() or 4
        local index = 1
        for i = 1, maxSlots do
            if ChosenWeapons[i] and ChosenWeapons[i] ~= "None" then
                validLoadout[index] = ChosenWeapons[i]
                index = index + 1
            end
        end
        if #validLoadout == 0 then return end

        local duel = AutoLoadout_DuelController and AutoLoadout_DuelController:GetDuel(lp)
        if duel and duel.LocalDueler and duel.LocalDueler:GetStaggeredSpawnsTurn() then
            ReplicatedStorage.Remotes.Duels.PickWeaponsAheadOfTime:FireServer(validLoadout)
        else
            ReplicatedStorage.Remotes.Replication.Fighter.PickWeapons:FireServer(validLoadout)
        end
    end

    local _autoLoadoutEnforced = false
    enforceAutoLoadout = function()
        if _autoLoadoutEnforced then return end
        _autoLoadoutEnforced = true
        local function hideExpectedUI(guiObj)
            if not autoLoadoutEnabled then return end
            local nameStr = string.lower(guiObj.Name)
            if string.find(nameStr, "pickweapon") or string.find(nameStr, "weaponselect") then
                task.spawn(function()
                    if guiObj:IsA("ScreenGui") then
                        guiObj.Enabled = false
                        _conns[#_conns + 1] = guiObj:GetPropertyChangedSignal("Enabled"):Connect(function()
                            if autoLoadoutEnabled and guiObj.Enabled then
                                guiObj.Enabled = false; refreshWeapons(); triggerAutoLoadout()
                            end
                        end)
                    elseif guiObj:IsA("GuiObject") then
                        guiObj.Visible = false
                        _conns[#_conns + 1] = guiObj:GetPropertyChangedSignal("Visible"):Connect(function()
                            if autoLoadoutEnabled and guiObj.Visible then
                                guiObj.Visible = false; refreshWeapons(); triggerAutoLoadout()
                            end
                        end)
                    end
                end)
                refreshWeapons()
                triggerAutoLoadout()
            end
        end

        local PlayerGui = lp:WaitForChild("PlayerGui")
        local function scanTop(guiObj)
            hideExpectedUI(guiObj)
            if guiObj:IsA("ScreenGui") then
                for _, sub in ipairs(guiObj:GetChildren()) do
                    hideExpectedUI(sub)
                end
                _conns[#_conns + 1] = guiObj.ChildAdded:Connect(hideExpectedUI)
            end
        end
        _conns[#_conns + 1] = PlayerGui.ChildAdded:Connect(scanTop)
        for _, child in ipairs(PlayerGui:GetChildren()) do
            scanTop(child)
        end

        local function attachToFighter()
            if AutoLoadout_FighterController and AutoLoadout_FighterController.LocalFighter and type(AutoLoadout_FighterController.LocalFighter.GetPropertyChangedSignal) == "function" then
                _conns[#_conns + 1] = AutoLoadout_FighterController.LocalFighter:GetPropertyChangedSignal("CanPickWeapons"):Connect(function()
                    if autoLoadoutEnabled and AutoLoadout_FighterController.LocalFighter:Get("CanPickWeapons") then
                        refreshWeapons(); triggerAutoLoadout()
                    end
                end)
            end
        end

        if AutoLoadout_FighterController then
            attachToFighter()
            if type(AutoLoadout_FighterController.FighterAdded) == "userdata" then
                _conns[#_conns + 1] = AutoLoadout_FighterController.FighterAdded:Connect(attachToFighter)
            end
        end
    end

    task.delay(1.0, function()
        local Modules = ReplicatedStorage and (ReplicatedStorage:FindFirstChild("Modules") or ReplicatedStorage:WaitForChild("Modules", 5))
        local il = Modules and (Modules:FindFirstChild("ItemLibrary") or Modules:WaitForChild("ItemLibrary", 5))
        if il then AutoLoadout_ItemLibrary = require(il) end
        local playerScripts = lp and (lp:FindFirstChild("PlayerScripts") or lp:WaitForChild("PlayerScripts", 5))
        local Controllers = playerScripts and (playerScripts:FindFirstChild("Controllers") or playerScripts:WaitForChild("Controllers", 5))
        if Controllers then
            local fc = Controllers:FindFirstChild("FighterController") or Controllers:WaitForChild("FighterController", 5)
            if fc then AutoLoadout_FighterController = require(fc) end
            local dc = Controllers:FindFirstChild("DuelController") or Controllers:WaitForChild("DuelController", 5)
            if dc then AutoLoadout_DuelController = require(dc) end
        end
        _fixId()
        refreshWeapons()
        updateWeaponLabels(true)
        if autoLoadoutEnabled and enforceAutoLoadout then
            enforceAutoLoadout()
        end
    end)

    _conns[#_conns + 1] = lp.CharacterAdded:Connect(function()
        task.wait(1.5)
        if autoLoadoutEnabled then
            refreshWeapons()
            triggerAutoLoadout()
        end
    end)
end

-- ========== UNLOCK ALL (MISC) ==========
task.wait()
local _uaCleanup = nil
;(function()
    local _cloneref = cloneref or function(x) return x end
    local _getid = getthreadidentity or getidentity or function() return 8 end
    local _rawsetid = setthreadidentity or set_thread_identity or setidentity or function() end
    local function _setid(id)
        pcall(_rawsetid, id)
    end
    local function _restoreId(oldId)
        local target = (type(oldId) == "number" and oldId >= 7) and oldId or 8
        pcall(_rawsetid, target)
    end

    if not getgenv()._KETY_OrigRequire then
        getgenv()._KETY_OrigRequire = require
    end
    if not getgenv()._KETY_ReqCache then
        getgenv()._KETY_ReqCache = {}
    end
    local _origRequire = getgenv()._KETY_OrigRequire
    local _reqCache = getgenv()._KETY_ReqCache
    local function _uaRequire(mod, ...)
        if mod ~= nil and _reqCache[mod] ~= nil then
            return _reqCache[mod]
        end
        _fixId()
        local res = table.pack(pcall(_origRequire, mod, ...))
        _fixId()
        if not res[1] then
            error(res[2], 2)
        end
        if mod ~= nil and res[2] ~= nil then
            _reqCache[mod] = res[2]
        end
        return table.unpack(res, 2, res.n)
    end

    local _plrs = _cloneref(game:GetService("Players"))
    local _rs   = _cloneref(game:GetService("ReplicatedStorage"))
    local _cs   = _cloneref(game:GetService("CollectionService"))
    local _lp   = _plrs.LocalPlayer or lp

    local _uaInitialized = false
    local _uaInitializing = false
    local _ncHookedThisRun = false
    local _pendingConfigState = nil

    local _eq, _favs = {}, {}
    local _lastWep = nil
    local _isInvertedState = false
    local _noneCosmetic = "NONE_COSMETIC"
    local _vmRestoreDatas = {}
    local _buildingWep = nil
    local _cachedInv = nil
    local _dataRestore = nil

    local _enumLib, _toEnumTbl
    local _cosLib, _itmLib, _datUtil, _datCtrl, _fightCtrl
    local _equipment, _lobby, _cosmeticSlot, _cosmeticViewportFrame
    local _clientEntity, _clientItem, _clientViewModel

    local _cosTypes = { "Skin", "Wrap", "Charm", "Finisher", "Dance", "Emote" }
    local _itemCosSet = { Skin = true, Wrap = true, Charm = true, Finisher = true }

    getgenv().UnlockAllEnabled = false

    local ua = {
        enabled = false,
        eq = _eq,
        favs = _favs,
        lastWep = nil,
        isInvertedState = false,
        vmRestoreDatas = _vmRestoreDatas,
    }
    getgenv()._ALSL_UA = ua

    local function _encKey(k)
        if type(k) ~= "string" then return k end
        if _toEnumTbl and rawget(_toEnumTbl, k) ~= nil then return rawget(_toEnumTbl, k) end
        if _enumLib and _enumLib.ToEnum then
            local ok, v = pcall(_enumLib.ToEnum, _enumLib, k)
            if ok and v ~= nil then return v end
        end
        return k
    end

    local function _encTable(t)
        local out = {}
        for k, v in next, t, nil do
            out[type(k) == "string" and _encKey(k) or k] = v
        end
        return out
    end

    local function _isCosType(cosObj)
        if not cosObj then return false end
        local t = rawget(cosObj, "Type") or cosObj.Type
        for _, ct in ipairs(_cosTypes) do
            if t == ct then return true end
        end
        return false
    end

    local function _mkCosmetic(nm, ctype, opts)
        if not nm or nm == "None" or nm == "" or nm == _noneCosmetic then return nil end
        local _base = _cosLib and _cosLib.Cosmetics and _cosLib.Cosmetics[nm]
        local _d = {}
        if _base then
            for k, v in pairs(_base) do _d[k] = v end
        end
        _d.Name = nm
        _d.Type = _d.Type or ctype
        if opts then
            if opts.inverted ~= nil then _d.Inverted = opts.inverted or nil end
            if opts.favoritesOnly ~= nil then _d.OnlyUseFavorites = opts.favoritesOnly or nil end
        end
        return _d
    end

    local function _stripForSave()
        if _pendingConfigState then
            return _pendingConfigState
        end
        local _out = {}
        for wn, cos in pairs(_eq) do
            if type(cos) == "table" then
                _out[wn] = {}
                for ct, cd in pairs(cos) do
                    if type(cd) == "table" and cd.Name then
                        _out[wn][ct] = {
                            Name = cd.Name,
                            Inverted = cd.Inverted and true or nil,
                            OnlyUseFavorites = cd.OnlyUseFavorites and true or nil,
                        }
                    end
                end
                if not next(_out[wn]) then _out[wn] = nil end
            end
        end
        local _favOut = {}
        for wn, fv in pairs(_favs) do
            if type(fv) == "table" then
                _favOut[wn] = {}
                for nm, v in pairs(fv) do
                    if v then _favOut[wn][nm] = true end
                end
                if not next(_favOut[wn]) then _favOut[wn] = nil end
            end
        end
        return { equipped = _out, favorites = _favOut }
    end

    local function _buildFullInv()
        if _cachedInv then return _cachedInv end
        local _allItems = {}
        if _itmLib and rawget(_itmLib, "Items") then
            for k in next, rawget(_itmLib, "Items"), nil do
                _allItems[k] = true
            end
        end
        local _inv = {}
        if _cosLib and rawget(_cosLib, "Cosmetics") then
            for k, v in next, rawget(_cosLib, "Cosmetics"), nil do
                local ct = rawget(v, "Type")
                if ct == "Skin" or ct == "Finisher" or ct == "Emote" or ct == "Dance" then
                    _inv[k] = true
                elseif ct == "Wrap" or ct == "Charm" then
                    _inv[k] = _allItems
                end
            end
        end
        _cachedInv = _inv
        return _inv
    end

    local function _getOriginalData(key)
        if _dataRestore and _dataRestore.Inner then
            return rawget(_dataRestore.Inner, key)
        end
        local cd = _datCtrl and rawget(_datCtrl, "CurrentData")
        local d = cd and rawget(cd, "Data")
        return d and rawget(d, key)
    end

    local function _getSpoofedField(key)
        if not ua.enabled then return nil end
        if key == "CosmeticInventory" then
            return _buildFullInv()
        elseif key == "FavoritedCosmetics" then
            local orig = _getOriginalData("FavoritedCosmetics")
            local res = orig and table.clone(orig) or {}
            for wep, fv in pairs(_favs) do
                if type(fv) == "table" then
                    res[wep] = res[wep] and table.clone(res[wep]) or {}
                    for nm, isFav in pairs(fv) do
                        res[wep][nm] = isFav
                    end
                end
            end
            return res
        end
        return nil
    end

    local function _triggerDataChanged(key)
        local curData = (_dataRestore and _dataRestore.Current) or (_datCtrl and rawget(_datCtrl, "CurrentData"))
        if not curData then return end
        local evs = rawget(curData, "_value_changed_events")
        local ev = evs and rawget(evs, key)
        if ev ~= nil then
            local mt = getmetatable(ev)
            local idx = mt and rawget(mt, "__index")
            local fire = type(idx) == "table" and rawget(idx, "Fire")
            if fire then
                coroutine.wrap(fire)(ev)
            end
        end
    end

    local function _callMethod(obj, methodName)
        if not obj then return end
        local mt = getmetatable(obj)
        local idx = mt and rawget(mt, "__index")
        local fn = type(idx) == "table" and rawget(idx, methodName) or rawget(obj, methodName)
        if type(fn) == "function" then
            coroutine.wrap(fn)(obj)
        end
    end

    local function _cosmeticsSelectionScene()
        task.spawn(function()
            local oldId = _getid()
            _setid(2)
            pcall(function()
                local cosUI = _equipment and _equipment.Interface and _equipment.Interface.Customize and _equipment.Interface.Customize.Cosmetics
                _callMethod(cosUI, "OnStateChanged")
            end)
            _restoreId(oldId)
        end)
    end

    local function _equipmentScene()
        task.spawn(function()
            local oldId = _getid()
            _setid(2)
            pcall(function()
                local cosUI = _equipment and _equipment.Interface and _equipment.Interface.Customize and _equipment.Interface.Customize.Cosmetics
                local fltMod = _equipment and rawget(_equipment, "FloatingModel")
                local btns = _lobby and rawget(_lobby, "Buttons")
                _callMethod(cosUI, "_BulkUpdateEquipped")
                _callMethod(btns, "_UpdateButtonInformation")
                _callMethod(fltMod, "_GenerateViewModel")
            end)
            _restoreId(oldId)
        end)
    end

    local function _buildPatchedWeaponData(origWep, wn)
        if not origWep or not ua.enabled then return origWep end
        local sel = _eq[wn]
        if not sel then return origWep end
        local m = table.clone(origWep)
        m.Name = wn
        for ct in pairs(_itemCosSet) do
            local cd = sel[ct]
            if cd ~= nil then
                if cd.Name == _noneCosmetic or cd.Name == "None" then
                    m[ct] = nil
                elseif ct == "Wrap" then
                    m.Wrap = { Name = cd.Name, Inverted = cd.Inverted or nil, OnlyUseFavorites = cd.OnlyUseFavorites or nil }
                else
                    m[ct] = { Name = cd.Name, OnlyUseFavorites = cd.OnlyUseFavorites or nil }
                end
            end
        end
        m.Level = rawget(origWep, "Level")
        m.Prestige = rawget(origWep, "Prestige")
        m.XP = rawget(origWep, "XP")
        return m
    end

    local function _applyVmCosmetics(wn, dataTbl, encFn, includeName)
        if not ua.enabled then return dataTbl end
        local sel = _eq[wn]
        if not sel or not dataTbl then return dataTbl end
        encFn = encFn or function(x) return x end
        if includeName and sel.Skin and sel.Skin.Name then
            if sel.Skin.Name == _noneCosmetic then
                dataTbl[encFn("Name")] = wn
                dataTbl[encFn("Skin")] = nil
            else
                dataTbl[encFn("Name")] = sel.Skin.Name
                dataTbl[encFn("Skin")] = { Name = sel.Skin.Name }
            end
        elseif sel.Skin and sel.Skin.Name then
            if sel.Skin.Name == _noneCosmetic then
                dataTbl[encFn("Skin")] = nil
            else
                dataTbl[encFn("Skin")] = { Name = sel.Skin.Name }
            end
        end
        if sel.Wrap and sel.Wrap.Name then
            if sel.Wrap.Name == _noneCosmetic then
                dataTbl[encFn("Wrap")] = nil
            else
                dataTbl[encFn("Wrap")] = { Name = sel.Wrap.Name, Inverted = sel.Wrap.Inverted == true }
            end
        end
        if sel.Charm and sel.Charm.Name then
            if sel.Charm.Name == _noneCosmetic then
                dataTbl[encFn("Charm")] = nil
            else
                dataTbl[encFn("Charm")] = { Name = sel.Charm.Name }
            end
        end
        return dataTbl
    end

    local function _getLocalFighter()
        if not _fightCtrl then return nil end
        local ptf = rawget(_fightCtrl, "_player_to_fighter")
        if ptf and ptf[_lp] then return ptf[_lp] end
        local ok, f = pcall(_fightCtrl.GetFighter, _fightCtrl, _lp)
        return ok and f or nil
    end

    local function _reloadViewModel(wn)
        pcall(function()
            local f = _getLocalFighter()
            if not f or not rawget(f, "Items") or not _clientItem or not _clientViewModel then return end
            for _, itm in pairs(rawget(f, "Items")) do
                if rawget(itm, "Name") == wn then
                    local vm = rawget(itm, "ViewModel")
                    local data = vm and rawget(vm, "Data")
                    if vm and data then
                        if ua.enabled and _eq[wn] and not _vmRestoreDatas[wn] then
                            _vmRestoreDatas[wn] = table.clone(data)
                        end
                        local restoreData = _vmRestoreDatas[wn]
                        coroutine.wrap(function()
                            local oldId = _getid()
                            _setid(2)
                            coroutine.wrap(rawget(_clientViewModel, "Destroy"))(vm)
                            _restoreId(oldId)
                        end)()
                        local newData
                        if ua.enabled and _eq[wn] then
                            newData = _applyVmCosmetics(wn, table.clone(restoreData or data), nil, true)
                        else
                            newData = restoreData and table.clone(restoreData) or data
                        end
                        local payload = _encTable({ Data = _encTable(newData) })
                        local newVm = coroutine.wrap(function()
                            local oldId = _getid()
                            _setid(2)
                            local created = coroutine.wrap(rawget(_clientItem, "_CreateViewModel"))(itm, payload)
                            _restoreId(oldId)
                            return created
                        end)()
                        if newVm then
                            rawset(itm, "ViewModel", newVm)
                            local fMt = getmetatable(f)
                            local getArms = fMt and rawget(fMt, "__index") and rawget(rawget(fMt, "__index"), "GetArmsData")
                            if type(getArms) == "function" then
                                local armsData = table.pack(coroutine.wrap(getArms)(f))
                                coroutine.wrap(function()
                                    local oldId = _getid()
                                    _setid(2)
                                    coroutine.wrap(rawget(_clientViewModel, "SetArmsData"))(newVm, unpack(armsData, 1, armsData.n))
                                    coroutine.wrap(rawget(_clientViewModel, "Equip"))(newVm, true)
                                    _restoreId(oldId)
                                end)()
                            end
                            local eqSpring = rawget(newVm, "_equip_spring")
                            if eqSpring then
                                rawset(eqSpring, "_position0", 0)
                                rawset(eqSpring, "_velocity0", 0)
                            end
                        end
                    end
                end
            end
        end)
    end

    local function _refreshWeaponCosmetics(wn)
        _triggerDataChanged("WeaponInventory")
        _triggerDataChanged("WeaponData")
        _equipmentScene()
        if wn then _reloadViewModel(wn) end
    end

    local _uaRefreshQueued = false
    local _uaPendingExtra = {}
    local _uaDirtyWhenClosed = false
    local function _refreshAllUnlockAll(extraWeapons)
        if not _uaInitialized then return end
        if type(extraWeapons) == "table" then
            for wn in pairs(extraWeapons) do
                _uaPendingExtra[wn] = true
            end
        end
        if _uaRefreshQueued then return end
        _uaRefreshQueued = true
        task.defer(function()
            _uaRefreshQueued = false
            if not _uaInitialized then return end
            local batchExtra = _uaPendingExtra
            _uaPendingExtra = {}
            local eqOpen = _equipment and rawget(_equipment, "IsOpen") == true
            if eqOpen then
                _uaDirtyWhenClosed = false
                if type(_equipment.IsCustomizing) == "function" then
                    local okC, isCust = pcall(_equipment.IsCustomizing, _equipment)
                    if okC and isCust then
                        _cosmeticsSelectionScene()
                    end
                end
                _equipmentScene()
            else
                _uaDirtyWhenClosed = true
            end
            local f = _getLocalFighter()
            local items = f and rawget(f, "Items")
            if type(items) == "table" then
                local seen = {}
                for _, itm in pairs(items) do
                    local wn = rawget(itm, "Name")
                    if wn and not seen[wn] and (batchExtra[wn] or _eq[wn] or _vmRestoreDatas[wn]) then
                        seen[wn] = true
                        _reloadViewModel(wn)
                    end
                end
            end
        end)
    end

    local function _pushItemChoiceFromUI()
        if not ua.enabled or not _equipment then return end
        local eqState = rawget(_equipment, "EquipmentState")
        if not eqState then return end
        local wn = rawget(eqState, "SelectedWeapon")
        local ct = rawget(eqState, "CustomizingType")
        local cn = rawget(eqState, "SelectedCosmetic")
        if not wn or not ct or not _itemCosSet[ct] then return end
        _eq[wn] = _eq[wn] or {}
        if not cn or cn == "None" or cn == "" or cn == _noneCosmetic then
            _eq[wn][ct] = nil
            if not next(_eq[wn]) then _eq[wn] = nil end
        else
            local cloned = _mkCosmetic(cn, ct, {
                inverted = (ct == "Wrap") and (_isInvertedState == true) or nil,
                favoritesOnly = _eq[wn][ct] and _eq[wn][ct].OnlyUseFavorites,
            })
            if cloned then _eq[wn][ct] = cloned end
        end
        _refreshWeaponCosmetics(wn)
    end

    local function _applyDecodedState(val)
        if type(val) ~= "table" then return end
        if not (_uaInitialized and _cosLib) then
            _pendingConfigState = val
            return
        end
        _pendingConfigState = nil
        local touched = {}
        for wn in pairs(_eq) do touched[wn] = true end
        local newFavs = {}
        if type(val.favorites) == "table" then
            for wn, fv in pairs(val.favorites) do
                if type(wn) == "string" and type(fv) == "table" then
                    newFavs[wn] = {}
                    for nm, isFav in pairs(fv) do
                        if isFav then newFavs[wn][nm] = true end
                    end
                    if not next(newFavs[wn]) then newFavs[wn] = nil end
                end
            end
        end
        local newEq = {}
        if type(val.equipped) == "table" then
            for wn, cos in pairs(val.equipped) do
                if type(wn) == "string" and type(cos) == "table" then
                    newEq[wn] = {}
                    for ct, sd in pairs(cos) do
                        if type(ct) == "string" and type(sd) == "table" and sd.Name then
                            local cloned = _mkCosmetic(sd.Name, ct, {
                                inverted = sd.Inverted,
                                favoritesOnly = sd.OnlyUseFavorites,
                            })
                            if cloned then
                                newEq[wn][ct] = cloned
                                touched[wn] = true
                            end
                        end
                    end
                    if not next(newEq[wn]) then newEq[wn] = nil end
                end
            end
        end
        _favs = newFavs
        _eq = newEq
        ua.favs = _favs
        ua.eq = _eq
        if ua.enabled then
            _refreshAllUnlockAll(touched)
        end
    end

    -- Expose active instance callbacks so already-installed module hooks always target latest script run
    ua.getOriginalData = _getOriginalData
    ua.getSpoofedField = _getSpoofedField
    ua.buildPatchedWeaponData = _buildPatchedWeaponData
    ua.applyVmCosmetics = _applyVmCosmetics
    ua.mkCosmetic = _mkCosmetic
    ua.isCosType = _isCosType
    ua.encKey = _encKey
    ua.refreshWeaponCosmetics = _refreshWeaponCosmetics
    ua.pushFromUI = _pushItemChoiceFromUI
    ua.triggerDataChanged = _triggerDataChanged
    ua.getLocalFighter = _getLocalFighter
    ua.setInverted = function(v) _isInvertedState = (v == true); ua.isInvertedState = _isInvertedState end
    ua.getInverted = function() return _isInvertedState end
    ua.toggleFavFromUI = function(wn, ct, cn)
        if not ua.enabled then return end
        if wn and ct and _itemCosSet[ct] and cn then
            _favs[wn] = _favs[wn] or {}
            _favs[wn][cn] = not _favs[wn][cn] or nil
            _triggerDataChanged("FavoritedCosmetics")
        end
    end
    ua.setBuildingWep = function(w) _buildingWep = w end
    ua.getBuildingWep = function() return _buildingWep end

    local function _registerNamecallHook()
        if _ncHookedThisRun or not hookmetamethod then return end
        local _remotes   = _rs:FindFirstChild("Remotes")
        local _dataRem   = _remotes and _remotes:FindFirstChild("Data")
        local _equipRem  = _dataRem and _dataRem:FindFirstChild("EquipCosmetic")
        local _favRem    = _dataRem and _dataRem:FindFirstChild("FavoriteCosmetic")
        local _repRem    = _remotes and _remotes:FindFirstChild("Replication")
        local _fightRem  = _repRem and _repRem:FindFirstChild("Fighter")
        local _useItmRem = _fightRem and _fightRem:FindFirstChild("UseItem")

        if _equipRem and getgenv().KETY_HookNamecall then
            _ncHookedThisRun = true
            getgenv().KETY_HookNamecall({"FireServer"}, function(_onc) return function(self, ...)
                if not ua.enabled then
                    return _onc(self, ...)
                end
                if _useItmRem and self == _useItmRem then
                    local _f = _getLocalFighter()
                    local _eqItm = _f and rawget(_f, "EquippedItem")
                    if _eqItm and _eqItm.Name then
                        _lastWep = _eqItm.Name
                        ua.lastWep = _lastWep
                    end
                    return _onc(self, ...)
                end
                if self ~= _equipRem and self ~= _favRem then
                    return _onc(self, ...)
                end
                local _a = {...}

                if self == _equipRem then
                    local _wn   = _a[1]
                    local _ct   = _a[2]
                    local _cn   = _a[3]
                    local _opts = _a[4] or {}
                    _eq[_wn] = _eq[_wn] or {}
                    if not _cn or _cn == "None" or _cn == "" or _cn == _noneCosmetic then
                        _eq[_wn][_ct] = nil
                        if not next(_eq[_wn]) then _eq[_wn] = nil end
                    else
                        local _cloned = _mkCosmetic(_cn, _ct, {
                            inverted = _opts.IsInverted,
                            favoritesOnly = _opts.OnlyUseFavorites,
                        })
                        if _cloned then _eq[_wn][_ct] = _cloned end
                    end
                    task.defer(function()
                        _restoreId(8)
                        _refreshWeaponCosmetics(_wn)
                    end)
                    return
                end

                if self == _favRem then
                    local _cos = _cosLib and _cosLib.Cosmetics and _cosLib.Cosmetics[_a[2]]
                    if _cos then
                        _favs[_a[1]] = _favs[_a[1]] or {}
                        _favs[_a[1]][_a[2]] = _a[3] or nil
                        task.defer(function()
                            _restoreId(8)
                            _triggerDataChanged("FavoritedCosmetics")
                        end)
                    end
                    return
                end

                return _onc(self, ...)
            end end)
        end
    end

    local function _initUnlockAll(onReady)
        if _uaInitialized then
            _registerNamecallHook()
            if _pendingConfigState then
                _applyDecodedState(_pendingConfigState)
            end
            if onReady then onReady() end
            return
        end
        if _uaInitializing then return end
        _uaInitializing = true

        task.spawn(function()
            local _pscripts = _lp and (_lp:FindFirstChild("PlayerScripts") or _lp:WaitForChild("PlayerScripts", 5))
            local _ctrl = _pscripts and (_pscripts:FindFirstChild("Controllers") or _pscripts:WaitForChild("Controllers", 5))
            local _pmods = _pscripts and (_pscripts:FindFirstChild("Modules") or _pscripts:WaitForChild("Modules", 5))
            local _mods = _rs and (_rs:FindFirstChild("Modules") or _rs:WaitForChild("Modules", 5))

            pcall(function() if _mods then local m = _mods:FindFirstChild("EnumLibrary") or _mods:WaitForChild("EnumLibrary", 3); if m then _enumLib = _uaRequire(m) end end end)
            if _enumLib then pcall(function() _enumLib:WaitForEnumBuilder() end) end
            _toEnumTbl = _enumLib and rawget(_enumLib, "_to_enum")

            pcall(function() if _mods then local m = _mods:FindFirstChild("CosmeticLibrary") or _mods:WaitForChild("CosmeticLibrary", 3); if m then _cosLib = _uaRequire(m) end end end)
            pcall(function() if _mods then local m = _mods:FindFirstChild("ItemLibrary") or _mods:WaitForChild("ItemLibrary", 3); if m then _itmLib = _uaRequire(m) end end end)
            pcall(function() if _mods then local m = _mods:FindFirstChild("PlayerDataUtility") or _mods:WaitForChild("PlayerDataUtility", 3); if m then _datUtil = _uaRequire(m) end end end)
            pcall(function() if _ctrl then local m = _ctrl:FindFirstChild("PlayerDataController") or _ctrl:WaitForChild("PlayerDataController", 3); if m then _datCtrl = _uaRequire(m) end end end)
            pcall(function() if _ctrl then _fightCtrl = FighterController or _uaRequire(_ctrl:FindFirstChild("FighterController") or _ctrl:WaitForChild("FighterController", 3)) end end)

            local _uiFolder = _pmods and _pmods:FindFirstChild("UserInterface")
            pcall(function() if _uiFolder then local m = _uiFolder:FindFirstChild("Equipment") or _uiFolder:WaitForChild("Equipment", 1.5); if m then _equipment = _uaRequire(m) end end end)
            pcall(function() if _uiFolder then local m = _uiFolder:FindFirstChild("Lobby") or _uiFolder:WaitForChild("Lobby", 1.5); if m then _lobby = _uaRequire(m) end end end)
            pcall(function() if _pmods then local m = _pmods:FindFirstChild("CosmeticSlot") or _pmods:WaitForChild("CosmeticSlot", 1.5); if m then _cosmeticSlot = _uaRequire(m) end end end)
            pcall(function() if _pmods then local m = _pmods:FindFirstChild("CosmeticViewportFrame") or _pmods:WaitForChild("CosmeticViewportFrame", 1.5); if m then _cosmeticViewportFrame = _uaRequire(m) end end end)

            local _crc = _pmods and _pmods:FindFirstChild("ClientReplicatedClasses")
            pcall(function() if _crc then local m = _crc:FindFirstChild("ClientEntity") or _crc:WaitForChild("ClientEntity", 3); if m then _clientEntity = _uaRequire(m) end end end)
            pcall(function() if _crc and _crc:FindFirstChild("ClientFighter") then local m = _crc.ClientFighter:FindFirstChild("ClientItem") or _crc.ClientFighter:WaitForChild("ClientItem", 3); if m then _clientItem = _uaRequire(m) end end end)
            pcall(function() if _crc and _crc:FindFirstChild("ClientFighter") and _crc.ClientFighter:FindFirstChild("ClientItem") then local m = _crc.ClientFighter.ClientItem:FindFirstChild("ClientViewModel") or _crc.ClientFighter.ClientItem:WaitForChild("ClientViewModel", 3); if m then _clientViewModel = _uaRequire(m) end end end)

            if _cosLib then
                for _, fnName in ipairs({ "OwnsCosmeticNormally", "OwnsCosmeticUniversally", "OwnsCosmeticForWeapon", "OwnsCosmetic" }) do
                    local orig = rawget(_cosLib, "_ALSL_Orig_" .. fnName) or _cosLib[fnName]
                    if type(orig) == "function" then
                        rawset(_cosLib, "_ALSL_Orig_" .. fnName, orig)
                        _cosLib[fnName] = function(self, inv, nm, wep)
                            local curUA = getgenv()._ALSL_UA
                            if not (curUA and curUA.enabled) then
                                return orig(self, inv, nm, wep)
                            end
                            if type(nm) == "string" and (nm:find("MISSING_") or nm == "Bubble Gun") then
                                return orig(self, inv, nm, wep)
                            end
                            local c = _cosLib.Cosmetics and _cosLib.Cosmetics[nm]
                            if c and curUA.isCosType(c) then return true end
                            return orig(self, inv, nm, wep)
                        end
                    end
                end
            end

            local function _hookCurrentData(curData)
                if not curData then return end
                if _dataRestore and _dataRestore.Current == curData then return end
                local existingInner = rawget(curData, "_ALSL_OrigData")
                local inner = existingInner or rawget(curData, "Data")
                if not inner then return end
                rawset(curData, "_ALSL_OrigData", inner)
                _dataRestore = { Current = curData, Inner = inner }
                local proxy = {}
                for k, v in next, inner, nil do
                    if k ~= "CosmeticInventory" and k ~= "FavoritedCosmetics" then
                        rawset(proxy, k, v)
                    end
                end
                rawset(curData, "Data", setmetatable(proxy, {
                    __index = function(t, key)
                        local curUA = getgenv()._ALSL_UA
                        if curUA then
                            local sp = curUA.getSpoofedField(key)
                            if sp ~= nil then return sp end
                        end
                        local val = rawget(inner, key)
                        if val ~= nil and key ~= "CosmeticInventory" and key ~= "FavoritedCosmetics" then
                            rawset(t, key, val)
                        end
                        return val
                    end,
                    __newindex = function(t, key, val)
                        rawset(inner, key, val)
                        if key ~= "CosmeticInventory" and key ~= "FavoritedCosmetics" then
                            rawset(t, key, val)
                        end
                    end,
                }))
            end

            if _datCtrl then
                if rawget(_datCtrl, "CurrentData") then
                    _hookCurrentData(rawget(_datCtrl, "CurrentData"))
                end
                if rawget(_datCtrl, "PlayerDataAdded") then
                    pcall(function()
                        _conns[#_conns + 1] = rawget(_datCtrl, "PlayerDataAdded"):Connect(function()
                            _hookCurrentData(rawget(_datCtrl, "CurrentData"))
                        end)
                    end)
                end

                local _origGet = rawget(_datCtrl, "_ALSL_Orig_Get") or _datCtrl.Get
                if type(_origGet) == "function" then
                    rawset(_datCtrl, "_ALSL_Orig_Get", _origGet)
                    _datCtrl.Get = function(self, key)
                        local curUA = getgenv()._ALSL_UA
                        if curUA and curUA.enabled then
                            local sp = curUA.getSpoofedField(key)
                            if sp ~= nil then return sp end
                        end
                        return _origGet(self, key)
                    end
                end

                pcall(function()
                    local mt = getmetatable(_datCtrl)
                    local idx = mt and rawget(mt, "__index")
                    local gwd = idx and rawget(idx, "GetWeaponData")
                    if type(gwd) == "function" and debug and debug.getconstants and debug.setconstant then
                        for k, v in debug.getconstants(gwd) do
                            if v == "GetWeaponData" then
                                debug.setconstant(gwd, k, "GetWeaponData\0ohaio")
                                break
                            end
                        end
                        if _datUtil then
                            rawset(_datUtil, "GetWeaponData\0ohaio", function(selfUtil, dataObj, wn)
                                local curUA = getgenv()._ALSL_UA
                                local origInv = curUA and curUA.getOriginalData("WeaponInventory")
                                local origWep = nil
                                if origInv then
                                    for _, item in next, origInv, nil do
                                        if rawget(item, "Name") == wn then
                                            origWep = item
                                            break
                                        end
                                    end
                                end
                                if not origWep and _datUtil.GetWeaponData then
                                    pcall(function() origWep = _datUtil:GetWeaponData(dataObj, wn) end)
                                end
                                return curUA and curUA.buildPatchedWeaponData(origWep, wn) or origWep
                            end)
                        end
                    end
                end)

                local _origGetWep = rawget(_datCtrl, "_ALSL_Orig_GetWeaponData") or _datCtrl.GetWeaponData
                if type(_origGetWep) == "function" then
                    rawset(_datCtrl, "_ALSL_Orig_GetWeaponData", _origGetWep)
                    _datCtrl.GetWeaponData = function(self, wn)
                        local d = _origGetWep(self, wn)
                        local curUA = getgenv()._ALSL_UA
                        return curUA and curUA.buildPatchedWeaponData(d, wn) or d
                    end
                end
            end

            -- ViewModelHook on ClientItem.new prototype
            pcall(function()
                if not _clientItem or rawget(_clientItem, "_ALSL_ProtoHooked") or not debug or not debug.getupvalues or not debug.getstack then return end
                local newFn = rawget(_clientItem, "new")
                if type(newFn) ~= "function" then return end
                local upTbl, upKey, proto = nil, nil, nil
                for _, uv in debug.getupvalues(newFn) do
                    if type(uv) == "table" then
                        for k, v in next, uv, nil do
                            if type(v) == "table" and rawget(v, "CreateSpectatorSound") ~= nil then
                                upTbl, upKey, proto = uv, k, v
                                break
                            end
                        end
                        if proto then break end
                    end
                end
                if upTbl and upKey and proto then
                    rawset(_clientItem, "_ALSL_ProtoHooked", true)
                    upTbl[upKey] = {
                        __index = function(_, k) return proto[k] end,
                        __newindex = function(itemSelf, k, v)
                            if k ~= "Info" then
                                rawset(itemSelf, k, v)
                                return
                            end
                            rawset(itemSelf, "Info", v)
                            setmetatable(itemSelf, proto)
                            pcall(function()
                                local curUA = getgenv()._ALSL_UA
                                if not (curUA and curUA.enabled) then return end
                                local st = debug.getstack(2, 1)
                                if type(st) ~= "table" then st = debug.getstack(2) end
                                local arg1 = type(st) == "table" and (st[1] or st)
                                local vmDataWrap = type(arg1) == "table" and rawget(arg1, "ViewModel")
                                local cf = rawget(itemSelf, "ClientFighter")
                                local plr = cf and rawget(cf, "Player")
                                local wn = rawget(itemSelf, "Name")
                                if plr == _lp and wn and vmDataWrap then
                                    local dTbl = vmDataWrap[curUA.encKey("Data")]
                                    if type(dTbl) == "table" and curUA.eq[wn] then
                                        if not curUA.vmRestoreDatas[wn] then
                                            curUA.vmRestoreDatas[wn] = table.clone(dTbl)
                                        end
                                        curUA.applyVmCosmetics(wn, dTbl, curUA.encKey, true)
                                    end
                                end
                            end)
                        end,
                    }
                end
            end)

            -- Hook ClientItem._CreateViewModel
            if _clientItem and rawget(_clientItem, "_CreateViewModel") then
                local _origCreateVM = rawget(_clientItem, "_ALSL_OrigCreateVM") or rawget(_clientItem, "_CreateViewModel")
                rawset(_clientItem, "_ALSL_OrigCreateVM", _origCreateVM)
                rawset(_clientItem, "_CreateViewModel", function(self, vmRef)
                    local curUA = getgenv()._ALSL_UA
                    local wn = self and rawget(self, "Name")
                    local wp = self and self.ClientFighter and self.ClientFighter.Player
                    if curUA then
                        curUA.setBuildingWep((wp == _lp) and wn or nil)
                        if curUA.enabled and wp == _lp and wn and curUA.eq[wn] and type(vmRef) == "table" then
                            pcall(function()
                                local dk = curUA.encKey("Data")
                                local dTbl = vmRef[dk] or vmRef.Data
                                local useEnc = vmRef[dk] ~= nil
                                if type(dTbl) == "table" then
                                    if not curUA.vmRestoreDatas[wn] then
                                        curUA.vmRestoreDatas[wn] = table.clone(dTbl)
                                    end
                                    curUA.applyVmCosmetics(wn, dTbl, useEnc and curUA.encKey or nil, true)
                                end
                            end)
                        end
                    end
                    local res = _origCreateVM(self, vmRef)
                    if curUA then curUA.setBuildingWep(nil) end
                    return res
                end)
            end

            -- Fallback hook on ClientViewModel.new
            if _clientViewModel and _clientViewModel.new then
                local _origVmNew = rawget(_clientViewModel, "_ALSL_OrigVmNew") or _clientViewModel.new
                rawset(_clientViewModel, "_ALSL_OrigVmNew", _origVmNew)
                _clientViewModel.new = function(repData, cliItm)
                    local curUA = getgenv()._ALSL_UA
                    if curUA and curUA.enabled then
                        pcall(function()
                            local wp = cliItm and cliItm.ClientFighter and cliItm.ClientFighter.Player
                            local wn = curUA.getBuildingWep() or (cliItm and cliItm.Name)
                            if wp == _lp and wn and curUA.eq[wn] and type(repData) == "table" then
                                local dk = curUA.encKey("Data")
                                repData[dk] = repData[dk] or {}
                                curUA.applyVmCosmetics(wn, repData[dk], curUA.encKey, false)
                            end
                        end)
                    end
                    return _origVmNew(repData, cliItm)
                end
            end

            -- InvertedState hook on Equipment.EquipmentState
            pcall(function()
                local eqState = _equipment and rawget(_equipment, "EquipmentState")
                if eqState and not rawget(eqState, "_ALSL_Hooked") then
                    local mt = getmetatable(eqState)
                    local idx = mt and rawget(mt, "__index")
                    if mt and idx then
                        rawset(eqState, "_ALSL_Hooked", true)
                        rawset(eqState, "CosmeticInverted", nil)
                        setmetatable(eqState, {
                            __index = function(_, k)
                                local curUA = getgenv()._ALSL_UA
                                if k == "CosmeticInverted" and curUA and curUA.enabled then
                                    local wn = rawget(eqState, "SelectedWeapon")
                                    if wn then
                                        local inv = curUA.eq[wn] and curUA.eq[wn].Wrap and curUA.eq[wn].Wrap.Inverted == true or false
                                        curUA.setInverted(inv)
                                        return inv
                                    end
                                end
                                return rawget(idx, k)
                            end,
                            __newindex = function(t, k, v)
                                local curUA = getgenv()._ALSL_UA
                                if k ~= "CosmeticInverted" or v == nil then
                                    rawset(t, k, v)
                                    return
                                end
                                if curUA and curUA.enabled then
                                    curUA.setInverted(v == true)
                                    curUA.pushFromUI()
                                else
                                    rawset(t, k, v)
                                end
                            end,
                        })
                    end
                end
            end)

            -- SlotBinder hook on CosmeticSlot.new upvalue 1
            pcall(function()
                if not _cosmeticSlot or rawget(_cosmeticSlot, "_ALSL_SlotHooked") or not debug or not debug.getupvalue or not debug.setupvalue or not debug.info then return end
                local newFn = rawget(_cosmeticSlot, "new")
                if type(newFn) ~= "function" then return end
                local proto = debug.getupvalue(newFn, 1)
                if type(proto) ~= "table" then return end
                rawset(_cosmeticSlot, "_ALSL_SlotHooked", true)
                debug.setupvalue(newFn, 1, {
                    __index = function(slotSelf, k)
                        if k ~= "Frame" then
                            return rawget(proto, k)
                        end
                        local curUA = getgenv()._ALSL_UA
                        if curUA and curUA.enabled then
                            local src, callerFn = debug.info(2, "sf")
                            if src ~= nil and callerFn ~= nil and src:match("Cosmetics$") ~= nil then
                                local uvs = debug.getupvalues(callerFn)
                                if type(uvs) == "table" and type(uvs[9]) == "boolean" then
                                    debug.setupvalue(callerFn, 9, false)
                                end
                            end
                        end
                        return rawget(slotSelf, "Frame\0rahh")
                    end,
                    __newindex = function(slotSelf, k, v)
                        if k ~= "Frame" then
                            rawset(slotSelf, k, v)
                            return
                        end
                        local src = debug.info(3, "s")
                        if src ~= nil and src:match("Cosmetics$") ~= nil and not rawget(slotSelf, "IsLocked") then
                            local btn = typeof(v) == "Instance" and v:FindFirstChild("Button")
                            if btn and btn:IsA("GuiButton") then
                                btn.MouseButton1Click:Connect(function()
                                    local curUA = getgenv()._ALSL_UA
                                    if curUA and curUA.enabled then
                                        curUA.pushFromUI()
                                    end
                                end)
                            end
                        end
                        rawset(slotSelf, "Frame\0rahh", v)
                    end,
                })
            end)

            -- Favorited button hook
            pcall(function()
                local opts = _equipment and _equipment.Interface and _equipment.Interface.Customize and _equipment.Interface.Customize.Options
                local container = opts and rawget(opts, "Container")
                if container then
                    task.spawn(function()
                        local favFrame = container:WaitForChild("Favorited", 15)
                        local favBtn = favFrame and favFrame:WaitForChild("Container", 5) and favFrame.Container:WaitForChild("Button", 5)
                        if favBtn and not favBtn:GetAttribute("_ALSL_FavHooked") then
                            favBtn:SetAttribute("_ALSL_FavHooked", true)
                            favBtn.MouseButton1Click:Connect(function()
                                local curUA = getgenv()._ALSL_UA
                                if not (curUA and curUA.enabled) then return end
                                local eqState = _equipment and rawget(_equipment, "EquipmentState")
                                local wn = eqState and rawget(eqState, "SelectedWeapon")
                                local ct = eqState and rawget(eqState, "CustomizingType")
                                local cn = eqState and rawget(eqState, "SelectedCosmetic")
                                curUA.toggleFavFromUI(wn, ct, cn)
                            end)
                        end
                    end)
                end
            end)

            -- Namecall hook
            _registerNamecallHook()

            -- FinisherCloneCache & FinisherHook
            pcall(function()
                local _finFolder = _mods and _mods:FindFirstChild("Finishers")
                if not (_clientEntity and _finFolder) then return end
                local _repFromServer = rawget(_clientEntity, "ReplicateFromServer")
                local _origPlayFinisher = rawget(_clientEntity, "_ALSL_OrigPlayFinisher") or rawget(_clientEntity, "_PlayFinisher")
                if type(_repFromServer) ~= "function" or type(_origPlayFinisher) ~= "function" then return end
                rawset(_clientEntity, "_ALSL_OrigPlayFinisher", _origPlayFinisher)

                local _stripClasses = {
                    LocalScript = true, Script = true, ModuleScript = true,
                    BillboardGui = true, SurfaceGui = true, Beam = true,
                    Trail = true, Fire = true, Sparkles = true,
                    ForceField = true, Smoke = true, Light = true, IKControl = true,
                }
                local _r15Parts = {
                    "HumanoidRootPart", "Humanoid", "Head", "UpperTorso", "LowerTorso",
                    "LeftFoot", "LeftLowerLeg", "LeftUpperLeg", "RightFoot", "RightLowerLeg", "RightUpperLeg",
                    "LeftHand", "LeftLowerArm", "LeftUpperArm", "RightHand", "RightLowerArm", "RightUpperArm",
                }

                local function _rawClone(model)
                    if not model then return nil end
                    local arch = model.Archivable
                    model.Archivable = true
                    local ok, c = pcall(model.Clone, model)
                    model.Archivable = arch
                    return ok and c or nil
                end

                local function _cleanClone(model)
                    local c = _rawClone(model)
                    if not c then return nil end
                    for _, d in ipairs(c:GetDescendants()) do
                        if _stripClasses[d.ClassName] then
                            d:Destroy()
                        elseif d:IsA("BasePart") then
                            d.Anchored = false
                            if d.Transparency < 1 then
                                d.Transparency = 0
                            end
                        elseif d:IsA("ParticleEmitter") then
                            d:Clear()
                            d:Destroy()
                        end
                    end
                    for _, tag in ipairs(_cs:GetTags(c)) do
                        _cs:RemoveTag(c, tag)
                    end
                    return c
                end

                local _cloneByPlayer = {}
                local function _hasAnyFinisherEquipped()
                    local curUA = getgenv()._ALSL_UA
                    if not curUA then return false end
                    for _, slots in pairs(curUA.eq) do
                        if type(slots) == "table" and slots.Finisher ~= nil then
                            return true
                        end
                    end
                    return false
                end

                local function _cachePlayerCharacter(plr, char)
                    local curUA = getgenv()._ALSL_UA
                    if not (curUA and curUA.enabled) then return end
                    if not plr or plr == _lp or not char then return end
                    if not _hasAnyFinisherEquipped() then return end
                    if not (SpectateController and SpectateController.CurrentDuelSubject) then return end
                    if not isEnemy(plr, true) then return end
                    task.spawn(function()
                        for _, pName in ipairs(_r15Parts) do
                            if not char:WaitForChild(pName, 10) then return end
                        end
                        if plr.Character ~= char then return end
                        if _cloneByPlayer[plr] then
                            _cloneByPlayer[plr]:Destroy()
                        end
                        _cloneByPlayer[plr] = _cleanClone(char)
                    end)
                end

                -- Equipment.Opened lazy refresh when changes happened while closed
                if _equipment and rawget(_equipment, "Opened") then
                    _conns[#_conns + 1] = rawget(_equipment, "Opened"):Connect(function()
                        if _uaDirtyWhenClosed then
                            _uaDirtyWhenClosed = false
                            _equipmentScene()
                        end
                    end)
                end

                for _, plr in ipairs(_plrs:GetPlayers()) do
                    if plr ~= _lp then
                        _conns[#_conns + 1] = plr.CharacterAdded:Connect(function(ch) _cachePlayerCharacter(plr, ch) end)
                        _conns[#_conns + 1] = plr.CharacterRemoving:Connect(function()
                            if _cloneByPlayer[plr] then
                                _cloneByPlayer[plr]:Destroy()
                                _cloneByPlayer[plr] = nil
                            end
                        end)
                    end
                end
                _conns[#_conns + 1] = _plrs.PlayerAdded:Connect(function(plr)
                    if plr ~= _lp then
                        _conns[#_conns + 1] = plr.CharacterAdded:Connect(function(ch) _cachePlayerCharacter(plr, ch) end)
                        _conns[#_conns + 1] = plr.CharacterRemoving:Connect(function()
                            if _cloneByPlayer[plr] then
                                _cloneByPlayer[plr]:Destroy()
                                _cloneByPlayer[plr] = nil
                            end
                        end)
                    end
                end)
                _conns[#_conns + 1] = _plrs.PlayerRemoving:Connect(function(plr)
                    if _cloneByPlayer[plr] then
                        _cloneByPlayer[plr]:Destroy()
                        _cloneByPlayer[plr] = nil
                    end
                end)

                local function _acquireClone(model)
                    local plr = _plrs:GetPlayerFromCharacter(model)
                    if plr and _cloneByPlayer[plr] then
                        local c = _cloneByPlayer[plr]
                        _cloneByPlayer[plr] = nil
                        return c
                    end
                    return _cleanClone(model)
                end

                local function _hideVictim(m)
                    for _, d in ipairs(m:GetDescendants()) do
                        if d:IsA("BasePart") then
                            d.Transparency = 1
                        elseif d:IsA("Decal") then
                            d:Destroy()
                        elseif d:IsA("BillboardGui") then
                            d.Enabled = false
                        end
                    end
                end

                local function _runFinisher(clone, origModel, finMod, arg4, arg5, arg6, entSelf)
                    local hum = clone:FindFirstChildOfClass("Humanoid")
                    local hrp = clone:FindFirstChild("HumanoidRootPart")
                    if not hum or not hrp then clone:Destroy() return end
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hum.Health = 0
                    local parts = {}
                    for _, c in ipairs(clone:GetChildren()) do
                        if c:IsA("BasePart") then
                            c.CollisionGroup = "Players"
                            table.insert(parts, c)
                        end
                    end
                    for i = 1, #parts do
                        for j = i + 1, #parts do
                            local nc = Instance.new("NoCollisionConstraint")
                            nc.Part0 = parts[i]
                            nc.Part1 = parts[j]
                            nc.Parent = parts[i]
                        end
                    end
                    clone:PivotTo(origModel:GetPivot())
                    clone.Parent = origModel.Parent
                    coroutine.wrap(function()
                        local oldId = _getid()
                        _setid(2)
                        local curFin = rawget(entSelf, "_current_finisher")
                        if curFin ~= nil then
                            coroutine.wrap(curFin.Destroy)(curFin)
                        end
                        local finObj = coroutine.wrap(rawget(finMod, "new"))(hum, arg4, arg5)
                        rawset(entSelf, "_current_finisher", finObj)
                        finObj:SetSerial(arg6)
                        origModel.Destroying:Once(function()
                            if clone.Parent ~= nil then clone:Destroy() end
                        end)
                        task.spawn(pcall, finObj.PlayServer, finObj)
                        task.spawn(pcall, finObj.PlayClient, finObj)
                        _restoreId(oldId)
                    end)()
                end

                local _hookedFinisher = function(entSelf, arg3, arg4, arg5, arg6)
                    local function _fallback()
                        return coroutine.wrap(_origPlayFinisher)(entSelf, arg3, arg4, arg5, arg6)
                    end
                    local curUA = getgenv()._ALSL_UA
                    if curUA and curUA.enabled and arg5 == _lp then
                        local wn = curUA.lastWep
                        local f = curUA.getLocalFighter()
                        if f then
                            local eqItm = rawget(f, "EquippedItem")
                            if eqItm and rawget(eqItm, "Name") then
                                wn = rawget(eqItm, "Name")
                            end
                        end
                        local finData = wn and curUA.eq[wn] and curUA.eq[wn].Finisher
                        local finName = finData and finData.Name
                        if not finName or finName == _noneCosmetic then return _fallback() end
                        local finScript = _finFolder:FindFirstChild(finName)
                        if not finScript then return _fallback() end
                        local model = rawget(entSelf, "Model")
                        if not model then return _fallback() end
                        local clone = _acquireClone(model)
                        if not clone then return _fallback() end
                        local ok, finMod = pcall(_uaRequire, finScript)
                        if ok and type(finMod) == "table" then
                            _hideVictim(model)
                            _runFinisher(clone, model, finMod, arg4, arg5, arg6, entSelf)
                            return
                        else
                            clone:Destroy()
                        end
                    end
                    return _fallback()
                end

                if debug and debug.getconstants and debug.setconstant then
                    for idx, cst in debug.getconstants(_repFromServer) do
                        if cst == "_PlayFinisher" then
                            debug.setconstant(_repFromServer, idx, "_PlayFinisher\0hello")
                            break
                        end
                    end
                end
                rawset(_clientEntity, "_PlayFinisher\0hello", _hookedFinisher)
                rawset(_clientEntity, "_PlayFinisher", _hookedFinisher)
            end)

            _uaInitialized = true
            _uaInitializing = false

            if _pendingConfigState then
                _applyDecodedState(_pendingConfigState)
            end
            if ua.enabled then
                _refreshAllUnlockAll()
            end
            if onReady then onReady() end
        end)
    end

    local function setUnlockAllEnabled(v)
        v = not not v
        getgenv().UnlockAllEnabled = v
        ua.enabled = v
        if v then
            _initUnlockAll(function()
                if ua.enabled then
                    _refreshAllUnlockAll()
                end
            end)
        else
            if _uaInitialized then
                _refreshAllUnlockAll()
            end
        end
    end

    mkToggle(UnlockAllBox, "Enabled", "UA_Enabled", false, setUnlockAllEnabled)

    _cfgItems["UnlockAll_State"] = {
        kind = "table",
        get = function()
            return _stripForSave()
        end,
        set = function(val)
            _applyDecodedState(val)
        end,
    }

    _uaCleanup = function()
        getgenv().UnlockAllEnabled = false
        ua.enabled = false
        if _uaInitialized then
            _refreshAllUnlockAll()
        end
    end
end)()

-- ========== FLY & NOCLIP (MOVEMENT) ==========
task.wait()
local _movCleanup = nil
do
    local flyEnabled = false
    local flySpeed = 70
    local bodyVelocity = nil
    local bodyGyro = nil
    local flyThread = nil
    local flyAnchorConn = nil
    local noclipEnabled = false
    local noclipConnection = nil

    local function cleanupFly()
        if flyAnchorConn then flyAnchorConn:Disconnect(); flyAnchorConn = nil end
        if flyThread then pcall(task.cancel, flyThread); flyThread = nil end
        if bodyVelocity then bodyVelocity:Destroy(); bodyVelocity = nil end
        if bodyGyro then bodyGyro:Destroy(); bodyGyro = nil end
    end

    local function startFly()
        local char = lp.Character
        if not char then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not root or not hum then return end

        cleanupFly()

        bodyVelocity = Instance.new("BodyVelocity", root)
        bodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bodyVelocity.P = 1e9
        bodyVelocity.Velocity = Vector3.new(0, 0, 0)
        if root.Anchored then root.Anchored = false end
        flyAnchorConn = root:GetPropertyChangedSignal("Anchored"):Connect(function()
            if flyEnabled and root and root.Parent and root.Anchored then
                root.Anchored = false
            end
        end)

        bodyGyro = Instance.new("BodyGyro", root)
        bodyGyro.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
        bodyGyro.P = 10000

        hum:ChangeState(Enum.HumanoidStateType.Swimming)

        flyEnabled = true

        flyThread = task.spawn(function()
            while flyEnabled and char and char.Parent and root and root.Parent do
                if root.Anchored then root.Anchored = false end
                local humCurrent = char:FindFirstChildOfClass("Humanoid")
                if humCurrent then
                    local moveDir = humCurrent.MoveDirection
                    local upVec = (UserInputService:IsKeyDown(Enum.KeyCode.Space) and not UserInputService:GetFocusedTextBox()) and Vector3.new(0, 1, 0) or Vector3.zero
                    local velDir = moveDir + upVec
                    local targetVel = (velDir.Magnitude > 0) and (velDir.Unit * flySpeed) or Vector3.zero
                    if bodyVelocity then
                        bodyVelocity.Velocity = targetVel
                    end
                    root.AssemblyLinearVelocity = targetVel
                    if bodyGyro and workspace.CurrentCamera then
                        bodyGyro.CFrame = workspace.CurrentCamera.CFrame
                    end
                    if humCurrent:GetState() ~= Enum.HumanoidStateType.Swimming then
                        humCurrent:ChangeState(Enum.HumanoidStateType.Swimming)
                    end
                end
                task.wait()
            end
            cleanupFly()
        end)
    end

    local function stopFly()
        flyEnabled = false
        cleanupFly()
        local char = lp.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum:GetState() == Enum.HumanoidStateType.Swimming then
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            end
        end
    end

    local origCanCollide = {}
    local function startNoclip()
        if noclipConnection then noclipConnection:Disconnect() end
        noclipEnabled = true
        table.clear(origCanCollide)
        local noclipParts, noclipLast, noclipChar = {}, 0, nil
        noclipConnection = RunService.Stepped:Connect(function()
            local ch = lp.Character
            if noclipEnabled and ch then
                local now = tick()
                if ch ~= noclipChar or now - noclipLast > 0.5 then
                    noclipChar, noclipLast = ch, now
                    noclipParts = {}
                    for _, part in ipairs(ch:GetDescendants()) do
                        if part:IsA("BasePart") then
                            if origCanCollide[part] == nil then
                                origCanCollide[part] = part.CanCollide
                            end
                            noclipParts[#noclipParts + 1] = part
                        end
                    end
                end
                for i = 1, #noclipParts do
                    local p = noclipParts[i]
                    if p.CanCollide then p.CanCollide = false end
                end
            end
        end)
    end

    local function stopNoclip()
        if not noclipEnabled and not noclipConnection then return end
        noclipEnabled = false
        if noclipConnection then
            noclipConnection:Disconnect()
            noclipConnection = nil
        end
        for part, wasCollidable in pairs(origCanCollide) do
            if part and part.Parent then
                part.CanCollide = wasCollidable
            end
        end
        table.clear(origCanCollide)
    end

    _movCleanup = function()
        stopFly()
        stopNoclip()
    end

    local flyBindEntry = createBindFeature(
        FlyBox,
        "FLY",
        "Fly",
        function() return flyEnabled end,
        function(v)
            if v then startFly() else stopFly() end
        end
    )
    local flyDiv1 = FlyBox:CreateDivider()
    local flySpeedSlider = mkSlider(FlyBox, "Fly Speed", "FlySpeedSlider", 1, 50000, 1, 70, function(value)
        flySpeed = value
        if flyEnabled and bodyVelocity then
            local char = lp.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum and hum.MoveDirection.Magnitude > 0 then
                    bodyVelocity.Velocity = hum.MoveDirection * value
                end
            end
        end
    end)
    flyBindEntry.depGroup:add(flyDiv1, flySpeedSlider)

    createBindFeature(
        NoclipBox,
        "NC",
        "Noclip",
        function() return noclipEnabled end,
        function(v)
            if v then startNoclip() else stopNoclip() end
        end
    )

    _conns[#_conns + 1] = lp.CharacterAdded:Connect(function()
        if flyEnabled then
            task.wait(0.5)
            if flyEnabled then startFly() end
        end
        if noclipEnabled then
            task.wait(0.5)
            if noclipEnabled then startNoclip() end
        end
    end)
end

getgenv()._ALSL_BatchDepSync = false
syncAllDeps()
if Starlight and Starlight.Instance then
    Starlight.Instance.Enabled = true
end
getgenv()._ALSL_FastUI = false
getgenv()._ALSL_DeferEnable = false

if _runAutoLoad then
    task.defer(_runAutoLoad)
end

getgenv()._AimLockSL_Cleanup = function()
    if getgenv().SilentConfig then
        getgenv().SilentConfig.Enabled = false
    end
    if getgenv().RageSettings then
        getgenv().RageSettings.Enabled = false
    end
    if _gmRestoreWeaponStats then
        _gmRestoreWeaponStats()
    end
    if _awDisable then
        _awDisable()
    end
    if _movCleanup then
        _movCleanup()
    end
    if _uaCleanup then
        _uaCleanup()
    end
    espSettings.MasterEnabled = false
    teamEspSettings.Enabled = false
    for p in pairs(wallEspHighlightCache) do clearHighlight(p) end
    for _, c in ipairs(_espConns) do c:Disconnect() end
    if espScreenGui then espScreenGui:Destroy() end
    if type(getgenv()._KETY_NCChains) == "table" then
        table.clear(getgenv()._KETY_NCChains)
    end
    getgenv()._SilentNCHooked = false
    pcall(function() RunService:UnbindFromRenderStep("AimLockLate") end)
    if saConn then saConn:Disconnect() end
    for _, c in ipairs(_conns) do c:Disconnect() end
    if fovConn then fovConn:Disconnect() end
    if fovGui then fovGui:Destroy() end
    if Starlight and Starlight.Destroy then Starlight:Destroy() end
end
