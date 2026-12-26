if not game:IsLoaded() then game.Loaded:Wait() end

local _si = setthreadidentity or set_thread_identity or setidentity or (syn and syn.set_thread_identity)
local function _fixId()
    if _si then pcall(_si, 8) end
end
_fixId()

if getgenv()._AimLockSL_Cleanup then
    pcall(getgenv()._AimLockSL_Cleanup)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local lp = Players.LocalPlayer or Players.PlayerAdded:Wait()

-- ========== LOAD STARLIGHT ==========
local Starlight = nil
do
    local _origCloneRef = cloneref
    local function _safeCloneRef(obj)
        if typeof(obj) == "Instance" and type(_origCloneRef) == "function" then
            return _origCloneRef(obj)
        end
        return obj
    end

    local src = game:HttpGet("https://raw.githubusercontent.com/Nebula-Softworks/Starlight-Interface-Suite/master/Source.lua")
    src = src:gsub("game%.Players", 'game:GetService("Players")')
    src = src:gsub("if not getgenv%(%)%.SecureMode then", "if false then")
    src = src:gsub("local notificationAcrylic = true", "local notificationAcrylic = false")
    src = src:gsub(
        'local Acrylic = isStudio and require%(ReplicatedStorage%.AcrylicBundled%)[%s\r\n]*or loadstring%(game:HttpGet%("https://raw%." %.%. website %.%. "/AcrylicModule%.luau"%)%)%(%)[%s\r\n]*Acrylic%.Init%(%)',
        'local Acrylic = { Init = function() end, AcrylicPaint = function() local f = Instance.new("Frame"); f.Name = "Acrylic"; f.Visible = false; f.BackgroundTransparency = 1; local function mk(n) local c = Instance.new("ImageLabel"); c.Name = n; c.Visible = false; c.BackgroundTransparency = 1; c.ImageTransparency = 1; c.Parent = f end; mk("shadow"); mk("tint"); mk("Noise"); return { Frame = f, Model = { Size = Vector3.new() }, AddParent = function() end } end }'
    )
    src = src:gsub(
        "local function AddToolTip%(InfoStr, HoverInstance%)",
        'local function AddToolTip(InfoStr, HoverInstance) if true then return { Set = function() end, Destroy = function() end } end'
    )
    src = src:gsub(
        "Parent%.Instance%.Header%.Size = UDim2%.fromOffset%(Parent%.Instance%.Header%.Size%.X%.Offset ([%+%-]) 26, 20%)",
        'if Parent and Parent.Instance and Parent.Instance:FindFirstChild("Header") then Parent.Instance.Header.Size = UDim2.fromOffset(Parent.Instance.Header.Size.X.Offset %1 26, 20) end'
    )

    local _noop = function() end
    local fn, err = loadstring(src)
    if not fn then return end
    if type(setfenv) == "function" then
        local origEnv = (type(getfenv) == "function" and getfenv(fn)) or getgenv()
        pcall(setfenv, fn, setmetatable({ cloneref = _safeCloneRef, print = _noop, warn = _noop }, { __index = origEnv, __newindex = origEnv }))
    end
    local okSL, resSL = pcall(fn)
    if not okSL then return end
    Starlight = resSL
end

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

local function isBehindWall(targetPos, targetChar, wallCheckEnabled, ignoreTransparent)
    if not wallCheckEnabled then return false end
    local cam = workspace.CurrentCamera
    if not cam or not targetPos then return false end
    local ign = { cam }
    if lp.Character then table.insert(ign, lp.Character) end
    if targetChar then table.insert(ign, targetChar) end
    _wallParams.FilterDescendantsInstances = ign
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
    local h = 0
    pcall(function()
        if entity.GetHealth then h = entity:GetHealth()
        elseif entity.Health then h = entity.Health
        elseif entity.Humanoid then h = entity.Humanoid.Health end
    end)
    return h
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
        local wallFailed = true
        if ok then
            local s, r = pcall(isBehindWall, AL_LockedTarget.Position, fighter.Entity.Model, AimLockSettings.VisibleCheck, true)
            wallFailed = (not s) or (r and true or false)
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
        local target, targetFighter = getTarget()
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
    local function callReal(self, ...) return realOld(self, ...) end
    realOld = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local ch = chains[getnamecallmethod()]
        if ch then return ch(self, ...) end
        return realOld(self, ...)
    end))
    getgenv().KETY_HookNamecall = function(methods, make)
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
    local colorSeq = isGradient and ColorSequence.new({
        ColorSequenceKeypoint.new(0, col1),
        ColorSequenceKeypoint.new(1, col2)
    }) or ColorSequence.new(col1)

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

local TabSection = Window:CreateTabSection("COMBAT", true)
local CombatTab  = TabSection:CreateTab({ Name = "AimLock", Columns = 2 }, "AimLockTab")
local SilentTab  = TabSection:CreateTab({ Name = "Silent Aim", Columns = 1 }, "SilentAimTab")
local SettingTab = TabSection:CreateTab({ Name = "Setting", Columns = 2 }, "SettingTab")

local MainBox        = CombatTab:CreateGroupbox({ Name = "AimLock", Column = 1, Style = 1 }, "AL_Main")
local FovBox         = CombatTab:CreateGroupbox({ Name = "FOV", Column = 2, Style = 1 }, "AL_Fov")
local SilentBox      = SilentTab:CreateGroupbox({ Name = "Silent Aim", Column = 1, Style = 1 }, "SA_Main")
local SettingMenuBox = SettingTab:CreateGroupbox({ Name = "Menu", Column = 1, Style = 1 }, "SET_Menu")
local CfgBox         = SettingTab:CreateGroupbox({ Name = "Configuration", Column = 2, Style = 1 }, "SET_Cfg")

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
            val = not not v
            onChange(val)
            if obj and obj.Set then
                suppress = true
                pcall(function() obj:Set({ CurrentValue = val }) end)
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
            val = n
            onChange(val)
            if obj and obj.Set then
                suppress = true
                pcall(function() obj:Set({ CurrentValue = n }) end)
                suppress = false
            end
        end,
    }
    return obj
end

local function mkDropdown(box, labelName, lblIdx, ddIdx, opts, defOpt, onChange)
    local val = defOpt
    local suppress = false
    local lbl = box:CreateLabel({ Name = labelName }, lblIdx)
    local dd = lbl:AddDropdown({
        Options = opts,
        CurrentOption = { defOpt },
        MultipleOptions = false,
        Callback = function(opt)
            if suppress then return end
            local pick = (type(opt) == "table" and opt[1]) or opt or defOpt
            val = pick
            onChange(val)
        end,
    }, ddIdx)
    _cfgItems[ddIdx] = {
        kind = "string",
        get = function() return val end,
        set = function(v)
            if type(v) ~= "string" or v == "" then return end
            val = v
            onChange(val)
            if dd and dd.Set then
                suppress = true
                pcall(function() dd:Set({ Options = opts, CurrentOption = { val } }) end)
                suppress = false
            end
        end,
    }
    return dd
end

local function mkColor(parentToggle, cpIdx, defCol, onChange)
    local val = defCol
    local suppress = false
    local cp = parentToggle:AddColorPicker({
        CurrentValue = defCol,
        Callback = function(v)
            if suppress or typeof(v) ~= "Color3" then return end
            val = v
            onChange(val)
        end,
    }, cpIdx)
    _cfgItems[cpIdx] = {
        kind = "color",
        get = function() return _colorToHex(val) end,
        set = function(hex)
            local c = _hexToColor(hex)
            if not c then return end
            val = c
            onChange(val)
            if cp and cp.Set then
                suppress = true
                pcall(function() cp:Set({ CurrentValue = c }) end)
                suppress = false
            end
        end,
    }
    return cp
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
    pcall(function()
        local inst = btnObj and btnObj.Instance
        if inst then
            local bd = inst:FindFirstChild("PART_Backdrop")
            local hdr = bd and bd:FindFirstChild("Header")
            local lbl = hdr and hdr:FindFirstChild("Header")
            if lbl then
                lbl.Text = txt
                return
            end
        end
    end)
end

local function updateKeybindMenu()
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

    local toggleObj = box:CreateToggle({
        Name = "Enabled",
        CurrentValue = false,
        Style = 2,
        Callback = function(v)
            if suppressCb then return end
            setState(v)
            updateKeybindMenu()
        end,
    }, prefix .. "_Enabled")

    function entry.applyState(state)
        state = not not state
        if getState() == state then return end
        setState(state)
        if toggleObj and toggleObj.Set then
            suppressCb = true
            pcall(function() toggleObj:Set({ CurrentValue = state }) end)
            suppressCb = false
        end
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
            entry.mode = isHold and "Hold" or "Toggle"
            entry.held = false
            if holdObj and holdObj.Set then
                pcall(function() holdObj:Set({ CurrentValue = isHold }) end)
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

createBindFeature(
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
    end
)

createBindFeature(
    SilentBox,
    "SA",
    "Silent Aim",
    function() return getgenv().SilentConfig.Enabled end,
    function(v) getgenv().SilentConfig.Enabled = v end
)

mkToggle(SettingMenuBox, "KeyBindMenu", "CFG_ShowKBMenu", true, function(v)
    _kbShowMenu = v
    updateKeybindMenu()
end)

mkSlider(SettingMenuBox, "Menu transparency", "CFG_KBTrans", 0, 1, 0.05, 0.12, function(v)
    local t = math.clamp(tonumber(v) or 0.12, 0, 1)
    kbFrame.BackgroundTransparency = t
    kbStroke.Transparency = t
end)

-- ========== CONFIGURATION (SETTING TAB) ==========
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
        for idx, item in pairs(_cfgItems) do
            if not item.isBindEnabled and decoded[idx] ~= nil then
                pcall(item.set, decoded[idx])
            end
        end
        for idx, item in pairs(_cfgItems) do
            if item.isBindEnabled and decoded[idx] ~= nil then
                pcall(item.set, decoded[idx])
            end
        end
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
            pcall(function() cfgListDD:Set({ Options = opts, CurrentOption = { pick } }) end)
            suppressList = false
        end
    end

    local autoLbl = nil
    local function setAutoLabel(name)
        local text = "Current Autoload: " .. tostring((name and name ~= "") and name or "None")
        pcall(function()
            if autoLbl and autoLbl.Set then
                autoLbl:Set({ Name = text })
            elseif autoLbl and autoLbl.Instance and autoLbl.Instance:FindFirstChild("Header") then
                autoLbl.Instance.Header.Text = text
            end
        end)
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

    task.delay(0.15, function()
        local auto = getAutoloadName()
        if auto ~= "None" then
            loadConfig(auto)
        end
    end)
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

MainBox:CreateDivider()

SilentBox:CreateDivider()
mkDropdown(SilentBox, "Target Part", "SA_PartLbl", "SA_Part", _targetPartValues, "HitboxHead", function(v)
    getgenv().SilentConfig.SilentTargetPart = v
end)
mkSlider(SilentBox, "Hit Chance (%)", "SA_Chance", 1, 100, 1, 100, function(v) getgenv().SilentConfig.SilentHitChance = v end)
mkSlider(SilentBox, "FOV", "SA_FOV", 10, 1000, 1, 100, function(v) getgenv().SilentConfig.SilentFOV = v end)
mkToggle(SilentBox, "Wall Check", "SA_Wall", false, function(v) getgenv().SilentConfig.WallCheck = v end)
mkToggle(SilentBox, "Team Check", "SA_Team", false, function(v) getgenv().SilentConfig.TeamCheck = v end)

mkToggle(MainBox, "TeamCheck", "AL_Team", false, function(v) AimLockSettings.TeamCheck = v end)
mkToggle(MainBox, "VisibleCheck", "AL_Vis", false, function(v) AimLockSettings.VisibleCheck = v end)
mkToggle(MainBox, "AliveCheck", "AL_Alive", true, function(v) AimLockSettings.AliveCheck = v end)
mkToggle(MainBox, "StickyAim", "AL_Sticky", false, function(v) AimLockSettings.StickyAim = v end)
mkSlider(MainBox, "Distance", "AL_Dist", 1, 5000, 1, 500, function(v) AimLockSettings.Distance = v end)

mkDropdown(MainBox, "Target Part", "AL_PartLbl", "AL_Part", _targetPartValues, "HitboxHead", function(v)
    AimLockSettings.TargetPart = v
end)

MainBox:CreateDivider()
mkToggle(MainBox, "Prediction", "AL_Pred", false, function(v) AimLockSettings.Prediction = v end)
mkSlider(MainBox, "Pred X (Division)", "AL_PredX", 1, 50, 0.1, 10, function(v) AimLockSettings.PredX = v end)
mkSlider(MainBox, "Pred Y (Division)", "AL_PredY", 1, 50, 0.1, 10, function(v) AimLockSettings.PredY = v end)

MainBox:CreateDivider()
mkToggle(MainBox, "Smoothing", "AL_Smooth", false, function(v) AimLockSettings.Smoothing = v end)
mkSlider(MainBox, "Smoothness X", "AL_SmoothX", 0, 50, 0.1, 0, function(v) AimLockSettings.SmoothX = v end)
mkSlider(MainBox, "Smoothness Y", "AL_SmoothY", 0, 50, 0.1, 0, function(v) AimLockSettings.SmoothY = v end)
mkSlider(MainBox, "Sensitivity", "AL_Sens", 0, 2, 0.01, 1, function(v) AimLockSettings.Sensitivity = v end)

local FovToggle = mkToggle(FovBox, "FOV Enabled", "AL_FovOn", false, function(v) AimLockSettings.FovEnabled = v end)
mkColor(FovToggle, "AL_FovCol1", AimLockSettings.FovColor, function(v) AimLockSettings.FovColor = v end)
mkColor(FovToggle, "AL_FovCol2", AimLockSettings.FovColor2, function(v) AimLockSettings.FovColor2 = v end)

mkSlider(FovBox, "Size", "AL_FovSize", 20, 1000, 1, 150, function(v) AimLockSettings.FovSize = v end)

mkDropdown(FovBox, "Shape", "AL_ShapeLbl", "AL_Shape", { "Circle", "Square" }, "Circle", function(v)
    AimLockSettings.FovShape = v
end)

mkDropdown(FovBox, "Style", "AL_StyleLbl", "AL_Style", { "Smooth", "Static", "Pulse", "Rainbow", "Rotate" }, "Smooth", function(v)
    AimLockSettings.FovStyle = v
end)

mkToggle(FovBox, "Filled", "AL_FovFill", false, function(v) AimLockSettings.FovFilled = v end)
mkToggle(FovBox, "Glow", "AL_FovGlow", false, function(v) AimLockSettings.FovGlow = v end)
mkToggle(FovBox, "Gradient", "AL_FovGrad", false, function(v) AimLockSettings.FovGradient = v end)
mkSlider(FovBox, "Thickness", "AL_FovThick", 1, 10, 0.1, 1.5, function(v) AimLockSettings.FovThickness = v end)
mkSlider(FovBox, "Transparency", "AL_FovTrans", 0, 1, 0.01, 0, function(v) AimLockSettings.FovTransparency = v end)

getgenv()._AimLockSL_Cleanup = function()
    if getgenv().SilentConfig then
        getgenv().SilentConfig.Enabled = false
    end
    if type(getgenv()._KETY_NCChains) == "table" then
        table.clear(getgenv()._KETY_NCChains)
    end
    getgenv()._SilentNCHooked = false
    pcall(function() RunService:UnbindFromRenderStep("AimLockLate") end)
    if saConn then pcall(function() saConn:Disconnect() end) end
    for _, c in ipairs(_conns) do pcall(function() c:Disconnect() end) end
    if fovConn then pcall(function() fovConn:Disconnect() end) end
    if fovGui then pcall(function() fovGui:Destroy() end) end
    pcall(function() Starlight:Destroy() end)
end
