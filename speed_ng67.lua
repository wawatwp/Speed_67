-- WAW MINI | COMPACT EDITION 2.0
-- LocalScript | Your Roblox Studio Experience

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local SoundService = game:GetService("SoundService")

local Player = Players.LocalPlayer

-- =========================================
-- STATES
-- =========================================

local States = {
    Anchor = false,
    AutoBuy = false,
    MultiBuy = false,
    BlockEvents = false
}

local ThemeColor = Color3.fromRGB(138, 43, 226)
local Connections = {}
local VisualConnections = {}

local function track(connection, list)
    table.insert(list or Connections, connection)
    return connection
end

-- =========================================
-- INFINITE JUMP
-- =========================================

local InfiniteJump = {
    Enabled = true,
    JumpConnection = nil,
    HoldConnection = nil
}

function InfiniteJump.Enable()
    if InfiniteJump.JumpConnection then return end

    InfiniteJump.Enabled = true

    InfiniteJump.JumpConnection =
        UserInputService.JumpRequest:Connect(function()
            if not InfiniteJump.Enabled then return end

            local character = Player.Character
            local root = character
                and character:FindFirstChild("HumanoidRootPart")

            if root then
                local velocity = root.AssemblyLinearVelocity
                root.AssemblyLinearVelocity =
                    Vector3.new(velocity.X, 55, velocity.Z)
            end
        end)

    InfiniteJump.HoldConnection =
        RunService.Heartbeat:Connect(function()
            if not InfiniteJump.Enabled then return end

            local character = Player.Character
            if not character then return end

            local root = character:FindFirstChild("HumanoidRootPart")
            local humanoid = character:FindFirstChildOfClass("Humanoid")

            if not root then return end

            local held =
                UserInputService:IsKeyDown(Enum.KeyCode.Space)
                or (humanoid and humanoid.Jump == true)

            if held and root.AssemblyLinearVelocity.Y < 30 then
                local velocity = root.AssemblyLinearVelocity
                root.AssemblyLinearVelocity =
                    Vector3.new(velocity.X, 55, velocity.Z)
            end
        end)
end

function InfiniteJump.Disable()
    InfiniteJump.Enabled = false

    if InfiniteJump.JumpConnection then
        InfiniteJump.JumpConnection:Disconnect()
        InfiniteJump.JumpConnection = nil
    end

    if InfiniteJump.HoldConnection then
        InfiniteJump.HoldConnection:Disconnect()
        InfiniteJump.HoldConnection = nil
    end
end

InfiniteJump.Enable()

-- =========================================
-- VISUAL OPTIMIZATION
-- =========================================

local function cleanVisual(object)
    if object:IsA("BasePart") then
        object.Material = Enum.Material.Plastic
        object.Reflectance = 0
        object.CastShadow = false

    elseif object:IsA("ParticleEmitter")
        or object:IsA("Trail")
        or object:IsA("Beam")
        or object:IsA("Fire")
        or object:IsA("Smoke")
        or object:IsA("Sparkles")
        or object:IsA("Highlight") then

        object.Enabled = false

    elseif object:IsA("Decal")
        or object:IsA("Texture")
        or object:IsA("SurfaceAppearance") then

        object:Destroy()
    end
end

local function isPlayer(model)
    return Players:GetPlayerFromCharacter(model) ~= nil
end

local function simplifyModel(model)
    if not model:IsA("Model") or isPlayer(model) then
        return
    end

    for _, object in ipairs(model:GetDescendants()) do
        cleanVisual(object)
    end

    for _, object in ipairs(model:GetDescendants()) do
        if object:IsA("Humanoid")
            or object:IsA("AnimationController") then

            local animator = object:FindFirstChildOfClass("Animator")

            if animator then
                for _, animation in ipairs(
                    animator:GetPlayingAnimationTracks()
                ) do
                    animation:Stop(0)
                end
            end
        end
    end
end

Lighting.GlobalShadows = false
Lighting.ShadowSoftness = 0
Lighting.EnvironmentDiffuseScale = 0
Lighting.EnvironmentSpecularScale = 0

for _, object in ipairs(Lighting:GetChildren()) do
    if object:IsA("PostEffect") then
        object.Enabled = false
    elseif object:IsA("Sky") then
        object:Destroy()
    end
end

track(Lighting.ChildAdded:Connect(function(object)
    if object:IsA("Sky") then
        object:Destroy()
    elseif object:IsA("PostEffect") then
        object.Enabled = false
    end
end), VisualConnections)

for _, object in ipairs(Workspace:GetDescendants()) do
    if object:IsA("Model") then
        simplifyModel(object)
    else
        cleanVisual(object)
    end
end

track(Workspace.DescendantAdded:Connect(function(object)
    task.defer(function()
        if not object.Parent then return end

        cleanVisual(object)

        if object:IsA("Model") then
            simplifyModel(object)
        end
    end)
end), VisualConnections)

-- =========================================
-- SPEED BOOST
-- =========================================

local BOOST_SPEED = 32
local STEAL_SPEED = 20

local lastMoveDir = Vector3.zero

local function isStealing()
    return Player:GetAttribute("Stealing") == true
end

local function applySpeed()
    local character = Player.Character
    if not character then return end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")

    if not humanoid or not root or humanoid.Health <= 0 then
        return
    end

    local state = humanoid:GetState()

    if humanoid.PlatformStand
        or state == Enum.HumanoidStateType.Physics
        or state == Enum.HumanoidStateType.Ragdoll
        or state == Enum.HumanoidStateType.FallingDown then
        return
    end

    local dir = humanoid.MoveDirection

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

    local speed = isStealing() and STEAL_SPEED or BOOST_SPEED
    local velocity = root.AssemblyLinearVelocity

    root.AssemblyLinearVelocity = Vector3.new(
        dir.Unit.X * speed,
        velocity.Y,
        dir.Unit.Z * speed
    )
end

track(RunService.Heartbeat:Connect(applySpeed))

track(Player.CharacterAdded:Connect(function()
    task.wait(0.4)
    lastMoveDir = Vector3.zero
end))

-- =========================================
-- PROMPT SYSTEM
-- =========================================

local PromptCache = {}
local PromptSet = {}
local OriginalHold = {}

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

local function shouldBeInstant(prompt)
    return States.AutoBuy and isBuyPrompt(prompt)
end

local function updatePromptDuration(prompt)
    if not prompt or not prompt.Parent then return end

    if shouldBeInstant(prompt) then
        if OriginalHold[prompt] == nil then
            OriginalHold[prompt] = prompt.HoldDuration
        end

        prompt.HoldDuration = 0
    else
        local original = OriginalHold[prompt]

        if original ~= nil then
            prompt.HoldDuration = original
            OriginalHold[prompt] = nil
        end
    end
end

local function updateAllPromptDurations()
    for prompt in pairs(PromptSet) do
        updatePromptDuration(prompt)
    end
end

local function addPrompt(object)
    if not object:IsA("ProximityPrompt") then return end
    if not isBuyPrompt(object) then return end
    if PromptSet[object] then return end

    PromptSet[object] = true
    table.insert(PromptCache, object)

    updatePromptDuration(object)
end

local function removePrompt(object)
    PromptSet[object] = nil

    local original = OriginalHold[object]

    if original ~= nil then
        if object.Parent then
            object.HoldDuration = original
        end

        OriginalHold[object] = nil
    end

    for i = #PromptCache, 1, -1 do
        if PromptCache[i] == object then
            table.remove(PromptCache, i)
        end
    end
end

for _, object in ipairs(Workspace:GetDescendants()) do
    addPrompt(object)
end

track(Workspace.DescendantAdded:Connect(function(object)
    if object:IsA("ProximityPrompt") then
        task.defer(addPrompt, object)
    end
end))

track(Workspace.DescendantRemoving:Connect(function(object)
    if object:IsA("ProximityPrompt") then
        removePrompt(object)
    end
end))

-- =========================================
-- AUTO BUY + MULTI BUY
-- Sequential processing
-- =========================================

local AutoBuyConnection
local autoBuyAccumulator = 0
local AutoBuyProcessing = false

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

local function activatePrompt(prompt)
    if not prompt or not prompt.Parent then return false end
    if not prompt.Enabled then return false end

    local character = Player.Character
    local root = character
        and character:FindFirstChild("HumanoidRootPart")

    local position = getPromptPosition(prompt)

    if not root or not position then return false end
    if (root.Position - position).Magnitude > AUTO_BUY_DISTANCE then
        return false
    end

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

    return success
end

local function processAutoBuyBatch()
    if AutoBuyProcessing or not States.AutoBuy then return end

    AutoBuyProcessing = true

    task.spawn(function()
        local maxPrompts = States.MultiBuy and 2 or 1
        local processed = 0

        for i = 1, #PromptCache do
            if not States.AutoBuy then break end
            if processed >= maxPrompts then break end

            local prompt = PromptCache[i]

            if prompt and prompt.Parent then
                local success = activatePrompt(prompt)

                if success then
                    processed += 1
                    task.wait(0.12)
                end
            end
        end

        AutoBuyProcessing = false
    end)
end

local function startAutoBuy()
    if AutoBuyConnection then return end

    updateAllPromptDurations()
    autoBuyAccumulator = 0

    AutoBuyConnection = RunService.Heartbeat:Connect(
        function(deltaTime)
            if not States.AutoBuy then return end

            autoBuyAccumulator += deltaTime

            if autoBuyAccumulator < AUTO_BUY_INTERVAL then
                return
            end

            autoBuyAccumulator = 0
            processAutoBuyBatch()
        end
    )
end

local function stopAutoBuy()
    if AutoBuyConnection then
        AutoBuyConnection:Disconnect()
        AutoBuyConnection = nil
    end

    updateAllPromptDurations()
end

-- =========================================
-- BLOCK EVENTS (por nombre, visual local)
-- =========================================

local BlockedCache = {}
local BlockEventsConnection = nil
local BlockEventsSoundConnection = nil

-- Keywords de eventos, traits y mutaciones
local BLOCK_KEYWORDS = {
    -- Eventos / robo
    "steal", "robo", "rob", "grab", "brainrot",
    "event", "alarm", "sfx", "sound", "alert",
    "ritual", "meteor", "bomb", "invasion",
    "bloodmoon", "candy", "aurora", "molten",
    "galaxy", "yinyang", "extinct", "mexico",
    "frightrot", "northpole", "gingerbread",
    "moneyrain", "school", "job",

    -- Traits conocidos
    "strawberry", "meowl", "johnpork", "john_pork",
    "skibidi", "fire", "nyan", "fireworks",
    "brazil", "lightning", "rose", "paint",
    "tie", "matteo", "spider", "galactic",
    "explosive", "sharkfin", "shark_fin",
    "jackolantern", "jack_o_lantern", "rip",
    "gravestone", "witchhat", "witch_hat",
    "skeleton", "comet", "snowy", "ufo",
    "taco", "wet", "sleepy",

    -- Mutaciones conocidas
    "gold", "diamond", "bloodrot", "candy",
    "lava", "galaxy", "yinyang", "radioactive",
    "cursed", "rainbow", "divine", "cyber",
    "phantom", "crystal", "eclipse", "hacker"
}

local function hasBlockKeyword(name)
    if not name then return false end

    local lower = string.lower(name)

    for _, keyword in ipairs(BLOCK_KEYWORDS) do
        if string.find(lower, keyword, 1, true) then
            return true
        end
    end

    return false
end

local function isBlockedObject(object)
    if not object or not object.Parent then return false end

    -- Coincidencia por nombre propio
    if hasBlockKeyword(object.Name) then
        return true
    end

    -- Coincidencia por nombre de algún ancestro cercano
    local parent = object.Parent
    local depth = 0

    while parent and parent ~= Workspace and depth < 3 do
        if hasBlockKeyword(parent.Name) then
            return true
        end

        parent = parent.Parent
        depth += 1
    end

    return false
end

local function hideBlockedObject(object)
    if not object or not object.Parent then return end
    if BlockedCache[object] ~= nil then return end

    if object:IsA("BasePart") then
        BlockedCache[object] = {
            transparency = object.Transparency,
            reflectance = object.Reflectance,
            castShadow = object.CastShadow
        }

        object.Transparency = 1
        object.Reflectance = 0
        object.CastShadow = false

    elseif object:IsA("Sound") then
        BlockedCache[object] = {
            volume = object.Volume
        }

        object.Volume = 0

    elseif object:IsA("GuiObject") then
        BlockedCache[object] = {
            visible = object.Visible
        }

        object.Visible = false

    elseif object:IsA("ParticleEmitter")
        or object:IsA("Beam")
        or object:IsA("Trail")
        or object:IsA("Highlight")
        or object:IsA("Fire")
        or object:IsA("Smoke")
        or object:IsA("Sparkles")
        or object:IsA("PointLight")
        or object:IsA("SpotLight")
        or object:IsA("SurfaceLight") then

        BlockedCache[object] = {
            enabled = object.Enabled
        }

        object.Enabled = false

    elseif object:IsA("ProximityPrompt") then
        BlockedCache[object] = {
            enabled = object.Enabled
        }

        object.Enabled = false
    end
end

local function restoreBlockedObject(object)
    local data = BlockedCache[object]
    if not data then return end

    if object:IsA("BasePart") then
        if object.Parent then
            object.Transparency = data.transparency
            object.Reflectance = data.reflectance
            object.CastShadow = data.castShadow
        end

    elseif object:IsA("Sound") then
        if object.Parent then
            object.Volume = data.volume
        end

    elseif object:IsA("GuiObject") then
        if object.Parent then
            object.Visible = data.visible
        end

    elseif object:IsA("ParticleEmitter")
        or object:IsA("Beam")
        or object:IsA("Trail")
        or object:IsA("Highlight")
        or object:IsA("Fire")
        or object:IsA("Smoke")
        or object:IsA("Sparkles")
        or object:IsA("PointLight")
        or object:IsA("SpotLight")
        or object:IsA("SurfaceLight") then

        if object.Parent then
            object.Enabled = data.enabled
        end

    elseif object:IsA("ProximityPrompt") then
        if object.Parent then
            object.Enabled = data.enabled
        end
    end

    BlockedCache[object] = nil
end

local function scanForBlockedEvents()
    for _, object in ipairs(Workspace:GetDescendants()) do
        if isBlockedObject(object) then
            hideBlockedObject(object)
        end
    end

    for _, object in ipairs(SoundService:GetDescendants()) do
        if object:IsA("Sound") and isBlockedObject(object) then
            hideBlockedObject(object)
        end
    end
end

local function restoreAllBlockedEvents()
    for object in pairs(BlockedCache) do
        restoreBlockedObject(object)
    end

    table.clear(BlockedCache)
end

local function startBlockEvents()
    if BlockEventsConnection then return end

    scanForBlockedEvents()

    BlockEventsConnection = Workspace.DescendantAdded:Connect(
        function(object)
            if not States.BlockEvents then return end

            task.defer(function()
                if not object.Parent then return end
                if isBlockedObject(object) then
                    hideBlockedObject(object)
                end
            end)
        end
    )

    BlockEventsSoundConnection = SoundService.DescendantAdded:Connect(
        function(object)
            if not States.BlockEvents then return end

            task.defer(function()
                if not object.Parent then return end

                if object:IsA("Sound") and isBlockedObject(object) then
                    hideBlockedObject(object)
                end
            end)
        end
    )
end

local function stopBlockEvents()
    if BlockEventsConnection then
        BlockEventsConnection:Disconnect()
        BlockEventsConnection = nil
    end

    if BlockEventsSoundConnection then
        BlockEventsSoundConnection:Disconnect()
        BlockEventsSoundConnection = nil
    end

    restoreAllBlockedEvents()
end

track(Workspace.DescendantRemoving:Connect(function(object)
    if BlockedCache[object] then
        BlockedCache[object] = nil
    end
end))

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

        table.clear(AnchorCache)
        AnchorCharacter = nil
    end
end

track(Player.CharacterAdded:Connect(function()
    AnchorCache = {}
    AnchorCharacter = nil

    task.wait(0.5)

    if States.Anchor then
        setAnchor(true)
    end
end))

-- =========================================
-- GUI
-- =========================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "WAWMiniGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = Player:WaitForChild("PlayerGui")

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.fromOffset(205, 195)
Main.Position = UDim2.new(0.5, -102, 0.5, -97)
Main.BackgroundColor3 = Color3.fromRGB(17, 17, 24)
Main.BorderSizePixel = 0
Main.Active = true
Main.ClipsDescendants = true
Main.Parent = ScreenGui

Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 11)

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = ThemeColor
MainStroke.Thickness = 1.5
MainStroke.Parent = Main

local BackgroundImage = Instance.new("ImageLabel")
BackgroundImage.Name = "BackgroundImage"
BackgroundImage.Size = UDim2.new(1, 0, 1, 0)
BackgroundImage.BackgroundTransparency = 1
BackgroundImage.Image = "rbxassetid://126860692354524"
BackgroundImage.ScaleType = Enum.ScaleType.Crop
BackgroundImage.ImageTransparency = 0.15
BackgroundImage.ZIndex = 0
BackgroundImage.Parent = Main

Instance.new("UICorner", BackgroundImage).CornerRadius = UDim.new(0, 11)

local Overlay = Instance.new("Frame")
Overlay.Name = "Overlay"
Overlay.Size = UDim2.new(1, 0, 1, 0)
Overlay.BackgroundColor3 = Color3.fromRGB(10, 10, 16)
Overlay.BackgroundTransparency = 0.55
Overlay.BorderSizePixel = 0
Overlay.ZIndex = 1
Overlay.Parent = Main

Instance.new("UICorner", Overlay).CornerRadius = UDim.new(0, 11)

local WatermarkW = Instance.new("TextLabel")
WatermarkW.Name = "WatermarkW"
WatermarkW.Size = UDim2.new(1, 0, 1, 0)
WatermarkW.BackgroundTransparency = 1
WatermarkW.Text = "W"
WatermarkW.TextColor3 = Color3.new(1, 1, 1)
WatermarkW.TextTransparency = 0.55
WatermarkW.Font = Enum.Font.GothamBlack
WatermarkW.TextScaled = true
WatermarkW.ZIndex = 2
WatermarkW.Parent = Main

local WatermarkStroke = Instance.new("UIStroke")
WatermarkStroke.Color = ThemeColor
WatermarkStroke.Thickness = 2
WatermarkStroke.Transparency = 0.4
WatermarkStroke.Parent = WatermarkW

local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 34)
Header.BackgroundColor3 = Color3.fromRGB(27, 25, 37)
Header.BackgroundTransparency = 0.35
Header.BorderSizePixel = 0
Header.ZIndex = 3
Header.Parent = Main

Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 10)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -45, 1, 0)
Title.Position = UDim2.fromOffset(11, 0)
Title.BackgroundTransparency = 1
Title.Text = "WAW MINI"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 13
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.ZIndex = 4
Title.Parent = Header

local Close = Instance.new("TextButton")
Close.Size = UDim2.fromOffset(24, 24)
Close.Position = UDim2.new(1, -29, 0, 5)
Close.BackgroundColor3 = Color3.fromRGB(45, 35, 50)
Close.BackgroundTransparency = 0.3
Close.Text = "×"
Close.TextColor3 = Color3.new(1, 1, 1)
Close.Font = Enum.Font.GothamBold
Close.TextSize = 17
Close.ZIndex = 5
Close.Parent = Header

Instance.new("UICorner", Close).CornerRadius = UDim.new(0, 6)

-- =========================================
-- TOGGLE CREATOR
-- =========================================

local function CreateToggle(name, stateKey, y, callback)
    local Row = Instance.new("Frame")
    Row.Size = UDim2.new(1, -16, 0, 32)
    Row.Position = UDim2.fromOffset(8, y)
    Row.BackgroundColor3 = Color3.fromRGB(30, 29, 40)
    Row.BackgroundTransparency = 0.35
    Row.BorderSizePixel = 0
    Row.ZIndex = 3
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
    Label.ZIndex = 4
    Label.Parent = Row

    local Button = Instance.new("TextButton")
    Button.Size = UDim2.fromOffset(42, 21)
    Button.Position = UDim2.new(1, -49, 0.5, -10)
    Button.BackgroundColor3 = Color3.fromRGB(55, 55, 65)
    Button.BackgroundTransparency = 0.15
    Button.Text = "OFF"
    Button.TextColor3 = Color3.new(1, 1, 1)
    Button.Font = Enum.Font.GothamBold
    Button.TextSize = 9
    Button.AutoButtonColor = false
    Button.ZIndex = 5
    Button.Parent = Row

    Instance.new("UICorner", Button).CornerRadius = UDim.new(1, 0)

    local function update()
        local active = States[stateKey]

        Button.Text = active and "ON" or "OFF"

        TweenService:Create(Button, TweenInfo.new(0.15), {
            BackgroundColor3 = active
                and ThemeColor
                or Color3.fromRGB(55, 55, 65)
        }):Play()
    end

    track(Button.Activated:Connect(function()
        States[stateKey] = not States[stateKey]
        callback(States[stateKey])
        update()
    end))
end

CreateToggle("Auto Buy", "AutoBuy", 42, function(active)
    if active then
        startAutoBuy()
    else
        stopAutoBuy()
    end
end)

CreateToggle("Multi Buy", "MultiBuy", 79, function()
    -- Processes two prompts sequentially when enabled.
end)

CreateToggle("Anchor", "Anchor", 116, function(active)
    setAnchor(active)
end)

CreateToggle("Block Events", "BlockEvents", 153, function(active)
    if active then
        startBlockEvents()
    else
        stopBlockEvents()
    end
end)

-- =========================================
-- DRAG SUPPORT
-- =========================================

local dragging = false
local dragInput
local dragStart
local startPosition

track(Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = true
        dragStart = input.Position
        startPosition = Main.Position

        track(input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end))
    end
end))

track(Header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

        dragInput = input
    end
end))

track(UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart

        Main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end))

-- =========================================
-- HIDE / SHOW GUI
-- =========================================

local MinimizedButton = Instance.new("TextButton")
MinimizedButton.Name = "WAWRestore"
MinimizedButton.Size = UDim2.fromOffset(40, 40)
MinimizedButton.Position = UDim2.new(0, 12, 0.5, -20)
MinimizedButton.BackgroundColor3 = Color3.fromRGB(27, 25, 37)
MinimizedButton.BackgroundTransparency = 0.25
MinimizedButton.Text = "W"
MinimizedButton.TextColor3 = Color3.new(1, 1, 1)
MinimizedButton.Font = Enum.Font.GothamBold
MinimizedButton.TextSize = 18
MinimizedButton.AutoButtonColor = true
MinimizedButton.Visible = false
MinimizedButton.Parent = ScreenGui

Instance.new("UICorner", MinimizedButton).CornerRadius = UDim.new(0, 10)

local RestoreStroke = Instance.new("UIStroke")
RestoreStroke.Color = ThemeColor
RestoreStroke.Thickness = 1.5
RestoreStroke.Parent = MinimizedButton

Close.Activated:Connect(function()
    Main.Visible = false
    MinimizedButton.Visible = true
end)

MinimizedButton.Activated:Connect(function()
    Main.Visible = true
    MinimizedButton.Visible = false
end)

-- =========================================
-- CLEANUP
-- =========================================

track(ScreenGui.Destroying:Connect(function()
    States.AutoBuy = false
    States.Anchor = false
    States.BlockEvents = false

    if AutoBuyConnection then
        AutoBuyConnection:Disconnect()
        AutoBuyConnection = nil
    end

    stopBlockEvents()
    updateAllPromptDurations()
    setAnchor(false)
    InfiniteJump.Disable()

    for _, connection in ipairs(Connections) do
        connection:Disconnect()
    end

    for _, connection in ipairs(VisualConnections) do
        connection:Disconnect()
    end
end))

print("[WAW MINI 2.0] READY")
print("[WAW MINI] AUTO BUY READY")
print("[WAW MINI] MULTI BUY SEQUENTIAL READY")
print("[WAW MINI] BLOCK EVENTS READY")
print("[WAW MINI] HIDE/SHOW ACTIVE")