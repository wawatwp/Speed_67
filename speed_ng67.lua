-- WAW UltraFPS
-- LocalScript | Roblox Studio
-- By WAW

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")

local Player = Players.LocalPlayer

local CONFIG = {
    PlasticMode = true,
    RemoveFog = true,
    DisableShadows = true,
    SimplifyEffects = true,
    SimplifyNPC = true,
    ShowHUD = true,
    HideOtherPlayers = true
}

-- LOW GRAPHICS

local function optimizeLighting()
    if CONFIG.RemoveFog then
        Lighting.FogStart = 0
        Lighting.FogEnd = 1000000
        Lighting.GlobalShadows = false
        Lighting.Brightness = 2
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
    end

    for _, effect in ipairs(Lighting:GetChildren()) do
        if CONFIG.SimplifyEffects then
            if effect:IsA("PostEffect") then
                effect.Enabled = false
            end
        end
    end
end

local function optimizeObject(obj)
    if obj:IsA("BasePart") then
        if CONFIG.PlasticMode then
            obj.Material = Enum.Material.Plastic
            obj.Reflectance = 0
        end
        if CONFIG.DisableShadows then
            obj.CastShadow = false
        end
    elseif obj:IsA("ParticleEmitter")
        or obj:IsA("Trail")
        or obj:IsA("Beam") then
        if CONFIG.SimplifyEffects then
            obj.Enabled = false
        end
    elseif obj:IsA("Explosion") then
        obj.Visible = false
    end
end

local function optimizeWorld()
    for _, obj in ipairs(Workspace:GetDescendants()) do
        optimizeObject(obj)
    end
end

optimizeLighting()
optimizeWorld()

Workspace.DescendantAdded:Connect(function(obj)
    task.defer(function()
        if obj.Parent then
            optimizeObject(obj)
        end
    end)
end)

-- HIDE OTHER PLAYERS (VISUAL ONLY)

local function hideCharacter(character)
    if not character then return end

    for _, obj in ipairs(character:GetDescendants()) do
        if obj:IsA("BasePart") then
            obj.LocalTransparencyModifier = 1
            obj.Transparency = 1
        elseif obj:IsA("Decal") or obj:IsA("Texture") then
            obj.Transparency = 1
        elseif obj:IsA("BillboardGui") or obj:IsA("SurfaceGui") then
            obj.Enabled = false
        elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
            obj.Enabled = false
        end
    end

    character.DescendantAdded:Connect(function(obj)
        task.defer(function()
            if not obj.Parent then return end
            if obj:IsA("BasePart") then
                obj.LocalTransparencyModifier = 1
                obj.Transparency = 1
            elseif obj:IsA("Decal") or obj:IsA("Texture") then
                obj.Transparency = 1
            elseif obj:IsA("BillboardGui") or obj:IsA("SurfaceGui") then
                obj.Enabled = false
            elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
                obj.Enabled = false
            end
        end)
    end)
end

local function onPlayerAdded(otherPlayer)
    if not CONFIG.HideOtherPlayers then return end
    if otherPlayer == Player then return end

    if otherPlayer.Character then
        hideCharacter(otherPlayer.Character)
    end

    otherPlayer.CharacterAdded:Connect(function(character)
        if CONFIG.HideOtherPlayers then
            hideCharacter(character)
        end
    end)
end

for _, p in ipairs(Players:GetPlayers()) do
    onPlayerAdded(p)
end
Players.PlayerAdded:Connect(onPlayerAdded)

-- COMPACT HUD

local gui = Instance.new("ScreenGui")
gui.Name = "WAW_UltraFPS"
gui.ResetOnSpawn = false
gui.Parent = Player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(155, 48)
frame.Position = UDim2.new(0, 12, 0, 12)
frame.BackgroundColor3 = Color3.fromRGB(18, 18, 25)
frame.BackgroundTransparency = 0.12
frame.BorderSizePixel = 0
frame.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 9)
corner.Parent = frame

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(180, 110, 255)
stroke.Transparency = 0.25
stroke.Parent = frame

local label = Instance.new("TextLabel")
label.Size = UDim2.new(1, -12, 1, 0)
label.Position = UDim2.fromOffset(6, 0)
label.BackgroundTransparency = 1
label.TextColor3 = Color3.fromRGB(235, 225, 255)
label.Font = Enum.Font.GothamBold
label.TextSize = 12
label.TextXAlignment = Enum.TextXAlignment.Left
label.Text = "WAW ULTRAFPS"
label.Parent = frame

-- FPS COUNTER

local frames = 0
local elapsed = 0
local fps = 0

RunService.RenderStepped:Connect(function(dt)
    frames += 1
    elapsed += dt

    if elapsed >= 1 then
        fps = math.floor(frames / elapsed)
        frames = 0
        elapsed = 0

        local ping = "N/A"

        pcall(function()
            local network = Stats.Network
            local serverStats = network.ServerStatsItem
            local item = serverStats["Data Ping"]

            if item then
                ping = math.floor(item:GetValue()) .. " ms"
            end
        end)

        label.Text = string.format(
            "WAW FPS: %d\nPING: %s",
            fps,
            ping
        )
    end
end)

print("[WAW] UltraFPS initialized successfully")