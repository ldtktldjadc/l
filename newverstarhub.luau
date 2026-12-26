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
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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

    local src = getgenv()._ALSL_StarlightPatchedSrc_v3
    if type(src) ~= "string" or #src < 1000 then
        local rawSrc = getgenv()._ALSL_StarlightSrc
        if type(rawSrc) ~= "string" or #rawSrc < 1000 then
            rawSrc = game:HttpGet("https://raw.githubusercontent.com/Nebula-Softworks/Starlight-Interface-Suite/master/Source.lua")
            getgenv()._ALSL_StarlightSrc = rawSrc
        end
        src = rawSrc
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
        src = src:gsub(
            "bindTheme = function%(object: GuiObject, property, themeKey%).-themeEvent%.Event:Connect%(set%)[%s\r\n]*set%(%)[%s\r\n]*end,",
            'bindTheme = function(object, property, themeKey) local v = GetNestedValue(Starlight.CurrentTheme, themeKey); if v ~= nil then if object.ClassName == "UIGradient" and typeof(v) == "Color3" then object[property] = ColorSequence.new(v) else object[property] = v end end end,'
        )
        src = src:gsub(
            'NestedElement%.Instances%[1%]:GetPropertyChangedSignal%("AbsolutePosition"%):Connect%(close%)',
            'NestedElement.Instances[1]:GetPropertyChangedSignal("AbsolutePosition"):Connect(function() if NestedElement and NestedElement.Instances and NestedElement.Instances[2] and NestedElement.Instances[2].Visible then close() end end)'
        )
        src = src:gsub(
            "RunService%.RenderStepped:Connect%(function%(%)[%s\r\n]*if mainDragging then",
            "RunService.RenderStepped:Connect(function() if not (mainDragging or sliderDragging or transDragging) then return end if mainDragging then"
        )
        src = src:gsub(
            "local function Deactivate%(option%)",
            "local function Deactivate(option) if option:GetAttribute('Active') == false then return end"
        )
        getgenv()._ALSL_StarlightPatchedSrc_v3 = src
    end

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

if not getgenv().ParticleHooked and hookfunction then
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
task.spawn(function()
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
    pcall(function() getgenv().MyKETYESP:Destroy() end)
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
        pcall(function() espCache[p].NameTag:Destroy() end)
        pcall(function() espCache[p].DistanceTag:Destroy() end)
        pcall(function() if espCache[p].BoxFill then espCache[p].BoxFill:Destroy() end end)
        for _, l in pairs(espCache[p].BoxLines or {}) do pcall(function() l:Destroy() end) end
        pcall(function() espCache[p].Tracer:Destroy() end)
        pcall(function() if espCache[p].WeaponBillboard then espCache[p].WeaponBillboard:Destroy() end end)
        pcall(function() if espCache[p].AmmoText then espCache[p].AmmoText:Destroy() end end)
        pcall(function() if espCache[p].RankIcon then espCache[p].RankIcon:Destroy() end end)
        pcall(function() if espCache[p].HPBarBg then espCache[p].HPBarBg:Destroy() end end)
        for _, b in pairs(espCache[p].Bones) do pcall(function() b:Destroy() end) end
        espCache[p] = nil
    end
    if teamEspCache[p] then
        pcall(function() teamEspCache[p].NameTag:Destroy() end)
        pcall(function() teamEspCache[p].BoxFill:Destroy() end)
        pcall(function() teamEspCache[p].Tracer:Destroy() end)
        pcall(function() teamEspCache[p].HPBarBg:Destroy() end)
        for _, l in pairs(teamEspCache[p].BoxLines or {}) do pcall(function() l:Destroy() end) end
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
    if h then pcall(function() h:Destroy() end) end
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
        pcall(function() h:Destroy() end)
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

local MainBox        = CombatTab:CreateGroupbox({ Name = "AimLock", Column = 1, Style = 1 }, "AL_Main")
local FovBox         = CombatTab:CreateGroupbox({ Name = "FOV", Column = 2, Style = 1 }, "AL_Fov")
local SilentBox      = SilentTab:CreateGroupbox({ Name = "Silent Aim", Column = 1, Style = 1 }, "SA_Main")
local EspBox         = VisualsTab:CreateGroupbox({ Name = "ESP", Column = 1, Style = 1 }, "VIS_ESP")
local TeamEspBox     = VisualsTab:CreateGroupbox({ Name = "Team ESP", Column = 2, Style = 1 }, "VIS_TeamESP")
local ResBox         = VisualsTab:CreateGroupbox({ Name = "Resolution", Column = 2, Style = 1 }, "VIS_Res")
local FlyBox         = MovementTab:CreateGroupbox({ Name = "Fly", Column = 1, Style = 1 }, "MOV_Fly")
local NoclipBox      = MovementTab:CreateGroupbox({ Name = "Noclip", Column = 2, Style = 1 }, "MOV_Noclip")
local GunModsBox     = MiscTab:CreateGroupbox({ Name = "Gun Mods", Column = 1, Style = 1 }, "MISC_GunMods")
local AutoWeponBox   = MiscTab:CreateGroupbox({ Name = "AutoWepon", Column = 2, Style = 1 }, "MISC_AutoWepon")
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
            local b = not not v
            if b == val then return end
            val = b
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
            if math.abs(n - val) < 1e-6 then return end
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
            if dd and dd.Set then
                suppressUntil = os.clock() + 0.15
                pcall(function() dd:Set({ CurrentOption = { val } }) end)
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
            if type(hex) ~= "string" then return end
            local norm = hex:gsub("#", ""):gsub("%s+", ""):lower()
            if norm == _colorToHex(val) then return end
            local c = _hexToColor(norm)
            if not c then return end
            val = c
            onChange(val)
            if cp and cp.Set then
                suppress = true
                pcall(function() cp:Set({ CurrentValue = c }, nil, true) end)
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

createBindFeature(
    EspBox,
    "ESP",
    "ESP",
    function() return espSettings.MasterEnabled end,
    function(v) espSettings.MasterEnabled = v end
)

createBindFeature(
    TeamEspBox,
    "TESP",
    "Team ESP",
    function() return teamEspSettings.Enabled end,
    function(v) teamEspSettings.Enabled = v end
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
        _suppressKBUpdate = true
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
        _suppressKBUpdate = false
        updateKeybindMenu()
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

-- ========== ESP UI (NewModpack) ==========
EspBox:CreateDivider()
local EspBoxTgl = mkToggle(EspBox, "Box", "ESP_Box", false, function(v) espSettings.Box = v end)
mkColor(EspBoxTgl, "ESP_Box_Color", espSettings.BoxColor, function(v) espSettings.BoxColor = v end)
mkDropdown(EspBox, "Box Type", "ESP_BoxTypeLbl", "ESP_Box_Type", { "Full", "Corner" }, "Full", function(v) espSettings.BoxType = v end)

local EspBoxFillTgl = mkToggle(EspBox, "Box fill", "ESP_BoxFill", false, function(v) espSettings.BoxFill = v end)
mkColor(EspBoxFillTgl, "ESP_BoxFill_Color", espSettings.BoxFillColor, function(v) espSettings.BoxFillColor = v end)
mkToggle(EspBox, "Use Image Fill", "ESP_BoxFillImage", false, function(v) espSettings.BoxFillImage = v end)
do
    local imgSuppress = false
    local imgIn = EspBox:CreateInput({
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
                pcall(function() imgIn:Set({ CurrentValue = s }) end)
                imgSuppress = false
            end
        end,
    }
end

local EspDistTgl = mkToggle(EspBox, "DistanceEsp", "ESP_Distance", false, function(v) espSettings.Distance = v end)
mkColor(EspDistTgl, "ESP_Distance_Color", espSettings.DistanceColor, function(v) espSettings.DistanceColor = v end)

local EspWeapTgl = mkToggle(EspBox, "WeaponESP", "ESP_Weapon", false, function(v) espSettings.Weapon = v end)
mkColor(EspWeapTgl, "ESP_Weapon_Color", espSettings.WeaponColor, function(v) espSettings.WeaponColor = v end)

local EspAmmoTgl = mkToggle(EspBox, "AmmoESP", "ESP_Ammo", false, function(v) espSettings.Ammo = v end)
mkColor(EspAmmoTgl, "ESP_Ammo_Color", espSettings.AmmoColor, function(v) espSettings.AmmoColor = v end)

mkToggle(EspBox, "RankESP", "ESP_Rank", false, function(v) espSettings.Rank = v end)

local EspKatanaTgl = mkToggle(EspBox, "KatanaESP", "ESP_Katana", false, function(v) espSettings.Katana = v end)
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

mkToggle(EspBox, "Team Check", "ESP_TeamCheck", false, function(v) getgenv().ESPSettings_TeamCheck = v end)

local EspWallTgl = mkToggle(EspBox, "Wall ESP", "WallESP_Enabled", false, function(v)
    espSettings.WallESP = v
    if not v then
        for _, p in pairs(Players:GetPlayers()) do
            clearHighlight(p)
        end
    end
end)
mkColor(EspWallTgl, "WallESP_WallColor", espSettings.WallESPColor, function(v) espSettings.WallESPColor = v end)
mkColor(EspWallTgl, "WallESP_NoWallColor", espSettings.WallESPNoWallColor, function(v) espSettings.WallESPNoWallColor = v end)
mkSlider(EspBox, "Wall ESP Transparency", "WallESP_Transparency", 0, 100, 1, 50, function(v) espSettings.WallESPTransparency = v / 100 end)

TeamEspBox:CreateDivider()
local TEspBoxTgl = mkToggle(TeamEspBox, "Box", "TeamESP_Box", true, function(v) teamEspSettings.Box = v end)
mkColor(TEspBoxTgl, "TeamESP_Box_Color", teamEspSettings.BoxColor, function(v) teamEspSettings.BoxColor = v end)
mkDropdown(TeamEspBox, "Box Type", "TeamESP_BoxTypeLbl", "TeamESP_Box_Type", { "Full", "Corner" }, "Full", function(v) teamEspSettings.BoxType = v end)

local TEspNameTgl = mkToggle(TeamEspBox, "Name", "TeamESP_Name", true, function(v) teamEspSettings.Name = v end)
mkColor(TEspNameTgl, "TeamESP_Name_Color", teamEspSettings.NameColor, function(v) teamEspSettings.NameColor = v end)

mkToggle(TeamEspBox, "HP Bar", "TeamESP_HP", false, function(v) teamEspSettings.HP = v end)

local TEspTracerTgl = mkToggle(TeamEspBox, "Tracer", "TeamESP_Tracer", false, function(v) teamEspSettings.Tracer = v end)
mkColor(TEspTracerTgl, "TeamESP_Tracer_Color", teamEspSettings.TracerColor, function(v) teamEspSettings.TracerColor = v end)

-- ========== RESOLUTION (VISUALS) ==========
do
    local resEnabled = false
    local resRatio = 0.65
    mkToggle(ResBox, "Enabled", "VIS_ResEnabled", false, function(v) resEnabled = v end)
    mkSlider(ResBox, "Resolution", "VIS_ResRatio", 0.1, 1.5, 0.01, 0.65, function(v) resRatio = v end)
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
    local function UpdateWeaponMods()
        pcall(function()
            local itemModule = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("ItemLibrary")
            if not itemModule then return end
            local itemLib = require(itemModule)
            if not (itemLib and itemLib.Items) then return end

            local isEnabled = getgenv().RageSettings and getgenv().RageSettings.Enabled and getgenv().RageSettings.EquipFaster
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
        end)
    end

    local function RestoreWeaponStats()
        pcall(function()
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
        end)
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

    createBindFeature(
        GunModsBox,
        "GM",
        "Gun Mods",
        function() return getgenv().RageSettings.Enabled end,
        function(v)
            getgenv().RageSettings.Enabled = v
            UpdateWeaponMods()
        end
    )
    GunModsBox:CreateDivider()
    mkToggle(GunModsBox, "No Spread", "GunMods_NoSpread", false, function(v) getgenv().RageSettings.NoSpread = v end)
    mkToggle(GunModsBox, "No Recoil", "GunMods_NoRecoil", false, function(v) getgenv().RageSettings.NoRecoil = v end)
    mkToggle(GunModsBox, "Rapid Fire", "GunMods_RapidFire", false, function(v) getgenv().RageSettings.RapidFire = v end)
    mkToggle(GunModsBox, "Equip Faster", "GunMods_EquipFaster", false, function(v)
        getgenv().RageSettings.EquipFaster = v
        UpdateWeaponMods()
    end)
    mkToggle(GunModsBox, "Anti Katana", "GunMods_AntiKatana", false, function(v) getgenv().RageSettings.AntiKatana = v end)
    mkSlider(GunModsBox, "Anti Katana Delay (sec)", "GunMods_AntiKatanaDelay", 0.0, 1.0, 0.01, 0.0, function(v)
        getgenv().RageSettings.AntiKatanaDelay = v
    end)
    mkToggle(GunModsBox, "Instant Scope", "GunMods_InstantScope", false, function(v) getgenv().RageSettings.InstantScope = v end)

    local cameraControllerCache = CameraController
    _conns[#_conns + 1] = RunService.RenderStepped:Connect(function()
        if getgenv().RageSettings and getgenv().RageSettings.Enabled and getgenv().RageSettings.InstantScope then
            if not cameraControllerCache then
                pcall(function()
                    local ps = lp:FindFirstChild("PlayerScripts")
                    local ctrl = ps and ps:FindFirstChild("Controllers")
                    local cc = ctrl and ctrl:FindFirstChild("CameraController")
                    if cc then cameraControllerCache = require(cc) end
                end)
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

    pcall(function()
        local Modules = ReplicatedStorage:FindFirstChild("Modules")
        if Modules and Modules:FindFirstChild("ItemLibrary") then
            AutoLoadout_ItemLibrary = require(Modules.ItemLibrary)
        end
    end)
    pcall(function()
        local ps = lp:FindFirstChild("PlayerScripts")
        local Controllers = ps and ps:FindFirstChild("Controllers")
        if Controllers then
            if not AutoLoadout_FighterController and Controllers:FindFirstChild("FighterController") then
                AutoLoadout_FighterController = require(Controllers.FighterController)
            end
            if Controllers:FindFirstChild("DuelController") then
                AutoLoadout_DuelController = require(Controllers.DuelController)
            end
        end
    end)

    local function refreshWeapons()
        _fixId()
        if not AutoLoadout_ItemLibrary then
            pcall(function()
                local Modules = ReplicatedStorage:FindFirstChild("Modules")
                if Modules and Modules:FindFirstChild("ItemLibrary") then
                    AutoLoadout_ItemLibrary = require(Modules.ItemLibrary)
                end
            end)
        end
        if not AutoLoadout_FighterController then
            pcall(function()
                local ps = lp:FindFirstChild("PlayerScripts")
                local Controllers = ps and ps:FindFirstChild("Controllers")
                if Controllers and Controllers:FindFirstChild("FighterController") then
                    AutoLoadout_FighterController = require(Controllers.FighterController)
                end
            end)
        end
        if not AutoLoadout_DuelController then
            pcall(function()
                local ps = lp:FindFirstChild("PlayerScripts")
                local Controllers = ps and ps:FindFirstChild("Controllers")
                if Controllers and Controllers:FindFirstChild("DuelController") then
                    AutoLoadout_DuelController = require(Controllers.DuelController)
                end
            end)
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

    refreshWeapons()

    local enforceAutoLoadout
    createBindFeature(
        AutoWeponBox,
        "AW",
        "AutoWepon",
        function() return autoLoadoutEnabled end,
        function(v)
            autoLoadoutEnabled = v
            if v and enforceAutoLoadout then
                enforceAutoLoadout()
            end
        end
    )
    AutoWeponBox:CreateDivider()

    local list1 = (WeaponLists[1] and #WeaponLists[1] > 0 and WeaponLists[1]) or { "None" }
    local list2 = (WeaponLists[2] and #WeaponLists[2] > 0 and WeaponLists[2]) or { "None" }
    local list3 = (WeaponLists[3] and #WeaponLists[3] > 0 and WeaponLists[3]) or { "None" }
    local list4 = (WeaponLists[4] and #WeaponLists[4] > 0 and WeaponLists[4]) or { "None" }
    ChosenWeapons[1] = ChosenWeapons[1] or list1[1]
    ChosenWeapons[2] = ChosenWeapons[2] or list2[1]
    ChosenWeapons[3] = ChosenWeapons[3] or list3[1]
    ChosenWeapons[4] = ChosenWeapons[4] or list4[1]

    local PriDropObj = mkDropdown(AutoWeponBox, "Primary", "AW_PriLbl", "PriDrop", list1, ChosenWeapons[1], function(v) ChosenWeapons[1] = v end)
    local SecDropObj = mkDropdown(AutoWeponBox, "Secondary", "AW_SecLbl", "SecDrop", list2, ChosenWeapons[2], function(v) ChosenWeapons[2] = v end)
    local MelDropObj = mkDropdown(AutoWeponBox, "Melee", "AW_MelLbl", "MelDrop", list3, ChosenWeapons[3], function(v) ChosenWeapons[3] = v end)
    local UtiDropObj = mkDropdown(AutoWeponBox, "Utility", "AW_UtiLbl", "UtiDrop", list4, ChosenWeapons[4], function(v) ChosenWeapons[4] = v end)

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
                    pcall(function()
                        if drop.Set then
                            drop:Set({ Options = list, CurrentOption = { targetVal } })
                        end
                    end)
                end
            end
        end
    end

    AutoWeponBox:CreateButton({
        Name = "Refresh Weapons Data",
        Callback = function()
            refreshWeapons()
            updateWeaponLabels(true)
        end,
    }, "AW_RefreshBtn")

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
        _conns[#_conns + 1] = PlayerGui.DescendantAdded:Connect(hideExpectedUI)
        task.spawn(function()
            for i, desc in ipairs(PlayerGui:GetDescendants()) do
                hideExpectedUI(desc)
                if i % 300 == 0 then task.wait() end
            end
        end)

        local function attachToFighter()
            if AutoLoadout_FighterController and AutoLoadout_FighterController.LocalFighter and type(AutoLoadout_FighterController.LocalFighter.GetPropertyChangedSignal) == "function" then
                pcall(function()
                    _conns[#_conns + 1] = AutoLoadout_FighterController.LocalFighter:GetPropertyChangedSignal("CanPickWeapons"):Connect(function()
                        if autoLoadoutEnabled and AutoLoadout_FighterController.LocalFighter:Get("CanPickWeapons") then
                            refreshWeapons(); triggerAutoLoadout()
                        end
                    end)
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

    task.spawn(function()
        pcall(function()
            local Modules = ReplicatedStorage and ReplicatedStorage:WaitForChild("Modules", 10)
            local il = Modules and Modules:WaitForChild("ItemLibrary", 10)
            if il then AutoLoadout_ItemLibrary = require(il) end
            local playerScripts = lp and lp:WaitForChild("PlayerScripts", 10)
            local Controllers = playerScripts and playerScripts:WaitForChild("Controllers", 10)
            if Controllers then
                local fc = Controllers:WaitForChild("FighterController", 10)
                if fc then AutoLoadout_FighterController = require(fc) end
                local dc = Controllers:WaitForChild("DuelController", 10)
                if dc then AutoLoadout_DuelController = require(dc) end
            end
        end)

        task.wait(1)
        refreshWeapons()
        updateWeaponLabels()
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

-- ========== FLY & NOCLIP (MOVEMENT) ==========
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
        if flyAnchorConn then pcall(function() flyAnchorConn:Disconnect() end) flyAnchorConn = nil end
        if flyThread then pcall(task.cancel, flyThread) flyThread = nil end
        if bodyVelocity then pcall(function() bodyVelocity:Destroy() end) bodyVelocity = nil end
        if bodyGyro then pcall(function() bodyGyro:Destroy() end) bodyGyro = nil end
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

    local function startNoclip()
        if noclipConnection then noclipConnection:Disconnect() end
        noclipEnabled = true
        local noclipParts, noclipLast, noclipChar = {}, 0, nil
        noclipConnection = RunService.Stepped:Connect(function()
            local ch = lp.Character
            if noclipEnabled and ch then
                local now = tick()
                if ch ~= noclipChar or now - noclipLast > 0.5 then
                    noclipChar, noclipLast = ch, now
                    noclipParts = {}
                    for _, part in ipairs(ch:GetDescendants()) do
                        if part:IsA("BasePart") then noclipParts[#noclipParts + 1] = part end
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
        noclipEnabled = false
        if noclipConnection then
            noclipConnection:Disconnect()
            noclipConnection = nil
        end
        if lp.Character then
            for _, part in pairs(lp.Character:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = true end
            end
        end
    end

    _movCleanup = function()
        stopFly()
        stopNoclip()
    end

    createBindFeature(
        FlyBox,
        "FLY",
        "Fly",
        function() return flyEnabled end,
        function(v)
            if v then startFly() else stopFly() end
        end
    )
    FlyBox:CreateDivider()
    mkSlider(FlyBox, "Fly Speed", "FlySpeedSlider", 1, 50000, 1, 70, function(value)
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

if _runAutoLoad then
    task.delay(0.15, _runAutoLoad)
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
    espSettings.MasterEnabled = false
    teamEspSettings.Enabled = false
    for p in pairs(wallEspHighlightCache) do clearHighlight(p) end
    for _, c in ipairs(_espConns) do pcall(function() c:Disconnect() end) end
    if espScreenGui then pcall(function() espScreenGui:Destroy() end) end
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
