
-- WAW MINI | OPTIMIZED COMPLETE + BRAINROT PLASTIC FPS
-- LocalScript | Roblox Studio

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Player = Players.LocalPlayer

-- =========================================
-- STATES
-- =========================================

local States = {
    Anchor = false,
    AutoBuy = false,
    InstantBuy = false
}

local ThemeColor = Color3.fromRGB(138, 43, 226)

-- =========================================
-- BRAINROT PLASTIC FPS
-- =========================================

local VisualConnections = {}

local function cleanVisual(obj)
    if obj:IsA("BasePart") then
        obj.Material = Enum.Material.Plastic
        obj.Reflectance = 0
        obj.CastShadow = false

    elseif obj:IsA("ParticleEmitter")
        or obj:IsA("Trail")
        or obj:IsA("Beam")
        or obj:IsA("Fire")
        or obj:IsA("Smoke")
        or obj:IsA("Sparkles") then

        obj.Enabled = false

    elseif obj:IsA("Highlight") then
        obj.Enabled = false

    elseif obj:IsA("Decal")
        or obj:IsA("Texture")
        or obj:IsA("SurfaceAppearance") then

        obj:Destroy()
    end
end

local function isPlayer(model)
    return Players:GetPlayerFromCharacter(model) ~= nil
end

local function simplifyBrainrot(model)
    if not model:IsA("Model") or isPlayer(model) then
        return
    end

    for _, obj in ipairs(model:GetDescendants()) do
        cleanVisual(obj)
    end

    local humanoid = model:FindFirstChildOfClass("Humanoid")

    if humanoid then
        local animator = humanoid:FindFirstChildOfClass("Animator")

        if animator then
            for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                track:Stop(0)
            end
        end
    end

    for _, obj in ipairs(model:GetDescendants()) do
        if obj:IsA("AnimationController") then
            local animator = obj:FindFirstChildOfClass("Animator")

            if animator then
                for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                    track:Stop(0)
                end
            end
        end
    end
end

-- LIGHTING
Lighting.GlobalShadows = false
Lighting.ShadowSoftness = 0
Lighting.EnvironmentDiffuseScale = 0
Lighting.EnvironmentSpecularScale = 0

for _, obj in ipairs(Lighting:GetChildren()) do
    if obj:IsA("PostEffect") then
        obj.Enabled = false
    end
end

-- REMOVE SKY
local function removeSky()
    for _, obj in ipairs(Lighting:GetChildren()) do
        if obj:IsA("Sky") then
            obj:Destroy()
        end
    end
end

removeSky()

VisualConnections[#VisualConnections + 1] =
    Lighting.ChildAdded:Connect(function(obj)
        if obj:IsA("Sky") then
            obj:Destroy()
        elseif obj:IsA("PostEffect") then
            obj.Enabled = false
        end
    end)

-- EXISTING MODELS
for _, obj in ipairs(Workspace:GetDescendants()) do
    if obj:IsA("Model") and not isPlayer(obj) then
        simplifyBrainrot(obj)
    end
end

-- NEW OBJECTS
VisualConnections[#VisualConnections + 1] =
    Workspace.DescendantAdded:Connect(function(obj)
        task.defer(function()
            if not obj.Parent then return end

            cleanVisual(obj)

            if obj:IsA("Model") then
                simplifyBrainrot(obj)
            end
        end)
    end)

print("[WAW] BRAINROT PLASTIC FPS ACTIVATED")
print("[WAW] SKY REMOVER ACTIVATED")

-- =========================================
-- ANTI RAGDOLL
-- =========================================

local AntiRagdollState = {
    enabled = false,
    conn = nil,
    ResetCooldown = 0,
}

local function stopAntiRagdoll()
    AntiRagdollState.enabled = false

    if AntiRagdollState.conn then
        pcall(function()
            AntiRagdollState.conn:Disconnect()
        end)

        AntiRagdollState.conn = nil
    end
end

local function startAntiRagdoll()
    if AntiRagdollState.conn then return end

    AntiRagdollState.enabled = true

    AntiRagdollState.conn = RunService.Heartbeat:Connect(function()
        if not AntiRagdollState.enabled then return end

        local character = Player.Character
        if not character then return end

        local humanoid = character:FindFirstChildOfClass("Humanoid")
        local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")

        if not humanoid or not humanoidRootPart or humanoid.Health <= 0 then
            return
        end

        local state = humanoid:GetState()
        local currentTime = tick()

        if state == Enum.HumanoidStateType.Physics
            or state == Enum.HumanoidStateType.Ragdoll
            or state == Enum.HumanoidStateType.FallingDown
            or humanoid.PlatformStand then

            if currentTime - AntiRagdollState.ResetCooldown > 0.15 then
                AntiRagdollState.ResetCooldown = currentTime

                pcall(function()
                    humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)

                    humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
                    humanoidRootPart.AssemblyAngularVelocity = Vector3.zero

                    pcall(function()
                        humanoidRootPart.Velocity = Vector3.zero
                        humanoidRootPart.RotVelocity = Vector3.zero
                    end)

                    local cache = AntiRagdollState.jointCache

                    if not cache or cache.char ~= character then
                        local joints = {}

                        for _, descendant in ipairs(character:GetDescendants()) do
                            if descendant:IsA("Motor6D")
                                or descendant:IsA("Constraint") then

                                joints[#joints + 1] = descendant
                            end
                        end

                        cache = {
                            char = character,
                            joints = joints
                        }

                        AntiRagdollState.jointCache = cache
                    end

                    for _, joint in ipairs(cache.joints) do
                        if joint and joint.Parent then
                            pcall(function()
                                joint.Enabled = true
                            end)
                        end
                    end

                    if workspace.CurrentCamera then
                        workspace.CurrentCamera.CameraSubject = humanoid
                    end

                    if AntiRagdollState.controlModule == nil then
                        local playerModule = Player:FindFirstChild("PlayerScripts")
                            and Player.PlayerScripts:FindFirstChild("PlayerModule")

                        if playerModule then
                            local ok, controlModule = pcall(function()
                                return require(playerModule:FindFirstChild("ControlModule"))
                            end)

                            AntiRagdollState.controlModule =
                                (ok and controlModule) or false
                        end
                    end

                    local controlModule = AntiRagdollState.controlModule

                    if controlModule and controlModule.Enable then
                        pcall(function()
                            controlModule:Enable()
                        end)
                    end

                    humanoid.AutoRotate = true
                    humanoid.PlatformStand = false
                    humanoid.Sit = false
                end)
            end
        end
    end)
end

-- =========================================
-- SPEED BOOST
-- =========================================

local BOOST_SPEED = 29
local STEAL_SPEED = 20

local enabled = true
local lastMoveDir = Vector3.zero
local conn

local function isStealing()
    return Player:GetAttribute("Stealing") == true
end

local function getSpeed()
    return isStealing() and STEAL_SPEED or BOOST_SPEED
end

local function applySpeed()
    local char = Player.Character
    if not char then return end

    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")

    if not hum or not root or hum.Health <= 0 then return end

    local state = hum:GetState()

    if hum.PlatformStand
        or state == Enum.HumanoidStateType.Physics
        or state == Enum.HumanoidStateType.Ragdoll
        or state == Enum.HumanoidStateType.FallingDown then

        return
    end

    local dir = hum.MoveDirection

    if dir.Magnitude > 0.05 then
        lastMoveDir = dir

    elseif lastMoveDir.Magnitude > 0.05 then
        local stillHolding = false

        for _, key in ipairs({
            Enum.KeyCode.W,
            Enum.KeyCode.A,
            Enum.KeyCode.S,
            Enum.KeyCode.D,
            Enum.KeyCode.Up,
            Enum.KeyCode.Left,
            Enum.KeyCode.Down,
            Enum.KeyCode.Right
        }) do
            if UserInputService:IsKeyDown(key) then
                stillHolding = true
                break
            end
        end

        if stillHolding then
            dir = lastMoveDir
        else
            lastMoveDir = Vector3.zero
            return
        end
    else
        return
    end

    local speed = getSpeed()
    local vel = root.AssemblyLinearVelocity

    root.AssemblyLinearVelocity = Vector3.new(
        dir.Unit.X * speed,
        vel.Y,
        dir.Unit.Z * speed
    )
end

conn = RunService.Heartbeat:Connect(function()
    if enabled then
        applySpeed()
    end
end)

Player.CharacterAdded:Connect(function()
    task.wait(0.4)
    lastMoveDir = Vector3.zero
end)

Player.CharacterAdded:Connect(function()
    task.wait(0.5)
    stopAntiRagdoll()
    startAntiRagdoll()
end)

if Player.Character then
    startAntiRagdoll()
end

-- =========================================
-- GUI
-- =========================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "WAWMiniGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = Player:WaitForChild("PlayerGui")

local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(220, 184)
Main.Position = UDim2.new(0.5, -110, 0.5, -92)
Main.BackgroundColor3 = Color3.fromRGB(17, 17, 24)
Main.BorderSizePixel = 0
Main.Active = true
Main.Parent = ScreenGui

Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = ThemeColor
MainStroke.Thickness = 1.5
MainStroke.Parent = Main

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 36)
Header.BackgroundColor3 = Color3.fromRGB(27, 25, 37)
Header.BorderSizePixel = 0
Header.Parent = Main

Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 12)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -40, 1, 0)
Title.Position = UDim2.fromOffset(11, 0)
Title.BackgroundTransparency = 1
Title.Text = "WAW MINI"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local Close = Instance.new("TextButton")
Close.Size = UDim2.fromOffset(25, 25)
Close.Position = UDim2.new(1, -30, 0, 5)
Close.BackgroundColor3 = Color3.fromRGB(45, 35, 50)
Close.Text = "×"
Close.TextColor3 = Color3.new(1, 1, 1)
Close.Font = Enum.Font.GothamBold
Close.TextSize = 18
Close.Parent = Header

Instance.new("UICorner", Close).CornerRadius = UDim.new(0, 7)

-- =========================================
-- ANCHOR
-- =========================================

local AnchorCache = {}
local AnchorCharacter = nil

local function setAnchor(active)
    local character = Player.Character
    if not character then return end

    if active then
        if AnchorCharacter ~= character then
            AnchorCache = {}
            AnchorCharacter = character

            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") then
                    AnchorCache[part] = part.Anchored
                end
            end
        end

        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                part.Anchored = true
            end
        end
    else
        for part, originalState in pairs(AnchorCache) do
            if part and part.Parent then
                part.Anchored = originalState
            end
        end

        AnchorCache = {}
        AnchorCharacter = nil
    end
end

Player.CharacterAdded:Connect(function()
    AnchorCache = {}
    AnchorCharacter = nil

    task.wait(0.5)

    if States.Anchor then
        setAnchor(true)
    end
end)

-- =========================================
-- PROMPT CACHE
-- =========================================

local PromptCache = {}
local PromptSet = {}
local InstantBuyCache = {}
local AutoBuyBusy = {}

local AUTO_BUY_DISTANCE = 15
local AUTO_BUY_INTERVAL = 0.15

local function isBuyPrompt(prompt)
    if not prompt or not prompt:IsA("ProximityPrompt") then
        return false
    end

    local attachment = prompt.Parent

    if not attachment or attachment.Name ~= "PromptAttachment" then
        return false
    end

    local part = attachment.Parent

    if not part or part.Name ~= "Part" then
        return false
    end

    return part.Parent ~= nil and part.Parent:IsA("Model")
end

local function addPrompt(object)
    if not object:IsA("ProximityPrompt") then return end
    if not isBuyPrompt(object) then return end
    if PromptSet[object] then return end

    PromptSet[object] = true
    table.insert(PromptCache, object)

    if States.InstantBuy then
        if InstantBuyCache[object] == nil then
            InstantBuyCache[object] = object.HoldDuration
        end

        object.HoldDuration = 0
    end
end

local function removePrompt(object)
    PromptSet[object] = nil
    AutoBuyBusy[object] = nil

    local original = InstantBuyCache[object]

    if original ~= nil then
        if object.Parent then
            object.HoldDuration = original
        end

        InstantBuyCache[object] = nil
    end
end

for _, object in ipairs(Workspace:GetDescendants()) do
    addPrompt(object)
end

Workspace.DescendantAdded:Connect(function(object)
    if object:IsA("ProximityPrompt") then
        task.defer(addPrompt, object)
    end
end)

Workspace.DescendantRemoving:Connect(function(object)
    if object:IsA("ProximityPrompt") then
        removePrompt(object)
    end
end)

-- =========================================
-- INSTANT BUY
-- =========================================

local function updateInstantBuy()
    for i = 1, #PromptCache do
        local prompt = PromptCache[i]

        if prompt and prompt.Parent then
            if States.InstantBuy then
                if InstantBuyCache[prompt] == nil then
                    InstantBuyCache[prompt] = prompt.HoldDuration
                end

                prompt.HoldDuration = 0
            else
                local original = InstantBuyCache[prompt]

                if original ~= nil then
                    prompt.HoldDuration = original
                    InstantBuyCache[prompt] = nil
                end
            end
        end
    end
end

-- =========================================
-- AUTO BUY
-- =========================================

local AutoBuyConnection
local autoBuyAccumulator = 0

local function getPromptPosition(prompt)
    local parent = prompt.Parent

    if not parent then return nil end

    if parent:IsA("Attachment") then
        return parent.WorldPosition
    elseif parent:IsA("BasePart") then
        return parent.Position
    elseif parent:IsA("Model") and parent.PrimaryPart then
        return parent.PrimaryPart.Position
    end

    return nil
end

local function tryAutoBuy(prompt)
    if not States.AutoBuy then return end
    if not prompt or not prompt.Parent then return end
    if not prompt.Enabled then return end
    if AutoBuyBusy[prompt] then return end

    local character = Player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local position = getPromptPosition(prompt)

    if not root or not position then return end

    if (root.Position - position).Magnitude > AUTO_BUY_DISTANCE then
        return
    end

    AutoBuyBusy[prompt] = true

    task.spawn(function()
        local success = pcall(function()
            prompt:InputHoldBegin()

            if prompt.HoldDuration > 0 then
                task.wait(prompt.HoldDuration)
            end

            prompt:InputHoldEnd()
        end)

        if not success then
            pcall(function()
                prompt:InputHoldEnd()
            end)
        end

        task.wait(0.4)
        AutoBuyBusy[prompt] = nil
    end)
end

local function startAutoBuy()
    if AutoBuyConnection then return end

    autoBuyAccumulator = 0

    AutoBuyConnection = RunService.Heartbeat:Connect(function(deltaTime)
        if not States.AutoBuy then return end

        autoBuyAccumulator += deltaTime

        if autoBuyAccumulator < AUTO_BUY_INTERVAL then
            return
        end

        autoBuyAccumulator = 0

        for i = #PromptCache, 1, -1 do
            local prompt = PromptCache[i]

            if not prompt or not prompt.Parent then
                table.remove(PromptCache, i)

                if prompt then
                    PromptSet[prompt] = nil
                    AutoBuyBusy[prompt] = nil
                    InstantBuyCache[prompt] = nil
                end
            else
                tryAutoBuy(prompt)
            end
        end
    end)
end

local function stopAutoBuy()
    if AutoBuyConnection then
        AutoBuyConnection:Disconnect()
        AutoBuyConnection = nil
    end

    for prompt in pairs(AutoBuyBusy) do
        pcall(function()
            prompt:InputHoldEnd()
        end)
    end

    table.clear(AutoBuyBusy)
end

-- =========================================
-- GUI TOGGLES
-- =========================================

local function CreateToggle(name, stateKey, y, callback)
    local Row = Instance.new("Frame")
    Row.Size = UDim2.new(1, -16, 0, 38)
    Row.Position = UDim2.fromOffset(8, y)
    Row.BackgroundColor3 = Color3.fromRGB(30, 29, 40)
    Row.BorderSizePixel = 0
    Row.Parent = Main

    Instance.new("UICorner", Row).CornerRadius = UDim.new(0, 8)

    local Label = Instance.new("TextLabel")
    Label.Size = UDim2.new(1, -65, 1, 0)
    Label.Position = UDim2.fromOffset(10, 0)
    Label.BackgroundTransparency = 1
    Label.Text = name
    Label.TextColor3 = Color3.new(1, 1, 1)
    Label.Font = Enum.Font.GothamSemibold
    Label.TextSize = 11
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Parent = Row

    local Button = Instance.new("TextButton")
    Button.Size = UDim2.fromOffset(45, 23)
    Button.Position = UDim2.new(1, -53, 0.5, -11)
    Button.BackgroundColor3 = Color3.fromRGB(55, 55, 65)
    Button.Text = "OFF"
    Button.TextColor3 = Color3.new(1, 1, 1)
    Button.Font = Enum.Font.GothamBold
    Button.TextSize = 9
    Button.AutoButtonColor = false
    Button.Parent = Row

    Instance.new("UICorner", Button).CornerRadius = UDim.new(1, 0)

    local function update()
        local active = States[stateKey]

        Button.Text = active and "ON" or "OFF"

        TweenService:Create(Button, TweenInfo.new(0.2), {
            BackgroundColor3 = active and ThemeColor
                or Color3.fromRGB(55, 55, 65)
        }):Play()
    end

    Button.Activated:Connect(function()
        States[stateKey] = not States[stateKey]
        callback(States[stateKey])
        update()
    end)
end

CreateToggle("Auto Buy", "AutoBuy", 44, function(active)
    if active then
        startAutoBuy()
    else
        stopAutoBuy()
    end
end)

CreateToggle("Anchor Character", "Anchor", 88, function(active)
    setAnchor(active)
end)

CreateToggle("Instant Buy", "InstantBuy", 132, function()
    updateInstantBuy()
end)

-- =========================================
-- DRAG SUPPORT
-- =========================================

local dragging = false
local dragInput
local dragStart
local startPosition

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = true
        dragStart = input.Position
        startPosition = Main.Position

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

Header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart

        Main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

-- =========================================
-- CLOSE / CLEANUP
-- =========================================

Close.Activated:Connect(function()
    States.AutoBuy = false
    States.InstantBuy = false
    States.Anchor = false

    stopAutoBuy()
    setAnchor(false)
    updateInstantBuy()
    stopAntiRagdoll()

    if conn then
        conn:Disconnect()
        conn = nil
    end

    for _, visualConnection in ipairs(VisualConnections) do
        if visualConnection then
            visualConnection:Disconnect()
        end
    end

    table.clear(VisualConnections)

    ScreenGui:Destroy()
end)
