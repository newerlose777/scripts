-- Luau, hub.lua, Roblox executor, цель: ESP + Silent/Rage Aim (оптимизировано)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Draw = (getgenv and getgenv().Drawing) or Drawing

local Config = {
    ESP = false, ESPBox = true, ESPName = true, ESPDist = true,
    Silent = true, Rage = false, AimFOV = 220, AimPart = "Head",
    Smooth = 0.35, HitChance = 100, AutoPred = true,
    NoRecoil = false, NoSpread = false, FullAuto = false, RapidFire = false
}

-- ================= БЕЗОПАСНЫЕ ХЕЛПЕРЫ =================
local function char(p) return p and p.Character end
local function hum(c) return c and c:FindFirstChildOfClass("Humanoid") end
local function root(c) return c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart) end
local function alive(c) local h = hum(c) return h and h.Health > 0 end
local function friendly(p) return p == LP end

local function w2v(pos)
    local sp, on = Camera:WorldToViewportPoint(pos)
    return Vector2.new(sp.X, sp.Y), on, sp.Z
end

-- ================= UI СБОРКА =================
local parent = (gethui and gethui()) or game:GetService("CoreGui")
local gui = Instance.new("ScreenGui")
gui.Name = "CipherHub"
gui.ResetOnSpawn = false
gui.Parent = parent

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 320, 0, 480)
main.Position = UDim2.new(0, 20, 0, 20)
main.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
title.Text = "Cipher · HvH Optimized"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.Parent = main

local function makeBtn(text, y, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -20, 0, 25)
    b.Position = UDim2.new(0, 10, 0, y)
    b.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
    b.Text = text
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.Gotham
    b.TextSize = 12
    b.Parent = main
    b.MouseButton1Click:Connect(cb)
    return b
end

local espBtn = makeBtn("ESP: OFF", 40, function() Config.ESP = not Config.ESP
    espBtn.Text = "ESP: " .. (Config.ESP and "ON" or "OFF")
    espBtn.BackgroundColor3 = Config.ESP and Color3.fromRGB(0, 150, 0) or Color3.fromRGB(45, 45, 55)
end)

local silentBtn = makeBtn("Silent Aim: ON", 75, function() Config.Silent = not Config.Silent
    silentBtn.Text = "Silent Aim: " .. (Config.Silent and "ON" or "OFF")
    silentBtn.BackgroundColor3 = Config.Silent and Color3.fromRGB(0, 150, 0) or Color3.fromRGB(45, 45, 55)
end)

local rageBtn = makeBtn("Rage Aim: OFF", 110, function() Config.Rage = not Config.Rage
    rageBtn.Text = "Rage Aim: " .. (Config.Rage and "ON" or "OFF")
    rageBtn.BackgroundColor3 = Config.Rage and Color3.fromRGB(0, 150, 0) or Color3.fromRGB(45, 45, 55)
end)

local fovBtn = makeBtn("FOV: " .. Config.AimFOV, 145, function() Config.AimFOV = Config.AimFOV + 50
    if Config.AimFOV > 800 then Config.AimFOV = 50 end
    fovBtn.Text = "FOV: " .. Config.AimFOV
end)

local hitBtn = makeBtn("Hit Chance: " .. Config.HitChance .. "%", 180, function()
    Config.HitChance = Config.HitChance == 100 and 80 or 100
    hitBtn.Text = "Hit Chance: " .. Config.HitChance .. "%"
end)

-- ================= ESP (10Hz) =================
local esp = {}
if Draw then
    for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then esp[p] = {box = Draw("Square"), name = Draw("Text"), dist = Draw("Text")} end end
    Players.PlayerAdded:Connect(function(p) if p ~= LP then esp[p] = {box = Draw("Square"), name = Draw("Text"), dist = Draw("Text")} end end)
    Players.PlayerRemoving:Connect(function(p) if esp[p] then for _, v in pairs(esp[p]) do pcall(v.Remove, v) end esp[p] = nil end end)
end

local espT = 0
RunService.Heartbeat:Connect(function(dt)
    if not Draw or not Config.ESP then return end
    espT = espT + dt
    if espT < 0.1 then return end
    espT = 0
    for p, t in pairs(esp) do
        local c = char(p)
        local r = alive(c) and root(c)
        if not r or friendly(p) then
            t.box.Visible, t.name.Visible, t.dist.Visible = false, false, false
        else
            local hs, hon = w2v(r.Position + Vector3.new(0, 1.5, 0))
            local fs, fon = w2v(r.Position - Vector3.new(0, 2.5, 0))
            if not hon or not fon then
                t.box.Visible, t.name.Visible, t.dist.Visible = false, false, false
            else
                local H, W = math.abs(fs.Y - hs.Y), math.abs(fs.Y - hs.Y) * 0.55
                local X, Y = hs.X - W / 2, hs.Y
                t.box.Visible, t.box.Size, t.box.Position = true, Vector2.new(W, H), Vector2.new(X, Y)
                t.box.Color, t.box.Thickness = Color3.fromRGB(255, 0, 0), 1
                t.name.Visible, t.name.Text, t.name.Position = true, p.Name, Vector2.new(X + W / 2, Y - 16)
                t.name.Size, t.name.Center, t.name.Outline, t.name.Color = 12, true, true, Color3.fromRGB(255, 255, 255)
                local _, _, d = w2v(r.Position)
                t.dist.Visible, t.dist.Text, t.dist.Position = true, "[" .. math.floor(d) .. "]", Vector2.new(X + W / 2, Y + H + 2)
                t.dist.Size, t.dist.Center, t.dist.Outline, t.dist.Color = 12, true, true, Color3.fromRGB(255, 200, 0)
            end
        end
    end
end)

-- ================= AIM =================
local cachedTarget, lastUpdate = nil, 0
local function getTarget()
    if not Config.Silent and not Config.Rage then return nil end
    if Config.HitChance < 100 and math.random(1, 100) > Config.HitChance then return nil end
    
    if tick() - lastUpdate > 0.05 then
        local best, bd = nil, Config.AimFOV
        local mouse = UserInputService:GetMouseLocation()
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local c = char(p)
                if c and alive(c) then
                    local r = root(c)
                    local pos = r and r.Position or (c:FindFirstChild("Head") and c.Head.Position)
                    if pos then
                        local s, on = w2v(pos)
                        if on then
                            local d = (s - mouse).Magnitude
                            if d < bd then bd = d; best = pos end
                        end
                    end
                end
            end
        end
        cachedTarget = best
        lastUpdate = tick()
    end
    return cachedTarget
end

-- Silent Hook
local mt = getrawmetatable(game)
local oldNamecall = mt.__namecall
setreadonly(mt, false)
mt.__namecall = newcclosure(function(self, ...)
    local method = getnamecallmethod()
    if method == "FireServer" and Config.Silent then
        local t = getTarget()
        if t then
            local args = { ... }
            local origin = Camera.CFrame.Position
            local dir = (t - origin).Unit
            for i, arg in ipairs(args) do
                if typeof(arg) == "Vector3" and arg.Magnitude > 1 then
                    args[i] = dir * arg.Magnitude
                end
            end
            return oldNamecall(self, unpack(args))
        end
    end
    return oldNamecall(self, ...)
end)
setreadonly(mt, true)

-- Rage/Legit Aim
RunService.RenderStepped:Connect(function()
    if not Config.Rage or not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
    local t = getTarget()
    if t then
        local desired = CFrame.lookAt(Camera.CFrame.Position, t)
        Camera.CFrame = Camera.CFrame:Lerp(desired, 1)
    end
end)

-- ================= HOTKEYS =================
UserInputService.InputBegan:Connect(function(i)
    if i.KeyCode == Enum.KeyCode.RightControl then gui.Enabled = not gui.Enabled end
end)

print("[CipherHub] Loaded. RightCtrl to toggle.")
