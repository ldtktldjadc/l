-- KeittyHub_Starlight.lua
if not game:IsLoaded() then game.Loaded:Wait() end

local _origPcall = pcall
local function pcall(fn, ...)
    local res = table.pack(_origPcall(fn, ...))
    if not res[1] then
        warn("[KeittyHub_Starlight]", res[2])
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

if getgenv()._KeittyHubSL_Cleanup then
    pcall(getgenv()._KeittyHubSL_Cleanup)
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

local Starlight
do
    local uiSrc = nil
    local uiUrl = "https://raw.githubusercontent.com/ldtktldjadc/UI-Lib-of-Keitty-Hub-src-/refs/heads/main/main-ui.luau"
    local cacheFile = "KeittyHub_UICache.luau"
    if type(isfile) == "function" and type(readfile) == "function" and isfile("StarlightCustom.lua") then
        local ok, s = _origPcall(readfile, "StarlightCustom.lua")
        if ok and type(s) == "string" and #s > 0 then uiSrc = s end
    end
    if not uiSrc then
        local ok, s = _origPcall(game.HttpGet, game, uiUrl)
        if ok and type(s) == "string" and #s > 0 then
            uiSrc = s
            if type(writefile) == "function" then _origPcall(writefile, cacheFile, s) end
        elseif type(isfile) == "function" and type(readfile) == "function" and isfile(cacheFile) then
            local okC, sC = _origPcall(readfile, cacheFile)
            if okC and type(sC) == "string" and #sC > 0 then uiSrc = sC end
        end
    end
    assert(type(uiSrc) == "string" and #uiSrc > 0, "[KeittyHub] Failed to fetch UI library (HttpGet timed out / empty)")
    local uiFn, uiErr = loadstring(uiSrc)
    assert(type(uiFn) == "function", "[KeittyHub] UI compile error: " .. tostring(uiErr))
    Starlight = uiFn()
end

-- ========== RIVALS CONTROLLERS & HELPERS ==========
local FighterController = nil
local CameraController = nil
local SpectateController = nil

task.spawn(function()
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
    FovMode = "ScreenCenter",
    FovSize = 150,
    FovShape = "Circle",
    FovStyle = "Static",
    FovPulseSpeed = 6,
    FovRainbowSpeed = 0.2,
    FovRotateSpeed = 150,
    FovFilled = false,
    FovFillTransparency = 0.85,
    FovColor = Color3.fromRGB(190, 155, 255),
    FovColor2 = Color3.fromRGB(125, 200, 230),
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
    local origin = cam.CFrame.Position
    local dir = targetPos - origin
    if dir.Magnitude < 0.01 then return false end

    for _ = 1, 8 do
        _wallParams.FilterDescendantsInstances = _wallIgnore
        local ok, result = pcall(workspace.Raycast, workspace, origin, dir, _wallParams)
        if not (ok and result and result.Instance) then
            return false
        end
        local hit = result.Instance
        local hitModel = hit:FindFirstAncestorOfClass("Model")
        local isOtherChar = hitModel and Players:GetPlayerFromCharacter(hitModel) ~= nil
        local isHitbox = string.find(string.lower(hit.Name), "hitbox") ~= nil
        local isTransparentSkip = (ignoreTransparent and hit.Transparency >= 0.9)
        if isOtherChar or isHitbox or isTransparentSkip or (hit.Transparency >= 0.98 and not hit.CanCollide) then
            _wallIgnore[#_wallIgnore + 1] = hit
        else
            return true
        end
    end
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

local function getFollowEnemyScreenPos(camera)
    if not camera then return Vector2.zero end
    local screenCenter = camera.ViewportSize / 2
    if not FighterController or type(FighterController.Objects) ~= "table" then return screenCenter end
    local bestPos, bestDist = nil, math.huge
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
                        if onScreen and sp.Z > 0 and not isBehindWall(part.Position, char, AimLockSettings.VisibleCheck, true) then
                            local p2 = Vector2.new(sp.X, sp.Y)
                            local d = (p2 - screenCenter).Magnitude
                            if d < bestDist then
                                bestDist = d
                                bestPos = p2
                            end
                        end
                    end
                end
            end
        end
    end
    return bestPos or screenCenter
end

local function getFovCenter(camera)
    if not camera then return Vector2.zero end
    local mode = AimLockSettings.FovMode or "ScreenCenter"
    if mode == "Mouse" then
        return UserInputService:GetMouseLocation()
    elseif mode == "FollowEnemy" then
        return getFollowEnemyScreenPos(camera)
    end
    return camera.ViewportSize / 2
end

local function getTarget()
    if not AimLockSettings.Enabled then return nil, nil end
    local camera = workspace.CurrentCamera
    if not camera then return nil, nil end
    local screenCenter = getFovCenter(camera)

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
RunService:BindToRenderStep("AimLockLate", Enum.RenderPriority.Last.Value, function()
    if not AimLockSettings.Enabled or not (CameraController and CameraController.Rotation) or CameraController.IsFrozen then return end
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

-- ========== SILENT AIM ==========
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
                    if not (cfg and cfg.WallCheck and hitPart and isBehindWall(hitPart.Position, char, true, false)) then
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
        end
        return closest
    end
    local saCurrentTarget = nil
    local lastSaTargetUpdate = 0
    saConn = RunService.Heartbeat:Connect(function()
        local cfg = getgenv().SilentConfig
        if not cfg or not cfg.Enabled then saCurrentTarget = nil; return end
        local now = tick()
        if now - lastSaTargetUpdate < 0.05 then return end
        lastSaTargetUpdate = now
        local target = getClosestTarget(cfg.SilentFOV, cfg.SilentTargetPart)
        if target then
            local tModel = target:IsA("Model") and target or target:FindFirstAncestorOfClass("Model")
            local tPlr = tModel and Players:GetPlayerFromCharacter(tModel)
            if tPlr and not checkTeam(tPlr) then saCurrentTarget = nil; return end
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
                    if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then return old(self, ...) end
                    if math.abs(direction.X) < 0.01 and math.abs(direction.Z) < 0.01 and direction.Y < -5 then return old(self, ...) end
                    local mag = direction.Magnitude
                    if mag < 15 or not saCurrentTarget.Parent then return old(self, ...) end
                    if math.random(1, 100) <= (cfg.SilentHitChance or 100) then
                        local delta = saCurrentTarget.Position - origin
                        if delta.Magnitude > 0.001 then
                            return old(self, origin, delta.Unit * mag, select(3, ...))
                        end
                    end
                    return old(self, ...)
                end
            end)
        end
    end
end

-- ========== FOV OVERLAY ==========
local _fovParent = (gethui and gethui()) or CoreGui or lp:WaitForChild("PlayerGui")
for _, ch in ipairs(_fovParent:GetChildren()) do
    if ch:IsA("ScreenGui") and ch.Name == "KeittyHub_FOV_Gui" then ch:Destroy() end
end
local fovGui = Instance.new("ScreenGui")
fovGui.Name = "KeittyHub_FOV_Gui"
fovGui.ResetOnSpawn = false
fovGui.IgnoreGuiInset = true
fovGui.DisplayOrder = 999999
pcall(function() fovGui.Parent = _fovParent end)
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

local _fovWasVisible = false
local _lastFovGrad, _lastFovC1, _lastFovC2, _cachedFovSeq = nil, nil, nil, nil
local fovConn = RunService.RenderStepped:Connect(function()
    if not AimLockSettings.FovEnabled then
        if _fovWasVisible then
            _fovWasVisible = false
            fovMainFrame.Visible = false
        end
        return
    end
    local camera = workspace.CurrentCamera
    if not camera then return end
    _fovWasVisible = true
    local center = getFovCenter(camera)
    local baseSize = AimLockSettings.FovSize or 150
    local currentRadius = baseSize
    local style = AimLockSettings.FovStyle or "Static"
    local shape = AimLockSettings.FovShape or "Circle"
    local gradRot, shapeRot = 0, 0
    local col1, col2 = AimLockSettings.FovColor, AimLockSettings.FovColor2
    if style == "Pulse" then
        local pSpd = AimLockSettings.FovPulseSpeed or 6
        currentRadius = baseSize + math.sin(tick() * pSpd) * (baseSize * 0.08)
        gradRot = (tick() * pSpd * 16) % 360
    elseif style == "Rotate" then
        local rSpd = AimLockSettings.FovRotateSpeed or 150
        gradRot = (tick() * rSpd) % 360
        shapeRot = math.rad((tick() * rSpd * 0.4) % 360)
    elseif style == "Rainbow" then
        local rbSpd = AimLockSettings.FovRainbowSpeed or 0.2
        col1 = Color3.fromHSV((tick() * rbSpd) % 1, 0.85, 1)
        col2 = Color3.fromHSV(((tick() * rbSpd) + 0.33) % 1, 0.85, 1)
        gradRot = (tick() * rbSpd * 300) % 360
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
end)

local Window = Starlight:CreateWindow({
    Name = "KeittyHub",
    Subtitle = "Starlight",
})

-- ========== CONFIG AUTO-REGISTRY ==========
local _cfgItems = {}
local _postLoadHooks = {}
local _cfgSkipIds = { CFG_Name = true, CFG_ListLbl = true, CFG_List = true, CFG_AutoLbl = true }
local function _colorToHex(col)
    if typeof(col) ~= "Color3" then return "FFFFFF" end
    return string.format("%02X%02X%02X", math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5))
end
local function _hexToColor(hex)
    if type(hex) ~= "string" then return nil end
    local r, g, b = hex:match("^#?(%x%x)(%x%x)(%x%x)$")
    if not r then return nil end
    return Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16))
end

local function _wrapInlineColor(obj)
    if obj and type(obj.AddColorPicker) == "function" then
        local origACP = obj.AddColorPicker
        obj.AddColorPicker = function(oSelf, cpCfg, cpIdx)
            local cpObj = origACP(oSelf, cpCfg, cpIdx)
            local cid = cpIdx or (cpCfg and cpCfg.Name)
            if cid and not _cfgSkipIds[cid] and cpObj then
                _cfgItems[cid] = {
                    get = function()
                        local c = cpObj.Values and cpObj.Values.CurrentValue
                        local a = cpObj.Values and (cpObj.Values.Transparency or cpObj.Values.Alpha)
                        return { hex = _colorToHex(c), alpha = a }
                    end,
                    set = function(v)
                        local col = (type(v) == "table" and _hexToColor(v.hex)) or (type(v) == "string" and _hexToColor(v))
                        if not col then return end
                        local a = (type(v) == "table" and tonumber(v.alpha)) or nil
                        if cpObj.Set then pcall(cpObj.Set, cpObj, { CurrentValue = col, Transparency = a }) end
                        if cpCfg and cpCfg.Callback then pcall(cpCfg.Callback, col, a) end
                    end,
                }
            end
            return cpObj
        end
    end
    return obj
end

local function _makeStateButton(box, labelName, id, defVal, onChange)
    local state = not not defVal
    local btn
    local function syncText()
        if btn and btn.Set then
            pcall(btn.Set, btn, { Name = labelName .. (state and " [ON]" or " [OFF]") })
        end
    end
    btn = box:CreateButton({
        Name = labelName .. (state and " [ON]" or " [OFF]"),
        Style = 2,
        Callback = function()
            state = not state
            syncText()
            if onChange then pcall(onChange, state) end
        end,
    }, id)
    if id and not _cfgSkipIds[id] then
        _cfgItems[id] = {
            get = function() return state end,
            set = function(v)
                state = not not v
                syncText()
                if onChange then pcall(onChange, state) end
            end,
        }
    end
    return btn
end

local function _wrapBox(box)
    if not box or box._cfgWrapped then return box end
    box._cfgWrapped = true

    local origButton = box.CreateButton
    if type(origButton) == "function" then
        box.CreateButton = function(self, ec, eidx)
            return _wrapInlineColor(origButton(self, ec, eidx))
        end
    end

    local origToggle = box.CreateToggle
    if type(origToggle) == "function" then
        box.CreateToggle = function(self, ec, eidx)
            local obj = _wrapInlineColor(origToggle(self, ec, eidx))
            local id = eidx or (ec and ec.Name)
            if id and not _cfgSkipIds[id] and obj then
                _cfgItems[id] = {
                    isEnable = (ec and ec.Name == "Enabled"),
                    default = not not (ec and ec.CurrentValue),
                    get = function() return not not (obj.Values and obj.Values.CurrentValue) end,
                    set = function(v)
                        v = not not v
                        if obj.Set then pcall(obj.Set, obj, { CurrentValue = v }) end
                        if ec and ec.Callback then pcall(ec.Callback, v) end
                    end,
                }
            end
            return obj
        end
    end

    local origSlider = box.CreateSlider
    if type(origSlider) == "function" then
        box.CreateSlider = function(self, ec, eidx)
            local obj = origSlider(self, ec, eidx)
            local id = eidx or (ec and ec.Name)
            if id and not _cfgSkipIds[id] and obj then
                _cfgItems[id] = {
                    get = function() return obj.Values and obj.Values.CurrentValue end,
                    set = function(v)
                        local num = tonumber(v)
                        if num == nil then return end
                        if obj.Set then pcall(obj.Set, obj, { CurrentValue = num }) end
                        if ec and ec.Callback then pcall(ec.Callback, num) end
                    end,
                }
            end
            return obj
        end
    end

    local origColor = box.CreateColorPicker
    if type(origColor) == "function" then
        box.CreateColorPicker = function(self, ec, eidx)
            local obj = origColor(self, ec, eidx)
            local id = eidx or (ec and ec.Name)
            if id and not _cfgSkipIds[id] and obj then
                _cfgItems[id] = {
                    get = function()
                        local c = obj.Values and obj.Values.CurrentValue
                        local a = obj.Values and (obj.Values.Transparency or obj.Values.Alpha)
                        return { hex = _colorToHex(c), alpha = a }
                    end,
                    set = function(v)
                        local col = (type(v) == "table" and _hexToColor(v.hex)) or (type(v) == "string" and _hexToColor(v))
                        if not col then return end
                        local a = (type(v) == "table" and tonumber(v.alpha)) or nil
                        if obj.Set then pcall(obj.Set, obj, { CurrentValue = col, Transparency = a }) end
                        if ec and ec.Callback then pcall(ec.Callback, col, a) end
                    end,
                }
            end
            return obj
        end
    end

    local origInput = box.CreateInput
    if type(origInput) == "function" then
        box.CreateInput = function(self, ec, eidx)
            local obj = origInput(self, ec, eidx)
            local id = eidx or (ec and ec.Name)
            if id and not _cfgSkipIds[id] and obj then
                _cfgItems[id] = {
                    get = function() return tostring((obj.Values and obj.Values.CurrentValue) or "") end,
                    set = function(v)
                        local s = tostring(v or "")
                        if obj.Set then pcall(obj.Set, obj, { CurrentValue = s }) end
                        if ec and ec.Callback then pcall(ec.Callback, s) end
                    end,
                }
            end
            return obj
        end
    end

    local origKeybind = box.CreateKeybind
    if type(origKeybind) == "function" then
        box.CreateKeybind = function(self, ec, eidx)
            local obj = origKeybind(self, ec, eidx)
            local id = eidx or (ec and ec.Name)
            if id and not _cfgSkipIds[id] and obj then
                _cfgItems[id] = {
                    get = function()
                        return {
                            key = tostring((obj.Values and obj.Values.CurrentKeybind) or "None"),
                            mode = tostring((obj.Values and obj.Values.Mode) or "Toggle"),
                        }
                    end,
                    set = function(v)
                        if type(v) == "table" then
                            local k = tostring(v.key or "None")
                            local m = tostring(v.mode or "Toggle")
                            if obj.Values then obj.Values.Mode = m end
                            if obj.Set then pcall(obj.Set, obj, { CurrentKeybind = k, Mode = m }) end
                            if ec and ec.ChangedCallback then pcall(ec.ChangedCallback, k) end
                        elseif type(v) == "string" then
                            if obj.Set then pcall(obj.Set, obj, { CurrentKeybind = v }) end
                            if ec and ec.ChangedCallback then pcall(ec.ChangedCallback, v) end
                        end
                    end,
                }
            end
            return obj
        end
    end

    local origLabel = box.CreateLabel
    if type(origLabel) == "function" then
        box.CreateLabel = function(self, ec, eidx)
            local lblObj = _wrapInlineColor(origLabel(self, ec, eidx))
            if lblObj and type(lblObj.AddDropdown) == "function" then
                local origDD = lblObj.AddDropdown
                lblObj.AddDropdown = function(lSelf, dc, didx)
                    local dObj = origDD(lSelf, dc, didx)
                    local id = didx or (eidx and (tostring(eidx) .. "_DD"))
                    if id and not _cfgSkipIds[eidx] and not _cfgSkipIds[id] and dObj then
                        _cfgItems[id] = {
                            get = function()
                                local cur = dObj.Values and dObj.Values.CurrentOption
                                if type(cur) == "table" then return cur[1] end
                                return cur
                            end,
                            set = function(v)
                                if v == nil then return end
                                local optTbl = (type(v) == "table") and v or { v }
                                if dObj.Set then pcall(dObj.Set, dObj, { CurrentOption = optTbl }) end
                                if dc and dc.Callback then pcall(dc.Callback, optTbl) end
                            end,
                        }
                    end
                    return dObj
                end
            end
            return lblObj
        end
    end

    return box
end

do
    local origCreateTabSection = Window.CreateTabSection
    Window.CreateTabSection = function(self, ...)
        local sec = origCreateTabSection(self, ...)
        if sec and type(sec.CreateTab) == "function" then
            local origCreateTab = sec.CreateTab
            sec.CreateTab = function(sSelf, ...)
                local tab = origCreateTab(sSelf, ...)
                if tab and type(tab.CreateGroupbox) == "function" then
                    local origCreateGB = tab.CreateGroupbox
                    tab.CreateGroupbox = function(tSelf, ...)
                        return _wrapBox(origCreateGB(tSelf, ...))
                    end
                end
                return tab
            end
        end
        return sec
    end
end

Window:CreateHomeTab({
    Name = "Home",
    GameName = "KeittyHub",
    DiscordText = "Tap to join the Discord Server",
    DiscordInvite = "https://discord.gg/keittyhub",
})

-- ==================== MAIN SECTIONS (Home | Combat | Visuals | Character | Misc | Settings) ====================
local CombatSec = Window:CreateTabSection("Combat", true)
local VisSec = Window:CreateTabSection("Visuals", true)
local CharSec = Window:CreateTabSection("Character", true)
local MiscSec = Window:CreateTabSection("Misc", true)
local SetSec = Window:CreateTabSection("Settings", true)

local MovementTab = CharSec:CreateTab({ Name = "Movement", Columns = 2 }, "MovementTab")
local MiscTab = MiscSec:CreateTab({ Name = "Misc", Columns = 2 }, "MiscTab")

-- 1. AimLock
local AimTab = CombatSec:CreateTab({ Name = "AimLock", Columns = 2 }, "AimLockTab")
local AimBox = AimTab:CreateGroupbox({ Name = "AimLock", Column = 1 }, "AL_Main")
local abToggle = AimBox:CreateToggle({ Name = "Enabled", CurrentValue = false, Style = 2, Callback = function(v)
    AimLockSettings.Enabled = v
    if not v then AL_LockedTarget = nil; AL_LockedFighter = nil end
end }, "AL_Enabled")
AimBox:CreateKeybind({
    Name = "AimLock",
    CurrentKeybind = "MB2",
    Mode = "Hold",
    LinkedToggle = abToggle,
    Callback = function() end,
}, "AL_Key")
AimBox:CreateDivider()
AimBox:CreateToggle({ Name = "TeamCheck", CurrentValue = false, Style = 2, Callback = function(v) AimLockSettings.TeamCheck = v end }, "AL_Team")
AimBox:CreateToggle({ Name = "VisibleCheck", CurrentValue = false, Style = 2, Callback = function(v) AimLockSettings.VisibleCheck = v end }, "AL_Vis")
AimBox:CreateToggle({ Name = "AliveCheck", CurrentValue = true, Style = 2, Callback = function(v) AimLockSettings.AliveCheck = v end }, "AL_Alive")
AimBox:CreateToggle({ Name = "StickyAim", CurrentValue = false, Style = 2, Callback = function(v) AimLockSettings.StickyAim = v end }, "AL_Sticky")
AimBox:CreateSlider({ Name = "Distance", Range = { 1, 5000 }, Increment = 1, CurrentValue = 500, Callback = function(v) AimLockSettings.Distance = v end }, "AL_Dist")
local abPartLbl = AimBox:CreateLabel({ Name = "Target Part" }, "AL_PartLbl")
abPartLbl:AddDropdown({ Options = { "HitboxHead", "HitboxBody", "Closest" }, CurrentOption = { "HitboxHead" }, Callback = function(opt)
    AimLockSettings.TargetPart = (type(opt) == "table" and opt[1]) or opt or "HitboxHead"
end })
AimBox:CreateDivider()
AimBox:CreateToggle({ Name = "Prediction", CurrentValue = false, Style = 2, Callback = function(v) AimLockSettings.Prediction = v end }, "AL_Pred")
AimBox:CreateSlider({ Name = "Pred X (Division)", Range = { 1, 50 }, Increment = 0.1, CurrentValue = 10, Callback = function(v) AimLockSettings.PredX = v end }, "AL_PredX")
AimBox:CreateSlider({ Name = "Pred Y (Division)", Range = { 1, 50 }, Increment = 0.1, CurrentValue = 10, Callback = function(v) AimLockSettings.PredY = v end }, "AL_PredY")
AimBox:CreateDivider()
AimBox:CreateToggle({ Name = "Smoothing", CurrentValue = false, Style = 2, Callback = function(v) AimLockSettings.Smoothing = v end }, "AL_Smooth")
AimBox:CreateSlider({ Name = "Smoothness X", Range = { 0, 50 }, Increment = 0.1, CurrentValue = 0, Callback = function(v) AimLockSettings.SmoothX = v end }, "AL_SmoothX")
AimBox:CreateSlider({ Name = "Smoothness Y", Range = { 0, 50 }, Increment = 0.1, CurrentValue = 0, Callback = function(v) AimLockSettings.SmoothY = v end }, "AL_SmoothY")
AimBox:CreateSlider({ Name = "Sensitivity", Range = { 0, 2 }, Increment = 0.01, CurrentValue = 1, Callback = function(v) AimLockSettings.Sensitivity = v end }, "AL_Sens")

local FovBox = AimTab:CreateGroupbox({ Name = "FOV", Column = 2 }, "AB_Fov")
local fovEnableToggle = FovBox:CreateToggle({ Name = "FOV Enabled", CurrentValue = false, Style = 2, Callback = function(v) AimLockSettings.FovEnabled = v end }, "AL_FovOn")
fovEnableToggle:AddColorPicker({ Name = "FOV Color 1", CurrentValue = Color3.fromRGB(190, 155, 255), Callback = function(c) AimLockSettings.FovColor = c end }, "AL_FovCol1")
fovEnableToggle:AddColorPicker({ Name = "FOV Color 2", CurrentValue = Color3.fromRGB(125, 200, 230), Callback = function(c) AimLockSettings.FovColor2 = c end }, "AL_FovCol2")
local fovModeLbl = FovBox:CreateLabel({ Name = "FOV Mode" }, "AL_ModeLbl")
fovModeLbl:AddDropdown({ Options = { "ScreenCenter", "Mouse", "FollowEnemy" }, CurrentOption = { "ScreenCenter" }, Callback = function(opt)
    AimLockSettings.FovMode = (type(opt) == "table" and opt[1]) or opt or "ScreenCenter"
end }, "AL_FovMode")
FovBox:CreateSlider({ Name = "Size", Range = { 20, 1000 }, Increment = 1, CurrentValue = 150, Callback = function(v) AimLockSettings.FovSize = v end }, "AL_FovSize")
local fovShapeLbl = FovBox:CreateLabel({ Name = "Shape" }, "AL_ShapeLbl")
fovShapeLbl:AddDropdown({ Options = { "Circle", "Square" }, CurrentOption = { "Circle" }, Callback = function(opt)
    AimLockSettings.FovShape = (type(opt) == "table" and opt[1]) or opt or "Circle"
end })
local fovStyleLbl = FovBox:CreateLabel({ Name = "Style" }, "AL_StyleLbl")
local fovPulseSpdSl, fovRainbowSpdSl, fovRotateSpdSl
local function syncFovStyleSliders()
    local st = string.lower(tostring(AimLockSettings.FovStyle or "Static"))
    if fovPulseSpdSl and fovPulseSpdSl.Instance then fovPulseSpdSl.Instance.Visible = (st == "pulse") end
    if fovRainbowSpdSl and fovRainbowSpdSl.Instance then fovRainbowSpdSl.Instance.Visible = (st == "rainbow") end
    if fovRotateSpdSl and fovRotateSpdSl.Instance then fovRotateSpdSl.Instance.Visible = (st == "rotate") end
    task.defer(function()
        local sl = fovPulseSpdSl or fovRainbowSpdSl or fovRotateSpdSl
        local body = sl and sl.Instance and sl.Instance.Parent
        local gb = body and body.Parent
        local bl = body and body:FindFirstChildOfClass("UIListLayout")
        if body and gb and bl then
            local h = math.floor(bl.AbsoluteContentSize.Y)
            body.Size = UDim2.new(1, -16, 0, h)
            gb.Size = UDim2.new(1, -2, 0, h + 42)
        end
    end)
end
fovStyleLbl:AddDropdown({ Options = { "Static", "Pulse", "Rainbow", "Rotate" }, CurrentOption = { "Static" }, Callback = function(opt)
    local picked = (type(opt) == "table" and opt[1]) or opt or "Static"
    AimLockSettings.FovStyle = tostring(picked)
    syncFovStyleSliders()
end }, "AL_FovStyle")
fovPulseSpdSl = FovBox:CreateSlider({ Name = "Pulse Speed", Range = { 0.5, 20 }, Increment = 0.5, CurrentValue = 6, Callback = function(v) AimLockSettings.FovPulseSpeed = v end }, "AL_PulseSpd")
fovRainbowSpdSl = FovBox:CreateSlider({ Name = "Rainbow Speed", Range = { 0.05, 5 }, Increment = 0.05, CurrentValue = 0.2, Callback = function(v) AimLockSettings.FovRainbowSpeed = v end }, "AL_RainbowSpd")
fovRotateSpdSl = FovBox:CreateSlider({ Name = "Rotate Speed", Range = { 10, 500 }, Increment = 5, CurrentValue = 150, Callback = function(v) AimLockSettings.FovRotateSpeed = v end }, "AL_RotateSpd")
syncFovStyleSliders()
FovBox:CreateToggle({ Name = "Filled", CurrentValue = false, Style = 2, Callback = function(v) AimLockSettings.FovFilled = v end }, "AL_FovFill")
FovBox:CreateToggle({ Name = "Gradient", CurrentValue = false, Style = 2, Callback = function(v) AimLockSettings.FovGradient = v end }, "AL_FovGrad")
FovBox:CreateSlider({ Name = "Thickness", Range = { 1, 10 }, Increment = 0.1, CurrentValue = 1.5, Callback = function(v) AimLockSettings.FovThickness = v end }, "AL_FovThick")
FovBox:CreateSlider({ Name = "Transparency", Range = { 0, 1 }, Increment = 0.01, CurrentValue = 0, Callback = function(v) AimLockSettings.FovTransparency = v end }, "AL_FovTrans")

-- 2. Silent Aim
local SilentTab = CombatSec:CreateTab({ Name = "Silent Aim", Columns = 1 }, "SilentTab")
local SilentBox = SilentTab:CreateGroupbox({ Name = "Silent Aim", Column = 1 }, "SA_Main")
local saToggle = SilentBox:CreateToggle({ Name = "Enabled", CurrentValue = false, Style = 2, Callback = function(v)
    getgenv().SilentConfig.Enabled = v
    if v and getgenv()._ALSL_InstallSilent then pcall(getgenv()._ALSL_InstallSilent) end
end }, "SA_Enabled")
SilentBox:CreateKeybind({
    Name = "Silent Aim",
    CurrentKeybind = "None",
    Mode = "Toggle",
    LinkedToggle = saToggle,
    Callback = function() end,
}, "SA_Key")
SilentBox:CreateDivider()
local saPartLbl = SilentBox:CreateLabel({ Name = "Target Part" }, "SA_PartLbl")
saPartLbl:AddDropdown({ Options = { "HitboxHead", "HitboxBody", "Closest" }, CurrentOption = { "HitboxHead" }, Callback = function(opt)
    getgenv().SilentConfig.SilentTargetPart = (type(opt) == "table" and opt[1]) or opt or "HitboxHead"
end })
SilentBox:CreateSlider({ Name = "Hit Chance (%)", Range = { 1, 100 }, Increment = 1, CurrentValue = 100, Suffix = "%", Callback = function(v)
    getgenv().SilentConfig.SilentHitChance = v
end }, "SA_Chance")
SilentBox:CreateSlider({ Name = "FOV", Range = { 10, 1000 }, Increment = 1, CurrentValue = 100, Callback = function(v)
    getgenv().SilentConfig.SilentFOV = v
end }, "SA_FOV")
SilentBox:CreateToggle({ Name = "Wall Check", CurrentValue = false, Style = 2, Callback = function(v)
    getgenv().SilentConfig.WallCheck = v
end }, "SA_Wall")
SilentBox:CreateToggle({ Name = "Team Check", CurrentValue = false, Style = 2, Callback = function(v)
    getgenv().SilentConfig.TeamCheck = v
end }, "SA_Team")

-- 3. GunMods
local DeflectingPlayers = {}
getgenv().DeflectingStartTimes = getgenv().DeflectingStartTimes or {}
getgenv().RageSettings = {
    Enabled = true,
    NoRecoil = false,
    NoSpread = false,
    RapidFire = false,
    AntiKatana = false,
    AntiKatanaDelay = 0.0,
    InstantScope = false,
    EquipFaster = false,
}

local _gmRestoreWeaponStats = nil
local _UpdateWeaponMods
do
    local originalEquipCooldowns = {}
    local _lastEquipFasterApplied = nil
    _UpdateWeaponMods = function()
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
                item.EquipCooldown = isEnabled and 0.01 or originalEquipCooldowns[name]
            end
        end
    end
    _gmRestoreWeaponStats = function()
        local itemModule = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("ItemLibrary")
        if not itemModule then return end
        local itemLib = require(itemModule)
        if not (itemLib and itemLib.Items) then return end
        for name, orig in pairs(originalEquipCooldowns) do
            local item = itemLib.Items[name]
            if type(item) == "table" then item.EquipCooldown = orig end
        end
    end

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
        if not okCI or type(clientItemModule) ~= "table" then return end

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

        if type(clientItemModule.Input) == "function" then
            if not clientItemModule._origInput then
                clientItemModule._origInput = clientItemModule.Input
            end
            local inputFunc = clientItemModule._origInput
            clientItemModule._isInputHooked = true
            clientItemModule.Input = function(self, ...)
                local rs = getgenv().RageSettings
                if not (rs and rs.Enabled) then return inputFunc(self, ...) end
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

    RunService.RenderStepped:Connect(function()
        if getgenv().RageSettings and getgenv().RageSettings.Enabled and getgenv().RageSettings.InstantScope then
            if not CameraController then
                local ps = lp:FindFirstChild("PlayerScripts")
                local ctrl = ps and ps:FindFirstChild("Controllers")
                local cc = ctrl and ctrl:FindFirstChild("CameraController")
                if cc then CameraController = require(cc) end
            end
            if CameraController and type(CameraController) == "table" then
                local wSpring = CameraController._fov_weapons_spring
                local gSpring = CameraController._fov_gameplay_spring
                if wSpring and gSpring then
                    wSpring.Speed = 9999; wSpring.Value = wSpring.Target
                    gSpring.Speed = 9999; gSpring.Value = gSpring.Target
                end
            end
        end
    end)
end

-- 3. TriggerBot (placeholder)
local TriggerTab = CombatSec:CreateTab({ Name = "TriggerBot", Columns = 1 }, "TriggerBotTab")
local TriggerBox = TriggerTab:CreateGroupbox({ Name = "TriggerBot", Column = 1 }, "TB_Main")
TriggerBox:CreateParagraph({ Name = "TriggerBot", Content = "Coming soon." }, "TB_Placeholder")

-- GunMods (placed in Misc tab Column 1)
local GunBox = MiscTab:CreateGroupbox({ Name = "Gun Mods", Column = 1 }, "GM_Main")
GunBox:CreateCheckbox({ Name = "No Spread", CurrentValue = false, Callback = function(v) getgenv().RageSettings.NoSpread = v end }, "GunMods_NoSpread")
GunBox:CreateCheckbox({ Name = "No Recoil", CurrentValue = false, Callback = function(v) getgenv().RageSettings.NoRecoil = v end }, "GunMods_NoRecoil")
GunBox:CreateCheckbox({ Name = "Rapid Fire", CurrentValue = false, Callback = function(v) getgenv().RageSettings.RapidFire = v end }, "GunMods_RapidFire")
GunBox:CreateCheckbox({ Name = "Equip Faster", CurrentValue = false, Callback = function(v)
    getgenv().RageSettings.EquipFaster = v
    if _UpdateWeaponMods then _UpdateWeaponMods() end
end }, "GunMods_EquipFaster")
GunBox:CreateCheckbox({ Name = "Anti Katana", CurrentValue = false, Callback = function(v)
    getgenv().RageSettings.AntiKatana = v
    if v and getgenv()._ALSL_EnsureParticleHook then getgenv()._ALSL_EnsureParticleHook() end
end }, "GunMods_AntiKatana")
GunBox:CreateSlider({ Name = "Anti Katana Delay (sec)", Range = { 0, 1 }, Increment = 0.01, CurrentValue = 0, Callback = function(v) getgenv().RageSettings.AntiKatanaDelay = v end }, "GunMods_AntiKatanaDelay")
GunBox:CreateCheckbox({ Name = "Instant Scope", CurrentValue = false, Callback = function(v) getgenv().RageSettings.InstantScope = v end }, "GunMods_InstantScope")

-- 4. Fly & 5. Noclip
local _movCleanup
do
    local flyEnabled, flySpeed = false, 70
    local bodyVelocity, bodyGyro, flyThread, flyAnchorConn = nil, nil, nil, nil
    local noclipEnabled, noclipConnection = false, nil
    local origCanCollide = {}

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
            if flyEnabled and root and root.Parent and root.Anchored then root.Anchored = false end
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
                    if bodyVelocity then bodyVelocity.Velocity = targetVel end
                    root.AssemblyLinearVelocity = targetVel
                    if bodyGyro and workspace.CurrentCamera then bodyGyro.CFrame = workspace.CurrentCamera.CFrame end
                    if humCurrent:GetState() ~= Enum.HumanoidStateType.Swimming then humCurrent:ChangeState(Enum.HumanoidStateType.Swimming) end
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
            if hum and hum:GetState() == Enum.HumanoidStateType.Swimming then hum:ChangeState(Enum.HumanoidStateType.GettingUp) end
        end
    end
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
                            if origCanCollide[part] == nil then origCanCollide[part] = part.CanCollide end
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
        if noclipConnection then noclipConnection:Disconnect(); noclipConnection = nil end
        for part, wasCollidable in pairs(origCanCollide) do
            if part and part.Parent then part.CanCollide = wasCollidable end
        end
        table.clear(origCanCollide)
    end
    _movCleanup = function() stopFly(); stopNoclip() end

    lp.CharacterAdded:Connect(function()
        if flyEnabled then task.wait(0.5); if flyEnabled then startFly() end end
        if noclipEnabled then task.wait(0.5); if noclipEnabled then startNoclip() end end
    end)

    local FlyBox = MovementTab:CreateGroupbox({ Name = "Fly", Column = 1 }, "MOV_Fly")
    local flyToggle = FlyBox:CreateToggle({ Name = "Enabled", CurrentValue = false, Style = 2, Callback = function(v)
        if v then startFly() else stopFly() end
    end }, "FLY_Enabled")
    FlyBox:CreateKeybind({ Name = "Fly", CurrentKeybind = "None", Mode = "Toggle", LinkedToggle = flyToggle, Callback = function() end }, "FLY_Key")
    FlyBox:CreateDivider()
    FlyBox:CreateSlider({ Name = "Fly Speed", Range = { 1, 50000 }, Increment = 1, CurrentValue = 70, Callback = function(value)
        flySpeed = value
        if flyEnabled and bodyVelocity then
            local char = lp.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and hum.MoveDirection.Magnitude > 0 then bodyVelocity.Velocity = hum.MoveDirection * value end
        end
    end }, "FlySpeedSlider")

    local NoclipBox = MovementTab:CreateGroupbox({ Name = "Noclip", Column = 2 }, "MOV_Noclip")
    local ncToggle = NoclipBox:CreateToggle({ Name = "Enabled", CurrentValue = false, Style = 2, Callback = function(v)
        if v then startNoclip() else stopNoclip() end
    end }, "NC_Enabled")
    NoclipBox:CreateKeybind({ Name = "Noclip", CurrentKeybind = "None", Mode = "Toggle", LinkedToggle = ncToggle, Callback = function() end }, "NC_Key")
end


-- 6. RageBot (ported from NewModpack)
local _rbCleanup = nil
do
    local cloneref = cloneref or function(x) return x end
    local _KETY_Gen = (getgenv()._KETY_GenN or 0) + 1
    getgenv()._KETY_GenN = _KETY_Gen
    getgenv().KETY_IsEnemy = function(plr) return isEnemy(plr, true) end
    getgenv().KETY_ResolveTargetPart = function(char, mode) return resolveTargetPart(char, mode) end

    getgenv().Config = getgenv().Config or {
        Enabled = false,
        AutoAttack = true,
        WeaponSlot = "Primary",
        AutoSwitchSecondary = false,
        TargetPart = "HitboxHead",
        TargetSort = "Distance (Closest)",
        TeamCheck = true,
        FireRate = 0.0005,
        AntiHit = false,
        AntiHitDuration = 0.5,
        AntiHitStayDuration = 0.15,
        Method = "Normal",
        AttachPart = "Head",
        TPOffsets = {
            Primary   = { X = 0, Y = 5, Z = 0 },
            Secondary = { X = 0, Y = 5, Z = 0 },
            Melee     = { X = 0, Y = 5, Z = 0 },
            Knife     = { X = 0, Y = -5, Z = 1 },
        },
        VoidSpamType = "Normal",
        KR_Offset = -0.002,
        KR_VoidTime = 0.3,
        KR_GroundTime = 0.3,
    }
    getgenv().Config.Enabled = false
    getgenv().Config.AntiHit = true
    getgenv().RageBotConfig = getgenv().Config

    local currentTargetPart = nil
    local currentDesyncCF = nil
    local currentTargetPitch, currentTargetYaw, currentTargetRoll = nil, nil, nil
    getgenv()._RageAttackHeld = false
    local origFallenHeight = workspace.FallenPartsDestroyHeight

    local RageTab = CombatSec:CreateTab({ Name = "RageBot", Columns = 2 }, "RageBotTab")
    local RbLeft = RageTab:CreateGroupbox({ Name = "RageBot", Column = 1 }, "RB_Main")
    local RbRight = RageTab:CreateGroupbox({ Name = "Offsets & AntiHit", Column = 2 }, "RB_Off")

    local rbDeps = {}
    local function addRbDep(obj, condFn)
        if obj and obj.Instance then
            rbDeps[#rbDeps + 1] = { inst = obj.Instance, cond = condFn }
        end
        return obj
    end
    local function syncRbDeps()
        local touched = {}
        for _, d in ipairs(rbDeps) do
            if d.inst and d.inst.Parent then
                d.inst.Visible = not not d.cond()
                touched[d.inst.Parent] = true
            end
        end
        task.defer(function()
            for body in pairs(touched) do
                local gb = body and body.Parent
                local bl = body and body:FindFirstChildOfClass("UIListLayout")
                if body and gb and bl then
                    local h = math.floor(bl.AbsoluteContentSize.Y)
                    body.Size = UDim2.new(1, -16, 0, h)
                    gb.Size = UDim2.new(1, -2, 0, h + 42)
                end
            end
        end)
    end

    local rbToggle = RbLeft:CreateToggle({ Name = "Enabled", CurrentValue = false, Style = 2, Callback = function(v)
        getgenv().Config.Enabled = v
        getgenv().RageBotConfig.Enabled = v
        if v then
            pcall(function()
                workspace.FallenPartsDestroyHeight = 0/0
                if workspace.FallenPartsDestroyHeight == workspace.FallenPartsDestroyHeight then
                    workspace.FallenPartsDestroyHeight = -9e9
                end
            end)
        else
            pcall(function()
                if origFallenHeight then workspace.FallenPartsDestroyHeight = origFallenHeight end
            end)
        end
        syncRbDeps()
    end }, "RB_Enabled")
    RbLeft:CreateKeybind({ Name = "RageBot", CurrentKeybind = "None", Mode = "Toggle", LinkedToggle = rbToggle, Callback = function() end }, "RB_Key")
    RbLeft:CreateDivider()

    local rbMethodLbl = addRbDep(RbLeft:CreateLabel({ Name = "Rage Type" }, "RB_MethodLbl"), function() return getgenv().Config.Enabled end)
    rbMethodLbl:AddDropdown({ Options = { "Normal", "KillRagers" }, CurrentOption = { "Normal" }, Callback = function(opt)
        local v = (type(opt) == "table" and opt[1]) or opt or "Normal"
        if v == "Kicia" then v = "Normal" end
        getgenv().Config.Method = v
        getgenv().RageBotConfig.Method = v
        syncRbDeps()
    end }, "RB_Method")

    local rbAutoAtk = addRbDep(RbLeft:CreateToggle({ Name = "Auto Attack", CurrentValue = true, Style = 2, Callback = function(v)
        getgenv().Config.AutoAttack = v; getgenv().RageBotConfig.AutoAttack = v
    end }, "RB_AutoAtk"), function() return getgenv().Config.Enabled end)
    addRbDep(RbLeft:CreateKeybind({ Name = "Auto Attack", CurrentKeybind = "None", Mode = "Toggle", LinkedToggle = rbAutoAtk, Callback = function() end }, "RB_AutoAtkKey"), function() return getgenv().Config.Enabled end)

    addRbDep(RbLeft:CreateCheckbox({ Name = "FFA", CurrentValue = false, Callback = function(v)
        getgenv().Config.TeamCheck = not v; getgenv().RageBotConfig.TeamCheck = not v
    end }, "RB_FFA"), function() return getgenv().Config.Enabled end)

    local rbSlotLbl = addRbDep(RbLeft:CreateLabel({ Name = "Weapon Slot" }, "RB_SlotLbl"), function() return getgenv().Config.Enabled end)
    rbSlotLbl:AddDropdown({ Options = { "Primary", "Secondary", "Melee", "Knife", "EquippedSlot" }, CurrentOption = { "Primary" }, Callback = function(opt)
        local v = (type(opt) == "table" and opt[1]) or opt or "Primary"
        getgenv().Config.WeaponSlot = v; getgenv().RageBotConfig.WeaponSlot = v
        if v ~= "EquippedSlot" then
            pcall(function()
                local fc = FighterController or require(lp.PlayerScripts:WaitForChild("Controllers"):WaitForChild("FighterController"))
                local lf = fc and fc.LocalFighter
                if lf then
                    local slots = { Primary = 1, Secondary = 2, Melee = 3, Knife = 3 }
                    lf:EquipItem(slots[v] or 3)
                end
            end)
        end
        syncRbDeps()
    end }, "RB_Slot")

    addRbDep(RbLeft:CreateToggle({ Name = "Empty -> Secondary", CurrentValue = false, Style = 2, Callback = function(v)
        getgenv().Config.AutoSwitchSecondary = v
        getgenv().RageBotConfig.AutoSwitchSecondary = v
    end }, "RB_AutoSec"), function() return getgenv().Config.Enabled and getgenv().Config.WeaponSlot == "Primary" end)

    getgenv().Config.TargetPart = "HitboxHead"
    getgenv().Config.TargetSort = "Distance (Closest)"
    getgenv().RageBotConfig.TargetPart = "HitboxHead"
    getgenv().RageBotConfig.TargetSort = "Distance (Closest)"

    -- Right Column: Method-specific sliders + AntiHit
    addRbDep(RbRight:CreateSlider({ Name = "KR Offset", Range = { -5, 5 }, Increment = 0.002, CurrentValue = -0.002, Callback = function(v) getgenv().Config.KR_Offset = v end }, "RB_KR_Off"), function() return getgenv().Config.Enabled and getgenv().Config.Method == "KillRagers" end)
    addRbDep(RbRight:CreateSlider({ Name = "KR VoidTime", Range = { 0.05, 5 }, Increment = 0.05, CurrentValue = 0.3, Callback = function(v) getgenv().Config.KR_VoidTime = v end }, "RB_KR_Void"), function() return getgenv().Config.Enabled and getgenv().Config.Method == "KillRagers" end)
    addRbDep(RbRight:CreateSlider({ Name = "KR GroundTime", Range = { 0.05, 5 }, Increment = 0.05, CurrentValue = 0.3, Callback = function(v) getgenv().Config.KR_GroundTime = v end }, "RB_KR_Gnd"), function() return getgenv().Config.Enabled and getgenv().Config.Method == "KillRagers" end)

    local function isNormalSlot(slot)
        return getgenv().Config.Enabled and getgenv().Config.Method == "Normal" and getgenv().Config.WeaponSlot == slot
    end
    for _, slot in ipairs({ "Primary", "Secondary", "Melee" }) do
        addRbDep(RbRight:CreateSlider({ Name = slot .. " TP X", Range = { -10, 10 }, Increment = 0.5, CurrentValue = 0, Callback = function(v) getgenv().Config.TPOffsets[slot].X = v end }, "RB_" .. slot .. "_X"), function() return isNormalSlot(slot) end)
        addRbDep(RbRight:CreateSlider({ Name = slot .. " TP Y", Range = { -10, 10 }, Increment = 0.5, CurrentValue = 5, Callback = function(v) getgenv().Config.TPOffsets[slot].Y = v end }, "RB_" .. slot .. "_Y"), function() return isNormalSlot(slot) end)
        addRbDep(RbRight:CreateSlider({ Name = slot .. " TP Z", Range = { -10, 10 }, Increment = 0.5, CurrentValue = 0, Callback = function(v) getgenv().Config.TPOffsets[slot].Z = v end }, "RB_" .. slot .. "_Z"), function() return isNormalSlot(slot) end)
    end

    RbRight:CreateSlider({ Name = "HideTime", Range = { 0.25, 2.0 }, Increment = 0.05, CurrentValue = 0.5, Callback = function(v) getgenv().Config.AntiHitDuration = v; getgenv().RageBotConfig.AntiHitDuration = v end }, "RB_AH_Hide")
    RbRight:CreateSlider({ Name = "AttackTime", Range = { 0.01, 1.0 }, Increment = 0.02, CurrentValue = 0.15, Callback = function(v) getgenv().Config.AntiHitStayDuration = v; getgenv().RageBotConfig.AntiHitStayDuration = v end }, "RB_AH_Stay")

    syncRbDeps()
    _postLoadHooks[#_postLoadHooks + 1] = syncRbDeps

    _rbCleanup = function()
        getgenv()._KETY_GenN = _KETY_Gen + 1
        getgenv()._ragebotCamHooked = false
        if getgenv().Config then
            getgenv().Config.Enabled = false
            getgenv().Config.AntiHit = false
        end
        pcall(function()
            if origFallenHeight then workspace.FallenPartsDestroyHeight = origFallenHeight end
        end)
    end


    task.spawn(function()
        local repS = cloneref(game:GetService("ReplicatedStorage"))
        local plrs = cloneref(game:GetService("Players"))
        local runS = cloneref(game:GetService("RunService"))
        local ws = cloneref(game:GetService("Workspace"))
        local uis = cloneref(game:GetService("UserInputService"))
        local lplr = plrs.LocalPlayer

        local util = nil
        local enum = nil
        pcall(function() util = require(repS.Modules.Utility) end)
        pcall(function() enum = require(repS.Modules.EnumLibrary) end)

        local FighterController = nil
        local SpectateController = nil
        local MechanicsController = nil
        local KnifeModule = nil

        task.spawn(function()
            pcall(function()
                local ps = lplr:WaitForChild("PlayerScripts", 5)
                if ps then
                    local controllers = ps:WaitForChild("Controllers", 5)
                    if controllers then
                        local fc = controllers:WaitForChild("FighterController", 5)
                        if fc then FighterController = require(fc) end
                        local sc = controllers:WaitForChild("SpectateController", 5)
                        if sc then SpectateController = require(sc) end
                        local mc = controllers:WaitForChild("MechanicsController", 5)
                        if mc then MechanicsController = require(mc) end
                    end
                    local modules = ps:WaitForChild("Modules", 5)
                    local items = modules and modules:WaitForChild("Items", 5)
                    local km = items and items:WaitForChild("Knife", 5)
                    if km then KnifeModule = require(km) end
                end
            end)
        end)

        local slots = {
            Primary = 1,
            Secondary = 2,
            Melee = 3,
            Knife = 3
        }

        local _effectiveSlot = "Primary"
        local _usingAutoSec = false

        local function detectEquippedSlotName(lf)
            if not lf then return "Primary" end
            local eq = lf.EquippedItem
            if not eq then return "Primary" end
            local slotNum = nil
            pcall(function()
                if type(lf.Items) == "table" then
                    for idx, it in pairs(lf.Items) do
                        if it == eq then slotNum = tonumber(idx); break end
                    end
                end
                if not slotNum and type(eq.Get) == "function" then
                    slotNum = tonumber(eq:Get("Slot"))
                end
            end)
            local itemName = ""
            pcall(function() itemName = tostring(rawget(eq, "Name") or eq.Name or "") end)
            if slotNum == 1 then return "Primary"
            elseif slotNum == 2 then return "Secondary"
            elseif slotNum == 3 then
                if string.find(string.lower(itemName), "knife") then return "Knife" end
                return "Melee"
            end
            if string.find(string.lower(itemName), "knife") then return "Knife" end
            return "Primary"
        end

        local function isPrimaryEmpty(lf)
            if not (lf and type(lf.Items) == "table") then return false end
            local pri = lf.Items[1]
            if not pri then return false end
            local empty = false
            pcall(function()
                local ammo = pri:Get("Ammo")
                if type(ammo) == "number" and ammo <= 0 then
                    empty = true
                end
            end)
            return empty
        end

        local function resolveActiveSlot(lf)
            local mode = getgenv().Config.WeaponSlot or "Primary"
            if mode == "EquippedSlot" then
                _usingAutoSec = false
                _effectiveSlot = detectEquippedSlotName(lf)
                return _effectiveSlot
            end
            if mode == "Primary" and getgenv().Config.AutoSwitchSecondary and lf then
                if isPrimaryEmpty(lf) then
                    _usingAutoSec = true
                    _effectiveSlot = "Secondary"
                    if lf.EquippedItem ~= (lf.Items and lf.Items[2]) then
                        pcall(function() lf:EquipItem(2) end)
                    end
                    return "Secondary"
                elseif _usingAutoSec then
                    _usingAutoSec = false
                    _effectiveSlot = "Primary"
                    pcall(function() lf:EquipItem(1) end)
                    return "Primary"
                end
            else
                _usingAutoSec = false
            end
            _effectiveSlot = mode
            return mode
        end

        local function getSlotNumber()
            if _usingAutoSec then return 2 end
            return slots[getgenv().Config.WeaponSlot] or 3
        end

        local camRemote = nil
        task.spawn(function()
            pcall(function()
                local remotes = repS:WaitForChild("Remotes", 5)
                local replication = remotes and remotes:WaitForChild("Replication", 5)
                local fighter = replication and replication:WaitForChild("Fighter", 5)
                camRemote = fighter and fighter:WaitForChild("UpdateCameraRotation", 5)
            end)
        end)

        if util and not getgenv()._ragebotUtilHooked then
            getgenv()._ragebotUtilHooked = true
            local oldEncode = util.EncodeCameraRotation
            util.EncodeCameraRotation = function(self, rot)
                if getgenv().Config and getgenv().Config.Enabled and _effectiveSlot == "Knife" and currentTargetYaw and typeof(rot) == "Vector2" then
                    rot = Vector2.new(currentTargetPitch or 0, currentTargetYaw)
                end
                return oldEncode(self, rot)
            end
        end

        if not getgenv()._ragebotCamHooked and getgenv().KETY_HookNamecall then
            getgenv()._ragebotCamHooked = true
            getgenv().KETY_HookNamecall({"FireServer"}, function(oldNamecall)
                return function(self, ...)
                    local cfg = getgenv().Config
                    local knifeMode = cfg and cfg.Enabled and _effectiveSlot == "Knife" and currentTargetYaw
                    if not kiciaActive and not knifeMode then
                        return oldNamecall(self, ...)
                    end
                    if checkcaller() then return oldNamecall(self, ...) end
                    if knifeMode and camRemote and self == camRemote then
                        local encoded = util and util:EncodeCameraRotation(Vector2.new(currentTargetPitch or 0, currentTargetYaw))
                        if encoded then
                            return oldNamecall(self, encoded, nil)
                        end
                    end
                    local sname = self.Name
                    if sname == "UpdateState" and kiciaActive and enum and (...) == enum:ToEnum("IsCrouching") then return oldNamecall(self, (...), true) end
                    if sname == "UpdateCameraRotation" and knifeMode then
                        local encoded = util and util:EncodeCameraRotation(Vector2.new(currentTargetPitch or 0, currentTargetYaw))
                        if encoded then
                            return oldNamecall(self, encoded, nil)
                        end
                    end
                    return oldNamecall(self, ...)
                end
            end)
        end

        local shot_offset_cf = nil
        if util then
            pcall(function()
                shot_offset_cf = util:EncodeCFrame(CFrame.new(0.43, 0.25, 0.42))
            end)
        end

        local function BuildShotPayload(origin, target, part)
            local aim_cf = util:EncodeCFrame(CFrame.new(origin, target))
            if getgenv().Config and _effectiveSlot == "Knife" and currentTargetYaw and aim_cf then aim_cf[utf8.char(4)] = currentTargetYaw; aim_cf[utf8.char(5)] = currentTargetRoll or 0 end
            return {
                [utf8.char(0)] = aim_cf,
                [utf8.char(1)] = aim_cf,
                [utf8.char(2)] = part,
                [utf8.char(3)] = shot_offset_cf,
            }
        end

        if KnifeModule and not getgenv().KnifeHooked_RageBot then
            getgenv().KnifeHooked_RageBot = true
            local old_knife = KnifeModule.StartAiming
            KnifeModule.StartAiming = function(self, ...)
                if _effectiveSlot == "Knife" and currentTargetPart and currentDesyncCF then
                    local results = {old_knife(self, ...)}
                    if results[1] == true and results[2] == "StartAiming" then
                        results[3] = BuildShotPayload(currentDesyncCF.Position, currentTargetPart.Position, currentTargetPart)
                        return unpack(results)
                    end
                    return unpack(results)
                end
                return old_knife(self, ...)
            end
        end

        task.spawn(function()
            while getgenv()._KETY_GenN == _KETY_Gen do
                task.wait(0.35)
                if not getgenv().Config.Enabled then continue end
                local mode = getgenv().Config.WeaponSlot
                if mode == "EquippedSlot" then continue end
                local localFighter = FighterController and FighterController.LocalFighter
                if localFighter then
                    resolveActiveSlot(localFighter)
                    pcall(function()
                        localFighter:EquipItem(getSlotNumber())
                    end)
                end
            end
        end)

        -- ========== KICIA (NoDelaySnap.lua の TP ロジック) ==========
        local getthreadidentity_ = getthreadidentity or getidentity
        local setthreadidentity_ = setthreadidentity or setidentity
        local sethiddenproperty_ = sethiddenproperty or set_hidden_property
        local setsimulationradius_ = setsimulationradius or set_simulation_radius
        local KiciaInstanceHandle = getgenv().InstanceHandle or { new = function(x) return x end }
        local kiciaActive = false
        local kiciaLastPart = nil

        local function kiciaSetRepRoot(part, target)
            if not part or not sethiddenproperty_ then return false end
            local oldIdentity = getthreadidentity_ and getthreadidentity_()
            if setthreadidentity_ then pcall(setthreadidentity_, 8) end
            local handle = nil
            if target then
                local hok, h = pcall(KiciaInstanceHandle.new, target)
                handle = hok and h or target
            end
            local ok, res = pcall(sethiddenproperty_, part, "PhysicsRepRootRef", handle)
            if setthreadidentity_ then
                local restId = (type(oldIdentity) == "number" and oldIdentity >= 7) and oldIdentity or 8
                pcall(setthreadidentity_, restId)
            end
            return ok, res
        end

        local function kiciaReset(myRoot)
            if not kiciaActive then return end
            kiciaActive = false
            kiciaLastPart = nil
            if myRoot then kiciaSetRepRoot(myRoot, myRoot) end
            pcall(function() if enum then repS.Remotes.Replication.Fighter.UpdateState:FireServer(enum:ToEnum("IsCrouching"), MechanicsController and MechanicsController.IsCrouching or false) end end)
        end

        local KICIA_PART_NAMES = {
            ["Head"] = { "Head" },
            ["HumanoidRootPart"] = { "HumanoidRootPart" },
            ["UpperTorso"] = { "UpperTorso", "Torso" },
            ["LowerTorso"] = { "LowerTorso", "Torso" },
            ["Left Arm"] = { "LeftUpperArm", "Left Arm" },
            ["Right Arm"] = { "RightUpperArm", "Right Arm" },
            ["Left Leg"] = { "LeftUpperLeg", "Left Leg" },
            ["Right Leg"] = { "RightUpperLeg", "Right Leg" },
            ["HitboxHead"] = { "HitboxHead", "Head" },
            ["HitboxBody"] = { "HitboxBody", "HumanoidRootPart" },
        }
        local function resolveKiciaAttachPart(pChar)
            if not pChar then return nil end
            local mode = getgenv().Config and getgenv().Config.AttachPart or "Head"
            local names = KICIA_PART_NAMES[mode] or { mode }
            for _, n in ipairs(names) do
                local p = pChar:FindFirstChild(n)
                if p and p:IsA("BasePart") then return p end
            end
            return pChar:FindFirstChild("HumanoidRootPart")
        end

        local lastFire = 0
        local lastTarget = nil
        local tpStartTime = 0
        local antiHitStart = 0
        local antiHitUntil = 0
        local DeflectingPlayers = getgenv().DeflectingPlayers or {}
        local function isPlayerParrying(player)
            if not player then return false end
            local endTime = DeflectingPlayers[player]
            return endTime and tick() < endTime
        end

        local function isEnemy(player)
            if player == lplr then return false end
            local tc = getgenv().Config and getgenv().Config.TeamCheck
            if tc == false then return true end
            return getgenv().KETY_IsEnemy(player)
        end

        local function resolveRageTargetPart(pChar)
            if not pChar then return nil end
            local mode = getgenv().Config and getgenv().Config.TargetPart or "HitboxHead"
            return getgenv().KETY_ResolveTargetPart(pChar, mode)
        end

        local function getClosestTarget()
            local char = lplr.Character
            if not char then return nil, nil, nil end
            local myRoot = char:FindFirstChild("HumanoidRootPart")
            if not myRoot then return nil, nil, nil end

            local mousePos = Vector2.new(0, 0)
            local uisOk, uis = pcall(function() return game:GetService("UserInputService") end)
            if uisOk and uis and uis.GetMouseLocation then
                pcall(function() mousePos = uis:GetMouseLocation() end)
            end
            local curCam = ws.CurrentCamera

            local tc = getgenv().Config and getgenv().Config.TeamCheck
            local candidates = {}
            for _, player in plrs:GetPlayers() do
                if not isEnemy(player) then continue end
                local pChar = player.Character
                if not pChar then continue end
                local pRoot = pChar:FindFirstChild("HumanoidRootPart")
                local pHum = pChar:FindFirstChildWhichIsA("Humanoid")
                if not (pRoot and pHum and pHum.Health > 0) then continue end

                if tc == false then
                    local isInvincible = false
                    pcall(function()
                        if FighterController and type(FighterController.GetFighter) == "function" then
                            local fighter = FighterController:GetFighter(player)
                            if fighter and fighter.Entity then
                                isInvincible = fighter.Entity:Get("IsInvincible") == true
                            end
                        end
                    end)
                    if isInvincible then continue end
                end

                local pTargetPart = resolveRageTargetPart(pChar)
                if not pTargetPart then continue end

                local dist = (myRoot.Position - pRoot.Position).Magnitude
                local maxDist = (tc == false) and 300 or math.huge
                if dist > maxDist then continue end

                local mouseDist = 999999
                if curCam then
                    local pScr, pOn = curCam:WorldToViewportPoint(pTargetPart.Position)
                    if pOn and pScr.Z > 0 then
                        mouseDist = (Vector2.new(pScr.X, pScr.Y) - mousePos).Magnitude
                    else
                        mouseDist = (Vector2.new(pScr.X, pScr.Y) - mousePos).Magnitude + 2000
                    end
                end

                table.insert(candidates, {
                    player = player,
                    root = pRoot,
                    targetPart = pTargetPart,
                    worldDist = dist,
                    health = pHum.Health,
                    mouseDist = mouseDist,
                })
            end

            if #candidates == 0 then return nil, nil, nil end

            local sortMethod = getgenv().Config and getgenv().Config.TargetSort or "Distance (Closest)"
            table.sort(candidates, function(a, b)
                if sortMethod == "Distance (Closest)" then
                    return a.worldDist < b.worldDist
                elseif sortMethod == "Distance (Farthest)" then
                    return a.worldDist > b.worldDist
                elseif sortMethod == "Health (Lowest)" then
                    return a.health < b.health
                elseif sortMethod == "Health (Highest)" then
                    return a.health > b.health
                elseif sortMethod == "Mouse (Closest)" then
                    return a.mouseDist < b.mouseDist
                elseif sortMethod == "Mouse (Farthest)" then
                    return a.mouseDist > b.mouseDist
                else
                    return a.worldDist < b.worldDist
                end
            end)

            local chosen = candidates[1]
            return chosen.player, chosen.root, chosen.targetPart
        end

        -- ========== KillRagers VoidSpam ==========
        local kr = { active = false, inVoid = true, phaseStart = 0, lastWarp = 0, frozen = nil, angle = 0, cx = 0, cz = 0, cache = nil }
        local krRng = Random.new()
        local krRadius, krSpeed = 80, 20

        local function krComputeVoidPos()
            local map = ws:FindFirstChild("Map")
            local folder = map and map:FindFirstChild("Barriers")
            local barriers = {}
            if folder then
                for _, part in ipairs(folder:GetChildren()) do
                    if part:IsA("BasePart") then table.insert(barriers, part) end
                end
            end
            if #barriers == 0 then return nil end
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Include
            params.FilterDescendantsInstances = barriers
            local spawns = ws:FindFirstChild("Spawns")
            if not spawns then return nil end
            for _, obj in ipairs(spawns:GetDescendants()) do
                local origin
                if obj:IsA("Model") then
                    local pv = obj:FindFirstChild("Position")
                    if pv and pv:IsA("Vector3Value") then origin = pv.Value end
                elseif obj:IsA("BasePart") then
                    origin = obj.Position
                end
                if origin then
                    local ok, res = pcall(ws.Raycast, ws, origin + Vector3.new(0, 2, 0), Vector3.new(0, -500, 0), params)
                    if ok and res and res.Position.Y < 0 then return res.Position end
                end
            end
            return nil
        end

        local function krTranslocateCF(root)
            if not kr.cache then kr.cache = krComputeVoidPos() end
            local off = getgenv().Config.KR_Offset or -0.002
            if kr.cache then
                return CFrame.new(kr.cache.X, kr.cache.Y + off, kr.cache.Z)
            end
            for _, part in ipairs(game:GetService("CollectionService"):GetTagged("OutOfBoundsPart")) do
                if part:GetAttribute("KillDelay") == 0 then
                    return part.CFrame * CFrame.new(0, -part.Size.Y / 2 + off, 0)
                end
            end
            return CFrame.new(root.Position.X, -100 + off, root.Position.Z)
        end

        local function krStep(root)
            local cfg = getgenv().Config
            local now = tick()
            if not kr.active then
                kr.active = true
                kr.inVoid = true
                kr.phaseStart = now
                kr.lastWarp = 0
                kr.frozen = nil
            end
            local elapsed = now - kr.phaseStart
            local cf
            if kr.inVoid then
                if kr.lastWarp == 0 then
                    cf = krTranslocateCF(root)
                    kr.frozen = cf
                    kr.cx, kr.cz, kr.angle = cf.Position.X, cf.Position.Z, 0
                    kr.lastWarp = 1
                elseif kr.frozen then
                    kr.angle = kr.angle + krSpeed / 60
                    cf = CFrame.new(kr.cx + math.cos(kr.angle) * krRadius, kr.frozen.Position.Y, kr.cz + math.sin(kr.angle) * krRadius)
                end
                if elapsed >= (cfg.KR_VoidTime or 0.3) then
                    kr.inVoid = false
                    kr.phaseStart = now
                    kr.lastWarp = 0
                    kr.frozen = nil
                end
            else
                local ang = krRng:NextNumber(0, math.pi * 2)
                local p = root.Position
                cf = CFrame.new(p.X + math.cos(ang) * 900000000, p.Y, p.Z + math.sin(ang) * 900000000)
                if elapsed >= (cfg.KR_GroundTime or 0.3) then
                    kr.inVoid = true
                    kr.phaseStart = now
                    kr.lastWarp = 0
                end
            end
            return cf
        end

        runS.Heartbeat:Connect(function()
            if not getgenv().Config.Enabled then
                if kiciaActive then
                    kiciaReset(lplr.Character and lplr.Character:FindFirstChild("HumanoidRootPart"))
                end
                return
            end
            pcall(function()
                if workspace.FallenPartsDestroyHeight == workspace.FallenPartsDestroyHeight and workspace.FallenPartsDestroyHeight > -100000 then
                    workspace.FallenPartsDestroyHeight = 0/0
                    if workspace.FallenPartsDestroyHeight == workspace.FallenPartsDestroyHeight then
                        workspace.FallenPartsDestroyHeight = -9e9
                    end
                end
            end)
            local myRoot = lplr.Character and lplr.Character:FindFirstChild("HumanoidRootPart")
            if not myRoot then return end

            local isKicia = (getgenv().Config.Method == "Kicia")
            if (not isKicia) and kiciaActive then kiciaReset(myRoot) end

            local tc = getgenv().Config and getgenv().Config.TeamCheck
            if tc ~= false then
                local myTeam = lplr:GetAttribute("TeamID")
                if not myTeam and SpectateController then
                    local duel = SpectateController.CurrentDuelSubject
                    local localDueler = duel and duel:GetDueler(lplr)
                    myTeam = localDueler and localDueler:Get("TeamID") or nil
                end
                if not myTeam then
                    currentTargetPitch, currentTargetYaw, currentTargetRoll = nil, nil, nil
                    kiciaReset(myRoot)
                    return
                end
            end

            local item = nil
            local isReloading = false
            local activeSlot = getgenv().Config.WeaponSlot or "Primary"
            if FighterController and FighterController.LocalFighter then
                activeSlot = resolveActiveSlot(FighterController.LocalFighter)
                item = FighterController.LocalFighter.EquippedItem
                if item then
                    pcall(function()
                        local ammo = item:Get("Ammo")
                        local reloadCD = item._reload_cooldown or 0
                        local isMeleeOrKnife = (activeSlot == "Melee" or activeSlot == "Knife")
                        if not isMeleeOrKnife then
                            isReloading = (tick() < reloadCD)
                                or (type(ammo) == "number" and ammo <= 0)
                        end
                    end)
                end
            end

            local targetPlayer, targetRoot, targetPart = getClosestTarget()

            local myFF = false
            local targetFF = false
            pcall(function()
                local lf = FighterController and FighterController.LocalFighter
                if lf and lf.Entity then
                    myFF = lf.Entity:Get("IsInvincible") == true
                end
            end)
            if targetPlayer then
                pcall(function()
                    local fighter = FighterController:GetFighter(targetPlayer)
                    if fighter and fighter.Entity then
                        targetFF = fighter.Entity:Get("IsInvincible") == true
                    end
                end)
            end

            local now = tick()
            local isEscaping = getgenv().Config and getgenv().Config.AntiHit and (now >= antiHitStart and now < antiHitUntil)
            local isAntiHitDelay = getgenv().Config and getgenv().Config.AntiHit and (now < antiHitStart)

            local autoAttack = (getgenv().Config and getgenv().Config.AutoAttack ~= false)
            local isManualClick = false
            pcall(function()
                if uis then
                    isManualClick = uis:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
                end
            end)
            local isAttackButtonHeld = (getgenv()._RageAttackHeld == true)
            local canAttack = autoAttack or isAttackButtonHeld or isManualClick

            local canTarget = getgenv().Config.Enabled
                and canAttack
                and (not isEscaping)
                and (not isReloading)
                and (not myFF)
                and (tc == false or not targetFF)
                and targetPlayer ~= nil
                and targetRoot ~= nil
                and targetPart ~= nil
                and (not isPlayerParrying(targetPlayer))
                and item ~= nil

            local desyncCF
            local kiciaTarget = nil
            if canTarget then

                local baseCFrame = targetRoot.CFrame
                local p, y, r = baseCFrame:ToOrientation()
                currentTargetPitch, currentTargetYaw, currentTargetRoll = p, y, r


                local curSlot = activeSlot or "Primary"
                if isKicia then
                    -- Kicia: 接着パーツへ NoDelaySnap 方式でスナップ（オフセット無し）
                    local kiciaPart = resolveKiciaAttachPart(targetPlayer.Character)
                    if kiciaPart then
                        local attachPos = kiciaPart.Position + Vector3.new(0, -0.7, 0.05)
                        if curSlot == "Knife" then
                            desyncCF = CFrame.new(attachPos) * (baseCFrame - baseCFrame.Position)
                        elseif (attachPos - targetPart.Position).Magnitude > 0.001 then
                            desyncCF = CFrame.lookAt(attachPos, targetPart.Position)
                        else
                            desyncCF = kiciaPart.CFrame
                        end
                        kiciaTarget = kiciaPart
                    end
                end
                if not desyncCF then
                local ox, oy, oz
                if curSlot == "Knife" then
                    ox = 0
                    oy = 5
                    oz = 0
                else
                    local offsets = (getgenv().Config.TPOffsets and getgenv().Config.TPOffsets[curSlot])
                    ox = (offsets and offsets.X) or 0
                    oy = (offsets and offsets.Y) or 5
                    oz = (offsets and offsets.Z) or 0
                end

                local desyncPos = (baseCFrame * CFrame.new(ox, oy, oz)).Position
                if curSlot == "Knife" then
                    local lookTarget = Vector3.new(targetPart.Position.X, desyncPos.Y, targetPart.Position.Z)
                    if (desyncPos - lookTarget).Magnitude > 0.001 then
                        desyncCF = CFrame.new(desyncPos) * (baseCFrame - baseCFrame.Position)
                    else
                        desyncCF = CFrame.new(desyncPos) * (baseCFrame - baseCFrame.Position)
                    end
                else
                    if (desyncPos - targetPart.Position).Magnitude > 0.001 then
                        desyncCF = CFrame.lookAt(desyncPos, targetPart.Position)
                    else
                        desyncCF = CFrame.new(desyncPos) * (baseCFrame - baseCFrame.Position)
                    end
                end
                end
            else
                currentTargetPitch, currentTargetYaw, currentTargetRoll = nil, nil, nil
                kiciaReset(myRoot)
                if getgenv().Config.Method == "KillRagers" then
                    desyncCF = krStep(myRoot) or myRoot.CFrame
                elseif tc == false then
                    desyncCF = myRoot.CFrame + Vector3.new(0, 900000000, 0)
                else
                    local randomDir = Vector3.new(
                        math.random(-100, 100),
                        math.random(-100, 100),
                        math.random(-100, 100)
                    ).Unit
                    local cam = ws.CurrentCamera
                    local camPos = cam and cam.CFrame.Position or Vector3.new(0, 0, 0)
                    desyncCF = CFrame.new(camPos + randomDir * 7000000000000)
                end
            end
            if canTarget or getgenv().Config.Method ~= "KillRagers" then kr.active = false end

            local ffaOn = getgenv().FFA and getgenv().FFA.Want()
            local ffaPickup = ffaOn and (tc == false) or false
            if ffaOn then getgenv().FFA.Touch() end

            local oldCF     = myRoot.CFrame
            local oldVel    = myRoot.Velocity
            local oldRotVel = myRoot.RotVelocity
            myRoot.CFrame = desyncCF
            if ffaPickup then getgenv().FFA.Move(desyncCF.Position) end
            if kiciaTarget then
                -- NoDelaySnap 方式: 物理レプリケーションルートを接着パーツに差し替え
                if setsimulationradius_ then pcall(setsimulationradius_, math.huge, math.huge) end
                local myChar = lplr.Character
                if myChar then
                    for _, p in ipairs(myChar:GetDescendants()) do
                        if p:IsA("BasePart") then p.CanCollide = false end
                    end
                end
                local tChar = kiciaTarget.Parent
                if tChar then
                    for _, p in ipairs(tChar:GetDescendants()) do
                        if p:IsA("BasePart") then p.CanCollide = false end
                    end
                end
                if kiciaLastPart ~= kiciaTarget then
                    kiciaLastPart = kiciaTarget
                    myRoot.AssemblyLinearVelocity = Vector3.zero
                    myRoot.AssemblyAngularVelocity = Vector3.zero
                    myRoot.Anchored = true
                    kiciaSetRepRoot(myRoot, kiciaTarget)
                    myRoot.Anchored = false
                end
                if not kiciaActive then
                    kiciaActive = true
                    pcall(function() if enum then repS.Remotes.Replication.Fighter.UpdateState:FireServer(enum:ToEnum("IsCrouching"), true) end end)
                end
                kiciaSetRepRoot(myRoot, kiciaTarget)
                local kVel = kiciaTarget.AssemblyLinearVelocity
                myRoot.AssemblyLinearVelocity = kVel
                myRoot.AssemblyAngularVelocity = kiciaTarget.AssemblyAngularVelocity
                pcall(function() myRoot.Velocity = kVel end)
            elseif kiciaActive then
                kiciaReset(myRoot)
            end
            currentDesyncCF = desyncCF
            pcall(function() runS:UnbindFromRenderStep("__restore") end)
            runS:BindToRenderStep("__restore", 101, function()
                _fixId()
                if myRoot then
                    myRoot.CFrame    = oldCF
                    myRoot.Velocity  = oldVel
                    myRoot.RotVelocity = oldRotVel
                end
                pcall(function() runS:UnbindFromRenderStep("__restore") end)
            end)

            if (not canTarget) or isAntiHitDelay then
                lastTarget = nil
                tpStartTime = 0
                if MechanicsController and activeSlot == "Knife" then
                    pcall(function()
                        MechanicsController:EquippedItemInput("FinishAiming")
                    end)
                end
                return
            end

            currentTargetPart = targetPart
            currentDesyncCF = desyncCF

            if lastTarget ~= targetPlayer or tpStartTime == 0 then
                lastTarget = targetPlayer
                tpStartTime = tick()
            end

            local isKnife = (activeSlot == "Knife")
            local minTpDelay = isKnife and 0 or ((autoAttack and 0.15) or 0.05)
            if tick() - tpStartTime < minTpDelay then return end

            if not canAttack then
                if isKnife and MechanicsController then
                    pcall(function()
                        MechanicsController:EquippedItemInput("FinishAiming")
                    end)
                end
                return
            end

            if tick() - lastFire < getgenv().Config.FireRate then return end
            lastFire = tick()

            if isKnife and MechanicsController then
                pcall(function()
                    MechanicsController:EquippedItemInput("StartAiming")
                end)
            end

            local originPos = desyncCF.Position
            local targetPos = targetPart.Position
            local aimCF    = (isKnife and currentTargetYaw) and (CFrame.new(originPos) * CFrame.fromOrientation(currentTargetPitch or 0, currentTargetYaw, currentTargetRoll or 0)) or CFrame.lookAt(originPos, targetPos)
            local randomOffset = Vector3.new(
                (math.random() - 0.5) * 0.1,
                (math.random() - 0.5) * 0.1,
                (math.random() - 0.5) * 0.1
            )
            local aimedPos = targetPos + randomOffset
            local objSpaceHeadOffset = targetPart.CFrame:ToObjectSpace(CFrame.new(aimedPos))
            local cameradata = {}
            cameradata[utf8.char(1)] = {
                [utf8.char(0)] = util:EncodeCFrame(aimCF),
                [utf8.char(1)] = util:EncodeCFrame(aimCF),
                [utf8.char(2)] = targetPart,
                [utf8.char(3)] = util:EncodeCFrame(objSpaceHeadOffset)
            }
            if isKnife and camRemote and currentTargetYaw then
                pcall(function()
                    local enc = util:EncodeCameraRotation(Vector2.new(currentTargetPitch or 0, currentTargetYaw))
                    camRemote:FireServer(enc, nil)
                end)
            end

            -- AntiHit: FireServer の前にタイマーをセット（撃つ前にTP予約）
            if getgenv().Config and getgenv().Config.AntiHit then
                local now = tick()
                local stayDur = getgenv().Config.AntiHitStayDuration or 0.15
                antiHitStart = now + stayDur
                antiHitUntil = antiHitStart + (getgenv().Config.AntiHitDuration or 0.5)
            end

            repS.Remotes.Replication.Fighter.UseItem:FireServer(
                item:Get("ObjectID"),
                enum:ToEnum(isKnife and "StartAiming" or "StartShooting"),
                cameradata,
                nil
            )
        end)
    end)


end

-- ========== ESP LOGIC (NewModpack) ==========
-- DeflectingPlayers shared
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
                local origin = UserInputService:GetMouseLocation()
                drawEspLine(cache.Tracer, origin, botPos, espSettings.TracerColor)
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
            local origin = UserInputService:GetMouseLocation()
            drawEspLine(c.Tracer, origin, botPos, teamEspSettings.TracerColor)
        else
            c.Tracer.Visible = false
        end
    end
end)


-- ==================== VISUALS ====================

-- 1. ESP & External 3D Rotating ESP Preview (Lower-right of Main Window, ESP tab only)
local _updateEspPreview = function() end
local _espPreviewFrame = nil
local _espPreviewConns = {}
local _espTabPage = nil
do
    local guiHost = Starlight and Starlight.Instance
    local mainHost = (Window and Window.Instance) or (Starlight and Starlight.Window and Starlight.Window.Instance)
    if (guiHost or mainHost) and not UserInputService.TouchEnabled then
        local pvWrap = Instance.new("Frame")
        pvWrap.Name = "ESP_PreviewWrap"
        pvWrap.BackgroundTransparency = 1
        pvWrap.BorderSizePixel = 0
        pvWrap.Size = UDim2.fromOffset(210, 320)
        pvWrap.Visible = false
        pvWrap.ZIndex = 64
        pvWrap.Parent = guiHost or mainHost
        _espPreviewFrame = pvWrap

        local pv = Instance.new("Frame")
        pv.Name = "ESP_PreviewPanel"
        pv.BackgroundColor3 = Color3.fromRGB(23, 25, 29)
        pv.BorderSizePixel = 0
        if not (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) then
            pcall(function()
                local pvSh = Instance.new("UIShadow")
                pvSh.Name = "UIShadow"
                pvSh.Color = Color3.fromRGB(0, 0, 0)
                pvSh.Transparency = 0.4
                pvSh.BlurRadius = UDim.new(0, 22)
                pvSh.Offset = UDim2.new(0, 0, 0, 6)
                pcall(function() pvSh.ShowBehindParent = false end)
                pvSh.Parent = pv
            end)
        end
        pv.Size = UDim2.fromScale(1, 1)
        pv.ClipsDescendants = true
        pv.ZIndex = 65
        pv.Parent = pvWrap

        local pvCorner = Instance.new("UICorner")
        pvCorner.CornerRadius = UDim.new(0, 11)
        pvCorner.Parent = pv
        local pvStroke = Instance.new("UIStroke")
        pvStroke.Color = Color3.fromRGB(64, 70, 84)
        pvStroke.Transparency = 0.48
        pvStroke.Thickness = 1
        pvStroke.Parent = pv

        local function syncPreviewPos()
            if not (pvWrap and pvWrap.Parent and mainHost and mainHost.Parent) then return end
            if guiHost then
                local cam = workspace.CurrentCamera
                local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
                local targetX = mainHost.AbsolutePosition.X + mainHost.AbsoluteSize.X + 10
                if targetX + 210 > vp.X - 6 then
                    targetX = math.max(6, mainHost.AbsolutePosition.X - 220)
                end
                local targetY = math.clamp(mainHost.AbsolutePosition.Y + math.max(0, mainHost.AbsoluteSize.Y - 340), 6, math.max(6, vp.Y - 326))
                pvWrap.Position = UDim2.fromOffset(targetX, targetY)
            else
                pvWrap.Position = UDim2.new(1, 10, 1, -340)
            end
        end
        if mainHost then
            _espPreviewConns[#_espPreviewConns + 1] = mainHost:GetPropertyChangedSignal("AbsolutePosition"):Connect(syncPreviewPos)
            _espPreviewConns[#_espPreviewConns + 1] = mainHost:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncPreviewPos)
            _espPreviewConns[#_espPreviewConns + 1] = mainHost:GetPropertyChangedSignal("Visible"):Connect(function()
                if not mainHost.Visible then
                    pvWrap.Visible = false
                else
                    _updateEspPreview()
                end
            end)
            task.defer(syncPreviewPos)
        end

        local hdr = Instance.new("Frame")
        hdr.BackgroundColor3 = Color3.fromRGB(27, 29, 33)
        hdr.BorderSizePixel = 0
        hdr.Size = UDim2.new(1, 0, 0, 30)
        hdr.ZIndex = 21
        hdr.Parent = pv
        local hdrCorner = Instance.new("UICorner")
        hdrCorner.CornerRadius = UDim.new(0, 12)
        hdrCorner.Parent = hdr
        local hdrTitle = Instance.new("TextLabel")
        hdrTitle.BackgroundTransparency = 1
        hdrTitle.Size = UDim2.fromScale(1, 1)
        hdrTitle.Font = Enum.Font.GothamBold
        hdrTitle.TextSize = 11
        hdrTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
        hdrTitle.Text = "ESP PREVIEW (3D)"
        hdrTitle.ZIndex = 22
        hdrTitle.Parent = hdr

        local stage = Instance.new("Frame")
        stage.BackgroundTransparency = 1
        stage.Position = UDim2.fromOffset(0, 32)
        stage.Size = UDim2.new(1, 0, 1, -34)
        stage.ZIndex = 21
        stage.Parent = pv

        -- 3D ViewportFrame Model (exact fit inside ESP box, camera-orbit rotation)
        local vpFrame = Instance.new("ViewportFrame")
        vpFrame.Name = "ModelViewport"
        vpFrame.BackgroundTransparency = 1
        vpFrame.Position = UDim2.fromOffset(35, 44)
        vpFrame.Size = UDim2.fromOffset(140, 176)
        vpFrame.Ambient = Color3.fromRGB(165, 170, 185)
        vpFrame.LightColor = Color3.fromRGB(245, 248, 255)
        vpFrame.LightDirection = Vector3.new(-1, -1, -1)
        vpFrame.ZIndex = 23
        vpFrame.Parent = stage

        local worldMdl = Instance.new("WorldModel")
        worldMdl.Parent = vpFrame

        local vpCam = Instance.new("Camera")
        vpCam.FieldOfView = 35
        vpCam.CFrame = CFrame.lookAt(Vector3.new(0, 0.2, 10.5), Vector3.new(0, 0, 0))
        vpCam.Parent = vpFrame
        vpFrame.CurrentCamera = vpCam

        local pvModel = nil
        local pvCenter = Vector3.new(0, 0, 0)
        local pvCamDist = 10.5
        local pvAngle = 0

        local function buildFallback3D()
            local m = Instance.new("Model")
            local function addP(name, sz, pos, col)
                local p = Instance.new("Part")
                p.Name = name
                p.Size = sz
                p.CFrame = CFrame.new(pos)
                p.Anchored = true
                p.Material = Enum.Material.SmoothPlastic
                p.Color = col or Color3.fromRGB(120, 130, 155)
                p.Parent = m
                return p
            end
            local torso = addP("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), Color3.fromRGB(85, 95, 120))
            addP("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 4.6, 0), Color3.fromRGB(215, 190, 170))
            addP("Left Arm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 3, 0), Color3.fromRGB(100, 110, 135))
            addP("Right Arm", Vector3.new(1, 2, 1), Vector3.new(1.5, 3, 0), Color3.fromRGB(100, 110, 135))
            addP("Left Leg", Vector3.new(1, 2, 1), Vector3.new(-0.5, 1, 0), Color3.fromRGB(65, 72, 90))
            addP("Right Leg", Vector3.new(1, 2, 1), Vector3.new(0.5, 1, 0), Color3.fromRGB(65, 72, 90))
            m.PrimaryPart = torso
            return m
        end

        local pvModelLoading = false
        local function ensurePvModel()
            if pvModel or pvModelLoading then return end
            pvModelLoading = true
            task.spawn(function()
                local ok, rig = pcall(function()
                    return Players:CreateHumanoidModelFromUserId(lp.UserId)
                end)
                local mdl = (ok and rig and rig:IsA("Model")) and rig or buildFallback3D()
                for _, d in ipairs(mdl:GetDescendants()) do
                    if d:IsA("Script") or d:IsA("LocalScript") then
                        d:Destroy()
                    elseif d:IsA("BasePart") then
                        d.CanCollide = false
                    end
                end
                local hrp = mdl:FindFirstChild("HumanoidRootPart") or mdl.PrimaryPart or mdl:FindFirstChildWhichIsA("BasePart")
                if hrp then
                    mdl.PrimaryPart = hrp
                    hrp.Anchored = true
                end
                mdl.Parent = worldMdl
                task.wait(0.05)
                local bbCF, bbSize = mdl:GetBoundingBox()
                pvCenter = bbCF.Position
                local h = math.max(bbSize.Y, 4.5)
                local halfFov = math.rad(vpCam.FieldOfView * 0.5)
                pvCamDist = (h * 0.58) / math.tan(halfFov)
                vpCam.CFrame = CFrame.lookAt(pvCenter + Vector3.new(0, 0.15, pvCamDist), pvCenter)
                pvModel = mdl
            end)
        end
        _espPreviewConns[#_espPreviewConns + 1] = pvWrap:GetPropertyChangedSignal("Visible"):Connect(function()
            if pvWrap.Visible then ensurePvModel() end
        end)

        _espPreviewConns[#_espPreviewConns + 1] = RunService.RenderStepped:Connect(function(dt)
            if not (pvWrap and pvWrap.Visible and pvModel and pvModel.Parent) then return end
            pvAngle = (pvAngle + dt * 1.15) % (math.pi * 2)
            local camPos = pvCenter + Vector3.new(math.sin(pvAngle) * pvCamDist, 0.15, math.cos(pvAngle) * pvCamDist)
            vpCam.CFrame = CFrame.lookAt(camPos, pvCenter)
        end)

        -- Box Fill / Image Fill
        local pvFill = Instance.new("Frame")
        pvFill.BackgroundColor3 = Color3.fromRGB(255, 95, 115)
        pvFill.BackgroundTransparency = 0.72
        pvFill.BorderSizePixel = 0
        pvFill.Position = UDim2.fromOffset(60, 52)
        pvFill.Size = UDim2.fromOffset(90, 160)
        pvFill.Visible = false
        pvFill.ZIndex = 22
        pvFill.Parent = stage

        local pvFillImg = Instance.new("ImageLabel")
        pvFillImg.BackgroundTransparency = 1
        pvFillImg.Size = UDim2.fromScale(1, 1)
        pvFillImg.ScaleType = Enum.ScaleType.Stretch
        pvFillImg.ImageTransparency = 0.35
        pvFillImg.Visible = false
        pvFillImg.ZIndex = 22
        pvFillImg.Parent = pvFill

        -- Box Full Outline
        local pvBoxFull = Instance.new("Frame")
        pvBoxFull.BackgroundTransparency = 1
        pvBoxFull.Position = UDim2.fromOffset(60, 52)
        pvBoxFull.Size = UDim2.fromOffset(90, 160)
        pvBoxFull.Visible = false
        pvBoxFull.ZIndex = 25
        pvBoxFull.Parent = stage
        local pvBoxStroke = Instance.new("UIStroke")
        pvBoxStroke.Thickness = 1.5
        pvBoxStroke.Color = Color3.fromRGB(255, 95, 115)
        pvBoxStroke.Parent = pvBoxFull

        -- HP Bar (left side of box)
        local pvHpBg = Instance.new("Frame")
        pvHpBg.BackgroundColor3 = Color3.fromRGB(30, 30, 34)
        pvHpBg.BorderSizePixel = 1
        pvHpBg.BorderColor3 = Color3.new(0, 0, 0)
        pvHpBg.Position = UDim2.fromOffset(52, 52)
        pvHpBg.Size = UDim2.fromOffset(4, 160)
        pvHpBg.Visible = false
        pvHpBg.ZIndex = 25
        pvHpBg.Parent = stage
        local pvHpFill = Instance.new("Frame")
        pvHpFill.BackgroundColor3 = Color3.fromRGB(50, 255, 50)
        pvHpFill.BorderSizePixel = 0
        pvHpFill.Position = UDim2.new(0, 0, 0.22, 0)
        pvHpFill.Size = UDim2.new(1, 0, 0.78, 0)
        pvHpFill.ZIndex = 26
        pvHpFill.Parent = pvHpBg

        -- Box Corner Lines
        local cornerLines = {}
        local function mkCorner(x, y, w, h)
            local l = Instance.new("Frame")
            l.BorderSizePixel = 0
            l.Position = UDim2.fromOffset(x, y)
            l.Size = UDim2.fromOffset(w, h)
            l.Visible = false
            l.ZIndex = 25
            l.Parent = stage
            cornerLines[#cornerLines + 1] = l
        end
        mkCorner(60, 52, 20, 2); mkCorner(60, 52, 2, 22)
        mkCorner(130, 52, 20, 2); mkCorner(148, 52, 2, 22)
        mkCorner(60, 210, 20, 2); mkCorner(60, 190, 2, 22)
        mkCorner(130, 210, 20, 2); mkCorner(148, 190, 2, 22)

        -- Bone lines
        local boneLines = {}
        local function mkBone(x1, y1, x2, y2)
            local dx, dy = x2 - x1, y2 - y1
            local len = math.sqrt(dx * dx + dy * dy)
            local l = Instance.new("Frame")
            l.BorderSizePixel = 0
            l.AnchorPoint = Vector2.new(0.5, 0.5)
            l.Position = UDim2.fromOffset((x1 + x2) * 0.5, (y1 + y2) * 0.5)
            l.Size = UDim2.fromOffset(len, 1.5)
            l.Rotation = math.deg(math.atan2(dy, dx))
            l.Visible = false
            l.ZIndex = 26
            l.Parent = stage
            boneLines[#boneLines + 1] = l
        end
        mkBone(105, 70, 105, 140)
        mkBone(74, 96, 136, 96)
        mkBone(74, 96, 72, 140)
        mkBone(136, 96, 138, 140)
        mkBone(94, 140, 116, 140)
        mkBone(94, 140, 92, 206)
        mkBone(116, 140, 118, 206)

        -- Tracer line (bottom center to feet)
        local pvTracer = Instance.new("Frame")
        pvTracer.BorderSizePixel = 0
        pvTracer.AnchorPoint = Vector2.new(0.5, 0.5)
        pvTracer.Position = UDim2.fromOffset(105, 248)
        pvTracer.Size = UDim2.fromOffset(2, 72)
        pvTracer.Visible = false
        pvTracer.ZIndex = 24
        pvTracer.Parent = stage

        -- Text labels
        local function mkPvLbl(y, txt, sz)
            local l = Instance.new("TextLabel")
            l.BackgroundTransparency = 1
            l.Position = UDim2.fromOffset(6, y)
            l.Size = UDim2.new(1, -12, 0, 15)
            l.Font = Enum.Font.GothamBold
            l.TextSize = sz or 11
            l.TextStrokeTransparency = 0.35
            l.Text = txt
            l.Visible = false
            l.ZIndex = 27
            l.Parent = stage
            return l
        end
        local pvRank = mkPvLbl(16, "[Gold III]", 10)
        pvRank.TextColor3 = Color3.fromRGB(255, 215, 90)
        local pvName = mkPvLbl(33, "EnemyPlayer", 12)
        local pvKatana = mkPvLbl(118, "DEFLECTING", 11)
        local pvWep = mkPvLbl(218, "Assault Rifle", 11)
        local pvAmmo = mkPvLbl(234, "30 / 30", 10)
        local pvDist = mkPvLbl(250, "24m", 10)

        _updateEspPreview = function()
            if not pvWrap or not pvWrap.Parent then return end
            local anyEsp = espSettings.Box or espSettings.BoxFill or espSettings.BoxFillImage
                or espSettings.Distance or espSettings.Weapon or espSettings.Ammo
                or espSettings.Rank or espSettings.Katana or espSettings.Bone
                or espSettings.Tracer or espSettings.Name or espSettings.HP or espSettings.WallESP
                or teamEspSettings.Enabled
            local mainVis = (not mainHost) or mainHost.Visible
            local onEspTab = (_espTabPage ~= nil) and _espTabPage.Visible
            pvWrap.Visible = (not not anyEsp) and mainVis and onEspTab
            if not pvWrap.Visible then return end
            syncPreviewPos()

            local boxCol = espSettings.Box and espSettings.BoxColor or teamEspSettings.BoxColor
            local showBox = espSettings.Box or teamEspSettings.Enabled
            local isCorner = (espSettings.BoxType == "Corner")
            pvBoxFull.Visible = showBox and not isCorner
            pvBoxStroke.Color = boxCol
            for _, cl in ipairs(cornerLines) do
                cl.Visible = showBox and isCorner
                cl.BackgroundColor3 = boxCol
            end

            pvHpBg.Visible = espSettings.HP
            pvHpFill.BackgroundColor3 = espSettings.HPColor or Color3.fromRGB(50, 255, 50)

            pvFill.Visible = espSettings.BoxFill or espSettings.BoxFillImage
            pvFill.BackgroundColor3 = espSettings.BoxFillColor
            pvFill.BackgroundTransparency = espSettings.BoxFillImage and 1 or 0.72
            if espSettings.BoxFillImage and espSettings.BoxFillImageID ~= "" then
                local idStr = tostring(espSettings.BoxFillImageID):gsub("%D", "")
                pvFillImg.Image = (idStr ~= "") and ("rbxassetid://" .. idStr) or ""
                pvFillImg.Visible = (idStr ~= "")
            else
                pvFillImg.Visible = false
            end

            for _, bl in ipairs(boneLines) do
                bl.Visible = espSettings.Bone
                bl.BackgroundColor3 = espSettings.BoneColor
            end

            pvTracer.Visible = espSettings.Tracer
            pvTracer.BackgroundColor3 = espSettings.TracerColor

            pvRank.Visible = espSettings.Rank
            pvName.Visible = espSettings.Name or teamEspSettings.Enabled
            pvName.TextColor3 = espSettings.Name and espSettings.NameColor or teamEspSettings.NameColor
            pvKatana.Visible = espSettings.Katana
            pvKatana.TextColor3 = espSettings.KatanaColor
            pvWep.Visible = espSettings.Weapon
            pvWep.TextColor3 = espSettings.WeaponColor
            pvAmmo.Visible = espSettings.Ammo
            pvAmmo.TextColor3 = espSettings.AmmoColor
            pvDist.Visible = espSettings.Distance
            pvDist.TextColor3 = espSettings.DistanceColor
        end
    end
end

local function _syncEspMaster()
    local anyOn = espSettings.Box or espSettings.BoxFill or espSettings.BoxFillImage
        or espSettings.Distance or espSettings.Weapon or espSettings.Ammo
        or espSettings.Rank or espSettings.Katana or espSettings.Bone
        or espSettings.Tracer or espSettings.Name or espSettings.HP or espSettings.WallESP
    espSettings.MasterEnabled = not not anyOn
    if not espSettings.MasterEnabled then
        for _, c in pairs(espCache) do hidePlayerEspCache(c) end
        for p in pairs(wallEspHighlightCache) do clearHighlight(p) end
    end
    _updateEspPreview()
end

local EspTab = VisSec:CreateTab({ Name = "ESP", Columns = 2 }, "EspTab")
_espTabPage = EspTab and EspTab.Instances and EspTab.Instances.Page
if _espTabPage then
    _espPreviewConns[#_espPreviewConns + 1] = _espTabPage:GetPropertyChangedSignal("Visible"):Connect(_updateEspPreview)
end
local EspBox = EspTab:CreateGroupbox({ Name = "ESP", Column = 1 }, "VIS_ESP")
local espBoxChk = EspBox:CreateCheckbox({ Name = "Box", CurrentValue = false, Callback = function(v) espSettings.Box = v; _syncEspMaster() end }, "ESP_Box")
espBoxChk:AddColorPicker({ Name = "Box Color", CurrentValue = Color3.fromRGB(255, 95, 115), Callback = function(c) espSettings.BoxColor = c; _updateEspPreview() end }, "ESP_Box_Color")
local espTypeLbl = EspBox:CreateLabel({ Name = "Box Type" }, "ESP_BoxTypeLbl")
espTypeLbl:AddDropdown({ Options = { "Full", "Corner" }, CurrentOption = { "Full" }, Callback = function(opt)
    espSettings.BoxType = (type(opt) == "table" and opt[1]) or opt or "Full"
    _updateEspPreview()
end })
local espHpChk = EspBox:CreateCheckbox({ Name = "HPESP", CurrentValue = false, Callback = function(v) espSettings.HP = v; _syncEspMaster() end }, "ESP_HP")
espHpChk:AddColorPicker({ Name = "HP Color", CurrentValue = Color3.fromRGB(50, 255, 50), Callback = function(c) espSettings.HPColor = c; _updateEspPreview() end }, "ESP_HP_Color")
local espFillChk = EspBox:CreateCheckbox({ Name = "Box fill", CurrentValue = false, Callback = function(v) espSettings.BoxFill = v; _syncEspMaster() end }, "ESP_BoxFill")
espFillChk:AddColorPicker({ Name = "Box Fill Color", CurrentValue = Color3.fromRGB(255, 95, 115), Transparency = 0.7, Callback = function(c) espSettings.BoxFillColor = c; _updateEspPreview() end }, "ESP_BoxFill_Color")
EspBox:CreateCheckbox({ Name = "Use Image Fill", CurrentValue = false, Callback = function(v) espSettings.BoxFillImage = v; _syncEspMaster() end }, "ESP_BoxFillImage")
EspBox:CreateInput({ Name = "Image ID", PlaceholderText = "e.g. 123456789", Callback = function(v) espSettings.BoxFillImageID = tostring(v or ""); _updateEspPreview() end }, "ESP_BoxFillImageID")
local espDistChk = EspBox:CreateCheckbox({ Name = "DistanceEsp", CurrentValue = false, Callback = function(v) espSettings.Distance = v; _syncEspMaster() end }, "ESP_Distance")
espDistChk:AddColorPicker({ Name = "Distance Color", CurrentValue = Color3.fromRGB(255, 255, 255), Callback = function(c) espSettings.DistanceColor = c; _updateEspPreview() end }, "ESP_Distance_Color")
local espWepChk = EspBox:CreateCheckbox({ Name = "WeaponESP", CurrentValue = false, Callback = function(v) espSettings.Weapon = v; _syncEspMaster() end }, "ESP_Weapon")
espWepChk:AddColorPicker({ Name = "Weapon Color", CurrentValue = Color3.fromRGB(255, 255, 255), Callback = function(c) espSettings.WeaponColor = c; _updateEspPreview() end }, "ESP_Weapon_Color")
local espAmmoChk = EspBox:CreateCheckbox({ Name = "AmmoESP", CurrentValue = false, Callback = function(v) espSettings.Ammo = v; _syncEspMaster() end }, "ESP_Ammo")
espAmmoChk:AddColorPicker({ Name = "Ammo Color", CurrentValue = Color3.fromRGB(255, 255, 255), Callback = function(c) espSettings.AmmoColor = c; _updateEspPreview() end }, "ESP_Ammo_Color")
EspBox:CreateCheckbox({ Name = "RankESP", CurrentValue = false, Callback = function(v) espSettings.Rank = v; _syncEspMaster() end }, "ESP_Rank")
local espKatChk = EspBox:CreateCheckbox({ Name = "KatanaESP", CurrentValue = false, Callback = function(v)
    espSettings.Katana = v
    if v and getgenv()._ALSL_EnsureParticleHook then getgenv()._ALSL_EnsureParticleHook() end
    _syncEspMaster()
end }, "ESP_Katana")
espKatChk:AddColorPicker({ Name = "Katana Color", CurrentValue = Color3.fromRGB(255, 200, 80), Callback = function(c) espSettings.KatanaColor = c; _updateEspPreview() end }, "ESP_Katana_Color")
local espBoneChk = EspBox:CreateCheckbox({ Name = "BoneESP", CurrentValue = false, Callback = function(v) espSettings.Bone = v; _syncEspMaster() end }, "ESP_Bone")
espBoneChk:AddColorPicker({ Name = "Bone Color", CurrentValue = Color3.fromRGB(255, 255, 255), Callback = function(c) espSettings.BoneColor = c; _updateEspPreview() end }, "ESP_Bone_Color")
local espTrChk = EspBox:CreateCheckbox({ Name = "TracerESP", CurrentValue = false, Callback = function(v) espSettings.Tracer = v; _syncEspMaster() end }, "ESP_Tracer")
espTrChk:AddColorPicker({ Name = "Tracer Color", CurrentValue = Color3.fromRGB(255, 255, 255), Callback = function(c) espSettings.TracerColor = c; _updateEspPreview() end }, "ESP_Tracer_Color")
local espNameChk = EspBox:CreateCheckbox({ Name = "NameESP", CurrentValue = false, Callback = function(v) espSettings.Name = v; _syncEspMaster() end }, "ESP_Name")
espNameChk:AddColorPicker({ Name = "Name Color", CurrentValue = Color3.fromRGB(255, 255, 255), Callback = function(c) espSettings.NameColor = c; _updateEspPreview() end }, "ESP_Name_Color")
espNameChk:AddColorPicker({ Name = "Text Stroke", CurrentValue = Color3.fromRGB(0, 0, 0), Callback = function(c) espSettings.TextStrokeColor = c; _updateEspPreview() end }, "ESP_TextStroke_Color")
EspBox:CreateCheckbox({ Name = "Team Check", CurrentValue = false, Callback = function(v) getgenv().ESPSettings_TeamCheck = v end }, "ESP_TeamCheck")
local wallEspChk = EspBox:CreateCheckbox({ Name = "Wall ESP", CurrentValue = false, Callback = function(v)
    espSettings.WallESP = v
    if not v then
        for _, p in pairs(Players:GetPlayers()) do clearHighlight(p) end
    end
    _syncEspMaster()
end }, "WallESP_Enabled")
wallEspChk:AddColorPicker({ Name = "Wall Color", CurrentValue = Color3.fromRGB(255, 80, 80), Callback = function(c) espSettings.WallESPColor = c end }, "WallESP_WallColor")
wallEspChk:AddColorPicker({ Name = "No-Wall Color", CurrentValue = Color3.fromRGB(80, 255, 80), Callback = function(c) espSettings.WallESPNoWallColor = c end }, "WallESP_NoWallColor")
EspBox:CreateSlider({ Name = "Wall ESP Transparency", Range = { 0, 100 }, Increment = 1, CurrentValue = 50, Suffix = "%", Callback = function(v)
    espSettings.WallESPTransparency = v / 100
end }, "WallESP_Transparency")

local TeamEspBox = EspTab:CreateGroupbox({ Name = "Team ESP", Column = 2 }, "VIS_TeamESP")
local teamEspChk = TeamEspBox:CreateCheckbox({ Name = "Team ESP", CurrentValue = false, Callback = function(v)
    teamEspSettings.Enabled = v
    if not v then
        for _, c in pairs(teamEspCache) do hidePlayerEspCache(c) end
    end
    _updateEspPreview()
end }, "TESP_Enabled")
teamEspChk:AddColorPicker({ Name = "Team Color", CurrentValue = Color3.fromRGB(110, 220, 165), Callback = function(c)
    teamEspSettings.BoxColor = c
    teamEspSettings.NameColor = c
    teamEspSettings.TracerColor = c
    _updateEspPreview()
end }, "TESP_Color")
local tBoxChk = TeamEspBox:CreateCheckbox({ Name = "Team Box", CurrentValue = true, Callback = function(v) teamEspSettings.Box = v; _updateEspPreview() end }, "TESP_Box")
tBoxChk:AddColorPicker({ Name = "Team Box Color", CurrentValue = Color3.fromRGB(0, 200, 255), Callback = function(c) teamEspSettings.BoxColor = c; _updateEspPreview() end }, "TESP_Box_Color")
TeamEspBox:CreateLabel({ Name = "Team Box Type" }, "TESP_BoxTypeLbl"):AddDropdown({ Options = { "Full", "Corner" }, CurrentOption = { "Full" }, Callback = function(opt)
    teamEspSettings.BoxType = (type(opt) == "table" and opt[1]) or opt or "Full"
end }, "TESP_BoxType")
local tNameChk = TeamEspBox:CreateCheckbox({ Name = "Team Name", CurrentValue = true, Callback = function(v) teamEspSettings.Name = v; _updateEspPreview() end }, "TESP_Name")
tNameChk:AddColorPicker({ Name = "Team Name Color", CurrentValue = Color3.fromRGB(0, 200, 255), Callback = function(c) teamEspSettings.NameColor = c; _updateEspPreview() end }, "TESP_Name_Color")
tNameChk:AddColorPicker({ Name = "Team Text Stroke", CurrentValue = Color3.fromRGB(0, 0, 0), Callback = function(c) teamEspSettings.TextStrokeColor = c end }, "TESP_Stroke_Color")
local tHpChk = TeamEspBox:CreateCheckbox({ Name = "Team HP Bar", CurrentValue = false, Callback = function(v) teamEspSettings.HP = v; _updateEspPreview() end }, "TESP_HP")
tHpChk:AddColorPicker({ Name = "Team HP Color", CurrentValue = Color3.fromRGB(50, 255, 50), Callback = function(c) teamEspSettings.HPColor = c end }, "TESP_HP_Color")
local tTrChk = TeamEspBox:CreateCheckbox({ Name = "Team Tracer", CurrentValue = false, Callback = function(v) teamEspSettings.Tracer = v; _updateEspPreview() end }, "TESP_Tracer")
tTrChk:AddColorPicker({ Name = "Team Tracer Color", CurrentValue = Color3.fromRGB(0, 200, 255), Callback = function(c) teamEspSettings.TracerColor = c end }, "TESP_Tracer_Color")

-- Resolution state (UI placed in Visuals -> World tab)
local resEnabled = false
local resRatio = 0.75
RunService.RenderStepped:Connect(function()
    if not resEnabled then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, resRatio, 0, 0, 0, 1)
end)

-- 3. Custom Crosshair (Ultra-Customizable + Conditional Controls)
local _chCleanup = nil
do
    local CH = {
        Enabled = false,
        HideCursor = false,
        PosMode = "ScreenCenter",
        FollowSmooth = 12,
        OffsetX = 0,
        OffsetY = 0,
        Shape = "Cross", -- Cross, T-Shape, X-Shape, Circle, Dot Only, Bracket
        Length = 12,
        Thickness = 2,
        Gap = 5,
        Transparency = 0,
        CornerRadius = 0,
        Color = Color3.fromRGB(190, 155, 255),

        CenterDot = true,
        DotColor = Color3.fromRGB(255, 255, 255),
        DotSize = 3,
        DotShape = "Circle",
        DotOutline = true,

        Outline = true,
        OutlineColor = Color3.fromRGB(0, 0, 0),
        OutlineThickness = 1,
        OutlineTransparency = 0.15,

        OuterRing = false,
        RingColor = Color3.fromRGB(125, 200, 230),
        RingRadius = 22,
        RingThickness = 1.5,
        RingTransparency = 0.2,

        Rotate = false,
        RotateSpeed = 120,
        RotateMode = "Linear", -- Linear, Ease, Reverse, Pendulum
        PendulumAngle = 90,

        PulseGap = false,
        PulseSpeed = 6,
        PulseAmount = 6,

        DynamicSpread = false,
        MoveSpread = 8,
        ShootSpread = 12,
        RecoverySpeed = 10,

        ColorMode = "Static", -- Static, Rainbow, Gradient, PulseColor, EnemyColor
        RainbowSpeed = 0.4,
        RainbowSat = 0.85,
        Color2 = Color3.fromRGB(125, 200, 230),
        ColorPulseSpeed = 3,
        EnemyColor = Color3.fromRGB(255, 65, 85),

        ShowText = false,
        TextContent = "KeittyHub",
        TextColor = Color3.fromRGB(240, 240, 255),
        TextSize = 12,
        TextOffsetY = 26,
        TextRainbow = false,
    }

    local _chParent = (gethui and gethui()) or CoreGui or lp:WaitForChild("PlayerGui")
    for _, ch in ipairs(_chParent:GetChildren()) do
        if ch:IsA("ScreenGui") and ch.Name == "KeittyHub_Crosshair_Gui" then ch:Destroy() end
    end
    local chGui = Instance.new("ScreenGui")
    chGui.Name = "KeittyHub_Crosshair_Gui"
    chGui.ResetOnSpawn = false
    chGui.IgnoreGuiInset = true
    chGui.DisplayOrder = 999998
    pcall(function() chGui.Parent = _chParent end)
    if not chGui.Parent then chGui.Parent = lp:WaitForChild("PlayerGui") end

    local chRoot = Instance.new("Frame")
    chRoot.Name = "CH_Root"
    chRoot.AnchorPoint = Vector2.new(0.5, 0.5)
    chRoot.BackgroundTransparency = 1
    chRoot.Size = UDim2.fromOffset(0, 0)
    chRoot.Visible = false
    chRoot.Parent = chGui

    local chSpin = Instance.new("Frame")
    chSpin.Name = "CH_Spin"
    chSpin.AnchorPoint = Vector2.new(0.5, 0.5)
    chSpin.Position = UDim2.fromScale(0.5, 0.5)
    chSpin.BackgroundTransparency = 1
    chSpin.Size = UDim2.fromOffset(0, 0)
    chSpin.Parent = chRoot

    local arms = {}
    for i = 1, 4 do
        local f = Instance.new("Frame")
        f.Name = "Arm_" .. i
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        f.BorderSizePixel = 0
        f.ZIndex = 5
        f.Parent = chSpin
        local c = Instance.new("UICorner"); c.Parent = f
        local st = Instance.new("UIStroke"); st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; st.Parent = f
        local gr = Instance.new("UIGradient"); gr.Enabled = false; gr.Parent = f
        arms[i] = { Frame = f, Corner = c, Stroke = st, Grad = gr }
    end

    local chCircle = Instance.new("Frame")
    chCircle.AnchorPoint = Vector2.new(0.5, 0.5)
    chCircle.Position = UDim2.fromScale(0.5, 0.5)
    chCircle.BackgroundTransparency = 1
    chCircle.Visible = false
    chCircle.ZIndex = 5
    chCircle.Parent = chSpin
    local chCircleCorner = Instance.new("UICorner"); chCircleCorner.CornerRadius = UDim.new(1, 0); chCircleCorner.Parent = chCircle
    local chCircleStroke = Instance.new("UIStroke"); chCircleStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; chCircleStroke.Parent = chCircle
    local chCircleGrad = Instance.new("UIGradient"); chCircleGrad.Enabled = false; chCircleGrad.Parent = chCircleStroke

    local chDot = Instance.new("Frame")
    chDot.AnchorPoint = Vector2.new(0.5, 0.5)
    chDot.Position = UDim2.fromScale(0.5, 0.5)
    chDot.BorderSizePixel = 0
    chDot.ZIndex = 6
    chDot.Parent = chRoot
    local chDotCorner = Instance.new("UICorner"); chDotCorner.Parent = chDot
    local chDotStroke = Instance.new("UIStroke"); chDotStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; chDotStroke.Parent = chDot

    local chRing = Instance.new("Frame")
    chRing.AnchorPoint = Vector2.new(0.5, 0.5)
    chRing.Position = UDim2.fromScale(0.5, 0.5)
    chRing.BackgroundTransparency = 1
    chRing.Visible = false
    chRing.ZIndex = 4
    chRing.Parent = chRoot
    local chRingCorner = Instance.new("UICorner"); chRingCorner.CornerRadius = UDim.new(1, 0); chRingCorner.Parent = chRing
    local chRingStroke = Instance.new("UIStroke"); chRingStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; chRingStroke.Parent = chRing

    local chText = Instance.new("TextLabel")
    chText.AnchorPoint = Vector2.new(0.5, 0)
    chText.BackgroundTransparency = 1
    chText.Size = UDim2.fromOffset(220, 24)
    chText.Font = Enum.Font.GothamBold
    chText.TextStrokeTransparency = 0.25
    chText.Visible = false
    chText.ZIndex = 6
    chText.Parent = chRoot

    local curShootSpread = 0
    local curPos = Vector2.new(0, 0)
    local curAngle = 0
    local chConns = {}

    chConns[#chConns + 1] = UserInputService.InputBegan:Connect(function(inp, gp)
        if gp then return end
        if CH.Enabled and CH.DynamicSpread and inp.UserInputType == Enum.UserInputType.MouseButton1 then
            curShootSpread = math.min(curShootSpread + CH.ShootSpread, CH.ShootSpread * 2.5)
        end
    end)

    local function isCrosshairOnEnemy(pos2d, cam)
        if not (cam and FighterController and type(FighterController.Objects) == "table") then return false end
        for _, fighter in pairs(FighterController.Objects) do
            if fighter ~= FighterController.LocalFighter and fighter.Entity and (getHealth(fighter.Entity) > 0) and isEnemy(fighter.Player, AimLockSettings.TeamCheck) then
                local mdl = fighter.Entity.Model
                local hrp = mdl and mdl:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local sp, on = cam:WorldToViewportPoint(hrp.Position)
                    if on and sp.Z > 0 and (Vector2.new(sp.X, sp.Y) - pos2d).Magnitude <= 32 then
                        return true
                    end
                end
            end
        end
        return false
    end

    local _chPrevCursorHide = false
    chConns[#chConns + 1] = RunService.RenderStepped:Connect(function(dt)
        if not CH.Enabled then
            if chRoot.Visible then chRoot.Visible = false end
            if _chPrevCursorHide then
                _chPrevCursorHide = false
                pcall(function() UserInputService.MouseIconEnabled = true end)
            end
            return
        end
        if CH.HideCursor then
            _chPrevCursorHide = true
            pcall(function() UserInputService.MouseIconEnabled = false end)
        elseif _chPrevCursorHide then
            _chPrevCursorHide = false
            pcall(function() UserInputService.MouseIconEnabled = true end)
        end

        local cam = workspace.CurrentCamera
        if not cam then return end
        chRoot.Visible = true

        local targetPos
        if CH.PosMode == "Mouse" then
            targetPos = UserInputService:GetMouseLocation()
        elseif CH.PosMode == "FollowEnemy" then
            targetPos = getFollowEnemyScreenPos(cam)
        else
            targetPos = cam.ViewportSize / 2
        end
        targetPos = targetPos + Vector2.new(CH.OffsetX, CH.OffsetY)
        if CH.PosMode == "FollowEnemy" and curPos.Magnitude > 0 then
            local alpha = math.clamp(dt * CH.FollowSmooth, 0.05, 1)
            curPos = curPos:Lerp(targetPos, alpha)
        else
            curPos = targetPos
        end
        chRoot.Position = UDim2.fromOffset(curPos.X, curPos.Y)

        -- Dynamic + Pulse gap
        local dynAdd = 0
        if CH.DynamicSpread then
            curShootSpread = math.max(0, curShootSpread - dt * CH.RecoverySpeed * 2.5)
            local ch = lp.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            local moveSpd = hrp and Vector2.new(hrp.AssemblyLinearVelocity.X, hrp.AssemblyLinearVelocity.Z).Magnitude or 0
            dynAdd = math.clamp(moveSpd / 16, 0, 1.5) * CH.MoveSpread + curShootSpread
        else
            curShootSpread = 0
        end
        local pulseAdd = CH.PulseGap and (math.sin(tick() * CH.PulseSpeed) * CH.PulseAmount) or 0
        local gap = math.max(0, CH.Gap + dynAdd + pulseAdd)

        -- Rotation
        local baseRot = (CH.Shape == "X-Shape") and 45 or 0
        if CH.Rotate then
            if CH.RotateMode == "Reverse" then
                curAngle = (curAngle - dt * CH.RotateSpeed) % 360
            elseif CH.RotateMode == "Ease" then
                local spd = CH.RotateSpeed * (0.45 + 0.55 * math.abs(math.sin(tick() * 2.2)))
                curAngle = (curAngle + dt * spd) % 360
            elseif CH.RotateMode == "Pendulum" then
                curAngle = math.sin(tick() * (CH.RotateSpeed / 40)) * CH.PendulumAngle
            else
                curAngle = (curAngle + dt * CH.RotateSpeed) % 360
            end
        else
            curAngle = 0
        end
        chSpin.Rotation = baseRot + curAngle

        -- Color calculation
        local mainCol = CH.Color
        local useGrad = false
        local gradSeq = nil
        if CH.ColorMode == "Rainbow" then
            mainCol = Color3.fromHSV((tick() * CH.RainbowSpeed) % 1, CH.RainbowSat, 1)
        elseif CH.ColorMode == "Gradient" then
            useGrad = true
            gradSeq = ColorSequence.new({ ColorSequenceKeypoint.new(0, CH.Color), ColorSequenceKeypoint.new(1, CH.Color2) })
        elseif CH.ColorMode == "PulseColor" then
            local t = 0.5 + 0.5 * math.sin(tick() * CH.ColorPulseSpeed)
            mainCol = CH.Color:Lerp(CH.Color2, t)
        elseif CH.ColorMode == "EnemyColor" then
            if isCrosshairOnEnemy(curPos, cam) then
                mainCol = CH.EnemyColor
            end
        end

        -- Shape rendering
        local len, th, trans, rad = CH.Length, CH.Thickness, CH.Transparency, CH.CornerRadius
        local shape = CH.Shape
        local isCircleShape = (shape == "Circle")
        local isDotOnly = (shape == "Dot Only")

        chCircle.Visible = isCircleShape
        if isCircleShape then
            local d = math.max(4, (gap + len) * 2)
            chCircle.Size = UDim2.fromOffset(d, d)
            chCircleStroke.Thickness = th
            chCircleStroke.Transparency = trans
            if useGrad and gradSeq then
                chCircleStroke.Color = Color3.new(1, 1, 1)
                chCircleGrad.Enabled = true
                chCircleGrad.Color = gradSeq
                chCircleGrad.Rotation = (tick() * 80) % 360
            else
                chCircleStroke.Color = mainCol
                chCircleGrad.Enabled = false
            end
        end

        local dist = gap + (len * 0.5)
        local armCfg
        if shape == "Bracket" then
            armCfg = {
                { vis = true,  x = -dist, y = 0, w = th,  h = len * 1.6 },
                { vis = true,  x =  dist, y = 0, w = th,  h = len * 1.6 },
                { vis = false, x = 0,     y = 0, w = 0,   h = 0 },
                { vis = false, x = 0,     y = 0, w = 0,   h = 0 },
            }
        else
            armCfg = {
                { vis = (not isCircleShape and not isDotOnly and shape ~= "T-Shape"), x = 0,     y = -dist, w = th,  h = len },
                { vis = (not isCircleShape and not isDotOnly),                        x = 0,     y =  dist, w = th,  h = len },
                { vis = (not isCircleShape and not isDotOnly),                        x = -dist, y = 0,     w = len, h = th  },
                { vis = (not isCircleShape and not isDotOnly),                        x =  dist, y = 0,     w = len, h = th  },
            }
        end

        for i = 1, 4 do
            local a = arms[i]
            local ac = armCfg[i]
            a.Frame.Visible = ac.vis
            if ac.vis then
                a.Frame.Position = UDim2.fromOffset(ac.x, ac.y)
                a.Frame.Size = UDim2.fromOffset(ac.w, ac.h)
                a.Frame.BackgroundTransparency = trans
                a.Corner.CornerRadius = UDim.new(0, rad)
                if useGrad and gradSeq then
                    a.Frame.BackgroundColor3 = Color3.new(1, 1, 1)
                    a.Grad.Enabled = true
                    a.Grad.Color = gradSeq
                else
                    a.Frame.BackgroundColor3 = mainCol
                    a.Grad.Enabled = false
                end
                a.Stroke.Enabled = CH.Outline
                if CH.Outline then
                    a.Stroke.Color = CH.OutlineColor
                    a.Stroke.Thickness = CH.OutlineThickness
                    a.Stroke.Transparency = CH.OutlineTransparency
                end
            end
        end

        -- Center Dot
        chDot.Visible = CH.CenterDot or isDotOnly
        if chDot.Visible then
            chDot.Size = UDim2.fromOffset(CH.DotSize, CH.DotSize)
            chDot.BackgroundColor3 = CH.DotColor
            chDot.BackgroundTransparency = trans
            chDotCorner.CornerRadius = (CH.DotShape == "Circle") and UDim.new(1, 0) or UDim.new(0, 0)
            chDotStroke.Enabled = CH.DotOutline
            if CH.DotOutline then
                chDotStroke.Color = CH.OutlineColor
                chDotStroke.Thickness = math.max(0.8, CH.OutlineThickness)
                chDotStroke.Transparency = CH.OutlineTransparency
            end
        end

        -- Outer Ring
        chRing.Visible = CH.OuterRing
        if CH.OuterRing then
            local rd = math.max(8, (CH.RingRadius + dynAdd + pulseAdd) * 2)
            chRing.Size = UDim2.fromOffset(rd, rd)
            chRingStroke.Color = CH.RingColor
            chRingStroke.Thickness = CH.RingThickness
            chRingStroke.Transparency = CH.RingTransparency
        end

        -- Crosshair Text
        chText.Visible = CH.ShowText
        if CH.ShowText then
            chText.Text = CH.TextContent
            chText.TextSize = CH.TextSize
            chText.Position = UDim2.fromOffset(0, CH.TextOffsetY)
            chText.TextColor3 = CH.TextRainbow and Color3.fromHSV((tick() * 0.35) % 1, 0.85, 1) or CH.TextColor
        end
    end)

    _chCleanup = function()
        CH.Enabled = false
        if _chPrevCursorHide then pcall(function() UserInputService.MouseIconEnabled = true end) end
        for _, c in ipairs(chConns) do pcall(function() c:Disconnect() end) end
        if chGui and chGui.Parent then chGui:Destroy() end
    end

    -- UI Construction with automatic conditional visibility
    local ChTab = VisSec:CreateTab({ Name = "Crosshair", Columns = 2 }, "CrosshairTab")
    local ChLeft = ChTab:CreateGroupbox({ Name = "Crosshair", Column = 1 }, "VIS_CH_Main")
    local ChRight = ChTab:CreateGroupbox({ Name = "Animation & Effects", Column = 2 }, "VIS_CH_Anim")

    local chDeps = {}
    local function addDep(obj, condFn)
        if obj and obj.Instance then
            chDeps[#chDeps + 1] = { inst = obj.Instance, cond = condFn }
        end
        return obj
    end
    local function syncChDeps()
        local touched = {}
        for _, d in ipairs(chDeps) do
            if d.inst and d.inst.Parent then
                d.inst.Visible = not not d.cond()
                touched[d.inst.Parent] = true
            end
        end
        task.defer(function()
            for body in pairs(touched) do
                local gb = body and body.Parent
                local bl = body and body:FindFirstChildOfClass("UIListLayout")
                if body and gb and bl then
                    local h = math.floor(bl.AbsoluteContentSize.Y)
                    body.Size = UDim2.new(1, -16, 0, h)
                    gb.Size = UDim2.new(1, -2, 0, h + 42)
                end
            end
        end)
    end

    -- Left Column: Core / Shape / Dot / Outline / Outer Ring
    local chEnChk = ChLeft:CreateCheckbox({ Name = "Custom Crosshair", CurrentValue = false, Callback = function(v)
        CH.Enabled = v; syncChDeps()
    end }, "CH_Enabled")
    chEnChk:AddColorPicker({ Name = "Crosshair Color", CurrentValue = CH.Color, Callback = function(c) CH.Color = c end }, "CH_Color")

    addDep(ChLeft:CreateCheckbox({ Name = "Hide Default Cursor", CurrentValue = false, Callback = function(v) CH.HideCursor = v end }, "CH_HideCur"), function() return CH.Enabled end)

    local chPosLbl = addDep(ChLeft:CreateLabel({ Name = "Position Mode" }, "CH_PosLbl"), function() return CH.Enabled end)
    chPosLbl:AddDropdown({ Options = { "ScreenCenter", "Mouse", "FollowEnemy" }, CurrentOption = { "ScreenCenter" }, Callback = function(opt)
        CH.PosMode = (type(opt) == "table" and opt[1]) or opt or "ScreenCenter"
        syncChDeps()
    end }, "CH_PosMode")
    addDep(ChLeft:CreateSlider({ Name = "Follow Smoothness", Range = { 1, 30 }, Increment = 1, CurrentValue = 12, Callback = function(v) CH.FollowSmooth = v end }, "CH_FollowSmooth"), function() return CH.Enabled and CH.PosMode == "FollowEnemy" end)
    addDep(ChLeft:CreateSlider({ Name = "Offset X", Range = { -100, 100 }, Increment = 1, CurrentValue = 0, Callback = function(v) CH.OffsetX = v end }, "CH_OffX"), function() return CH.Enabled end)
    addDep(ChLeft:CreateSlider({ Name = "Offset Y", Range = { -100, 100 }, Increment = 1, CurrentValue = 0, Callback = function(v) CH.OffsetY = v end }, "CH_OffY"), function() return CH.Enabled end)

    local chShapeLbl = addDep(ChLeft:CreateLabel({ Name = "Shape" }, "CH_ShapeLbl"), function() return CH.Enabled end)
    chShapeLbl:AddDropdown({ Options = { "Cross", "T-Shape", "X-Shape", "Circle", "Dot Only", "Bracket" }, CurrentOption = { "Cross" }, Callback = function(opt)
        CH.Shape = (type(opt) == "table" and opt[1]) or opt or "Cross"
        syncChDeps()
    end }, "CH_Shape")
    addDep(ChLeft:CreateSlider({ Name = "Length", Range = { 2, 60 }, Increment = 1, CurrentValue = 12, Callback = function(v) CH.Length = v end }, "CH_Len"), function() return CH.Enabled and CH.Shape ~= "Dot Only" end)
    addDep(ChLeft:CreateSlider({ Name = "Thickness", Range = { 1, 15 }, Increment = 0.5, CurrentValue = 2, Callback = function(v) CH.Thickness = v end }, "CH_Thick"), function() return CH.Enabled and CH.Shape ~= "Dot Only" end)
    addDep(ChLeft:CreateSlider({ Name = "Gap", Range = { 0, 50 }, Increment = 1, CurrentValue = 5, Callback = function(v) CH.Gap = v end }, "CH_Gap"), function() return CH.Enabled and CH.Shape ~= "Dot Only" end)
    addDep(ChLeft:CreateSlider({ Name = "Transparency", Range = { 0, 1 }, Increment = 0.05, CurrentValue = 0, Callback = function(v) CH.Transparency = v end }, "CH_Trans"), function() return CH.Enabled end)
    addDep(ChLeft:CreateSlider({ Name = "Corner Radius", Range = { 0, 10 }, Increment = 1, CurrentValue = 0, Callback = function(v) CH.CornerRadius = v end }, "CH_Rad"), function() return CH.Enabled and CH.Shape ~= "Circle" and CH.Shape ~= "Dot Only" end)

    local chDotChk = addDep(ChLeft:CreateCheckbox({ Name = "Center Dot", CurrentValue = true, Callback = function(v) CH.CenterDot = v; syncChDeps() end }, "CH_Dot"), function() return CH.Enabled end)
    chDotChk:AddColorPicker({ Name = "Dot Color", CurrentValue = CH.DotColor, Callback = function(c) CH.DotColor = c end }, "CH_DotCol")
    addDep(ChLeft:CreateSlider({ Name = "Dot Size", Range = { 1, 16 }, Increment = 1, CurrentValue = 3, Callback = function(v) CH.DotSize = v end }, "CH_DotSz"), function() return CH.Enabled and (CH.CenterDot or CH.Shape == "Dot Only") end)
    local chDotShLbl = addDep(ChLeft:CreateLabel({ Name = "Dot Shape" }, "CH_DotShLbl"), function() return CH.Enabled and (CH.CenterDot or CH.Shape == "Dot Only") end)
    chDotShLbl:AddDropdown({ Options = { "Circle", "Square" }, CurrentOption = { "Circle" }, Callback = function(opt) CH.DotShape = (type(opt) == "table" and opt[1]) or opt or "Circle" end }, "CH_DotShape")
    addDep(ChLeft:CreateCheckbox({ Name = "Dot Outline", CurrentValue = true, Callback = function(v) CH.DotOutline = v end }, "CH_DotOut"), function() return CH.Enabled and (CH.CenterDot or CH.Shape == "Dot Only") end)

    local chOutChk = addDep(ChLeft:CreateCheckbox({ Name = "Outline", CurrentValue = true, Callback = function(v) CH.Outline = v; syncChDeps() end }, "CH_Out"), function() return CH.Enabled end)
    chOutChk:AddColorPicker({ Name = "Outline Color", CurrentValue = CH.OutlineColor, Callback = function(c) CH.OutlineColor = c end }, "CH_OutCol")
    addDep(ChLeft:CreateSlider({ Name = "Outline Thickness", Range = { 0.5, 6 }, Increment = 0.5, CurrentValue = 1, Callback = function(v) CH.OutlineThickness = v end }, "CH_OutThick"), function() return CH.Enabled and CH.Outline end)
    addDep(ChLeft:CreateSlider({ Name = "Outline Transparency", Range = { 0, 1 }, Increment = 0.05, CurrentValue = 0.15, Callback = function(v) CH.OutlineTransparency = v end }, "CH_OutTrans"), function() return CH.Enabled and CH.Outline end)

    local chRingChk = addDep(ChLeft:CreateCheckbox({ Name = "Outer Ring", CurrentValue = false, Callback = function(v) CH.OuterRing = v; syncChDeps() end }, "CH_Ring"), function() return CH.Enabled end)
    chRingChk:AddColorPicker({ Name = "Ring Color", CurrentValue = CH.RingColor, Callback = function(c) CH.RingColor = c end }, "CH_RingCol")
    addDep(ChLeft:CreateSlider({ Name = "Ring Radius", Range = { 6, 80 }, Increment = 1, CurrentValue = 22, Callback = function(v) CH.RingRadius = v end }, "CH_RingRad"), function() return CH.Enabled and CH.OuterRing end)
    addDep(ChLeft:CreateSlider({ Name = "Ring Thickness", Range = { 1, 8 }, Increment = 0.5, CurrentValue = 1.5, Callback = function(v) CH.RingThickness = v end }, "CH_RingThick"), function() return CH.Enabled and CH.OuterRing end)
    addDep(ChLeft:CreateSlider({ Name = "Ring Transparency", Range = { 0, 1 }, Increment = 0.05, CurrentValue = 0.2, Callback = function(v) CH.RingTransparency = v end }, "CH_RingTrans"), function() return CH.Enabled and CH.OuterRing end)

    -- Right Column: Rotation / Pulse / Dynamic Spread / Color Animation / Text
    addDep(ChRight:CreateCheckbox({ Name = "Rotate", CurrentValue = false, Callback = function(v) CH.Rotate = v; syncChDeps() end }, "CH_Rot"), function() return CH.Enabled end)
    addDep(ChRight:CreateSlider({ Name = "Rotate Speed", Range = { 5, 600 }, Increment = 5, CurrentValue = 120, Callback = function(v) CH.RotateSpeed = v end }, "CH_RotSpd"), function() return CH.Enabled and CH.Rotate end)
    local chRotModeLbl = addDep(ChRight:CreateLabel({ Name = "Rotate Mode" }, "CH_RotModeLbl"), function() return CH.Enabled and CH.Rotate end)
    chRotModeLbl:AddDropdown({ Options = { "Linear", "Ease", "Reverse", "Pendulum" }, CurrentOption = { "Linear" }, Callback = function(opt)
        CH.RotateMode = (type(opt) == "table" and opt[1]) or opt or "Linear"
        syncChDeps()
    end }, "CH_RotMode")
    addDep(ChRight:CreateSlider({ Name = "Pendulum Angle", Range = { 15, 360 }, Increment = 5, CurrentValue = 90, Callback = function(v) CH.PendulumAngle = v end }, "CH_PendAng"), function() return CH.Enabled and CH.Rotate and CH.RotateMode == "Pendulum" end)

    addDep(ChRight:CreateCheckbox({ Name = "Pulse Gap", CurrentValue = false, Callback = function(v) CH.PulseGap = v; syncChDeps() end }, "CH_Pulse"), function() return CH.Enabled end)
    addDep(ChRight:CreateSlider({ Name = "Pulse Speed", Range = { 0.5, 20 }, Increment = 0.5, CurrentValue = 6, Callback = function(v) CH.PulseSpeed = v end }, "CH_PulseSpd"), function() return CH.Enabled and CH.PulseGap end)
    addDep(ChRight:CreateSlider({ Name = "Pulse Amount", Range = { 1, 30 }, Increment = 1, CurrentValue = 6, Callback = function(v) CH.PulseAmount = v end }, "CH_PulseAmt"), function() return CH.Enabled and CH.PulseGap end)

    addDep(ChRight:CreateCheckbox({ Name = "Dynamic Spread", CurrentValue = false, Callback = function(v) CH.DynamicSpread = v; syncChDeps() end }, "CH_Dyn"), function() return CH.Enabled end)
    addDep(ChRight:CreateSlider({ Name = "Move Spread", Range = { 0, 30 }, Increment = 1, CurrentValue = 8, Callback = function(v) CH.MoveSpread = v end }, "CH_MoveSpr"), function() return CH.Enabled and CH.DynamicSpread end)
    addDep(ChRight:CreateSlider({ Name = "Shoot Spread", Range = { 0, 40 }, Increment = 1, CurrentValue = 12, Callback = function(v) CH.ShootSpread = v end }, "CH_ShootSpr"), function() return CH.Enabled and CH.DynamicSpread end)
    addDep(ChRight:CreateSlider({ Name = "Recovery Speed", Range = { 1, 30 }, Increment = 1, CurrentValue = 10, Callback = function(v) CH.RecoverySpeed = v end }, "CH_RecSpd"), function() return CH.Enabled and CH.DynamicSpread end)

    local chColModeLbl = addDep(ChRight:CreateLabel({ Name = "Color Mode" }, "CH_ColModeLbl"), function() return CH.Enabled end)
    chColModeLbl:AddDropdown({ Options = { "Static", "Rainbow", "Gradient", "PulseColor", "EnemyColor" }, CurrentOption = { "Static" }, Callback = function(opt)
        CH.ColorMode = (type(opt) == "table" and opt[1]) or opt or "Static"
        syncChDeps()
    end }, "CH_ColMode")
    addDep(ChRight:CreateSlider({ Name = "Rainbow Speed", Range = { 0.05, 5 }, Increment = 0.05, CurrentValue = 0.4, Callback = function(v) CH.RainbowSpeed = v end }, "CH_RbSpd"), function() return CH.Enabled and CH.ColorMode == "Rainbow" end)
    addDep(ChRight:CreateSlider({ Name = "Rainbow Saturation", Range = { 0.1, 1 }, Increment = 0.05, CurrentValue = 0.85, Callback = function(v) CH.RainbowSat = v end }, "CH_RbSat"), function() return CH.Enabled and CH.ColorMode == "Rainbow" end)
    local chCol2Lbl = addDep(ChRight:CreateLabel({ Name = "Secondary Color" }, "CH_Col2Lbl"), function() return CH.Enabled and (CH.ColorMode == "Gradient" or CH.ColorMode == "PulseColor") end)
    chCol2Lbl:AddColorPicker({ Name = "Secondary Color", CurrentValue = CH.Color2, Callback = function(c) CH.Color2 = c end }, "CH_Col2")
    addDep(ChRight:CreateSlider({ Name = "Color Pulse Speed", Range = { 0.5, 15 }, Increment = 0.5, CurrentValue = 3, Callback = function(v) CH.ColorPulseSpeed = v end }, "CH_ColPSpd"), function() return CH.Enabled and CH.ColorMode == "PulseColor" end)
    local chEnColLbl = addDep(ChRight:CreateLabel({ Name = "Enemy Target Color" }, "CH_EnColLbl"), function() return CH.Enabled and CH.ColorMode == "EnemyColor" end)
    chEnColLbl:AddColorPicker({ Name = "Enemy Color", CurrentValue = CH.EnemyColor, Callback = function(c) CH.EnemyColor = c end }, "CH_EnCol")

    local chTxtChk = addDep(ChRight:CreateCheckbox({ Name = "Crosshair Text", CurrentValue = false, Callback = function(v) CH.ShowText = v; syncChDeps() end }, "CH_ShowTxt"), function() return CH.Enabled end)
    chTxtChk:AddColorPicker({ Name = "Text Color", CurrentValue = CH.TextColor, Callback = function(c) CH.TextColor = c end }, "CH_TxtCol")
    addDep(ChRight:CreateInput({ Name = "Text Content", CurrentValue = "KeittyHub", PlaceholderText = "KeittyHub", Callback = function(v) CH.TextContent = tostring(v or "") end }, "CH_TxtVal"), function() return CH.Enabled and CH.ShowText end)
    addDep(ChRight:CreateSlider({ Name = "Text Size", Range = { 8, 24 }, Increment = 1, CurrentValue = 12, Callback = function(v) CH.TextSize = v end }, "CH_TxtSz"), function() return CH.Enabled and CH.ShowText end)
    addDep(ChRight:CreateSlider({ Name = "Text Offset Y", Range = { 10, 80 }, Increment = 1, CurrentValue = 26, Callback = function(v) CH.TextOffsetY = v end }, "CH_TxtOffY"), function() return CH.Enabled and CH.ShowText end)
    addDep(ChRight:CreateCheckbox({ Name = "Text Rainbow", CurrentValue = false, Callback = function(v) CH.TextRainbow = v end }, "CH_TxtRb"), function() return CH.Enabled and CH.ShowText end)

    syncChDeps()
    _postLoadHooks[#_postLoadHooks + 1] = syncChDeps
end

-- 4. World (Expanded Lighting Control + Resolution + Sky Changer + PostFX + Snow, full override protection)
local _worldCleanup = nil
do
    local Lighting = game:GetService("Lighting")
    local WORLD_PROPS = {
        "Brightness", "ExposureCompensation", "ClockTime", "GeographicLatitude",
        "GlobalShadows", "ShadowSoftness",
        "EnvironmentDiffuseScale", "EnvironmentSpecularScale",
        "FogStart", "FogEnd", "Ambient", "OutdoorAmbient", "ColorShift_Top", "ColorShift_Bottom", "FogColor",
    }
    local origLight = {}
    local lv = {}
    for _, p in ipairs(WORLD_PROPS) do
        local ok, val = pcall(function() return Lighting[p] end)
        if ok then origLight[p] = val; lv[p] = val end
    end

    local lightOn = false
    local fullbrightOn = false
    local noFogOn = false
    local noCloudsOn = false
    local removeAtmoOn = false
    local skyOn = false
    local skyChoice = "Default"
    local skyCelestial = false
    local skyStars = 0
    local skyCustomId = ""
    local applyingLight = false
    local worldConns = {}

    local C3 = Color3.fromRGB
    local FACES = { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" }
    local function mkFaces(bk, dn, ft, lf, rt, up)
        return { Bk = bk, Dn = dn, Ft = ft, Lf = lf, Rt = rt, Up = up }
    end
    local function sameFace(id)
        return { Bk = id, Dn = id, Ft = id, Lf = id, Rt = id, Up = id }
    end

    local _graySkyAsset = nil
    local _graySkyFetching = false
    local enforceSkyAndEnv
    local function getGraySkyAsset()
        if _graySkyAsset then return _graySkyAsset end
        local url = "https://files.catbox.moe/94xndz.png"
        local fname = "KeittyHub_GraySky.png"
        local gca = getcustomasset or getsynasset
        if type(gca) == "function" and type(isfile) == "function" and isfile(fname) then
            local ok2, asset = _origPcall(gca, fname)
            if ok2 and type(asset) == "string" and asset ~= "" then
                _graySkyAsset = asset
                return asset
            end
        end
        -- Never block main/Heartbeat thread with synchronous HttpGet; fetch once asynchronously
        _graySkyAsset = "rbxassetid://155657655"
        if not _graySkyFetching and type(gca) == "function" and type(writefile) == "function" then
            _graySkyFetching = true
            task.spawn(function()
                local ok, data = _origPcall(game.HttpGet, game, url)
                if ok and type(data) == "string" and #data > 0 then
                    _origPcall(writefile, fname, data)
                    local ok2, asset = _origPcall(gca, fname)
                    if ok2 and type(asset) == "string" and asset ~= "" then
                        _graySkyAsset = asset
                        if enforceSkyAndEnv then _origPcall(enforceSkyAndEnv) end
                    end
                end
            end)
        end
        return _graySkyAsset
    end

    local SKY_PRESETS = {
        ["Default"] = mkFaces("rbxassetid://6444884337","rbxassetid://6444884785","rbxassetid://6444884337","rbxassetid://6444884337","rbxassetid://6444884337","rbxassetid://6412503613"),
        ["Classic Roblox"] = mkFaces("rbxasset://textures/sky/sky512_bk.tex","rbxasset://textures/sky/sky512_dn.tex","rbxasset://textures/sky/sky512_ft.tex","rbxasset://textures/sky/sky512_lf.tex","rbxasset://textures/sky/sky512_rt.tex","rbxasset://textures/sky/sky512_up.tex"),
        ["GraySky"] = sameFace("https://files.catbox.moe/94xndz.png"),
        ["Deep Space"] = mkFaces("rbxassetid://159248188","rbxassetid://159248183","rbxassetid://159248187","rbxassetid://159248173","rbxassetid://159248192","rbxassetid://159248176"),
        ["Space"] = mkFaces("rbxassetid://149397692","rbxassetid://149397686","rbxassetid://149397697","rbxassetid://149397684","rbxassetid://149397688","rbxassetid://149397702"),
        ["Vaporwave"] = mkFaces("rbxassetid://1417494030","rbxassetid://1417494146","rbxassetid://1417494253","rbxassetid://1417494402","rbxassetid://1417494499","rbxassetid://1417494643"),
        ["VibeNight"] = mkFaces("rbxassetid://5084575798","rbxassetid://5084575916","rbxassetid://5103949679","rbxassetid://5103948542","rbxassetid://5103948784","rbxassetid://5084576400"),
        ["Night"] = mkFaces("rbxassetid://48020371","rbxassetid://48020144","rbxassetid://48020234","rbxassetid://48020211","rbxassetid://48020254","rbxassetid://48020383"),
        ["Pink Sky"] = mkFaces("rbxassetid://271042516","rbxassetid://271077243","rbxassetid://271042556","rbxassetid://271042310","rbxassetid://271042467","rbxassetid://271077958"),
        ["PurpleDay"] = mkFaces("rbxassetid://296908715","rbxassetid://296908724","rbxassetid://296908740","rbxassetid://296908755","rbxassetid://296908764","rbxassetid://296908769"),
        ["PurpleSplash"] = mkFaces("rbxassetid://8539982183","rbxassetid://8539981943","rbxassetid://8539981721","rbxassetid://8539981424","rbxassetid://8539980766","rbxassetid://8539981085"),
        ["RedNight"] = mkFaces("rbxassetid://401664839","rbxassetid://401664862","rbxassetid://401664960","rbxassetid://401664881","rbxassetid://401664901","rbxassetid://401664936"),
        ["Abyssal Blues"] = mkFaces("rbxassetid://16269815885","rbxassetid://16269839652","rbxassetid://16269798011","rbxassetid://16269813852","rbxassetid://16269814948","rbxassetid://16269829700"),
        ["Green Sky"] = mkFaces("rbxassetid://921882045","rbxassetid://921881907","rbxassetid://921882121","rbxassetid://921881811","rbxassetid://921881989","rbxassetid://921882259"),
        ["Snowy"] = mkFaces("rbxassetid://155657655","rbxassetid://155674246","rbxassetid://155657609","rbxassetid://155657671","rbxassetid://155657619","rbxassetid://155674931"),
        ["WallsOfAutumn"] = mkFaces("rbxassetid://7123244709","rbxassetid://7123246497","rbxassetid://7123255895","rbxassetid://7123257992","rbxassetid://7123279103","rbxassetid://7123281828"),
        ["Oblivion"] = mkFaces("rbxassetid://7123654189","rbxassetid://7123657455","rbxassetid://7123662047","rbxassetid://7123664533","rbxassetid://7123666598","rbxassetid://7123668994"),
        ["Minecraft"] = mkFaces("rbxassetid://1876545003","rbxassetid://1876544331","rbxassetid://1876542941","rbxassetid://1876543392","rbxassetid://1876543764","rbxassetid://1876544642"),
    }
    local SKY_LIST = {
        "Default", "Classic Roblox", "GraySky", "Deep Space", "Space",
        "Vaporwave", "VibeNight", "Night", "Pink Sky", "PurpleDay", "PurpleSplash",
        "RedNight", "Abyssal Blues", "Green Sky", "Snowy", "WallsOfAutumn", "Oblivion", "Minecraft", "Custom",
    }

    local function normSkyId(raw)
        local n = tostring(raw or ""):gsub("%D", "")
        return (#n > 0) and ("rbxassetid://" .. n) or ""
    end

    local mySky = nil
    local hiddenSkyObjs = {}
    local cloudsDisabledByUs = false

    enforceSkyAndEnv = function()
        if skyOn then
            local faces
            if skyChoice == "Custom" then
                faces = sameFace(normSkyId(skyCustomId))
            elseif skyChoice == "GraySky" then
                faces = sameFace(getGraySkyAsset())
            else
                faces = SKY_PRESETS[skyChoice] or SKY_PRESETS["Default"]
            end

            for _, c in ipairs(Lighting:GetChildren()) do
                if c:IsA("Sky") and c ~= mySky then
                    if not table.find(hiddenSkyObjs, c) then hiddenSkyObjs[#hiddenSkyObjs + 1] = c end
                    pcall(function() c.Parent = nil end)
                elseif c:IsA("Atmosphere") and removeAtmoOn then
                    if not table.find(hiddenSkyObjs, c) then hiddenSkyObjs[#hiddenSkyObjs + 1] = c end
                    pcall(function() c.Parent = nil end)
                end
            end

            local needNew = (not mySky) or (mySky.Parent ~= Lighting)
            if not needNew then
                for _, f in ipairs(FACES) do
                    if mySky["Skybox" .. f] ~= (faces[f] or "") then needNew = true; break end
                end
            end
            if needNew then
                if mySky then pcall(function() mySky:Destroy() end); mySky = nil end
                mySky = Instance.new("Sky")
                mySky.Name = "KeittySky"
                for _, f in ipairs(FACES) do mySky["Skybox" .. f] = faces[f] or "" end
                mySky.CelestialBodiesShown = skyCelestial
                mySky.StarCount = skyStars
                mySky.Parent = Lighting
            else
                if mySky.CelestialBodiesShown ~= skyCelestial then mySky.CelestialBodiesShown = skyCelestial end
                if mySky.StarCount ~= skyStars then mySky.StarCount = skyStars end
            end

            if noCloudsOn then
                local terrain = workspace.Terrain
                local clouds = terrain and terrain:FindFirstChildOfClass("Clouds")
                if clouds and clouds.Enabled then cloudsDisabledByUs = true; clouds.Enabled = false end
            elseif cloudsDisabledByUs then
                local terrain = workspace.Terrain
                local clouds = terrain and terrain:FindFirstChildOfClass("Clouds")
                if clouds then clouds.Enabled = true end
                cloudsDisabledByUs = false
            end
        else
            if mySky then pcall(function() mySky:Destroy() end); mySky = nil end
            if removeAtmoOn then
                for _, c in ipairs(Lighting:GetChildren()) do
                    if c:IsA("Atmosphere") then
                        if not table.find(hiddenSkyObjs, c) then hiddenSkyObjs[#hiddenSkyObjs + 1] = c end
                        pcall(function() c.Parent = nil end)
                    end
                end
            elseif #hiddenSkyObjs > 0 then
                for _, c in ipairs(hiddenSkyObjs) do pcall(function() c.Parent = Lighting end) end
                table.clear(hiddenSkyObjs)
            end
            if noCloudsOn then
                local terrain = workspace.Terrain
                local clouds = terrain and terrain:FindFirstChildOfClass("Clouds")
                if clouds and clouds.Enabled then cloudsDisabledByUs = true; clouds.Enabled = false end
            elseif cloudsDisabledByUs then
                local terrain = workspace.Terrain
                local clouds = terrain and terrain:FindFirstChildOfClass("Clouds")
                if clouds then clouds.Enabled = true end
                cloudsDisabledByUs = false
            end
        end
    end

    local function applyLightingAll()
        if not lightOn and not fullbrightOn and not noFogOn then return end
        applyingLight = true
        for _, p in ipairs(WORLD_PROPS) do
            local target = lightOn and lv[p] or nil
            if noFogOn and p == "FogEnd" then target = 100000 end
            if fullbrightOn then
                if p == "Brightness" then target = math.max(tonumber(target) or 2, 3)
                elseif p == "ClockTime" then target = 14
                elseif p == "GlobalShadows" then target = false
                elseif p == "Ambient" or p == "OutdoorAmbient" then target = Color3.fromRGB(220, 220, 220)
                elseif p == "FogEnd" then target = 100000
                end
            end
            if target ~= nil then
                pcall(function()
                    if Lighting[p] ~= target then Lighting[p] = target end
                end)
            end
        end
        applyingLight = false
    end

    local function restoreLightingAll()
        applyingLight = true
        for _, p in ipairs(WORLD_PROPS) do
            if origLight[p] ~= nil then
                pcall(function() Lighting[p] = origLight[p] end)
            end
        end
        applyingLight = false
    end

    -- Instant override guards for Lighting properties + Sky/Atmosphere children
    for _, p in ipairs(WORLD_PROPS) do
        local ok, sig = pcall(function() return Lighting:GetPropertyChangedSignal(p) end)
        if ok and sig then
            worldConns[#worldConns + 1] = sig:Connect(function()
                if applyingLight then return end
                if lightOn or fullbrightOn or noFogOn or skyOn then applyLightingAll() end
            end)
        end
    end
    worldConns[#worldConns + 1] = Lighting.ChildAdded:Connect(function(ch)
        if (skyOn or removeAtmoOn) and ch ~= mySky and (ch:IsA("Sky") or ch:IsA("Atmosphere")) then
            task.defer(enforceSkyAndEnv)
        end
    end)
    worldConns[#worldConns + 1] = Lighting.ChildRemoved:Connect(function(ch)
        if skyOn and ch == mySky then
            task.defer(enforceSkyAndEnv)
        end
    end)

    -- Post Processing & Snow state
    local envState = {
        CCEnabled = false,
        CCTint = Color3.fromRGB(160, 100, 255),
        CCBrightness = 0,
        CCSaturation = 0.6,
        CCContrast = 0.2,
        BloomEnabled = false,
        BloomIntensity = 0.8,
        BloomSize = 24,
        BloomThreshold = 1.2,
        SunRaysEnabled = false,
        SunRaysIntensity = 0.25,
        SunRaysSpread = 0.8,
        DofEnabled = false,
        DofFocus = 45,
        DofFar = 0.35,
        SnowEnabled = false,
        SnowColor = Color3.fromRGB(255, 255, 255),
        SnowRate = 10000,
        SnowSpeed = 30,
    }

    local function updatePostFX()
        local cc = Lighting:FindFirstChild("KETYCorrection")
        if not cc and envState.CCEnabled then
            cc = Instance.new("ColorCorrectionEffect"); cc.Name = "KETYCorrection"; cc.Parent = Lighting
        end
        if cc then
            cc.Enabled = envState.CCEnabled
            cc.TintColor = envState.CCTint
            cc.Brightness = envState.CCBrightness
            cc.Saturation = envState.CCSaturation
            cc.Contrast = envState.CCContrast
        end

        local bl = Lighting:FindFirstChild("KETYBloom")
        if not bl and envState.BloomEnabled then
            bl = Instance.new("BloomEffect"); bl.Name = "KETYBloom"; bl.Parent = Lighting
        end
        if bl then
            bl.Enabled = envState.BloomEnabled
            bl.Intensity = envState.BloomIntensity
            bl.Size = envState.BloomSize
            bl.Threshold = envState.BloomThreshold
        end

        local sr = Lighting:FindFirstChild("KETYSunRays")
        if not sr and envState.SunRaysEnabled then
            sr = Instance.new("SunRaysEffect"); sr.Name = "KETYSunRays"; sr.Parent = Lighting
        end
        if sr then
            sr.Enabled = envState.SunRaysEnabled
            sr.Intensity = envState.SunRaysIntensity
            sr.Spread = envState.SunRaysSpread
        end

        local dof = Lighting:FindFirstChild("KETYDoF")
        if not dof and envState.DofEnabled then
            dof = Instance.new("DepthOfFieldEffect"); dof.Name = "KETYDoF"; dof.Parent = Lighting
        end
        if dof then
            dof.Enabled = envState.DofEnabled
            dof.FocusDistance = envState.DofFocus
            dof.FarIntensity = envState.DofFar
            dof.NearIntensity = 0
        end
    end

    local snowPart, snowEmitter, snowConn
    local function updateSnow()
        if not snowPart and envState.SnowEnabled then
            local old = workspace:FindFirstChild("KETYSnowPart")
            if old then pcall(function() old:Destroy() end) end
            snowPart = Instance.new("Part")
            snowPart.Name = "KETYSnowPart"
            snowPart.Transparency = 1
            snowPart.Anchored = true
            snowPart.CanCollide = false
            snowPart.Size = Vector3.new(60, 1, 60)

            snowEmitter = Instance.new("ParticleEmitter", snowPart)
            snowEmitter.Acceleration = Vector3.new(0, 0, 0)
            snowEmitter.Brightness = 50
            snowEmitter.Drag = 0
            snowEmitter.EmissionDirection = Enum.NormalId.Bottom
            snowEmitter.Lifetime = NumberRange.new(5, 10)
            snowEmitter.LightEmission = 1
            snowEmitter.LightInfluence = 0
            snowEmitter.RotSpeed = NumberRange.new(0, 0)
            snowEmitter.Rotation = NumberRange.new(0, 0)
            snowEmitter.Size = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.33),
                NumberSequenceKeypoint.new(0.55, 0.40),
                NumberSequenceKeypoint.new(1, 0.33),
            })
            snowEmitter.SpreadAngle = Vector2.new(50, 50)
            snowEmitter.Squash = NumberSequence.new(0)
            snowEmitter.Texture = "rbxassetid://99851851"
            snowEmitter.TimeScale = 1
            snowEmitter.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.98, 0.04),
                NumberSequenceKeypoint.new(1, 1),
            })
            snowEmitter.ZOffset = 1
            snowPart.Parent = workspace

            snowConn = RunService.RenderStepped:Connect(function()
                local cam = workspace.CurrentCamera
                if cam and snowPart and snowPart.Parent then
                    snowPart.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 50, 0))
                end
            end)
            worldConns[#worldConns + 1] = snowConn
        end
        if snowEmitter then
            if envState.SnowEnabled then
                snowEmitter.Enabled = true
                snowEmitter.Color = ColorSequence.new(envState.SnowColor)
                snowEmitter.Rate = envState.SnowRate
                snowEmitter.Speed = NumberRange.new(envState.SnowSpeed, envState.SnowSpeed)
            else
                snowEmitter.Enabled = false
            end
        end
    end

    local lastWorldCheck = 0
    worldConns[#worldConns + 1] = RunService.Heartbeat:Connect(function()
        local now = os.clock()
        if now - lastWorldCheck < 0.2 then return end
        lastWorldCheck = now
        if lightOn or fullbrightOn or noFogOn or skyOn then applyLightingAll() end
        if skyOn or noCloudsOn or removeAtmoOn then enforceSkyAndEnv() end
        if envState.CCEnabled or envState.BloomEnabled or envState.SunRaysEnabled or envState.DofEnabled then updatePostFX() end
    end)

    _worldCleanup = function()
        lightOn, fullbrightOn, noFogOn, noCloudsOn, removeAtmoOn, skyOn = false, false, false, false, false, false
        envState.CCEnabled, envState.BloomEnabled, envState.SunRaysEnabled, envState.DofEnabled, envState.SnowEnabled = false, false, false, false, false
        for _, c in ipairs(worldConns) do pcall(function() c:Disconnect() end) end
        enforceSkyAndEnv()
        restoreLightingAll()
        for _, fxName in ipairs({ "KETYCorrection", "KETYBloom", "KETYSunRays", "KETYDoF" }) do
            local fx = Lighting:FindFirstChild(fxName)
            if fx then pcall(function() fx:Destroy() end) end
        end
        if snowPart and snowPart.Parent then pcall(function() snowPart:Destroy() end) end
    end

    local WorldTab = VisSec:CreateTab({ Name = "World", Columns = 2 }, "WorldTab")
    local WLeft = WorldTab:CreateGroupbox({ Name = "Lighting Control", Column = 1 }, "VIS_WorldLight")
    local ResBox = WorldTab:CreateGroupbox({ Name = "Resolution", Column = 1 }, "VIS_Res")
    local WSky = WorldTab:CreateGroupbox({ Name = "Sky Changer", Column = 2 }, "VIS_WorldSky")
    local WRight = WorldTab:CreateGroupbox({ Name = "Post Processing & Snow", Column = 2 }, "VIS_WorldEnv")

    local wDeps = {}
    local function addWDep(obj, condFn)
        if obj and obj.Instance then wDeps[#wDeps + 1] = { inst = obj.Instance, cond = condFn } end
        return obj
    end
    local function syncWDeps()
        local touched = {}
        for _, d in ipairs(wDeps) do
            if d.inst and d.inst.Parent then
                d.inst.Visible = not not d.cond()
                touched[d.inst.Parent] = true
            end
        end
        task.defer(function()
            for body in pairs(touched) do
                local gb = body and body.Parent
                local bl = body and body:FindFirstChildOfClass("UIListLayout")
                if body and gb and bl then
                    local h = math.floor(bl.AbsoluteContentSize.Y)
                    body.Size = UDim2.new(1, -20, 0, h)
                    gb.Size = UDim2.new(1, -2, 0, h + 42)
                end
            end
        end)
    end

    -- Left Column 1: Lighting Control
    WLeft:CreateCheckbox({ Name = "Custom Lighting", CurrentValue = false, Callback = function(v)
        lightOn = v
        if v or fullbrightOn or noFogOn or skyOn then applyLightingAll() else restoreLightingAll() end
        syncWDeps()
    end }, "WLD_LightOn")
    WLeft:CreateCheckbox({ Name = "Fullbright", CurrentValue = false, Callback = function(v)
        fullbrightOn = v
        if v or lightOn or noFogOn or skyOn then applyLightingAll() else restoreLightingAll() end
    end }, "WLD_Fullbright")
    WLeft:CreateCheckbox({ Name = "No Fog", CurrentValue = false, Callback = function(v)
        noFogOn = v
        if v or lightOn or fullbrightOn or skyOn then applyLightingAll() else restoreLightingAll() end
    end }, "WLD_NoFog")
    WLeft:CreateCheckbox({ Name = "No Clouds", CurrentValue = false, Callback = function(v)
        noCloudsOn = v; enforceSkyAndEnv()
    end }, "WLD_NoClouds")
    WLeft:CreateCheckbox({ Name = "Remove Atmosphere", CurrentValue = false, Callback = function(v)
        removeAtmoOn = v; enforceSkyAndEnv()
    end }, "WLD_RemAtmo")

    addWDep(WLeft:CreateSlider({ Name = "Brightness", Range = { 0, 10 }, Increment = 0.1, CurrentValue = tonumber(lv.Brightness) or 2, Callback = function(v) lv.Brightness = v; applyLightingAll() end }, "WLD_Bright"), function() return lightOn end)
    addWDep(WLeft:CreateSlider({ Name = "ClockTime", Range = { 0, 24 }, Increment = 0.2, CurrentValue = tonumber(lv.ClockTime) or 14, Callback = function(v) lv.ClockTime = v; applyLightingAll() end }, "WLD_Clock"), function() return lightOn end)
    addWDep(WLeft:CreateSlider({ Name = "Sun Angle (Latitude)", Range = { -90, 90 }, Increment = 1, CurrentValue = tonumber(lv.GeographicLatitude) or 41, Callback = function(v) lv.GeographicLatitude = v; applyLightingAll() end }, "WLD_Lat"), function() return lightOn end)
    addWDep(WLeft:CreateSlider({ Name = "Exposure", Range = { -3, 3 }, Increment = 0.1, CurrentValue = tonumber(lv.ExposureCompensation) or 0, Callback = function(v) lv.ExposureCompensation = v; applyLightingAll() end }, "WLD_Exp"), function() return lightOn end)
    addWDep(WLeft:CreateCheckbox({ Name = "Global Shadows", CurrentValue = (lv.GlobalShadows ~= false), Callback = function(v) lv.GlobalShadows = v; applyLightingAll() end }, "WLD_Shadows"), function() return lightOn end)
    addWDep(WLeft:CreateSlider({ Name = "Shadow Softness", Range = { 0, 1 }, Increment = 0.05, CurrentValue = tonumber(lv.ShadowSoftness) or 0.2, Callback = function(v) lv.ShadowSoftness = v; applyLightingAll() end }, "WLD_ShadowSoft"), function() return lightOn end)
    addWDep(WLeft:CreateSlider({ Name = "Diffuse Scale", Range = { 0, 2 }, Increment = 0.05, CurrentValue = tonumber(lv.EnvironmentDiffuseScale) or 1, Callback = function(v) lv.EnvironmentDiffuseScale = v; applyLightingAll() end }, "WLD_Diff"), function() return lightOn end)
    addWDep(WLeft:CreateSlider({ Name = "Specular Scale", Range = { 0, 2 }, Increment = 0.05, CurrentValue = tonumber(lv.EnvironmentSpecularScale) or 1, Callback = function(v) lv.EnvironmentSpecularScale = v; applyLightingAll() end }, "WLD_Spec"), function() return lightOn end)
    addWDep(WLeft:CreateSlider({ Name = "Fog Start", Range = { 0, 5000 }, Increment = 10, CurrentValue = tonumber(lv.FogStart) or 0, Callback = function(v) lv.FogStart = v; applyLightingAll() end }, "WLD_FogStart"), function() return lightOn end)
    addWDep(WLeft:CreateSlider({ Name = "Fog End", Range = { 50, 100000 }, Increment = 100, CurrentValue = tonumber(lv.FogEnd) or 100000, Callback = function(v) lv.FogEnd = v; applyLightingAll() end }, "WLD_FogEnd"), function() return lightOn end)

    local ambLbl = addWDep(WLeft:CreateLabel({ Name = "Ambient / Outdoor" }, "WLD_AmbLbl"), function() return lightOn end)
    ambLbl:AddColorPicker({ Name = "Ambient", CurrentValue = lv.Ambient or Color3.fromRGB(128, 128, 128), Callback = function(c) lv.Ambient = c; applyLightingAll() end }, "WLD_Ambient")
    ambLbl:AddColorPicker({ Name = "OutdoorAmbient", CurrentValue = lv.OutdoorAmbient or Color3.fromRGB(128, 128, 128), Callback = function(c) lv.OutdoorAmbient = c; applyLightingAll() end }, "WLD_OutAmbient")
    local csLbl = addWDep(WLeft:CreateLabel({ Name = "ColorShift / Fog" }, "WLD_CsLbl"), function() return lightOn end)
    csLbl:AddColorPicker({ Name = "ColorShift_Top", CurrentValue = lv.ColorShift_Top or Color3.new(0, 0, 0), Callback = function(c) lv.ColorShift_Top = c; applyLightingAll() end }, "WLD_CSTop")
    csLbl:AddColorPicker({ Name = "ColorShift_Bottom", CurrentValue = lv.ColorShift_Bottom or Color3.new(0, 0, 0), Callback = function(c) lv.ColorShift_Bottom = c; applyLightingAll() end }, "WLD_CSBot")
    csLbl:AddColorPicker({ Name = "FogColor", CurrentValue = lv.FogColor or Color3.fromRGB(192, 192, 192), Callback = function(c) lv.FogColor = c; applyLightingAll() end }, "WLD_FogCol")

    -- Left Column 2: Resolution (moved into World)
    ResBox:CreateCheckbox({ Name = "Stretch Resolution", CurrentValue = false, Callback = function(v) resEnabled = v end }, "RES_Enabled")
    ResBox:CreateSlider({ Name = "Stretch Scale", Range = { 0.3, 1.5 }, Increment = 0.05, CurrentValue = 0.75, Callback = function(v) resRatio = v end }, "RES_Scale")

    -- Right Column 1: Sky Changer (clean 6-face public presets + Custom + override guard)
    WSky:CreateCheckbox({ Name = "Sky Changer", CurrentValue = false, Callback = function(v)
        skyOn = v
        enforceSkyAndEnv()
        syncWDeps()
    end }, "WLD_SkyOn")
    local skyLbl = addWDep(WSky:CreateLabel({ Name = "Sky Preset" }, "WLD_SkyLbl"), function() return skyOn end)
    skyLbl:AddDropdown({ Options = SKY_LIST, CurrentOption = { "Default" }, Callback = function(opt)
        skyChoice = (type(opt) == "table" and opt[1]) or opt or "Default"
        enforceSkyAndEnv()
        syncWDeps()
    end }, "WLD_SkyPreset")
    addWDep(WSky:CreateInput({ Name = "Custom Sky ID", PlaceholderText = "e.g. 6444884337", Callback = function(v)
        skyCustomId = tostring(v or "")
        enforceSkyAndEnv()
    end }, "WLD_SkyCustomId"), function() return skyOn and skyChoice == "Custom" end)
    addWDep(WSky:CreateCheckbox({ Name = "Celestial Bodies", CurrentValue = false, Callback = function(v)
        skyCelestial = v; enforceSkyAndEnv()
    end }, "WLD_SkyCel"), function() return skyOn end)
    addWDep(WSky:CreateSlider({ Name = "Star Count", Range = { 0, 5000 }, Increment = 100, CurrentValue = 0, Callback = function(v)
        skyStars = v; enforceSkyAndEnv()
    end }, "WLD_SkyStars"), function() return skyOn end)

    -- Right Column 2: Snow + Post Processing (CC, Bloom, SunRays, DoF)
    local snowChk = WRight:CreateCheckbox({ Name = "Snow", CurrentValue = false, Callback = function(v)
        envState.SnowEnabled = v; updateSnow(); syncWDeps()
    end }, "WLD_Snow")
    snowChk:AddColorPicker({ Name = "Snow Color", CurrentValue = envState.SnowColor, Callback = function(c) envState.SnowColor = c; updateSnow() end }, "WLD_SnowCol")
    addWDep(WRight:CreateSlider({ Name = "Snow Density", Range = { 100, 50000 }, Increment = 100, CurrentValue = 10000, Callback = function(v) envState.SnowRate = v; updateSnow() end }, "WLD_SnowRate"), function() return envState.SnowEnabled end)
    addWDep(WRight:CreateSlider({ Name = "Snow Speed", Range = { 1, 100 }, Increment = 1, CurrentValue = 30, Callback = function(v) envState.SnowSpeed = v; updateSnow() end }, "WLD_SnowSpd"), function() return envState.SnowEnabled end)

    WRight:CreateDivider()
    local ccChk = WRight:CreateCheckbox({ Name = "Color Correction", CurrentValue = false, Callback = function(v)
        envState.CCEnabled = v; updatePostFX(); syncWDeps()
    end }, "WLD_CC")
    ccChk:AddColorPicker({ Name = "Tint Color", CurrentValue = envState.CCTint, Callback = function(c) envState.CCTint = c; updatePostFX() end }, "WLD_CCTint")
    addWDep(WRight:CreateSlider({ Name = "CC Brightness", Range = { -1, 1 }, Increment = 0.05, CurrentValue = 0, Callback = function(v) envState.CCBrightness = v; updatePostFX() end }, "WLD_CCBrt"), function() return envState.CCEnabled end)
    addWDep(WRight:CreateSlider({ Name = "Saturation", Range = { -1, 1 }, Increment = 0.05, CurrentValue = 0.6, Callback = function(v) envState.CCSaturation = v; updatePostFX() end }, "WLD_CCSat"), function() return envState.CCEnabled end)
    addWDep(WRight:CreateSlider({ Name = "Contrast", Range = { -1, 1 }, Increment = 0.05, CurrentValue = 0.2, Callback = function(v) envState.CCContrast = v; updatePostFX() end }, "WLD_CCCon"), function() return envState.CCEnabled end)

    WRight:CreateCheckbox({ Name = "Bloom", CurrentValue = false, Callback = function(v)
        envState.BloomEnabled = v; updatePostFX(); syncWDeps()
    end }, "WLD_Bloom")
    addWDep(WRight:CreateSlider({ Name = "Bloom Intensity", Range = { 0, 3 }, Increment = 0.05, CurrentValue = 0.8, Callback = function(v) envState.BloomIntensity = v; updatePostFX() end }, "WLD_BlmInt"), function() return envState.BloomEnabled end)
    addWDep(WRight:CreateSlider({ Name = "Bloom Size", Range = { 0, 56 }, Increment = 1, CurrentValue = 24, Callback = function(v) envState.BloomSize = v; updatePostFX() end }, "WLD_BlmSz"), function() return envState.BloomEnabled end)
    addWDep(WRight:CreateSlider({ Name = "Bloom Threshold", Range = { 0, 4 }, Increment = 0.1, CurrentValue = 1.2, Callback = function(v) envState.BloomThreshold = v; updatePostFX() end }, "WLD_BlmThr"), function() return envState.BloomEnabled end)

    WRight:CreateCheckbox({ Name = "SunRays", CurrentValue = false, Callback = function(v)
        envState.SunRaysEnabled = v; updatePostFX(); syncWDeps()
    end }, "WLD_SunRays")
    addWDep(WRight:CreateSlider({ Name = "SunRays Intensity", Range = { 0, 1 }, Increment = 0.05, CurrentValue = 0.25, Callback = function(v) envState.SunRaysIntensity = v; updatePostFX() end }, "WLD_SRInt"), function() return envState.SunRaysEnabled end)
    addWDep(WRight:CreateSlider({ Name = "SunRays Spread", Range = { 0, 1 }, Increment = 0.05, CurrentValue = 0.8, Callback = function(v) envState.SunRaysSpread = v; updatePostFX() end }, "WLD_SRSpr"), function() return envState.SunRaysEnabled end)

    WRight:CreateCheckbox({ Name = "Depth of Field", CurrentValue = false, Callback = function(v)
        envState.DofEnabled = v; updatePostFX(); syncWDeps()
    end }, "WLD_DoF")
    addWDep(WRight:CreateSlider({ Name = "Focus Distance", Range = { 0, 200 }, Increment = 2, CurrentValue = 45, Callback = function(v) envState.DofFocus = v; updatePostFX() end }, "WLD_DofFoc"), function() return envState.DofEnabled end)
    addWDep(WRight:CreateSlider({ Name = "Far Blur Intensity", Range = { 0, 1 }, Increment = 0.05, CurrentValue = 0.35, Callback = function(v) envState.DofFar = v; updatePostFX() end }, "WLD_DofFar"), function() return envState.DofEnabled end)

    syncWDeps()
    _postLoadHooks[#_postLoadHooks + 1] = syncWDeps
end

-- 5. ViewModel (placeholder + Unlock All)
local ViewModelTab = VisSec:CreateTab({ Name = "ViewModel", Columns = 2 }, "ViewModelTab")
local VmBox = ViewModelTab:CreateGroupbox({ Name = "ViewModel", Column = 1 }, "VIS_VM")
VmBox:CreateParagraph({ Name = "ViewModel", Content = "Coming soon." }, "VM_Placeholder")

-- ==================== MISC ====================
local _setUnlockAllEnabled, _uaRefreshFn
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

    _setUnlockAllEnabled = setUnlockAllEnabled
    _uaRefreshFn = _refreshAllUnlockAll

    

    _uaCleanup = function()
        getgenv().UnlockAllEnabled = false
        ua.enabled = false
        if _uaInitialized then
            _refreshAllUnlockAll()
        end
    end
end)()


local UnlockBox = ViewModelTab:CreateGroupbox({ Name = "Unlock All", Column = 2 }, "MISC_UnlockAll")
UnlockBox:CreateCheckbox({ Name = "Unlock All", CurrentValue = false, Callback = function(v)
    if _setUnlockAllEnabled then _setUnlockAllEnabled(v) end
end }, "UA_Enabled")
UnlockBox:CreateButton({ Name = "Refresh", Style = 2, Callback = function()
    if _uaRefreshFn then pcall(_uaRefreshFn) end
    Starlight:Notification({ Title = "Unlock All", Content = "Refreshed.", Duration = 2 })
end }, "UA_Refresh")

local AutoWepBox = MiscTab:CreateGroupbox({ Name = "AutoWepon", Column = 2 }, "MISC_AutoWepon")
local _awDisable
local _awConns = {}
do
    local autoLoadoutEnabled = false
    _awDisable = function() autoLoadoutEnabled = false end
    local ChosenWeapons = { "None", "None", "None", "None" }
    local WeaponLists = {}

    local AutoLoadout_ItemLibrary = nil
    local AutoLoadout_FighterController = FighterController
    local AutoLoadout_DuelController = nil

    local function refreshWeapons()
        _fixId()
        if not AutoLoadout_ItemLibrary then
            local Modules = ReplicatedStorage:FindFirstChild("Modules")
            if Modules and Modules:FindFirstChild("ItemLibrary") then
                pcall(function() AutoLoadout_ItemLibrary = require(Modules.ItemLibrary) end)
            end
        end
        if not AutoLoadout_FighterController then
            local ps = lp:FindFirstChild("PlayerScripts")
            local Controllers = ps and ps:FindFirstChild("Controllers")
            if Controllers and Controllers:FindFirstChild("FighterController") then
                pcall(function() AutoLoadout_FighterController = require(Controllers.FighterController) end)
            end
        end
        if not AutoLoadout_DuelController then
            local ps = lp:FindFirstChild("PlayerScripts")
            local Controllers = ps and ps:FindFirstChild("Controllers")
            if Controllers and Controllers:FindFirstChild("DuelController") then
                pcall(function() AutoLoadout_DuelController = require(Controllers.DuelController) end)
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
    AutoWepBox:CreateCheckbox({ Name = "AutoWeapon", CurrentValue = false, Callback = function(v)
        autoLoadoutEnabled = v
        if v and enforceAutoLoadout then enforceAutoLoadout() end
    end }, "AW_Enabled")
    AutoWepBox:CreateDivider()

    local PriDropObj = AutoWepBox:CreateLabel({ Name = "Primary" }, "AW_PriLbl"):AddDropdown({ Options = { "None" }, CurrentOption = { "None" }, Callback = function(opt)
        ChosenWeapons[1] = (type(opt) == "table" and opt[1]) or opt or "None"
    end }, "PriDrop")
    local SecDropObj = AutoWepBox:CreateLabel({ Name = "Secondary" }, "AW_SecLbl"):AddDropdown({ Options = { "None" }, CurrentOption = { "None" }, Callback = function(opt)
        ChosenWeapons[2] = (type(opt) == "table" and opt[1]) or opt or "None"
    end }, "SecDrop")
    local MelDropObj = AutoWepBox:CreateLabel({ Name = "Melee" }, "AW_MelLbl"):AddDropdown({ Options = { "None" }, CurrentOption = { "None" }, Callback = function(opt)
        ChosenWeapons[3] = (type(opt) == "table" and opt[1]) or opt or "None"
    end }, "MelDrop")
    local UtiDropObj = AutoWepBox:CreateLabel({ Name = "Utility" }, "AW_UtiLbl"):AddDropdown({ Options = { "None" }, CurrentOption = { "None" }, Callback = function(opt)
        ChosenWeapons[4] = (type(opt) == "table" and opt[1]) or opt or "None"
    end }, "UtiDrop")

    local dropObjs = { PriDropObj, SecDropObj, MelDropObj, UtiDropObj }
    local dropIds  = { "PriDrop", "SecDrop", "MelDrop", "UtiDrop" }
    local _lastWeaponListKey = { "None", "None", "None", "None" }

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
                    local targetVal
                    if current and current ~= "None" and table.find(list, current) then
                        targetVal = current
                    elseif ChosenWeapons[i] and ChosenWeapons[i] ~= "None" and table.find(list, ChosenWeapons[i]) then
                        targetVal = ChosenWeapons[i]
                    else
                        targetVal = list[1]
                    end
                    ChosenWeapons[i] = targetVal
                    if drop.Set then
                        pcall(drop.Set, drop, { Options = list, CurrentOption = { targetVal } })
                    end
                end
            end
        end
    end

    AutoWepBox:CreateButton({ Name = "Refresh Weapons Data", Style = 2, Callback = function()
        refreshWeapons()
        updateWeaponLabels(true)
    end }, "AW_RefreshBtn")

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
            pcall(function() ReplicatedStorage.Remotes.Duels.PickWeaponsAheadOfTime:FireServer(validLoadout) end)
        else
            pcall(function() ReplicatedStorage.Remotes.Replication.Fighter.PickWeapons:FireServer(validLoadout) end)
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
                        _awConns[#_awConns + 1] = guiObj:GetPropertyChangedSignal("Enabled"):Connect(function()
                            if autoLoadoutEnabled and guiObj.Enabled then
                                guiObj.Enabled = false; refreshWeapons(); triggerAutoLoadout()
                            end
                        end)
                    elseif guiObj:IsA("GuiObject") then
                        guiObj.Visible = false
                        _awConns[#_awConns + 1] = guiObj:GetPropertyChangedSignal("Visible"):Connect(function()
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
                for _, sub in ipairs(guiObj:GetChildren()) do hideExpectedUI(sub) end
                _awConns[#_awConns + 1] = guiObj.ChildAdded:Connect(hideExpectedUI)
            end
        end
        _awConns[#_awConns + 1] = PlayerGui.ChildAdded:Connect(scanTop)
        for _, child in ipairs(PlayerGui:GetChildren()) do scanTop(child) end

        local function attachToFighter()
            if AutoLoadout_FighterController and AutoLoadout_FighterController.LocalFighter and type(AutoLoadout_FighterController.LocalFighter.GetPropertyChangedSignal) == "function" then
                _awConns[#_awConns + 1] = AutoLoadout_FighterController.LocalFighter:GetPropertyChangedSignal("CanPickWeapons"):Connect(function()
                    if autoLoadoutEnabled and AutoLoadout_FighterController.LocalFighter:Get("CanPickWeapons") then
                        refreshWeapons(); triggerAutoLoadout()
                    end
                end)
            end
        end

        if AutoLoadout_FighterController then
            attachToFighter()
            if type(AutoLoadout_FighterController.FighterAdded) == "userdata" then
                _awConns[#_awConns + 1] = AutoLoadout_FighterController.FighterAdded:Connect(attachToFighter)
            end
        end
    end

    task.delay(1.0, function()
        local Modules = ReplicatedStorage and (ReplicatedStorage:FindFirstChild("Modules") or ReplicatedStorage:WaitForChild("Modules", 5))
        local il = Modules and (Modules:FindFirstChild("ItemLibrary") or Modules:WaitForChild("ItemLibrary", 5))
        if il then pcall(function() AutoLoadout_ItemLibrary = require(il) end) end
        local playerScripts = lp and (lp:FindFirstChild("PlayerScripts") or lp:WaitForChild("PlayerScripts", 5))
        local Controllers = playerScripts and (playerScripts:FindFirstChild("Controllers") or playerScripts:WaitForChild("Controllers", 5))
        if Controllers then
            local fc = Controllers:FindFirstChild("FighterController") or Controllers:WaitForChild("FighterController", 5)
            if fc then pcall(function() AutoLoadout_FighterController = require(fc) end) end
            local dc = Controllers:FindFirstChild("DuelController") or Controllers:WaitForChild("DuelController", 5)
            if dc then pcall(function() AutoLoadout_DuelController = require(dc) end) end
        end
        _fixId()
        refreshWeapons()
        updateWeaponLabels(true)
        if autoLoadoutEnabled and enforceAutoLoadout then enforceAutoLoadout() end
    end)

    _awConns[#_awConns + 1] = lp.CharacterAdded:Connect(function()
        task.wait(1.5)
        if autoLoadoutEnabled then
            refreshWeapons()
            triggerAutoLoadout()
        end
    end)
end

-- HitSoundChanger (Misc Column 1, NewModpack ClientViewModel method)
local _hsCleanup = nil
do
    local SoundService = game:GetService("SoundService")
    local HS_PRESETS = {
        ["Skeet"]         = "rbxassetid://4817809188",
        ["Skeet Alt"]     = "rbxassetid://135241348240219",
        ["Neverlose"]     = "rbxassetid://8679627751",
        ["Sparkle"]       = "rbxassetid://110241936966089",
        ["Rust"]          = "rbxassetid://4764109000",
        ["Fatality"]      = "rbxassetid://6534947869",
        ["Osu"]           = "rbxassetid://7144958286",
        ["Valorant"]      = "rbxassetid://8598765102",
        ["CSGO"]          = "rbxassetid://5764885315",
        ["Hitmarker"]     = "rbxassetid://133749572213659",
        ["Minecraft Bow"] = "rbxassetid://3442683707",
        ["Bonk"]          = "rbxassetid://5766898159",
        ["Windows XP"]    = "rbxassetid://17148249625",
    }
    local HS_LIST = {
        "Skeet", "Skeet Alt", "Neverlose", "Sparkle", "Rust", "Fatality",
        "Osu", "Valorant", "CSGO", "Hitmarker", "Minecraft Bow", "Bonk", "Windows XP", "Custom",
    }

    local hsEnabled = false
    local hsPreset = "Skeet"
    local hsCustomId = "4764109000"
    local hsVolume = 1
    local hsPitch = 1
    local hsConn = nil

    local function getCurrentHitSoundId()
        if hsPreset == "Custom" then
            local id = string.match(tostring(hsCustomId or ""), "%d+")
            return id and ("rbxassetid://" .. id) or "rbxassetid://4764109000"
        end
        return HS_PRESETS[hsPreset] or "rbxassetid://4817809188"
    end

    local Debris = game:GetService("Debris")
    local hsCVM = nil
    local hsOrigPlay = nil
    local hsHooked = false

    local function installHitSoundHook()
        if hsHooked then return end
        pcall(function()
            local cvmMod = nil
            local ps = lp:FindFirstChild("PlayerScripts")
            if ps then
                local mods = ps:FindFirstChild("Modules")
                local crc = mods and mods:FindFirstChild("ClientReplicatedClasses")
                local cf = crc and crc:FindFirstChild("ClientFighter")
                local ci = cf and cf:FindFirstChild("ClientItem")
                cvmMod = ci and ci:FindFirstChild("ClientViewModel")
                if not cvmMod then
                    for _, v in ipairs(ps:GetDescendants()) do
                        if v:IsA("ModuleScript") and (v.Name == "ClientViewModel" or v.Name == "ModuleScript_ClientViewModel") then
                            cvmMod = v; break
                        end
                    end
                end
            end
            if cvmMod then
                hsCVM = require(cvmMod)
                if type(hsCVM) == "table" and type(hsCVM.PlayHitmarkerSound) == "function" then
                    if not getgenv()._KETY_OrigHitmarkerSound then
                        getgenv()._KETY_OrigHitmarkerSound = hsCVM.PlayHitmarkerSound
                    end
                    hsOrigPlay = getgenv()._KETY_OrigHitmarkerSound
                    hsCVM.PlayHitmarkerSound = function(self, isHead, volumeMult, ...)
                        if hsEnabled then
                            local id = getCurrentHitSoundId()
                            if id and id ~= "" then
                                local s = Instance.new("Sound")
                                s.SoundId = id
                                s.Volume = hsVolume
                                s.PlaybackSpeed = hsPitch
                                s.Parent = SoundService
                                s:Play()
                                Debris:AddItem(s, 2.5)
                                return
                            end
                        end
                        if hsOrigPlay then
                            return hsOrigPlay(self, isHead, volumeMult, ...)
                        end
                    end
                    hsHooked = true
                end
            end
        end)
    end

    local function updateHitSoundChanger()
        if hsEnabled then
            installHitSoundHook()
        end
    end

    _hsCleanup = function()
        hsEnabled = false
        if hsCVM and hsOrigPlay then
            pcall(function() hsCVM.PlayHitmarkerSound = hsOrigPlay end)
        end
        if hsConn then pcall(function() hsConn:Disconnect() end); hsConn = nil end
    end

    local HsBox = MiscTab:CreateGroupbox({ Name = "HitSound Changer", Column = 1 }, "MISC_HitSound")
    local hsDeps = {}
    local function addHsDep(obj, condFn)
        if obj and obj.Instance then hsDeps[#hsDeps + 1] = { inst = obj.Instance, cond = condFn } end
        return obj
    end
    local function syncHsDeps()
        local touched = {}
        for _, d in ipairs(hsDeps) do
            if d.inst and d.inst.Parent then
                d.inst.Visible = not not d.cond()
                touched[d.inst.Parent] = true
            end
        end
        task.defer(function()
            for body in pairs(touched) do
                local gb = body and body.Parent
                local bl = body and body:FindFirstChildOfClass("UIListLayout")
                if body and gb and bl then
                    local h = math.floor(bl.AbsoluteContentSize.Y)
                    body.Size = UDim2.new(1, -20, 0, h)
                    gb.Size = UDim2.new(1, -2, 0, h + 42)
                end
            end
        end)
    end

    HsBox:CreateCheckbox({ Name = "HitSoundChanger", CurrentValue = false, Callback = function(v)
        hsEnabled = v
        updateHitSoundChanger()
        syncHsDeps()
    end }, "HS_Enabled")

    local hsLbl = addHsDep(HsBox:CreateLabel({ Name = "Sound Preset" }, "HS_PresetLbl"), function() return hsEnabled end)
    hsLbl:AddDropdown({ Options = HS_LIST, CurrentOption = { "Skeet" }, Callback = function(opt)
        hsPreset = (type(opt) == "table" and opt[1]) or opt or "Skeet"
        syncHsDeps()
    end }, "HS_Preset")

    addHsDep(HsBox:CreateInput({ Name = "Custom Sound ID", CurrentValue = "4764109000", PlaceholderText = "Enter Sound ID", Callback = function(v)
        hsCustomId = tostring(v or "")
    end }, "HS_CustomId"), function() return hsEnabled and hsPreset == "Custom" end)

    addHsDep(HsBox:CreateSlider({ Name = "Volume", Range = { 0.1, 5 }, Increment = 0.1, CurrentValue = 1, Callback = function(v) hsVolume = v end }, "HS_Vol"), function() return hsEnabled end)
    addHsDep(HsBox:CreateSlider({ Name = "Pitch", Range = { 0.5, 2 }, Increment = 0.05, CurrentValue = 1, Callback = function(v) hsPitch = v end }, "HS_Pitch"), function() return hsEnabled end)

    addHsDep(HsBox:CreateButton({ Name = "Test Sound", Style = 2, Callback = function()
        pcall(function()
            local s = Instance.new("Sound")
            s.SoundId = getCurrentHitSoundId()
            s.Volume = hsVolume
            s.PlaybackSpeed = hsPitch
            s.Parent = SoundService
            s:Play()
            task.delay(3, function() if s and s.Parent then s:Destroy() end end)
        end)
    end }, "HS_Test"), function() return hsEnabled end)

    syncHsDeps()
    _postLoadHooks[#_postLoadHooks + 1] = syncHsDeps
end

-- ==================== SETTINGS ====================
local SetTab = SetSec:CreateTab({ Name = "Settings", Columns = 2 }, "SettingTab")

local MenuBox = SetTab:CreateGroupbox({ Name = "Menu", Column = 1 }, "SET_Menu")
MenuBox:CreateKeybind({
    Name = "Menu Keybind",
    CurrentKeybind = Starlight.WindowKeybind,
    IsMenuKey = true,
    ChangedCallback = function(newKey)
        Starlight.WindowKeybind = newKey
    end,
}, "CFG_MenuKey")
MenuBox:CreateToggle({
    Name = "KeyBindMenu",
    CurrentValue = true,
    Style = 2,
    Callback = function(v)
        Window:SetKeybindMenu(v)
    end,
}, "CFG_ShowKBMenu")
MenuBox:CreateSlider({ Name = "Menu transparency", Range = { 0, 1 }, Increment = 0.05, CurrentValue = 0.12, Callback = function() end }, "CFG_KBTrans")
MenuBox:CreateButton({ Name = "Unload UI", Style = 2, Callback = function()
    if getgenv()._KeittyHubSL_Cleanup then getgenv()._KeittyHubSL_Cleanup() else Starlight:Destroy() end
end }, "CFG_Unload")

local CfgBox = SetTab:CreateGroupbox({ Name = "Configuration", Column = 2 }, "SET_Cfg")
local _runAutoLoad
do
    local CFG_DIR = "KeittyHub_Configs"
    local AUTOLOAD_FILE = CFG_DIR .. "/_autoload.txt"

    local function ensureCfgDir()
        if type(isfolder) == "function" and type(makefolder) == "function" then
            if not isfolder(CFG_DIR) then pcall(makefolder, CFG_DIR) end
        end
    end
    local function cleanCfgName(s)
        return tostring(s or ""):gsub("[\\/:*?\"<>|]", ""):match("^%s*(.-)%s*$") or ""
    end
    local function cfgPath(name)
        return CFG_DIR .. "/" .. name .. ".json"
    end
    local function listConfigs()
        local out = {}
        if type(listfiles) ~= "function" then return out end
        ensureCfgDir()
        local ok, files = pcall(listfiles, CFG_DIR)
        if not ok or type(files) ~= "table" then return out end
        for _, f in ipairs(files) do
            local n = tostring(f):match("([^/\\]+)%.json$")
            if n then out[#out + 1] = n end
        end
        table.sort(out)
        return out
    end
    local function getAutoloadName()
        if type(isfile) ~= "function" or type(readfile) ~= "function" or not isfile(AUTOLOAD_FILE) then return "None" end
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
            local okG, val = pcall(item.get)
            if okG and val ~= nil then data[idx] = val end
        end
        local okE, encoded = pcall(HttpService.JSONEncode, HttpService, data)
        if not okE or type(encoded) ~= "string" then return false end
        return pcall(writefile, cfgPath(name), encoded)
    end
    local function loadConfig(name)
        name = cleanCfgName(name)
        if name == "" or type(isfile) ~= "function" or type(readfile) ~= "function" then return false end
        local path = cfgPath(name)
        if not isfile(path) then return false end
        local okR, raw = pcall(readfile, path)
        if not okR or type(raw) ~= "string" then return false end
        local okD, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
        if not okD or type(decoded) ~= "table" then return false end
        local step = 0
        local canYield = type(coroutine.isyieldable) == "function" and coroutine.isyieldable()
        for pass = 1, 2 do
            for idx, item in pairs(_cfgItems) do
                if (pass == 2) == (item.isEnable == true) then
                    if decoded[idx] ~= nil then
                        pcall(item.set, decoded[idx])
                    elseif item.default ~= nil then
                        pcall(item.set, item.default)
                    end
                    step += 1
                    if canYield and (step % 25 == 0) then task.wait() end
                end
            end
        end
        for _, fn in ipairs(_postLoadHooks) do pcall(fn) end
        return true
    end

    local cfgInputName = ""
    local selectedConfig = nil
    local suppressList = false

    CfgBox:CreateInput({
        Name = "Config Name",
        CurrentValue = "",
        PlaceholderText = "default",
        RemoveTextAfterFocusLost = false,
        RemoveTextOnFocus = false,
        Enter = false,
        Callback = function(v) cfgInputName = tostring(v or "") end,
    }, "CFG_Name")

    local cfgLbl = CfgBox:CreateLabel({ Name = "Config List" }, "CFG_ListLbl")
    local initList = listConfigs()
    local initOpts = (#initList > 0) and initList or { "None" }
    selectedConfig = (#initList > 0) and initList[1] or nil

    local cfgListDD = cfgLbl:AddDropdown({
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
            pcall(cfgListDD.Set, cfgListDD, { Options = opts, CurrentOption = { pick } })
            suppressList = false
        end
    end

    local autoLbl = nil
    local function setAutoLabel(name)
        local text = "Current Autoload: " .. tostring((name and name ~= "") and name or "None")
        if autoLbl and autoLbl.Set then pcall(autoLbl.Set, autoLbl, { Name = text }) end
    end

    CfgBox:CreateButton({ Name = "Create Config", Style = 1, Callback = function()
        local target = cleanCfgName(cfgInputName)
        if target == "" then target = "default" end
        if saveConfig(target) then
            refreshList(target)
            Starlight:Notification({ Title = "Config Created", Content = "Created config: " .. target, Duration = 3 })
        else
            Starlight:Notification({ Title = "Config Error", Content = "Failed to create config: " .. target, Duration = 3 })
        end
    end }, "CFG_Create")

    CfgBox:CreateButton({ Name = "Save Config", Style = 2, Callback = function()
        local target = selectedConfig or cleanCfgName(cfgInputName)
        if target == "" then target = "default" end
        if saveConfig(target) then
            refreshList(target)
            Starlight:Notification({ Title = "Config Saved", Content = "Saved config: " .. target, Duration = 3 })
        else
            Starlight:Notification({ Title = "Config Error", Content = "Failed to save config: " .. target, Duration = 3 })
        end
    end }, "CFG_Save")

    CfgBox:CreateButton({ Name = "Load Config", Style = 2, Callback = function()
        local target = selectedConfig or cleanCfgName(cfgInputName)
        if target and target ~= "" and loadConfig(target) then
            Starlight:Notification({ Title = "Config Loaded", Content = "Loaded config: " .. target, Duration = 3 })
        else
            Starlight:Notification({ Title = "Config Error", Content = "Failed to load config.", Duration = 3 })
        end
    end }, "CFG_Load")

    CfgBox:CreateButton({ Name = "Delete Config", Style = 2, Callback = function()
        local target = selectedConfig or cleanCfgName(cfgInputName)
        if target and target ~= "" and type(delfile) == "function" and type(isfile) == "function" then
            local p = cfgPath(target)
            if isfile(p) then pcall(delfile, p) end
            refreshList(nil)
            Starlight:Notification({ Title = "Config Deleted", Content = "Deleted config: " .. target, Duration = 3 })
        end
    end }, "CFG_Delete")

    CfgBox:CreateButton({ Name = "Set as Autoload", Style = 2, Callback = function()
        local target = selectedConfig or cleanCfgName(cfgInputName)
        if not target or target == "" then return end
        ensureCfgDir()
        if type(writefile) == "function" and pcall(writefile, AUTOLOAD_FILE, target) then
            setAutoLabel(target)
            Starlight:Notification({ Title = "Autoload Set", Content = "Autoload set to: " .. target, Duration = 3 })
        end
    end }, "CFG_SetAuto")

    CfgBox:CreateButton({ Name = "Remove Autoload", Style = 2, Callback = function()
        if type(delfile) == "function" and type(isfile) == "function" and isfile(AUTOLOAD_FILE) then
            pcall(delfile, AUTOLOAD_FILE)
        end
        setAutoLabel("None")
        Starlight:Notification({ Title = "Autoload Removed", Content = "Autoload cleared.", Duration = 3 })
    end }, "CFG_RemAuto")

    local initAuto = getAutoloadName()
    autoLbl = CfgBox:CreateLabel({ Name = "Current Autoload: " .. initAuto }, "CFG_AutoLbl")

    _runAutoLoad = function()
        local a = getAutoloadName()
        if a and a ~= "None" and loadConfig(a) then
            Starlight:Notification({ Title = "Autoload", Content = "Auto-loaded config: " .. a, Duration = 3 })
        end
    end
end

if _runAutoLoad then
    task.defer(_runAutoLoad)
end

getgenv()._KeittyHubSL_Cleanup = function()
    if getgenv().SilentConfig then getgenv().SilentConfig.Enabled = false end
    if getgenv().RageSettings then getgenv().RageSettings.Enabled = false end
    if _gmRestoreWeaponStats then pcall(_gmRestoreWeaponStats) end
    if _awDisable then pcall(_awDisable) end
    if _awConns then for _, c in ipairs(_awConns) do pcall(function() c:Disconnect() end) end end
    if _movCleanup then pcall(_movCleanup) end
    if _rbCleanup then pcall(_rbCleanup) end
    if _chCleanup then pcall(_chCleanup) end
    if _worldCleanup then pcall(_worldCleanup) end
    if _hsCleanup then pcall(_hsCleanup) end
    if _uaCleanup then pcall(_uaCleanup) end
    if espSettings then espSettings.MasterEnabled = false end
    if teamEspSettings then teamEspSettings.Enabled = false end
    if wallEspHighlightCache then for p in pairs(wallEspHighlightCache) do clearHighlight(p) end end
    if _espConns then for _, c in ipairs(_espConns) do c:Disconnect() end end
    if _espPreviewConns then for _, c in ipairs(_espPreviewConns) do pcall(function() c:Disconnect() end) end end
    if _espPreviewFrame and _espPreviewFrame.Parent then _espPreviewFrame:Destroy() end
    if espScreenGui then espScreenGui:Destroy() end
    if type(getgenv()._KETY_NCChains) == "table" then table.clear(getgenv()._KETY_NCChains) end
    getgenv()._SilentNCHooked = false
    pcall(function() RunService:UnbindFromRenderStep("AimLockLate") end)
    if saConn then saConn:Disconnect() end
    if fovConn then fovConn:Disconnect() end
    if fovGui then fovGui:Destroy() end
    if Starlight and Starlight.Destroy then Starlight:Destroy() end
end
