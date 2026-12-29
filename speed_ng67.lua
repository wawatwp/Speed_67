-- ============================================================
-- WAW MINI + AQUA CODE SNIPER (UNIFIED)
-- Restringido a: Ciwy_v, ghost282611
-- ============================================================

local cloneref = cloneref or function(object) return object end
local Players           = cloneref(game:GetService("Players"))
local ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"))
local RunService        = cloneref(game:GetService("RunService"))
local UserInputService  = cloneref(game:GetService("UserInputService"))
local HttpService       = cloneref(game:GetService("HttpService"))
local TweenService      = cloneref(game:GetService("TweenService"))
local Lighting          = cloneref(game:GetService("Lighting"))
local Workspace         = cloneref(game:GetService("Workspace"))
local SoundService      = cloneref(game:GetService("SoundService"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ============================================================
-- RESTRICCIÓN DE USUARIO
-- ============================================================
local ALLOWED_USERS = {
    ["Ciwy_v"] = true,
    ["ghost282611"] = true,
}

local function isAllowedUser()
    return ALLOWED_USERS[player.Name] == true
end

local ALLOWED = isAllowedUser()

-- ============================================================
-- SI NO ESTÁ PERMITIDO → SOLO WAW MINI
-- ============================================================
if not ALLOWED then
    print("[WAW MINI] Usuario no autorizado para Aqua Code Sniper")
    print("[WAW MINI] Ejecutando solo WAW MINI...")
end

if ALLOWED and getgenv and getgenv().StopAura then
    pcall(getgenv().StopAura)
end

-- ============================================================
-- WAW MINI (SIEMPRE SE EJECUTA)
-- ============================================================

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

-- INFINITE JUMP --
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
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            if root then
                local velocity = root.AssemblyLinearVelocity
                root.AssemblyLinearVelocity = Vector3.new(velocity.X, 55, velocity.Z)
            end
        end)

    InfiniteJump.HoldConnection =
        RunService.Heartbeat:Connect(function()
            if not InfiniteJump.Enabled then return end
            local character = player.Character
            if not character then return end
            local root = character:FindFirstChild("HumanoidRootPart")
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            if not root then return end
            local held = UserInputService:IsKeyDown(Enum.KeyCode.Space)
                or (humanoid and humanoid.Jump == true)
            if held and root.AssemblyLinearVelocity.Y < 30 then
                local velocity = root.AssemblyLinearVelocity
                root.AssemblyLinearVelocity = Vector3.new(velocity.X, 55, velocity.Z)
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

-- VISUAL OPTIMIZATION --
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
    if not model:IsA("Model") or isPlayer(model) then return end
    for _, object in ipairs(model:GetDescendants()) do
        cleanVisual(object)
    end
    for _, object in ipairs(model:GetDescendants()) do
        if object:IsA("Humanoid") or object:IsA("AnimationController") then
            local animator = object:FindFirstChildOfClass("Animator")
            if animator then
                for _, animation in ipairs(animator:GetPlayingAnimationTracks()) do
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
    if object:IsA("Sky") then object:Destroy()
    elseif object:IsA("PostEffect") then object.Enabled = false end
end), VisualConnections)

for _, object in ipairs(Workspace:GetDescendants()) do
    if object:IsA("Model") then simplifyModel(object)
    else cleanVisual(object) end
end

track(Workspace.DescendantAdded:Connect(function(object)
    task.defer(function()
        if not object.Parent then return end
        cleanVisual(object)
        if object:IsA("Model") then simplifyModel(object) end
    end)
end), VisualConnections)

-- SPEED BOOST --
local BOOST_SPEED = 32
local STEAL_SPEED = 20
local lastMoveDir = Vector3.zero

local function isStealing()
    return player:GetAttribute("Stealing") == true
end

local function applySpeed()
    local character = player.Character
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root or humanoid.Health <= 0 then return end
    local state = humanoid:GetState()
    if humanoid.PlatformStand
        or state == Enum.HumanoidStateType.Physics
        or state == Enum.HumanoidStateType.Ragdoll
        or state == Enum.HumanoidStateType.FallingDown then return end

    local dir = humanoid.MoveDirection
    if dir.Magnitude > 0.05 then
        lastMoveDir = dir
    elseif lastMoveDir.Magnitude > 0.05 then
        local stillHolding = false
        for _, key in ipairs({Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
            Enum.KeyCode.Up, Enum.KeyCode.Left, Enum.KeyCode.Down, Enum.KeyCode.Right}) do
            if UserInputService:IsKeyDown(key) then stillHolding = true; break end
        end
        if stillHolding then dir = lastMoveDir
        else lastMoveDir = Vector3.zero; return end
    else return end

    local speed = isStealing() and STEAL_SPEED or BOOST_SPEED
    local velocity = root.AssemblyLinearVelocity
    root.AssemblyLinearVelocity = Vector3.new(dir.Unit.X * speed, velocity.Y, dir.Unit.Z * speed)
end

track(RunService.Heartbeat:Connect(applySpeed))
track(player.CharacterAdded:Connect(function()
    task.wait(0.4)
    lastMoveDir = Vector3.zero
end))

-- PROMPT SYSTEM --
local PromptCache = {}
local PromptSet = {}
local OriginalHold = {}
local AUTO_BUY_DISTANCE = 15
local AUTO_BUY_INTERVAL = 0.15

local function isBuyPrompt(prompt)
    if not prompt or not prompt:IsA("ProximityPrompt") then return false end
    local attachment = prompt.Parent
    if not attachment or attachment.Name ~= "PromptAttachment" then return false end
    local part = attachment.Parent
    if not part or part.Name ~= "Part" then return false end
    return part.Parent ~= nil and part.Parent:IsA("Model")
end

local function shouldBeInstant(prompt)
    return States.AutoBuy and isBuyPrompt(prompt)
end

local function updatePromptDuration(prompt)
    if not prompt or not prompt.Parent then return end
    if shouldBeInstant(prompt) then
        if OriginalHold[prompt] == nil then OriginalHold[prompt] = prompt.HoldDuration end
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
    for prompt in pairs(PromptSet) do updatePromptDuration(prompt) end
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
        if object.Parent then object.HoldDuration = original end
        OriginalHold[object] = nil
    end
    for i = #PromptCache, 1, -1 do
        if PromptCache[i] == object then table.remove(PromptCache, i) end
    end
end

for _, object in ipairs(Workspace:GetDescendants()) do addPrompt(object) end
track(Workspace.DescendantAdded:Connect(function(object)
    if object:IsA("ProximityPrompt") then task.defer(addPrompt, object) end
end))
track(Workspace.DescendantRemoving:Connect(function(object)
    if object:IsA("ProximityPrompt") then removePrompt(object) end
end))

-- AUTO BUY + MULTI BUY --
local AutoBuyConnection
local autoBuyAccumulator = 0
local AutoBuyProcessing = false

local function getPromptPosition(prompt)
    local parent = prompt.Parent
    if not parent then return nil end
    if parent:IsA("Attachment") then return parent.WorldPosition
    elseif parent:IsA("BasePart") then return parent.Position
    elseif parent:IsA("Model") and parent.PrimaryPart then return parent.PrimaryPart.Position end
    return nil
end

local function activatePrompt(prompt)
    if not prompt or not prompt.Parent then return false end
    if not prompt.Enabled then return false end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local position = getPromptPosition(prompt)
    if not root or not position then return false end
    if (root.Position - position).Magnitude > AUTO_BUY_DISTANCE then return false end

    local success = pcall(function()
        prompt:InputHoldBegin()
        if prompt.HoldDuration > 0 then task.wait(prompt.HoldDuration) end
        prompt:InputHoldEnd()
    end)
    if not success then pcall(function() prompt:InputHoldEnd() end) end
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
    AutoBuyConnection = RunService.Heartbeat:Connect(function(deltaTime)
        if not States.AutoBuy then return end
        autoBuyAccumulator += deltaTime
        if autoBuyAccumulator < AUTO_BUY_INTERVAL then return end
        autoBuyAccumulator = 0
        processAutoBuyBatch()
    end)
end

local function stopAutoBuy()
    if AutoBuyConnection then
        AutoBuyConnection:Disconnect()
        AutoBuyConnection = nil
    end
    updateAllPromptDurations()
end

-- BLOCK EVENTS --
local BlockedCache = {}
local BlockEventsConnection = nil
local BlockEventsSoundConnection = nil

local BLOCK_KEYWORDS = {
    "steal", "robo", "rob", "grab", "brainrot",
    "event", "alarm", "sfx", "sound", "alert",
    "ritual", "meteor", "bomb", "invasion",
    "bloodmoon", "candy", "aurora", "molten",
    "galaxy", "yinyang", "extinct", "mexico",
    "frightrot", "northpole", "gingerbread",
    "moneyrain", "school", "job",
    "strawberry", "meowl", "johnpork", "john_pork",
    "skibidi", "fire", "nyan", "fireworks",
    "brazil", "lightning", "rose", "paint",
    "tie", "matteo", "spider", "galactic",
    "explosive", "sharkfin", "shark_fin",
    "jackolantern", "jack_o_lantern", "rip",
    "gravestone", "witchhat", "witch_hat",
    "skeleton", "comet", "snowy", "ufo",
    "taco", "wet", "sleepy",
    "gold", "diamond", "bloodrot", "candy",
    "lava", "galaxy", "yinyang", "radioactive",
    "cursed", "rainbow", "divine", "cyber",
    "phantom", "crystal", "eclipse", "hacker"
}

local function hasBlockKeyword(name)
    if not name then return false end
    local lower = string.lower(name)
    for _, keyword in ipairs(BLOCK_KEYWORDS) do
        if string.find(lower, keyword, 1, true) then return true end
    end
    return false
end

local function isBlockedObject(object)
    if not object or not object.Parent then return false end
    if hasBlockKeyword(object.Name) then return true end
    local parent = object.Parent
    local depth = 0
    while parent and parent ~= Workspace and depth < 3 do
        if hasBlockKeyword(parent.Name) then return true end
        parent = parent.Parent
        depth += 1
    end
    return false
end

local function hideBlockedObject(object)
    if not object or not object.Parent then return end
    if BlockedCache[object] ~= nil then return end
    if object:IsA("BasePart") then
        BlockedCache[object] = {transparency = object.Transparency, reflectance = object.Reflectance, castShadow = object.CastShadow}
        object.Transparency = 1; object.Reflectance = 0; object.CastShadow = false
    elseif object:IsA("Sound") then
        BlockedCache[object] = {volume = object.Volume}
        object.Volume = 0
    elseif object:IsA("GuiObject") then
        BlockedCache[object] = {visible = object.Visible}
        object.Visible = false
    elseif object:IsA("ParticleEmitter") or object:IsA("Beam") or object:IsA("Trail")
        or object:IsA("Highlight") or object:IsA("Fire") or object:IsA("Smoke")
        or object:IsA("Sparkles") or object:IsA("PointLight") or object:IsA("SpotLight")
        or object:IsA("SurfaceLight") then
        BlockedCache[object] = {enabled = object.Enabled}
        object.Enabled = false
    elseif object:IsA("ProximityPrompt") then
        BlockedCache[object] = {enabled = object.Enabled}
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
        if object.Parent then object.Volume = data.volume end
    elseif object:IsA("GuiObject") then
        if object.Parent then object.Visible = data.visible end
    elseif object:IsA("ParticleEmitter") or object:IsA("Beam") or object:IsA("Trail")
        or object:IsA("Highlight") or object:IsA("Fire") or object:IsA("Smoke")
        or object:IsA("Sparkles") or object:IsA("PointLight") or object:IsA("SpotLight")
        or object:IsA("SurfaceLight") then
        if object.Parent then object.Enabled = data.enabled end
    elseif object:IsA("ProximityPrompt") then
        if object.Parent then object.Enabled = data.enabled end
    end
    BlockedCache[object] = nil
end

local function scanForBlockedEvents()
    for _, object in ipairs(Workspace:GetDescendants()) do
        if isBlockedObject(object) then hideBlockedObject(object) end
    end
    for _, object in ipairs(SoundService:GetDescendants()) do
        if object:IsA("Sound") and isBlockedObject(object) then hideBlockedObject(object) end
    end
end

local function restoreAllBlockedEvents()
    for object in pairs(BlockedCache) do restoreBlockedObject(object) end
    table.clear(BlockedCache)
end

local function startBlockEvents()
    if BlockEventsConnection then return end
    scanForBlockedEvents()
    BlockEventsConnection = Workspace.DescendantAdded:Connect(function(object)
        if not States.BlockEvents then return end
        task.defer(function()
            if not object.Parent then return end
            if isBlockedObject(object) then hideBlockedObject(object) end
        end)
    end)
    BlockEventsSoundConnection = SoundService.DescendantAdded:Connect(function(object)
        if not States.BlockEvents then return end
        task.defer(function()
            if not object.Parent then return end
            if object:IsA("Sound") and isBlockedObject(object) then hideBlockedObject(object) end
        end)
    end)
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
    if BlockedCache[object] then BlockedCache[object] = nil end
end))

-- ANCHOR --
local AnchorCache = {}
local AnchorCharacter = nil

local function setAnchor(active)
    local character = player.Character
    if not character then return end
    if active then
        if AnchorCharacter ~= character then
            AnchorCache = {}
            AnchorCharacter = character
            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") then AnchorCache[part] = part.Anchored end
            end
        end
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then part.Anchored = true end
        end
    else
        for part, originalState in pairs(AnchorCache) do
            if part and part.Parent then part.Anchored = originalState end
        end
        table.clear(AnchorCache)
        AnchorCharacter = nil
    end
end

track(player.CharacterAdded:Connect(function()
    AnchorCache = {}
    AnchorCharacter = nil
    task.wait(0.5)
    if States.Anchor then setAnchor(true) end
end))

-- WAW MINI GUI --
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "WAWMiniGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = player:WaitForChild("PlayerGui")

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
            BackgroundColor3 = active and ThemeColor or Color3.fromRGB(55, 55, 65)
        }):Play()
    end

    track(Button.Activated:Connect(function()
        States[stateKey] = not States[stateKey]
        callback(States[stateKey])
        update()
    end))
end

CreateToggle("Auto Buy", "AutoBuy", 42, function(active)
    if active then startAutoBuy() else stopAutoBuy() end
end)

CreateToggle("Multi Buy", "MultiBuy", 79, function() end)

CreateToggle("Anchor", "Anchor", 116, function(active)
    setAnchor(active)
end)

CreateToggle("Block Events", "BlockEvents", 153, function(active)
    if active then startBlockEvents() else stopBlockEvents() end
end)

-- DRAG SUPPORT --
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
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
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
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
        )
    end
end))

-- HIDE / SHOW GUI --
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

-- CLEANUP (WAW MINI) --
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
    for _, connection in ipairs(Connections) do connection:Disconnect() end
    for _, connection in ipairs(VisualConnections) do connection:Disconnect() end
end))

print("[WAW MINI 2.0] READY")
print("[WAW MINI] AUTO BUY READY")
print("[WAW MINI] MULTI BUY SEQUENTIAL READY")
print("[WAW MINI] BLOCK EVENTS READY")
print("[WAW MINI] HIDE/SHOW ACTIVE")

-- ============================================================
-- SI NO ESTÁ PERMITIDO → SALIR AQUÍ (NO CARGA EL SNIPER)
-- ============================================================
if not ALLOWED then
    -- Mostrar aviso "WAW MINI | COMPACT EDITION 2.0"
    local DeniedGui = Instance.new("ScreenGui")
    DeniedGui.Name = "WAWDeniedNotice"
    DeniedGui.ResetOnSpawn = false
    DeniedGui.IgnoreGuiInset = true
    DeniedGui.DisplayOrder = 9999
    DeniedGui.Parent = playerGui

    local NoticeFrame = Instance.new("Frame")
    NoticeFrame.Size = UDim2.fromOffset(280, 50)
    NoticeFrame.AnchorPoint = Vector2.new(0.5, 0)
    NoticeFrame.Position = UDim2.new(0.5, 0, 0, 10)
    NoticeFrame.BackgroundColor3 = Color3.fromRGB(17, 17, 24)
    NoticeFrame.BackgroundTransparency = 0.1
    NoticeFrame.BorderSizePixel = 0
    NoticeFrame.Parent = DeniedGui

    Instance.new("UICorner", NoticeFrame).CornerRadius = UDim.new(0, 10)

    local NoticeStroke = Instance.new("UIStroke")
    NoticeStroke.Color = ThemeColor
    NoticeStroke.Thickness = 1.5
    NoticeStroke.Parent = NoticeFrame

    local NoticeLabel = Instance.new("TextLabel")
    NoticeLabel.Size = UDim2.new(1, -16, 1, 0)
    NoticeLabel.Position = UDim2.fromOffset(8, 0)
    NoticeLabel.BackgroundTransparency = 1
    NoticeLabel.Text = "WAW MINI | COMPACT EDITION 2.0"
    NoticeLabel.TextColor3 = Color3.new(1, 1, 1)
    NoticeLabel.Font = Enum.Font.GothamBold
    NoticeLabel.TextSize = 12
    NoticeLabel.TextXAlignment = Enum.TextXAlignment.Center
    NoticeLabel.Parent = NoticeFrame

    task.delay(5, function()
        DeniedGui:Destroy()
    end)

    return
end

-- ============================================================
-- AQUA CODE SNIPER (SOLO PARA Ciwy_v y ghost282611)
-- ============================================================

-- CONFIGURATION SYSTEM --
local CONFIG_FILE = "ace_code_sniper_auto_redeem_test_config.json"
local savedConfig = {
    codeSniper = true,
    autoSubmit = true,
    submitAfter = 3,
    retypeInvalid = false,
    riddleSolver = false,
    wordCount = 1,
    autoListen = true,
}
pcall(function()
    if type(isfile) == "function" and type(readfile) == "function"
    and isfile(CONFIG_FILE) then
        local decoded = HttpService:JSONDecode(readfile(CONFIG_FILE))
        if type(decoded) == "table" then
            if type(decoded.codeSniper) == "boolean" then savedConfig.codeSniper = decoded.codeSniper end
            if type(decoded.autoSubmit) == "boolean" then savedConfig.autoSubmit = decoded.autoSubmit end
            if type(decoded.submitAfter) == "number" then savedConfig.submitAfter = math.max(1, math.floor(decoded.submitAfter)) end
            if type(decoded.retypeInvalid) == "boolean" then savedConfig.retypeInvalid = decoded.retypeInvalid end
            if type(decoded.riddleSolver) == "boolean" then savedConfig.riddleSolver = decoded.riddleSolver end
            if type(decoded.wordCount) == "number" then savedConfig.wordCount = math.max(1, math.floor(decoded.wordCount)) end
            if type(decoded.autoListen) == "boolean" then savedConfig.autoListen = decoded.autoListen end
        end
    end
end)

local function saveConfig()
    if type(writefile) ~= "function" then return end
    pcall(function()
        writefile(CONFIG_FILE, HttpService:JSONEncode({
            codeSniper = savedConfig.codeSniper,
            autoSubmit = savedConfig.autoSubmit,
            submitAfter = savedConfig.submitAfter,
            retypeInvalid = savedConfig.retypeInvalid,
            riddleSolver = savedConfig.riddleSolver,
            wordCount = savedConfig.wordCount,
            autoListen = savedConfig.autoListen,
        }))
    end)
end

-- STATE VARIABLES --
local _enabled              = savedConfig.codeSniper
local _autoListen           = savedConfig.autoListen
local _seen                 = {}
local _focused              = nil
local _lastBox              = nil
local _autoAccept           = savedConfig.autoSubmit
local _submitAfter          = savedConfig.submitAfter
local _capturedParts        = {}
local _lastWatchedBox       = nil
local _retypeInvalid        = savedConfig.retypeInvalid
local _riddleSolver         = savedConfig.riddleSolver
local _lastNonBlankBoxText  = ""
local _pendingRejectedText  = nil
local _pendingRejectedBox   = nil
local _pendingRejectedUntil = 0
local _pendingRejectedToken = 0
local AQUA_CASE_MODE         = "EXACT"
local AQUA_WORD_COUNT        = savedConfig.wordCount
local _lastCodeStatus       = "idle"

local getupvalues = (debug and debug.getupvalues) or getupvalues
local getconns    = getconnections or (debug and debug.getconnections)
local setupv      = (debug and debug.setupvalue) or setupvalue

local setStatus, flashCode, appendToBox
local rememberPendingSubmission, clearPendingSubmission, handleRedemptionFeedback
local clearAquaCapture
local _lastStatusMsg = nil

-- UTILITY & REDEEM LOGIC --
local function isOurGui(instance)
    local p = instance
    for _ = 1, 10 do
        if not p then break end
        if p.Name == "AquaCodeSniperUI"
            or p.Name == "SourcesHubRedeemerGui"
            or p.Name == "MiniCaptureUI"
            or p.Name == "TestAnnounceUI" then return true end
        p = p.Parent
    end
    return false
end

local function isVisibleChain(inst)
    local current = inst
    while current do
        if current:IsA("GuiObject") and not current.Visible then return false end
        if current:IsA("ScreenGui") then return current.Enabled end
        current = current.Parent
    end
    return true
end

local function findAllTextBoxes(pg)
    local boxes = {}
    for _, gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Enabled and not isOurGui(gui) then
            for _, d in ipairs(gui:GetDescendants()) do
                if d:IsA("TextBox") and not isOurGui(d) then
                    boxes[#boxes+1] = d
                end
            end
        end
    end
    return boxes
end

local function findCodeButtons(pg)
    local btns = {}
    for _, gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and gui.Enabled and not isOurGui(gui) then
            for _, d in ipairs(gui:GetDescendants()) do
                if (d:IsA("TextButton") or d:IsA("ImageButton")) and not isOurGui(d) then
                    local n  = d.Name:lower()
                    local pn = (d.Parent and d.Parent.Name or ""):lower()
                    if (n:find("code") or n:find("redeem") or pn:find("code") or pn:find("redeem"))
                        and isVisibleChain(d) then
                        btns[#btns+1] = d
                    end
                end
            end
        end
    end
    return btns
end

local function clickButton(btn)
    if not btn then return false end
    local methods = {}
    methods[#methods+1] = function() btn.MouseButton1Click:Fire() end
    methods[#methods+1] = function() btn.Activated:Fire() end
    if typeof(firesignal) == "function" then
        methods[#methods+1] = function() firesignal(btn.MouseButton1Click) end
        methods[#methods+1] = function() firesignal(btn.Activated) end
    end
    if typeof(getconns) == "function" then
        methods[#methods+1] = function()
            local ok, cs = pcall(getconns, btn.MouseButton1Click)
            if ok and type(cs) == "table" then
                for _, c in ipairs(cs) do pcall(function() c:Fire() end) end
            end
            local ok2, cs2 = pcall(getconns, btn.Activated)
            if ok2 and type(cs2) == "table" then
                for _, c in ipairs(cs2) do pcall(function() c:Fire() end) end
            end
        end
    end
    if typeof(fireclick) == "function" then
        methods[#methods+1] = function() fireclick(btn) end
    end
    local anyOk = false
    for _, fn in ipairs(methods) do
        local ok = pcall(fn)
        anyOk = anyOk or ok
    end
    return anyOk
end

local function fireBoxFocusLost(box)
    if not box then return false end
    local anyFired = false
    if typeof(firesignal) == "function" then
        local ok = pcall(firesignal, box.FocusLost, true)
        anyFired = anyFired or ok
    end
    if typeof(getconns) == "function" then
        local ok, cs = pcall(getconns, box.FocusLost)
        if ok and type(cs) == "table" then
            for _, c in ipairs(cs) do
                local fn
                pcall(function() fn = c.Function end)
                if fn and typeof(getupvalues) == "function" and typeof(setupv) == "function" then
                    local uOk, ups = pcall(getupvalues, fn)
                    if uOk and type(ups) == "table" then
                        for i, v in pairs(ups) do
                            if type(v) == "boolean" and v == true then
                                pcall(setupv, fn, i, false)
                            end
                        end
                    end
                end
                local fOk = pcall(function()
                    if c.Enabled ~= false then c:Fire(true) end
                end)
                anyFired = anyFired or fOk
            end
        end
    end
    return anyFired
end

local function typeAndSubmitCode(code)
    local pg = playerGui or player:FindFirstChildOfClass("PlayerGui")
    if not pg then return false, "no PlayerGui" end

    local codesGui = pg:FindFirstChild("Codes")
    if codesGui then
        if codesGui:IsA("ScreenGui") then codesGui.Enabled = true end
        local codesFrame = codesGui:FindFirstChild("Codes") or codesGui
        if codesFrame then
            if codesFrame:IsA("GuiObject") then codesFrame.Visible = true end
            local cur = codesFrame
            while cur and cur ~= codesGui do
                if cur:IsA("GuiObject") then cur.Visible = true end
                cur = cur.Parent
            end
            local box = nil
            for _, d in ipairs(codesFrame:GetDescendants()) do
                if d:IsA("TextBox") and not isOurGui(d) then box = d; break end
            end
            local submitBtn = nil
            for _, d in ipairs(codesFrame:GetDescendants()) do
                if (d:IsA("TextButton") or d:IsA("ImageButton")) and not isOurGui(d) then
                    local n = d.Name:lower()
                    local txt = ""
                    pcall(function() txt = d.Text:lower() end)
                    if n:find("submit") or txt:find("submit") or n:find("redeem") or txt:find("redeem") or n:find("claim") or txt:find("confirm") or n:find("enter") then
                        submitBtn = d; break
                    end
                end
            end
            if not submitBtn then
                for _, d in ipairs(codesFrame:GetDescendants()) do
                    if (d:IsA("TextButton") or d:IsA("ImageButton")) and not isOurGui(d) then
                        local n = d.Name:lower()
                        if not n:find("close") and not n:find("x") and not n:find("toggle") then
                            submitBtn = d; break
                        end
                    end
                end
            end
            if box then
                pcall(function() box.Text = code end)
                task.wait(0.05)
                if submitBtn then clickButton(submitBtn) end
                fireBoxFocusLost(box)
                return true, "submitted via PlayerGui.Codes"
            end
        end
    end

    local btns = findCodeButtons(pg)
    for _, btn in ipairs(btns) do clickButton(btn); task.wait(0.05) end
    task.wait(0.2)

    local box = nil
    local deadline = tick() + 2
    while tick() < deadline do
        local allBoxes = findAllTextBoxes(pg)
        for _, d in ipairs(allBoxes) do
            if isVisibleChain(d) then
                local n  = d.Name:lower()
                local pn = (d.Parent and d.Parent.Name or ""):lower()
                if n:find("code") or pn:find("code") or n:find("redeem") or pn:find("redeem") or n:find("input") or pn:find("textbox") or n:find("enter") then
                    box = d; break
                end
            end
        end
        if not box then
            for _, d in ipairs(allBoxes) do
                if isVisibleChain(d) then box = d; break end
            end
        end
        if box then break end
        task.wait(0.1)
    end

    if not box then return false, "no codebox visible" end
    pcall(function() box.Text = code end)
    task.wait(0.05)

    local redeemBtn = nil
    local searchNames = {"submit","redeem","claim","confirm","enter","send","apply","ok","use","go","check"}
    local p = box.Parent
    for _ = 1, 8 do
        if not p then break end
        for _, d in ipairs(p:GetDescendants()) do
            if (d:IsA("TextButton") or d:IsA("ImageButton")) and not isOurGui(d) and d ~= box then
                local n = d.Name:lower()
                local txt = ""
                pcall(function() txt = d.Text:lower() end)
                for _, sn in ipairs(searchNames) do
                    if n:find(sn) or txt:find(sn) then
                        if isVisibleChain(d) then redeemBtn = d; break end
                    end
                end
                if redeemBtn then break end
            end
        end
        if redeemBtn then break end
        p = p.Parent
    end

    if redeemBtn then clickButton(redeemBtn) end
    fireBoxFocusLost(box)
    return true, "submitted via dynamic search"
end

local function aquaCodeBox()
    local pg = playerGui
    local allBoxes = findAllTextBoxes(pg)
    for _, box in ipairs(allBoxes) do
        if isVisibleChain(box) then return box end
    end
    return nil
end

-- STYLING --
local AQUA_BACKGROUND_IMAGE = ""
local AQUA_AVATAR_IMAGE = ""

local COLORS = {
    Window = Color3.fromRGB(17, 12, 28),
    Row = Color3.fromRGB(36, 25, 55),
    Control = Color3.fromRGB(55, 39, 80),
    Log = Color3.fromRGB(23, 16, 38),
    Border = Color3.fromRGB(135, 83, 197),
    White = Color3.fromRGB(245, 235, 255),
    Text = Color3.fromRGB(207, 188, 230),
    Dim = Color3.fromRGB(157, 135, 183),
    Accent = Color3.fromRGB(174, 108, 255),
    Green = Color3.fromRGB(70, 210, 100),
    Red = Color3.fromRGB(255, 70, 70),
}

local function addCorner(parent, radius)
    local value = Instance.new("UICorner")
    value.CornerRadius = UDim.new(0, radius)
    value.Parent = parent
    return value
end

local function addStroke(parent, color, thickness, transparency)
    local value = Instance.new("UIStroke")
    value.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    value.Color = color
    value.Thickness = thickness or 1
    value.Transparency = transparency or 0
    value.Parent = parent
    return value
end

local function makeLabel(parent, name, text, size, position, textSize, color, font)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Size = size
    label.Position = position
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextSize = textSize
    label.TextColor3 = color
    label.Font = font or Enum.Font.GothamMedium
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.ZIndex = parent.ZIndex + 1
    label.Parent = parent
    return label
end

-- CLEANUP OLD GUIS --
pcall(function()
    for _, name in ipairs({"AquaCodeSniperUI", "AutoTypeCodesUI", "ACEPaste", "MiniCaptureUI", "FakeAnnounceLocal", "TestAnnounceUI"}) do
        local previous = game.CoreGui:FindFirstChild(name)
        if previous then previous:Destroy() end
    end
end)
for _, name in ipairs({"AquaCodeSniperUI", "AutoTypeCodesUI", "ACEPaste", "MiniCaptureUI", "FakeAnnounceLocal", "TestAnnounceUI"}) do
    local previous = playerGui:FindFirstChild(name)
    if previous then previous:Destroy() end
end

-- MAIN GUI --
local GUI = Instance.new("ScreenGui")
GUI.Name = "AquaCodeSniperUI"
GUI.ResetOnSpawn = false
GUI.IgnoreGuiInset = true
GUI.DisplayOrder = 999
if not pcall(function() GUI.Parent = game.CoreGui end) then GUI.Parent = playerGui end

local Window = Instance.new("Frame")
Window.Name = "Window"
Window.Size = UDim2.fromOffset(310, 378)
Window.AnchorPoint = Vector2.new(1, 0)
Window.Position = UDim2.new(1, -8, 0, 8)
Window.BackgroundColor3 = COLORS.Window
Window.BorderSizePixel = 0
Window.ClipsDescendants = true
Window.Parent = GUI
addCorner(Window, 20)
addStroke(Window, COLORS.Accent, 1.2, 0.42)
local WindowGradient = Instance.new("UIGradient")
WindowGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(29, 16, 48)),
    ColorSequenceKeypoint.new(0.48, COLORS.Window),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 9, 22))
})
WindowGradient.Rotation = 125
WindowGradient.Parent = Window

local InterfaceScale = Instance.new("UIScale")
InterfaceScale.Name = "InterfaceScale"
InterfaceScale.Scale = 0.92
InterfaceScale.Parent = Window

local viewportConnection
local function updateInterfaceScale()
    local camera = workspace.CurrentCamera
    if not camera then InterfaceScale.Scale = 0.92; return end
    local viewport = camera.ViewportSize
    local fitScale = math.min((viewport.X - 16) / 310, (viewport.Y - 16) / 378)
    if UserInputService.TouchEnabled then
        local mobileTarget = 0.72
        InterfaceScale.Scale = math.max(0.45, math.min(mobileTarget, fitScale))
    else
        InterfaceScale.Scale = 0.92
    end
end

local function watchViewport()
    if viewportConnection then viewportConnection:Disconnect(); viewportConnection = nil end
    local camera = workspace.CurrentCamera
    if camera then viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateInterfaceScale) end
    updateInterfaceScale()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchViewport)
watchViewport()

local BackgroundImage = Instance.new("ImageLabel")
BackgroundImage.Name = "AquaBackground"
BackgroundImage.Size = UDim2.new(1, 0, 1, 0)
BackgroundImage.Position = UDim2.fromOffset(0, 0)
BackgroundImage.BackgroundTransparency = 1
BackgroundImage.Image = AQUA_BACKGROUND_IMAGE
BackgroundImage.ImageTransparency = 0.92
BackgroundImage.ScaleType = Enum.ScaleType.Stretch
BackgroundImage.ZIndex = 1
BackgroundImage.Parent = Window
addCorner(BackgroundImage, 14)

local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 72)
Header.BackgroundTransparency = 1
Header.Active = true
Header.ZIndex = 3
Header.Parent = Window

local Console, ConsoleOutput, updateConsoleCanvas
local featureStates = {}
local CONSOLE_COLORS = {
    Dim = "rgb(157,135,183)",
    Amber = "rgb(238,150,225)",
    Green = "rgb(105,190,132)",
    Red = "rgb(218,105,105)",
    Cyan = "rgb(190,145,255)",
}

local function scrollConsoleToBottom()
    task.defer(function()
        task.wait()
        if not Console then return end
        if updateConsoleCanvas then updateConsoleCanvas() end
        local bottom = math.max(0, Console.AbsoluteCanvasSize.Y - Console.AbsoluteWindowSize.Y)
        Console.CanvasPosition = Vector2.new(0, bottom)
    end)
end

local function appendConsoleStatus(name, activated)
    if not ConsoleOutput then return end
    local state = activated and "ON" or "OFF"
    local stateColor = activated and CONSOLE_COLORS.Green or CONSOLE_COLORS.Red
    local line = '<font color="' .. CONSOLE_COLORS.Dim .. '">[setting]</font> '
        .. '<font color="' .. CONSOLE_COLORS.Amber .. '">' .. name .. "</font> "
        .. '<font color="' .. CONSOLE_COLORS.Dim .. '">-&gt;</font> '
        .. '<font color="' .. stateColor .. '">' .. state .. "</font>"
    if ConsoleOutput.Text == "" then ConsoleOutput.Text = line
    else ConsoleOutput.Text = ConsoleOutput.Text .. "\n\n" .. line end
    scrollConsoleToBottom()
end

local BrandMark = Instance.new("Frame")
BrandMark.Name = "BrandMark"
BrandMark.Size = UDim2.fromOffset(38, 38)
BrandMark.Position = UDim2.fromOffset(14, 9)
BrandMark.BackgroundColor3 = COLORS.Window
BrandMark.BackgroundTransparency = 0
BrandMark.BorderSizePixel = 0
BrandMark.ClipsDescendants = true
BrandMark.ZIndex = 4
BrandMark.Parent = Header
addCorner(BrandMark, 12)
addStroke(BrandMark, COLORS.Accent, 1, 0.25)

local BrandImage = Instance.new("ImageLabel")
BrandImage.Name = "Logo"
BrandImage.Size = UDim2.fromScale(1, 1)
BrandImage.BackgroundTransparency = 1
if AQUA_AVATAR_IMAGE ~= "" then
    BrandImage.Image = AQUA_AVATAR_IMAGE
else
    BrandImage.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", player.UserId)
end
BrandImage.ScaleType = Enum.ScaleType.Crop
BrandImage.ZIndex = 5
BrandImage.Parent = BrandMark
addCorner(BrandImage, 11)

makeLabel(Header, "Title", "AQUA CODE SNIPER", UDim2.fromOffset(180, 25), UDim2.fromOffset(60, 10), 16, COLORS.White, Enum.Font.GothamBold)
makeLabel(Header, "Subtitle", "✦  MIDNIGHT EDITION", UDim2.fromOffset(165, 13), UDim2.fromOffset(60, 33), 8, COLORS.Dim, Enum.Font.GothamMedium)

-- AUTO LISTEN CHIP --
local AutoListenBtn = Instance.new("TextButton")
AutoListenBtn.Name = "AutoListenBtn"
AutoListenBtn.Size = UDim2.fromOffset(78, 16)
AutoListenBtn.Position = UDim2.fromOffset(60, 48)
AutoListenBtn.BackgroundColor3 = _autoListen and COLORS.Green or COLORS.Control
AutoListenBtn.BackgroundTransparency = 0.25
AutoListenBtn.BorderSizePixel = 0
AutoListenBtn.AutoButtonColor = false
AutoListenBtn.Active = true
AutoListenBtn.Text = "AUTO LISTEN " .. (_autoListen and "●" or "○")
AutoListenBtn.TextSize = 8
AutoListenBtn.TextColor3 = _autoListen and COLORS.White or COLORS.Dim
AutoListenBtn.Font = Enum.Font.GothamBold
AutoListenBtn.ZIndex = 6
AutoListenBtn.Parent = Header
addCorner(AutoListenBtn, 6)
local AutoListenStroke = addStroke(AutoListenBtn, _autoListen and COLORS.Green or COLORS.Accent, 1, 0.4)

local lastAutoListenToggle = 0
local function toggleAutoListen()
    if tick() - lastAutoListenToggle < 0.15 then return end
    lastAutoListenToggle = tick()
    _autoListen = not _autoListen
    savedConfig.autoListen = _autoListen
    saveConfig()
    AutoListenBtn.Text = "AUTO LISTEN " .. (_autoListen and "●" or "○")
    AutoListenBtn.BackgroundColor3 = _autoListen and COLORS.Green or COLORS.Control
    AutoListenBtn.TextColor3 = _autoListen and COLORS.White or COLORS.Dim
    AutoListenStroke.Color = _autoListen and COLORS.Green or COLORS.Accent
    appendConsoleStatus("Auto Listen", _autoListen)
end

AutoListenBtn.Activated:Connect(toggleAutoListen)
AutoListenBtn.MouseButton1Click:Connect(toggleAutoListen)
AutoListenBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        toggleAutoListen()
    end
end)

-- TOP RIGHT TOGGLE --
local AutoWriteButton = Instance.new("TextButton")
AutoWriteButton.Name = "AutoWrite"
AutoWriteButton.Size = UDim2.fromOffset(47, 24)
AutoWriteButton.Position = UDim2.new(1, -64, 0, 18)
AutoWriteButton.BackgroundColor3 = COLORS.Accent
AutoWriteButton.BorderSizePixel = 0
AutoWriteButton.AutoButtonColor = false
AutoWriteButton.Active = true
AutoWriteButton.Text = ""
AutoWriteButton.ZIndex = 5
AutoWriteButton.Parent = Header
addCorner(AutoWriteButton, 12)

local AutoWriteStroke = addStroke(AutoWriteButton, COLORS.White, 1, 0.62)
local AutoWriteKnob = Instance.new("Frame")
AutoWriteKnob.Name = "Knob"
AutoWriteKnob.Size = UDim2.fromOffset(20, 20)
AutoWriteKnob.Position = UDim2.new(1, -22, 0.5, -10)
AutoWriteKnob.BackgroundColor3 = COLORS.Window
AutoWriteKnob.BorderSizePixel = 0
AutoWriteKnob.ZIndex = 6
AutoWriteKnob.Parent = AutoWriteButton
addCorner(AutoWriteKnob, 10)

local autoWriteEnabled = _enabled
_enabled = autoWriteEnabled
AutoWriteButton.BackgroundColor3 = autoWriteEnabled and COLORS.Accent or COLORS.Control
AutoWriteStroke.Transparency = autoWriteEnabled and 0.62 or 0.88
AutoWriteKnob.BackgroundColor3 = autoWriteEnabled and COLORS.Window or COLORS.White
AutoWriteKnob.Position = autoWriteEnabled and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10)

local lastToggleTime = 0
local function toggleAutoWrite(forceState)
    if not forceState and tick() - lastToggleTime < 0.15 then return end
    lastToggleTime = tick()
    if forceState ~= nil then autoWriteEnabled = forceState
    else autoWriteEnabled = not autoWriteEnabled end
    _enabled = autoWriteEnabled
    if not autoWriteEnabled then _capturedParts = {} end
    savedConfig.codeSniper = autoWriteEnabled
    saveConfig()
    _lastStatusMsg = nil
    AutoWriteButton.BackgroundColor3 = autoWriteEnabled and COLORS.Accent or COLORS.Control
    AutoWriteStroke.Transparency = autoWriteEnabled and 0.62 or 0.88
    AutoWriteKnob.BackgroundColor3 = autoWriteEnabled and COLORS.Window or COLORS.White
    AutoWriteKnob.Position = autoWriteEnabled and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10)

    if ConsoleOutput then
        if autoWriteEnabled then
            ConsoleOutput.Text = '<font color="' .. CONSOLE_COLORS.Amber .. '">&gt;</font> <font color="' .. CONSOLE_COLORS.Dim .. '">scanning for codes...</font>'
            for _, featureName in ipairs({"Auto submit", "Riddle solver", "Retype invalid"}) do
                if featureStates[featureName] then appendConsoleStatus(featureName, true) end
            end
        else
            ConsoleOutput.Text = '<font color="' .. CONSOLE_COLORS.Dim .. '">status:</font> <font color="' .. CONSOLE_COLORS.Red .. '">OFF</font>\n<font color="' .. CONSOLE_COLORS.Dim .. '">code sniper paused</font>'
        end
        scrollConsoleToBottom()
    end
end

AutoWriteButton.Activated:Connect(function() toggleAutoWrite() end)
AutoWriteButton.MouseButton1Click:Connect(function() toggleAutoWrite() end)
AutoWriteButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        toggleAutoWrite()
    end
end)

local HeaderAccent = Instance.new("Frame")
HeaderAccent.Name = "TitleDivider"
HeaderAccent.Size = UDim2.new(1, -34, 0, 1)
HeaderAccent.Position = UDim2.fromOffset(17, 68)
HeaderAccent.BackgroundColor3 = COLORS.Accent
HeaderAccent.BackgroundTransparency = 0.55
HeaderAccent.BorderSizePixel = 0
HeaderAccent.Parent = Header

local Settings = Instance.new("Frame")
Settings.Name = "Settings"
Settings.Size = UDim2.new(1, 0, 0, 154)
Settings.Position = UDim2.fromOffset(0, 73)
Settings.BackgroundTransparency = 1
Settings.ZIndex = 3
Settings.Parent = Window

local function makeCard(name, position, size)
    local card = Instance.new("Frame")
    card.Name = name
    card.Position = position
    card.Size = size
    card.BackgroundColor3 = COLORS.Row
    card.BackgroundTransparency = 0.18
    card.BorderSizePixel = 0
    card.Parent = Settings
    addCorner(card, 12)
    addStroke(card, COLORS.Border, 1, 0.52)
    return card
end

local function makeStateButton(parent, enabled, consoleName, onToggle)
    parent.Active = true
    featureStates[consoleName] = enabled
    local button = Instance.new("TextButton")
    button.Name = "State"
    button.Size = UDim2.fromOffset(42, 20)
    button.Position = UDim2.new(1, -50, 0.5, -10)
    button.BackgroundColor3 = enabled and COLORS.Accent or COLORS.Control
    button.BorderSizePixel = 0
    button.AutoButtonColor = false
    button.Active = true
    button.Text = enabled and "ON" or "OFF"
    button.TextSize = 9
    button.TextColor3 = enabled and COLORS.Window or COLORS.Dim
    button.Font = Enum.Font.GothamBold
    button.ZIndex = 5
    button.Parent = parent
    addCorner(button, 8)
    local outline = addStroke(button, COLORS.White, 1, enabled and 0.62 or 0.88)
    local state = enabled
    local lastSubToggle = 0

    local function toggleState()
        if tick() - lastSubToggle < 0.15 then return end
        lastSubToggle = tick()
        state = not state
        featureStates[consoleName] = state
        button.Text = state and "ON" or "OFF"
        button.BackgroundColor3 = state and COLORS.Accent or COLORS.Control
        button.TextColor3 = state and COLORS.Window or COLORS.Dim
        outline.Transparency = state and 0.62 or 0.88
        if autoWriteEnabled then appendConsoleStatus(consoleName, state) end
        if onToggle then onToggle(state) end
    end

    button.Activated:Connect(toggleState)
    button.MouseButton1Click:Connect(toggleState)
    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            toggleState()
        end
    end)
    return button
end

local AutoCard = makeCard("AutoSubmit", UDim2.fromOffset(17, 0), UDim2.fromOffset(135, 50))
makeLabel(AutoCard, "Title", "Auto submit", UDim2.new(1, -58, 1, 0), UDim2.fromOffset(12, 0), 11, COLORS.White, Enum.Font.GothamMedium)
makeStateButton(AutoCard, _autoAccept, "Auto submit", function(state)
    _autoAccept = state
    savedConfig.autoSubmit = state
    saveConfig()
end)

local CONFIG = {
    PrimaryModel = "qwen",
    BackupModel = "qwen",
    RiddleURL = "",
    RiddleToken = "",
    RaceModels = false,
    Enabled = true,
    AIRiddles = true,
}

local function httpRequest(options) return HttpService:RequestAsync(options) end

local function normalizeCode(str)
    if not str or type(str) ~= "string" then return nil end
    return str:match("^%s*(.-)%s*$"):upper()
end

local function aiPost(path, body)
    if not httpRequest or CONFIG.RiddleURL == "" or CONFIG.RiddleToken == "" then return nil end
    local ok, res = pcall(httpRequest, {
        Url = CONFIG.RiddleURL .. path, Method = "POST",
        Headers = {["Content-Type"] = "application/json", ["Authorization"] = "Bearer " .. CONFIG.RiddleToken},
        Body = HttpService:JSONEncode(body),
    })
    if not ok or type(res) ~= "table" then return nil end
    local raw = res.Body or res.body
    if type(raw) ~= "string" then return nil end
    local okd, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if okd and type(data) == "table" then return data end
    return nil
end

local function submitRiddleAnswer(answer)
    setStatus("Riddle answer: " .. answer, COLORS.White)
    flashCode(answer, COLORS.Green)
end

local solving = 0
local lastTypedSeq = 0
local solvedCount = 0

local function logFeed(message, result, answer)
    local icon = result == "solved" and "✅" or result == "skip" and "⏭️" or result == "❓"
    local line = '<font color="' .. CONSOLE_COLORS.Dim .. '">[riddle]</font> ' .. icon .. ' '
        .. '<font color="' .. CONSOLE_COLORS.Amber .. '">' .. message .. '</font>'
    if answer then line = line .. ' <font color="' .. CONSOLE_COLORS.Cyan .. '">-> ' .. answer .. '</font>' end
    if ConsoleOutput.Text == "" then ConsoleOutput.Text = line
    else ConsoleOutput.Text = ConsoleOutput.Text .. "\n\n" .. line end
    scrollConsoleToBottom()
end

local function solveMessage(message, seq, hist)
    if not _riddleSolver then return end
    solving = solving + 1
    task.spawn(function()
        local model = CONFIG.RaceModels and CONFIG.BackupModel or CONFIG.PrimaryModel
        local data = aiPost("/solve", { message = message, model = model, history = hist })
        solving = math.max(0, solving - 1)
        if not _riddleSolver then return end
        local top = (data and data.riddle == true and type(data.answers) == "table" and data.answers[1]) and normalizeCode(data.answers[1]) or nil
        if top and #top > 0 and CONFIG.Enabled and CONFIG.AIRiddles and seq >= lastTypedSeq then
            lastTypedSeq = seq
            solvedCount = solvedCount + 1
            submitRiddleAnswer(top)
            logFeed(message, "solved", top)
        elseif not top or #top == 0 then logFeed(message, "skip") end
    end)
end

local function detectRiddle(message)
    if message and message:lower():find("riddle") then
        solveMessage(message, os.time(), {})
    end
end

local AICard = makeCard("AIRiddles", UDim2.fromOffset(158, 0), UDim2.fromOffset(135, 50))
makeLabel(AICard, "Title", "Riddle solver", UDim2.new(1, -58, 1, 0), UDim2.fromOffset(12, 0), 11, COLORS.White, Enum.Font.GothamMedium)
makeStateButton(AICard, _riddleSolver, "Riddle solver", function(state)
    _riddleSolver = state
    CONFIG.Enabled = state
    savedConfig.riddleSolver = state
    saveConfig()
end)

local DelayCard = makeCard("SubmitAfter", UDim2.fromOffset(17, 57), UDim2.fromOffset(276, 43))
makeLabel(DelayCard, "Title", "Submit after msgs", UDim2.fromOffset(145, 43), UDim2.fromOffset(12, 0), 11, COLORS.White, Enum.Font.GothamMedium)
local CounterShell = Instance.new("Frame")
CounterShell.Name = "Counter"
CounterShell.Size = UDim2.fromOffset(96, 31)
CounterShell.Position = UDim2.new(1, -105, 0.5, -15)
CounterShell.BackgroundColor3 = COLORS.Window
CounterShell.BackgroundTransparency = 0.05
CounterShell.BorderSizePixel = 0
CounterShell.Parent = DelayCard
addCorner(CounterShell, 7)
addStroke(CounterShell, COLORS.White, 1, 0.86)

local Minus = Instance.new("TextButton")
Minus.Name = "Minus"
Minus.Size = UDim2.fromOffset(25, 25)
Minus.Position = UDim2.fromOffset(3, 3)
Minus.BackgroundColor3 = COLORS.Control
Minus.BorderSizePixel = 0
Minus.AutoButtonColor = false
Minus.Active = true
Minus.Text = "-"
Minus.TextSize = 16
Minus.TextColor3 = COLORS.Text
Minus.Font = Enum.Font.GothamBold
Minus.Parent = CounterShell
addCorner(Minus, 5)

local Count = makeLabel(CounterShell, "Count", tostring(_submitAfter), UDim2.fromOffset(28, 25), UDim2.fromOffset(34, 3), 17, COLORS.White, Enum.Font.GothamBold)
Count.TextXAlignment = Enum.TextXAlignment.Center

local Plus = Instance.new("TextButton")
Plus.Name = "Plus"
Plus.Size = UDim2.fromOffset(25, 25)
Plus.Position = UDim2.fromOffset(68, 3)
Plus.BackgroundColor3 = COLORS.Control
Plus.BorderSizePixel = 0
Plus.AutoButtonColor = false
Plus.Active = true
Plus.Text = "+"
Plus.TextSize = 16
Plus.TextColor3 = COLORS.Text
Plus.Font = Enum.Font.GothamBold
Plus.Parent = CounterShell
addCorner(Plus, 5)

local function decr()
    _submitAfter = math.max(1, _submitAfter - 1)
    Count.Text = tostring(_submitAfter)
    savedConfig.submitAfter = _submitAfter
    _capturedParts = {}
    saveConfig()
end
local function incr()
    _submitAfter += 1
    Count.Text = tostring(_submitAfter)
    savedConfig.submitAfter = _submitAfter
    _capturedParts = {}
    saveConfig()
end

Minus.Activated:Connect(decr)
Minus.MouseButton1Click:Connect(decr)
Plus.Activated:Connect(incr)
Plus.MouseButton1Click:Connect(incr)

local RetypeCard = makeCard("RetypeInvalid", UDim2.fromOffset(17, 103), UDim2.fromOffset(276, 38))
makeLabel(RetypeCard, "Title", "Retype invalid", UDim2.new(1, -65, 1, 0), UDim2.fromOffset(12, 0), 11, COLORS.White, Enum.Font.GothamMedium)
local RetypeState = makeStateButton(RetypeCard, _retypeInvalid, "Retype invalid", function(state)
    _retypeInvalid = state
    savedConfig.retypeInvalid = state
    saveConfig()
end)
RetypeState.Position = UDim2.new(1, -50, 0.5, -10)

Console = Instance.new("ScrollingFrame")
Console.Name = "Console"
Console.Size = UDim2.new(1, -34, 0, 127)
Console.Position = UDim2.fromOffset(17, 224)
Console.BackgroundColor3 = COLORS.Log
Console.BorderSizePixel = 0
Console.ClipsDescendants = true
Console.Active = true
Console.ScrollingEnabled = true
Console.ScrollingDirection = Enum.ScrollingDirection.Y
Console.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
Console.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
Console.CanvasSize = UDim2.new(0, 0, 0, 0)
Console.AutomaticCanvasSize = Enum.AutomaticSize.None
Console.ScrollBarThickness = 4
Console.ScrollBarImageColor3 = COLORS.Accent
Console.ZIndex = 3
Console.Parent = Window
addCorner(Console, 12)
addStroke(Console, COLORS.Border, 1, 0.48)

ConsoleOutput = Instance.new("TextLabel")
ConsoleOutput.Name = "ConsoleOutput"
ConsoleOutput.Size = UDim2.new(1, -18, 0, 115)
ConsoleOutput.AutomaticSize = Enum.AutomaticSize.Y
ConsoleOutput.Position = UDim2.fromOffset(10, 8)
ConsoleOutput.BackgroundTransparency = 1
ConsoleOutput.RichText = true
if autoWriteEnabled then
    ConsoleOutput.Text = '<font color="' .. CONSOLE_COLORS.Amber .. '">&gt;</font> <font color="' .. CONSOLE_COLORS.Dim .. '">scanning for codes...</font>'
else
    ConsoleOutput.Text = '<font color="' .. CONSOLE_COLORS.Dim .. '">status:</font> <font color="' .. CONSOLE_COLORS.Red .. '">OFF</font>\n<font color="' .. CONSOLE_COLORS.Dim .. '">code sniper paused</font>'
end
ConsoleOutput.TextSize = 12
ConsoleOutput.Font = Enum.Font.Code
ConsoleOutput.TextColor3 = COLORS.Dim
ConsoleOutput.TextXAlignment = Enum.TextXAlignment.Left
ConsoleOutput.TextYAlignment = Enum.TextYAlignment.Top
ConsoleOutput.TextWrapped = true
ConsoleOutput.ZIndex = 4
ConsoleOutput.Parent = Console

local CONSOLE_BOTTOM_PADDING = 30
updateConsoleCanvas = function()
    if not Console or not ConsoleOutput then return end
    local contentHeight = ConsoleOutput.Position.Y.Offset + ConsoleOutput.AbsoluteSize.Y + CONSOLE_BOTTOM_PADDING
    Console.CanvasSize = UDim2.new(0, 0, 0, contentHeight)
end
ConsoleOutput:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateConsoleCanvas)
task.defer(updateConsoleCanvas)

-- WINDOW DRAGGING --
do
    local dragging = false
    local activeDragInput, dragStart, startPosition
    local dragMoved = false
    local DRAG_THRESHOLD = UserInputService.TouchEnabled and 10 or 3

    local function isOverHeaderControl(position)
        local btnPos = AutoWriteButton.AbsolutePosition
        local btnSize = AutoWriteButton.AbsoluteSize
        local listenPos = AutoListenBtn.AbsolutePosition
        local listenSize = AutoListenBtn.AbsoluteSize
        local overToggle = position.X >= (btnPos.X - 10) and position.X <= (btnPos.X + btnSize.X + 10)
            and position.Y >= (btnPos.Y - 10) and position.Y <= (btnPos.Y + btnSize.Y + 10)
        local overListen = position.X >= (listenPos.X - 10) and position.X <= (listenPos.X + listenSize.X + 10)
            and position.Y >= (listenPos.Y - 10) and position.Y <= (listenPos.Y + listenSize.Y + 10)
        return overToggle or overListen
    end

    local function stopDragging(input)
        if input ~= activeDragInput then return end
        dragging = false; activeDragInput = nil; dragStart = nil; startPosition = nil
    end

    Header.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if dragging or isOverHeaderControl(input.Position) then return end
        dragging = true; activeDragInput = input
        dragStart = Vector2.new(input.Position.X, input.Position.Y)
        startPosition = Window.Position; dragMoved = false
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
                stopDragging(input)
            end
        end)
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not dragging or not activeDragInput then return end
        local isTrackedTouch = activeDragInput.UserInputType == Enum.UserInputType.Touch and input == activeDragInput
        local isTrackedMouse = activeDragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement
        if not isTrackedTouch and not isTrackedMouse then return end
        local current = Vector2.new(input.Position.X, input.Position.Y)
        local delta = current - dragStart
        if not dragMoved then
            if delta.Magnitude < DRAG_THRESHOLD then return end
            dragMoved = true
        end
        Window.Position = UDim2.new(
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
        )
    end)
end

local function col3ToRich(col)
    if col == COLORS.Green then return CONSOLE_COLORS.Green end
    if col == COLORS.Red then return CONSOLE_COLORS.Red end
    if col == COLORS.Text then return CONSOLE_COLORS.Amber end
    if col == COLORS.White then return CONSOLE_COLORS.Cyan end
    if col == COLORS.Dim then return CONSOLE_COLORS.Dim end
    return string.format("rgb(%d,%d,%d)", math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5))
end

function setStatus(msg, col)
    if not ConsoleOutput or not _enabled then return end
    if msg == _lastStatusMsg then return end
    _lastStatusMsg = msg
    col = col or COLORS.Dim
    local line = '<font color="' .. col3ToRich(col) .. '">' .. tostring(msg) .. "</font>"
    if ConsoleOutput.Text == "" then ConsoleOutput.Text = line
    else ConsoleOutput.Text = ConsoleOutput.Text .. "\n\n" .. line end
    scrollConsoleToBottom()
end

function flashCode(code, col)
    if not code or code == "" or code == "—" then return end
    setStatus("[code] -> " .. tostring(code), col or COLORS.White)
end

clearAquaCapture = function() _capturedParts = {} end

UserInputService.TextBoxFocused:Connect(function(box)
    if box:IsDescendantOf(GUI) then return end
    if box ~= aquaCodeBox() then return end
    _focused = box; _lastBox = box
    if box.Text ~= "" then _lastNonBlankBoxText = box.Text end
    if _enabled then setStatus("Ready", COLORS.Green) end
end)

UserInputService.TextBoxFocusReleased:Connect(function(box)
    if box:IsDescendantOf(GUI) then return end
    local codeBox = aquaCodeBox()
    if box ~= codeBox and box ~= _lastBox then return end
    if _retypeInvalid and rememberPendingSubmission and (box == codeBox or box == _lastBox) then
        local submittedText = box.Text ~= "" and box.Text or _lastNonBlankBoxText
        rememberPendingSubmission(box, submittedText, false)
    end
    if _focused == box then
        _focused = nil
        if _enabled then
            setStatus((_lastBox and _lastBox.Parent) and "Ready" or "Click code box first", (_lastBox and _lastBox.Parent) and COLORS.Green or COLORS.Dim)
        end
    end
end)

clearPendingSubmission = function()
    _pendingRejectedToken += 1
    _pendingRejectedText = nil
    _pendingRejectedBox = nil
    _pendingRejectedUntil = 0
end

rememberPendingSubmission = function(box, text, replaceExisting)
    if not _retypeInvalid or not text or text == "" then return end
    if not replaceExisting and _pendingRejectedText and os.clock() <= _pendingRejectedUntil then return end
    _pendingRejectedToken += 1
    local token = _pendingRejectedToken
    _pendingRejectedText = text
    _pendingRejectedBox = box
    _pendingRejectedUntil = os.clock() + 8
    task.delay(8, function()
        if token == _pendingRejectedToken then clearPendingSubmission() end
    end)
end

local function restoreRejectedText(box, previousText)
    if not _retypeInvalid or not previousText or previousText == "" then return false end
    RunService.Heartbeat:Wait()
    local repasteBox = aquaCodeBox() or box
    if not repasteBox or not isVisibleChain(repasteBox) then return false end
    local restored = pcall(function() repasteBox.Text = previousText end)
    if restored then _lastBox = repasteBox end
    return restored
end

handleRedemptionFeedback = function(text, feedbackObject)
    if not _retypeInvalid or not _pendingRejectedText then return end
    if os.clock() > _pendingRejectedUntil then clearPendingSubmission(); return end
    if feedbackObject and feedbackObject:IsDescendantOf(GUI) then return end
    local lower = tostring(text or ""):lower()
    local rejected = lower:find("invalid code", 1, true)
        or lower:find("code is invalid", 1, true)
        or lower:find("expired", 1, true)
        or lower:find("already redeemed", 1, true)
        or lower:find("already used", 1, true)
        or lower:find("doesn't exist", 1, true)
        or lower:find("does not exist", 1, true)
        or lower:find("not found", 1, true)
        or lower:find("rejected", 1, true)
    if not rejected then return end
    local previousText = _pendingRejectedText
    local previousBox = _pendingRejectedBox
    local restored = restoreRejectedText(previousBox, previousText)
    clearPendingSubmission()
    if restored then
        setStatus("Invalid - repasted: " .. previousText, COLORS.Text)
        flashCode(previousText, COLORS.Red)
    end
end

-- CAPTURA ACUMULATIVA --
function appendToBox(text)
    if not text or text == "" then return end
    local lowerText = text:lower()
    local ignoredPrefixes = {"code", "is", "code is", "codeis", "code es", "code:", "codigo", "código", "codigo:", "código:"}
    for _, ig in ipairs(ignoredPrefixes) do
        if lowerText == ig then setStatus("Ignored: '" .. text .. "'", COLORS.Dim); return end
    end

    _capturedParts[#_capturedParts + 1] = text
    local combinedCode = table.concat(_capturedParts)
    local capturedCount = #_capturedParts

    local box = aquaCodeBox()
    if box then
        _lastBox = box
        local boxWasFocused = UserInputService:GetFocusedTextBox() == box
        pcall(function() box.Text = combinedCode end)
        task.wait(0.05)
        if boxWasFocused then
            pcall(function()
                local caretEnd = #combinedCode + 1
                box.CursorPosition = caretEnd
                box.SelectionStart = caretEnd
            end)
        end
    else
        setStatus("Captured; opening & searching UI...", COLORS.Text)
    end

    setStatus("Pasted " .. tostring(capturedCount) .. " parts -> " .. combinedCode, COLORS.Green)
    flashCode(combinedCode, COLORS.Green)

    if _autoAccept then
        _lastCodeStatus = "trying"
        local ok, statusMsg = typeAndSubmitCode(combinedCode)
        if ok then
            setStatus("Attempt: " .. combinedCode, COLORS.Green)
            _lastCodeStatus = "tried"
        else
            setStatus("Attempt failed: " .. tostring(statusMsg), COLORS.Red)
            _lastCodeStatus = "failed"
        end
    end
end

local function watchRedemptionFeedbackObject(obj)
    if not (obj:IsA("TextLabel") or obj:IsA("TextButton")) then return end
    handleRedemptionFeedback(obj.Text or "", obj)
    obj:GetPropertyChangedSignal("Text"):Connect(function()
        handleRedemptionFeedback(obj.Text or "", obj)
    end)
end

for _, obj in ipairs(playerGui:GetDescendants()) do watchRedemptionFeedbackObject(obj) end
playerGui.DescendantAdded:Connect(function(obj)
    task.wait(0.04)
    watchRedemptionFeedbackObject(obj)
end)

-- ANNOUNCEMENT LISTENER --
local function resolveNotifyRemote()
    if _G.PhiNotifyRemote then return _G.PhiNotifyRemote end
    local Net = ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Net")
    local getinfo = debug and (debug.getinfo or debug.info)
    if getgc and getinfo and getconnections then
        for _, d in ipairs(Net:GetDescendants()) do
            if d:IsA("RemoteEvent") then
                local ok, cs = pcall(getconnections, d.OnClientEvent)
                if ok then
                    for _, c in ipairs(cs) do
                        local f, fn = pcall(function() return c.Function end)
                        if f and type(fn) == "function" then
                            local i, info = pcall(getinfo, fn)
                            if i and tostring(info.short_src or info.source or ""):find("NotificationController", 1, true) then
                                return d
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function aquaStripRich(text)
    if type(text) ~= "string" then return tostring(text) end
    return (text:gsub("<[^>]->", ""))
end

local function aquaTokenize(text)
    local words = {}
    for word in text:gmatch("[%w_]+") do words[#words + 1] = word end
    return words
end

local AUTO_LISTEN_PATTERNS = {
    "code is", "code es", "code:", "código:", "codigo:",
    "new code", "nuevo codigo", "nuevo código", "free code",
    "codigo nuevo", "código nuevo", "type this", "escribe esto",
    "the code", "el codigo", "el código",
}

local function isAutoListenTrigger(text)
    local lower = text:lower()
    for _, pat in ipairs(AUTO_LISTEN_PATTERNS) do
        if lower:find(pat, 1, true) then return true, pat end
    end
    return false
end

local IGNORE_PATTERNS = {
    "steal", "stole", "stolen", "stealing",
    "gift", "gifted", "gifting",
    "trade", "traded", "trading", "trade request",
    "friend", "friend request", "add friend",
    "join", "joined", "left", "leaving",
    "welcome", "welcome to", "thanks for playing",
    "server", "server shutdown", "restart",
    "vote", "voting", "poll",
    "report", "reported", "reporting",
    "banned", "kicked", "kick",
    "warning", "warn",
    "mute", "muted", "unmute",
    "cooldown", "wait", "please wait",
    "loading", "loaded",
    "saved", "saving",
    "wifi", "lag", "ping",
    "update", "updating",
}

local function isIgnoredAnnouncement(text)
    local lower = text:lower()
    for _, pat in ipairs(IGNORE_PATTERNS) do
        if lower:find(pat, 1, true) then return true, pat end
    end
    return false
end

local aquaCollectBuffer = {}

local function onAquaAnnouncement(...)
    local text = aquaStripRich(tostring((...) or ""))
    text = text:match("^%s*(.-)%s*$") or ""
    if text == "" then return end

    local lower = text:lower()

    if _autoListen and not _enabled then
        local isTrigger = isAutoListenTrigger(text)
        if isTrigger then
            toggleAutoWrite(true)
            setStatus("Auto Listen: activado por '" .. text .. "'", COLORS.Green)
        end
    end

    local ignored = isIgnoredAnnouncement(text)
    if ignored then return end

    if lower == "code" or lower == "is" or lower == "codeis"
       or lower == "code is" or lower == "code es"
       or lower == "code:" or lower == "codigo"
       or lower == "código" or lower == "codigo:" or lower == "código:" then
        return
    end

    local tokens = aquaTokenize(text)
    if #tokens == 0 then return end

    local captured
    if #tokens == 1 then
        captured = tokens[1]
    else
        if #tokens >= AQUA_WORD_COUNT then
            local parts = {}
            for i = 1, AQUA_WORD_COUNT do parts[i] = tokens[i] end
            captured = table.concat(parts)
        else
            for _, w in ipairs(tokens) do aquaCollectBuffer[#aquaCollectBuffer + 1] = w end
            if #aquaCollectBuffer >= AQUA_WORD_COUNT then
                local parts = {}
                for i = 1, AQUA_WORD_COUNT do parts[i] = aquaCollectBuffer[i] end
                captured = table.concat(parts)
                aquaCollectBuffer = {}
            else return end
        end
    end

    if not captured or captured == "" then return end
    if _seen[captured] then return end
    _seen[captured] = true
    task.delay(1.25, function() _seen[captured] = nil end)
    appendToBox(captured)
    if _riddleSolver then detectRiddle(captured) end
end

if getgenv then
    getgenv().AquaFireAnnounce = function(text)
        if not _enabled and _autoListen then
            local isTrig = isAutoListenTrigger(text)
            if isTrig then toggleAutoWrite(true) end
        end
        pcall(onAquaAnnouncement, text)
    end
end

local aquaNotifyRemote = resolveNotifyRemote()
local aquaListenConnection
if aquaNotifyRemote then
    if getgenv then
        local previous = getgenv().AquaCodeSniperNotifyConnection
        if previous then pcall(function() previous:Disconnect() end) end
    end
    aquaListenConnection = aquaNotifyRemote.OnClientEvent:Connect(function(...)
        if not _enabled and _autoListen then
            local text = aquaStripRich(tostring((...) or ""))
            local isTrig = isAutoListenTrigger(text)
            if isTrig then toggleAutoWrite(true) end
        end
        if not _enabled then return end
        pcall(onAquaAnnouncement, ...)
    end)
    if getgenv then getgenv().AquaCodeSniperNotifyConnection = aquaListenConnection end
end

if getgenv then
    getgenv().StopAura = function()
        if aquaListenConnection then
            pcall(function() aquaListenConnection:Disconnect() end)
            aquaListenConnection = nil
        end
        if getgenv().AquaCodeSniperNotifyConnection then
            pcall(function() getgenv().AquaCodeSniperNotifyConnection:Disconnect() end)
            getgenv().AquaCodeSniperNotifyConnection = nil
        end
        if GUI then GUI:Destroy() end
        for _, name in ipairs({"FakeAnnounceLocal", "MiniCaptureUI", "TestAnnounceUI"}) do
            local g = game.CoreGui:FindFirstChild(name)
            if g then g:Destroy() end
        end
    end
end

-- CLOSE/OPEN + ANUNCIO FALSO + MINI GUI + TEST GUI --
do
    local CloseBtn = Instance.new("TextButton")
    CloseBtn.Name = "CloseHubBtn"
    CloseBtn.Size = UDim2.fromOffset(24, 24)
    CloseBtn.Position = UDim2.new(1, -30, 0, 18)
    CloseBtn.BackgroundColor3 = COLORS.Control
    CloseBtn.BorderSizePixel = 0
    CloseBtn.AutoButtonColor = false
    CloseBtn.Active = true
    CloseBtn.Text = "✕"
    CloseBtn.TextSize = 13
    CloseBtn.TextColor3 = COLORS.White
    CloseBtn.Font = Enum.Font.GothamBold
    CloseBtn.ZIndex = 30
    CloseBtn.Parent = Window
    addCorner(CloseBtn, 8)
    addStroke(CloseBtn, COLORS.Accent, 1, 0.4)

    local OpenBtn = Instance.new("TextButton")
    OpenBtn.Name = "OpenHubBtn"
    OpenBtn.Size = UDim2.fromOffset(44, 44)
    OpenBtn.AnchorPoint = Vector2.new(1, 0)
    OpenBtn.Position = UDim2.new(1, -8, 0, 8)
    OpenBtn.BackgroundColor3 = COLORS.Accent
    OpenBtn.BorderSizePixel = 0
    OpenBtn.AutoButtonColor = false
    OpenBtn.Active = true
    OpenBtn.Text = "✦"
    OpenBtn.TextSize = 22
    OpenBtn.TextColor3 = COLORS.White
    OpenBtn.Font = Enum.Font.GothamBold
    OpenBtn.Visible = false
    OpenBtn.ZIndex = 50
    OpenBtn.Parent = GUI
    addCorner(OpenBtn, 12)
    addStroke(OpenBtn, COLORS.White, 1, 0.4)

    local function setHubOpen(open)
        Window.Visible = open
        OpenBtn.Visible = not open
    end

    local lastClose, lastOpen = 0, 0
    local function closeHub()
        if tick() - lastClose < 0.15 then return end
        lastClose = tick()
        setHubOpen(false)
    end
    local function openHub()
        if tick() - lastOpen < 0.15 then return end
        lastOpen = tick()
        setHubOpen(true)
    end

    CloseBtn.Activated:Connect(closeHub)
    CloseBtn.MouseButton1Click:Connect(closeHub)
    CloseBtn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch
        or i.UserInputType == Enum.UserInputType.MouseButton1 then closeHub() end
    end)

    OpenBtn.Activated:Connect(openHub)
    OpenBtn.MouseButton1Click:Connect(openHub)
    OpenBtn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch
        or i.UserInputType == Enum.UserInputType.MouseButton1 then openHub() end
    end)

    do
        local dragging, dragInput, dragStart, startPos
        OpenBtn.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
            dragging = true; dragInput = input
            dragStart = input.Position; startPos = OpenBtn.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end)
        UserInputService.InputChanged:Connect(function(input)
            if not dragging or input ~= dragInput then return end
            local delta = input.Position - dragStart
            OpenBtn.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end)
    end

    local FakeGui = Instance.new("ScreenGui")
    FakeGui.Name = "FakeAnnounceLocal"
    FakeGui.ResetOnSpawn = false
    FakeGui.IgnoreGuiInset = true
    FakeGui.DisplayOrder = 998
    if not pcall(function() FakeGui.Parent = game.CoreGui end) then FakeGui.Parent = playerGui end

    local Frame = Instance.new("Frame")
    Frame.Name = "AnnounceFrame"
    Frame.Size = UDim2.fromOffset(320, 70)
    Frame.AnchorPoint = Vector2.new(0.5, 0)
    Frame.Position = UDim2.new(0.5, 0, 0, -90)
    Frame.BackgroundColor3 = COLORS.Window
    Frame.BackgroundTransparency = 0.08
    Frame.BorderSizePixel = 0
    Frame.Parent = FakeGui
    addCorner(Frame, 12)
    addStroke(Frame, COLORS.Accent, 1.2, 0.4)

    local Av = Instance.new("ImageLabel")
    Av.Name = "Avatar"
    Av.Size = UDim2.fromOffset(54, 54)
    Av.Position = UDim2.fromOffset(8, 8)
    Av.BackgroundColor3 = COLORS.Control
    Av.BorderSizePixel = 0
    if AQUA_AVATAR_IMAGE and AQUA_AVATAR_IMAGE ~= "" then Av.Image = AQUA_AVATAR_IMAGE
    else Av.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", player.UserId) end
    Av.ScaleType = Enum.ScaleType.Crop
    Av.Parent = Frame
    addCorner(Av, 10)
    addStroke(Av, COLORS.Accent, 1, 0.3)

    local Hdr = Instance.new("TextLabel")
    Hdr.Size = UDim2.new(1, -70, 0, 18)
    Hdr.Position = UDim2.fromOffset(70, 8)
    Hdr.BackgroundTransparency = 1
    Hdr.Text = "📢 ANUNCIO"
    Hdr.TextSize = 11
    Hdr.TextColor3 = COLORS.Accent
    Hdr.Font = Enum.Font.GothamBold
    Hdr.TextXAlignment = Enum.TextXAlignment.Left
    Hdr.Parent = Frame

    local Body = Instance.new("TextLabel")
    Body.Size = UDim2.new(1, -70, 0, 34)
    Body.Position = UDim2.fromOffset(70, 26)
    Body.BackgroundTransparency = 1
    Body.Text = ""
    Body.TextSize = 14
    Body.TextColor3 = COLORS.White
    Body.Font = Enum.Font.GothamMedium
    Body.TextXAlignment = Enum.TextXAlignment.Left
    Body.TextYAlignment = Enum.TextYAlignment.Top
    Body.TextWrapped = true
    Body.Parent = Frame

    local function showBanner(text)
        Body.Text = text
        Frame.Position = UDim2.new(0.5, 0, 0, -90)
        task.spawn(function()
            for t = 0, 1, 0.1 do
                Frame.Position = UDim2.new(0.5, 0, 0, -90 + 104 * t)
                task.wait(0.02)
            end
            task.wait(3)
            for t = 1, 0, -0.1 do
                Frame.Position = UDim2.new(0.5, 0, 0, -90 + 104 * t)
                task.wait(0.02)
            end
        end)
    end

    local FAKE_WORDS = {"W", "TWE", "ABC", "XYZ", "QWE", "CODE", "FREE", "NEW"}

    local function fireFake(textOverride)
        local text = textOverride or FAKE_WORDS[math.random(1, #FAKE_WORDS)]
        showBanner(text)
        if getgenv and getgenv().AquaFireAnnounce then
            task.spawn(function() pcall(getgenv().AquaFireAnnounce, text) end)
        end
    end

    if getgenv then getgenv().AquaFireFakeAnnouncement = fireFake end

    UserInputService.InputBegan:Connect(function(input, gp)
        if gp then return end
        if input.KeyCode == Enum.KeyCode.F8 then fireFake() end
    end)

    local MiniGui = Instance.new("ScreenGui")
    MiniGui.Name = "MiniCaptureUI"
    MiniGui.ResetOnSpawn = false
    MiniGui.IgnoreGuiInset = true
    MiniGui.DisplayOrder = 1000
    if not pcall(function() MiniGui.Parent = game.CoreGui end) then MiniGui.Parent = playerGui end

    local MiniPanel = Instance.new("Frame")
    MiniPanel.Name = "MiniPanel"
    MiniPanel.Size = UDim2.fromOffset(200, 96)
    MiniPanel.Position = UDim2.new(0, 20, 0, 20)
    MiniPanel.BackgroundColor3 = COLORS.Window
    MiniPanel.BackgroundTransparency = 0.08
    MiniPanel.BorderSizePixel = 0
    MiniPanel.Active = true
    MiniPanel.Parent = MiniGui
    addCorner(MiniPanel, 12)
    addStroke(MiniPanel, COLORS.Accent, 1.2, 0.4)

    local MiniDrag = Instance.new("Frame")
    MiniDrag.Name = "DragBar"
    MiniDrag.Size = UDim2.new(1, 0, 0, 22)
    MiniDrag.Position = UDim2.fromOffset(0, 0)
    MiniDrag.BackgroundColor3 = COLORS.Row
    MiniDrag.BackgroundTransparency = 0.35
    MiniDrag.BorderSizePixel = 0
    MiniDrag.Active = true
    MiniDrag.Parent = MiniPanel
    addCorner(MiniDrag, 12)

    local MiniTitle = makeLabel(MiniDrag, "Title", "● CAPTURE", UDim2.new(1, -10, 1, 0), UDim2.fromOffset(8, 0), 10, COLORS.Accent, Enum.Font.GothamBold)
    MiniTitle.TextXAlignment = Enum.TextXAlignment.Left

    local MiniCaptureLabel = Instance.new("TextLabel")
    MiniCaptureLabel.Name = "Captured"
    MiniCaptureLabel.Size = UDim2.new(1, -16, 0, 22)
    MiniCaptureLabel.Position = UDim2.fromOffset(8, 24)
    MiniCaptureLabel.BackgroundTransparency = 1
    MiniCaptureLabel.Text = "—"
    MiniCaptureLabel.TextSize = 14
    MiniCaptureLabel.TextColor3 = COLORS.White
    MiniCaptureLabel.Font = Enum.Font.Code
    MiniCaptureLabel.TextXAlignment = Enum.TextXAlignment.Left
    MiniCaptureLabel.TextYAlignment = Enum.TextYAlignment.Center
    MiniCaptureLabel.Parent = MiniPanel

    local MiniCounter = Instance.new("TextLabel")
    MiniCounter.Name = "Counter"
    MiniCounter.Size = UDim2.new(1, -16, 0, 16)
    MiniCounter.Position = UDim2.fromOffset(8, 47)
    MiniCounter.BackgroundTransparency = 1
    MiniCounter.Text = "0 parts"
    MiniCounter.TextSize = 11
    MiniCounter.TextColor3 = COLORS.Dim
    MiniCounter.Font = Enum.Font.GothamMedium
    MiniCounter.TextXAlignment = Enum.TextXAlignment.Left
    MiniCounter.Parent = MiniPanel

    local ResetBtn = Instance.new("TextButton")
    ResetBtn.Name = "Reset"
    ResetBtn.Size = UDim2.fromOffset(55, 18)
    ResetBtn.Position = UDim2.new(1, -63, 1, -22)
    ResetBtn.BackgroundColor3 = COLORS.Control
    ResetBtn.BorderSizePixel = 0
    ResetBtn.AutoButtonColor = false
    ResetBtn.Text = "RESET"
    ResetBtn.TextSize = 9
    ResetBtn.TextColor3 = COLORS.Text
    ResetBtn.Font = Enum.Font.GothamBold
    ResetBtn.Parent = MiniPanel
    addCorner(ResetBtn, 5)
    addStroke(ResetBtn, COLORS.Accent, 1, 0.6)

    local function updateMiniDisplay()
        local combined = table.concat(_capturedParts)
        MiniCaptureLabel.Text = combined ~= "" and combined or "—"
        MiniCounter.Text = tostring(#_capturedParts) .. " parts | " .. _lastCodeStatus
    end

    ResetBtn.MouseButton1Click:Connect(function()
        _capturedParts = {}
        _lastCodeStatus = "idle"
        updateMiniDisplay()
    end)

    local oldAppendToBox = appendToBox
    appendToBox = function(text)
        oldAppendToBox(text)
        updateMiniDisplay()
    end

    updateMiniDisplay()

    do
        local dragging, dragInput, dragStart, startPos
        MiniDrag.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
            dragging = true; dragInput = input
            dragStart = input.Position; startPos = MiniPanel.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end)
        UserInputService.InputChanged:Connect(function(input)
            if not dragging or input ~= dragInput then return end
            local delta = input.Position - dragStart
            MiniPanel.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end)
    end

    local TestGui = Instance.new("ScreenGui")
    TestGui.Name = "TestAnnounceUI"
    TestGui.ResetOnSpawn = false
    TestGui.IgnoreGuiInset = true
    TestGui.DisplayOrder = 1001
    if not pcall(function() TestGui.Parent = game.CoreGui end) then TestGui.Parent = playerGui end

    local TestPanel = Instance.new("Frame")
    TestPanel.Name = "TestPanel"
    TestPanel.Size = UDim2.fromOffset(230, 130)
    TestPanel.Position = UDim2.new(0, 240, 0, 20)
    TestPanel.BackgroundColor3 = COLORS.Window
    TestPanel.BackgroundTransparency = 0.08
    TestPanel.BorderSizePixel = 0
    TestPanel.Active = true
    TestPanel.Parent = TestGui
    addCorner(TestPanel, 12)
    addStroke(TestPanel, COLORS.Green, 1.2, 0.4)

    local TestDrag = Instance.new("Frame")
    TestDrag.Name = "DragBar"
    TestDrag.Size = UDim2.new(1, 0, 0, 22)
    TestDrag.Position = UDim2.fromOffset(0, 0)
    TestDrag.BackgroundColor3 = COLORS.Row
    TestDrag.BackgroundTransparency = 0.35
    TestDrag.BorderSizePixel = 0
    TestDrag.Active = true
    TestDrag.Parent = TestPanel
    addCorner(TestDrag, 12)

    local TestTitle = makeLabel(TestDrag, "Title", "● TEST ANNOUNCE", UDim2.new(1, -10, 1, 0), UDim2.fromOffset(8, 0), 10, COLORS.Green, Enum.Font.GothamBold)
    TestTitle.TextXAlignment = Enum.TextXAlignment.Left

    local TestInput = Instance.new("TextBox")
    TestInput.Name = "Input"
    TestInput.Size = UDim2.new(1, -16, 0, 26)
    TestInput.Position = UDim2.fromOffset(8, 28)
    TestInput.BackgroundColor3 = COLORS.Log
    TestInput.BorderSizePixel = 0
    TestInput.Text = ""
    TestInput.PlaceholderText = "Escribe el anuncio (ej: code is, W, TWE)"
    TestInput.PlaceholderColor3 = COLORS.Dim
    TestInput.TextColor3 = COLORS.White
    TestInput.TextSize = 11
    TestInput.Font = Enum.Font.Code
    TestInput.ClearTextOnFocus = false
    TestInput.TextXAlignment = Enum.TextXAlignment.Left
    TestInput.Parent = TestPanel
    addCorner(TestInput, 6)
    addStroke(TestInput, COLORS.Border, 1, 0.5)

    local QuickCodeIs = Instance.new("TextButton")
    QuickCodeIs.Size = UDim2.fromOffset(60, 20)
    QuickCodeIs.Position = UDim2.fromOffset(8, 60)
    QuickCodeIs.BackgroundColor3 = COLORS.Control
    QuickCodeIs.BorderSizePixel = 0
    QuickCodeIs.AutoButtonColor = false
    QuickCodeIs.Text = "code is"
    QuickCodeIs.TextSize = 9
    QuickCodeIs.TextColor3 = COLORS.Text
    QuickCodeIs.Font = Enum.Font.GothamBold
    QuickCodeIs.Parent = TestPanel
    addCorner(QuickCodeIs, 5)
    addStroke(QuickCodeIs, COLORS.Accent, 1, 0.6)

    local QuickRand = Instance.new("TextButton")
    QuickRand.Size = UDim2.fromOffset(60, 20)
    QuickRand.Position = UDim2.fromOffset(72, 60)
    QuickRand.BackgroundColor3 = COLORS.Control
    QuickRand.BorderSizePixel = 0
    QuickRand.AutoButtonColor = false
    QuickRand.Text = "random"
    QuickRand.TextSize = 9
    QuickRand.TextColor3 = COLORS.Text
    QuickRand.Font = Enum.Font.GothamBold
    QuickRand.Parent = TestPanel
    addCorner(QuickRand, 5)
    addStroke(QuickRand, COLORS.Accent, 1, 0.6)

    local QuickClear = Instance.new("TextButton")
    QuickClear.Size = UDim2.fromOffset(50, 20)
    QuickClear.Position = UDim2.fromOffset(136, 60)
    QuickClear.BackgroundColor3 = COLORS.Control
    QuickClear.BorderSizePixel = 0
    QuickClear.AutoButtonColor = false
    QuickClear.Text = "clear"
    QuickClear.TextSize = 9
    QuickClear.TextColor3 = COLORS.Text
    QuickClear.Font = Enum.Font.GothamBold
    QuickClear.Parent = TestPanel
    addCorner(QuickClear, 5)
    addStroke(QuickClear, COLORS.Accent, 1, 0.6)

    local SendBtn = Instance.new("TextButton")
    SendBtn.Size = UDim2.new(1, -16, 0, 30)
    SendBtn.Position = UDim2.fromOffset(8, 86)
    SendBtn.BackgroundColor3 = COLORS.Green
    SendBtn.BorderSizePixel = 0
    SendBtn.AutoButtonColor = false
    SendBtn.Text = "📢 ENVIAR ANUNCIO"
    SendBtn.TextSize = 11
    SendBtn.TextColor3 = COLORS.White
    SendBtn.Font = Enum.Font.GothamBold
    SendBtn.Parent = TestPanel
    addCorner(SendBtn, 6)
    addStroke(SendBtn, COLORS.White, 1, 0.6)

    QuickCodeIs.MouseButton1Click:Connect(function() TestInput.Text = "code is" end)
    QuickRand.MouseButton1Click:Connect(function() TestInput.Text = FAKE_WORDS[math.random(1, #FAKE_WORDS)] end)
    QuickClear.MouseButton1Click:Connect(function() TestInput.Text = "" end)

    local function sendTest()
        local text = TestInput.Text
        if text == "" then TestInput.Text = "Escribe algo primero"; return end
        fireFake(text)
    end

    SendBtn.MouseButton1Click:Connect(sendTest)
    TestInput.FocusLost:Connect(function(enterPressed)
        if enterPressed then sendTest() end
    end)

    do
        local dragging, dragInput, dragStart, startPos
        TestDrag.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
            dragging = true; dragInput = input
            dragStart = input.Position; startPos = TestPanel.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end)
        UserInputService.InputChanged:Connect(function(input)
            if not dragging or input ~= dragInput then return end
            local delta = input.Position - dragStart
            TestPanel.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end)
    end
end

print("[AQUA CODE SNIPER] Usuario autorizado: " .. player.Name)
print("[AQUA CODE SNIPER] READY")