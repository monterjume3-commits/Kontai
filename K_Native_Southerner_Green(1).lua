-- MoyXHub | Prism UI Base
-- Reusable interface only.
-- Prism UI library is embedded below (no remote download).
local env=getgenv()

-- ===== BEGIN EMBEDDED PRISM UI LIBRARY =====
local function loadPrism(): any
-- ==============================================================================
-- 2K PRISM // Shattered Prism Glass UI System for Roblox (Luau)
-- ==============================================================================

local genv = (getgenv and getgenv()) or _G
if genv.__TwoKPrism then
    pcall(function()
        genv.__TwoKPrism:Destroy()
    end)
    genv.__TwoKPrism = nil
end

local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local StatsService = game:GetService("Stats")
local HttpService = game:GetService("HttpService")
local guiInset = game:GetService("GuiService"):GetGuiInset()

local localPlayer = Players.LocalPlayer
-- Phones/tablets: bigger window, taller rows and larger buttons so everything is tappable
local IS_TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local PlayerGui = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")

pcall(function()
    for _, child in ipairs(CoreGui:GetChildren()) do
        if child.Name == "TwoKPrism" and child:IsA("ScreenGui") then
            child:Destroy()
        end
    end
end)

if PlayerGui then
    pcall(function()
        for _, child in ipairs(PlayerGui:GetChildren()) do
            if child.Name == "TwoKPrism" and child:IsA("ScreenGui") then
                child:Destroy()
            end
        end
    end)
end

pcall(function()
    local oldBlur = Lighting:FindFirstChild("TwoKPrismFrost")
    if oldBlur then
        oldBlur:Destroy()
    end
end)

-- ------------------------------------------------------------------------------
-- Maid Utility
-- ------------------------------------------------------------------------------
local Maid = {}
Maid.__index = Maid

function Maid.new()
    return setmetatable({ _tasks = {} }, Maid)
end

function Maid:GiveTask(taskItem)
    table.insert(self._tasks, taskItem)
    return taskItem
end

function Maid:DoCleaning()
    for i = #self._tasks, 1, -1 do
        local taskItem = self._tasks[i]
        self._tasks[i] = nil
        if typeof(taskItem) == "RBXScriptConnection" then
            taskItem:Disconnect()
        elseif typeof(taskItem) == "Instance" then
            taskItem:Destroy()
        elseif typeof(taskItem) == "function" then
            pcall(taskItem)
        elseif typeof(taskItem) == "thread" then
            pcall(task.cancel, taskItem)
        elseif typeof(taskItem) == "table" and type(taskItem.Destroy) == "function" then
            pcall(function()
                taskItem:Destroy()
            end)
        end
    end
end

function Maid:Destroy()
    self:DoCleaning()
end

local mainMaid = Maid.new()

-- ------------------------------------------------------------------------------
-- Parent Selection & ScreenGui Initialization
-- ------------------------------------------------------------------------------
local targetParent = nil
local canCoreGui = pcall(function()
    local testProbe = Instance.new("Folder")
    testProbe.Parent = CoreGui
    testProbe:Destroy()
    targetParent = CoreGui
end)

if not canCoreGui or not targetParent then
    targetParent = PlayerGui
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TwoKPrism"
screenGui.IgnoreGuiInset = true
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 9999
screenGui.Parent = targetParent
mainMaid:GiveTask(screenGui)

local camera = workspace.CurrentCamera

local blurEffect = Instance.new("BlurEffect")
blurEffect.Name = "TwoKPrismFrost"
blurEffect.Size = 0
blurEffect.Parent = Lighting
mainMaid:GiveTask(blurEffect)

-- ------------------------------------------------------------------------------
-- Themes and Palette Configuration
-- ------------------------------------------------------------------------------
local SAVE_FOLDER = "2KPrism"
local SAVE_PATH = SAVE_FOLDER .. "/settings.json"

local saved = {}
pcall(function()
    if isfile and isfile(SAVE_PATH) then
        saved = HttpService:JSONDecode(readfile(SAVE_PATH))
    end
end)

local CONFIG = {
    Title = "K",
    Sub = "",
    Theme = "Green",
    ToggleKey = Enum.KeyCode.RightControl,
}

local Themes = {
    Green = {
        C1 = Color3.fromRGB(65, 230, 125),
        C2 = Color3.fromRGB(30, 190, 95),
        C3 = Color3.fromRGB(150, 255, 185),
    },
    Forest = {
        C1 = Color3.fromRGB(35, 190, 105),
        C2 = Color3.fromRGB(20, 125, 75),
        C3 = Color3.fromRGB(105, 225, 145),
    },
    Mint = {
        C1 = Color3.fromRGB(105, 255, 180),
        C2 = Color3.fromRGB(55, 210, 140),
        C3 = Color3.fromRGB(185, 255, 215),
    },
    Emerald = {
        C1 = Color3.fromRGB(0, 175, 105),
        C2 = Color3.fromRGB(0, 115, 75),
        C3 = Color3.fromRGB(70, 220, 145),
    },
}

local function buildColorSequence(theme)
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0, theme.C1),
        ColorSequenceKeypoint.new(0.5, theme.C2),
        ColorSequenceKeypoint.new(1, theme.C3),
    })
end

local UI = {
    Visible = false,
    Frost = tonumber(saved.Frost) or 6,
    TintAlpha = tonumber(saved.TintAlpha) or 0.18,
    Parallax = saved.Parallax ~= false,
    ToggleKey = (type(saved.ToggleKey) == "string" and Enum.KeyCode:FromName(saved.ToggleKey)) or CONFIG.ToggleKey,
    CurrentThemeName = Themes[saved.Theme] and saved.Theme or CONFIG.Theme,
}

local userScaleMultiplier = tonumber(saved.UserScale) or 1.0
local currentTheme = Themes[UI.CurrentThemeName]

local saveQueued = false
local containerPos = Vector2.new(tonumber(saved.PosX) or 0, tonumber(saved.PosY) or 0)
local orbPos = Vector2.new(tonumber(saved.OrbX) or 74, tonumber(saved.OrbY) or 190)

local function saveSettings()
    if saveQueued or not writefile then return end
    saveQueued = true
    task.delay(0.5, function()
        saveQueued = false
        pcall(function()
            if makefolder and isfolder and not isfolder(SAVE_FOLDER) then
                makefolder(SAVE_FOLDER)
            end
            writefile(SAVE_PATH, HttpService:JSONEncode({
                Theme = UI.CurrentThemeName,
                Frost = UI.Frost,
                TintAlpha = UI.TintAlpha,
                Parallax = UI.Parallax,
                ToggleKey = UI.ToggleKey.Name,
                UserScale = userScaleMultiplier,
                PosX = containerPos.X,
                PosY = containerPos.Y,
                OrbX = orbPos.X,
                OrbY = orbPos.Y,
            }))
        end)
    end)
end
local currentColorSequence = buildColorSequence(currentTheme)
local accentCallbacks = {}

local function RegisterAccent(callback)
    table.insert(accentCallbacks, callback)
    pcall(callback, currentTheme, currentColorSequence)
    return function()
        local at = table.find(accentCallbacks, callback)
        if at then table.remove(accentCallbacks, at) end
    end
end

function UI:SetAccent(themeName)
    local selected = Themes[themeName]
    if not selected then return end
    UI.CurrentThemeName = themeName
    currentTheme = selected
    currentColorSequence = buildColorSequence(selected)
    for _, cb in ipairs(accentCallbacks) do
        pcall(cb, currentTheme, currentColorSequence)
    end
    saveSettings()
end

local function safeSpawn(fn, ...)
    if type(fn) ~= "function" then return end
    local params = { ... }
    task.spawn(function()
        local success, result = pcall(fn, unpack(params))
        if not success then
            warn("[2K PRISM Error]: " .. tostring(result))
        end
    end)
end

-- ------------------------------------------------------------------------------
-- Glass Slab Generator
-- ------------------------------------------------------------------------------
local allSlabs = {}
local allSurfaces = {}

local function makeGlass(parent, opts)
    opts = opts or {}
    local radius = opts.Radius or 10

    local root = Instance.new("Frame")
    root.Name = "SlabRoot"
    root.Size = opts.Size or UDim2.fromOffset(100, 100)
    root.Position = opts.Position or UDim2.fromOffset(0, 0)
    root.BackgroundTransparency = 1
    root.ClipsDescendants = false
    root.Parent = parent

    local slabScale = Instance.new("UIScale")
    slabScale.Scale = 1
    slabScale.Parent = root

    local surface = Instance.new("Frame")
    surface.Name = "Surface"
    surface.Size = UDim2.new(1, 0, 1, 0)
    surface.Position = UDim2.new(0, 0, 0, 0)
    surface.BackgroundColor3 = Color3.fromRGB(13, 17, 27)
    surface.BackgroundTransparency = UI.TintAlpha
    surface.BorderSizePixel = 0
    surface.Active = true -- sinks clicks so they never reach the game behind the glass
    surface.Parent = root

    local surfaceCorner = Instance.new("UICorner")
    surfaceCorner.CornerRadius = UDim.new(0, radius)
    surfaceCorner.Parent = surface

    local noise = Instance.new("ImageLabel")
    noise.Name = "Noise"
    noise.Size = UDim2.new(1, 0, 1, 0)
    noise.Position = UDim2.new(0, 0, 0, 0)
    noise.BackgroundTransparency = 1
    noise.Image = "rbxassetid://9968344227"
    noise.ScaleType = Enum.ScaleType.Tile
    noise.TileSize = UDim2.fromOffset(128, 128)
    noise.ImageTransparency = 0.93
    noise.Parent = surface

    local noiseCorner = Instance.new("UICorner")
    noiseCorner.CornerRadius = UDim.new(0, radius)
    noiseCorner.Parent = noise

    local sheen = Instance.new("Frame")
    sheen.Name = "Sheen"
    sheen.Size = UDim2.new(1, 0, 1, 0)
    sheen.Position = UDim2.new(0, 0, 0, 0)
    sheen.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    sheen.BackgroundTransparency = 0
    sheen.BorderSizePixel = 0
    sheen.Parent = surface

    local sheenCorner = Instance.new("UICorner")
    sheenCorner.CornerRadius = UDim.new(0, radius)
    sheenCorner.Parent = sheen

    local sheenGrad = Instance.new("UIGradient")
    sheenGrad.Rotation = 75
    sheenGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.86),
        NumberSequenceKeypoint.new(0.45, 0.97),
        NumberSequenceKeypoint.new(1, 1),
    })
    sheenGrad.Parent = sheen

    local specular = Instance.new("Frame")
    specular.Name = "Specular"
    specular.Size = UDim2.new(1, 0, 1, 0)
    specular.Position = UDim2.new(0, 0, 0, 0)
    specular.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    specular.BackgroundTransparency = 0
    specular.BorderSizePixel = 0
    specular.Parent = surface

    local specularCorner = Instance.new("UICorner")
    specularCorner.CornerRadius = UDim.new(0, radius)
    specularCorner.Parent = specular

    local specularGrad = Instance.new("UIGradient")
    specularGrad.Rotation = 115
    specularGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.42, 1),
        NumberSequenceKeypoint.new(0.50, 0.70),
        NumberSequenceKeypoint.new(0.58, 1),
        NumberSequenceKeypoint.new(1, 1),
    })
    specularGrad.Parent = specular

    local rim = Instance.new("Frame")
    rim.Name = "Rim"
    rim.Size = UDim2.new(1, 0, 1, 0)
    rim.Position = UDim2.new(0, 0, 0, 0)
    rim.BackgroundTransparency = 1
    rim.Parent = root

    local rimCorner = Instance.new("UICorner")
    rimCorner.CornerRadius = UDim.new(0, radius)
    rimCorner.Parent = rim

    local rimStroke = Instance.new("UIStroke")
    rimStroke.Thickness = 1.2
    rimStroke.Color = Color3.fromRGB(255, 255, 255)
    rimStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    rimStroke.Parent = rim

    local rimGrad = Instance.new("UIGradient")
    rimGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.05),
        NumberSequenceKeypoint.new(0.35, 0.75),
        NumberSequenceKeypoint.new(0.65, 0.90),
        NumberSequenceKeypoint.new(1, 0.45),
    })
    rimGrad.Parent = rimStroke

    local fringeGrads = {}
    local fringeStrokes = {}
    local fringeOffsets = { Vector2.new(1, 1), Vector2.new(-1, -1) }

    for idx, offsetVec in ipairs(fringeOffsets) do
        local fringeFrame = Instance.new("Frame")
        fringeFrame.Name = "Fringe_" .. idx
        fringeFrame.Size = UDim2.new(1, 0, 1, 0)
        fringeFrame.Position = UDim2.fromOffset(offsetVec.X, offsetVec.Y)
        fringeFrame.BackgroundTransparency = 1
        fringeFrame.Parent = root

        local fringeCorner = Instance.new("UICorner")
        fringeCorner.CornerRadius = UDim.new(0, radius)
        fringeCorner.Parent = fringeFrame

        local fringeStroke = Instance.new("UIStroke")
        fringeStroke.Thickness = 1
        fringeStroke.Transparency = 0.72
        fringeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        fringeStroke.Color = (idx == 1 and currentTheme.C1) or currentTheme.C3
        fringeStroke.Parent = fringeFrame

        local fGrad = Instance.new("UIGradient")
        fGrad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.05),
            NumberSequenceKeypoint.new(0.35, 0.75),
            NumberSequenceKeypoint.new(0.65, 0.90),
            NumberSequenceKeypoint.new(1, 0.45),
        })
        fGrad.Parent = fringeStroke

        table.insert(fringeGrads, fGrad)
        table.insert(fringeStrokes, fringeStroke)
    end

    local unregisterFringe = RegisterAccent(function(theme)
        if fringeStrokes[1] then fringeStrokes[1].Color = theme.C1 end
        if fringeStrokes[2] then fringeStrokes[2].Color = theme.C3 end
    end)

    local inner = Instance.new("Frame")
    inner.Name = "Inner"
    inner.Position = UDim2.fromOffset(1, 1)
    inner.Size = UDim2.new(1, -2, 1, -2)
    inner.BackgroundTransparency = 1
    inner.Parent = root

    local innerCorner = Instance.new("UICorner")
    innerCorner.CornerRadius = UDim.new(0, math.max(0, radius - 1))
    innerCorner.Parent = inner

    local innerStroke = Instance.new("UIStroke")
    innerStroke.Thickness = 1
    innerStroke.Color = Color3.fromRGB(255, 255, 255)
    innerStroke.Transparency = 0.93
    innerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    innerStroke.Parent = inner

    local content = Instance.new("Frame")
    content.Name = "Content"
    content.Size = UDim2.new(1, 0, 1, 0)
    content.Position = UDim2.new(0, 0, 0, 0)
    content.BackgroundTransparency = 1
    content.Visible = false
    content.Parent = root

    local slab = {
        Root = root,
        Scale = slabScale,
        Surface = surface,
        Content = content,
        Rim = rimGrad,
        RimStroke = rimStroke,
        Fringe = fringeGrads,
        FringeStrokes = fringeStrokes,
        Specular = specularGrad,
        Layers = { noise, sheen, specular },
        InnerStroke = innerStroke,
        Unaccent = unregisterFringe,
        Locked = true,
        Sweeping = false,
        Blend = 0,
        Depth = opts.Depth or 0,
        Lag = opts.Lag or 0,
        Base = opts.Position or UDim2.fromOffset(0, 0),
        Follow = Vector2.new(0, 0),
        LastOffset = Vector2.new(9999, 9999),
    }

    if opts.Track ~= false then
        table.insert(allSlabs, slab)
    end
    table.insert(allSurfaces, surface)
    return slab
end

-- ------------------------------------------------------------------------------
-- UI Layout Construction
-- ------------------------------------------------------------------------------
local container = Instance.new("Frame")
container.Name = "Container"
container.Size = UDim2.fromOffset(680, 440)
container.AnchorPoint = Vector2.new(0.5, 0.5)
container.Position = UDim2.new(0.5, 0, 0.5, 0)
container.BackgroundTransparency = 1
container.ClipsDescendants = false
container.Parent = screenGui

local containerScale = Instance.new("UIScale")
containerScale.Scale = 1
containerScale.Parent = container

local clampContainer = nil -- Forward declaration

local function updateViewportScaling()
    local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
    if vp.X <= 0 or vp.Y <= 0 then return end

    local isTouch = IS_TOUCH
    -- Touch: phones are small, so use most of the screen (leaving room for Roblox's top bar)
    local targetRatioW = isTouch and 0.94 or 0.85
    local targetRatioH = isTouch and 0.86 or 0.84

    local maxFitW = (vp.X * targetRatioW) / 680
    local maxFitH = (vp.Y * targetRatioH) / 440
    local baseFit = math.min(maxFitW, maxFitH)

    local minScale = isTouch and 0.50 or 0.50
    local maxScale = isTouch and 1.00 or 1.15
    local baseScale = math.clamp(baseFit, minScale, maxScale)

    local finalScale = math.clamp(baseScale * userScaleMultiplier, 0.35, 1.45)
    containerScale.Scale = finalScale

    if clampContainer then
        containerPos = clampContainer(containerPos)
        container.Position = UDim2.new(0.5, containerPos.X, 0.5, containerPos.Y)
    end
end

function UI:SetScale(multiplier)
    userScaleMultiplier = math.clamp(multiplier, 0.40, 1.60)
    updateViewportScaling()
    saveSettings()
end

function UI:GetScale()
    return containerScale.Scale, userScaleMultiplier
end

mainMaid:GiveTask(camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateViewportScaling))
updateViewportScaling()

local splinterLayer = Instance.new("Folder")
splinterLayer.Name = "SplinterLayer"
splinterLayer.Parent = screenGui

local toastContainer = Instance.new("Frame")
toastContainer.Name = "ToastStack"
toastContainer.Size = UDim2.fromOffset(280, 440)
toastContainer.AnchorPoint = Vector2.new(1, 1)
toastContainer.Position = UDim2.new(1, -20, 1, -20)
toastContainer.BackgroundTransparency = 1
toastContainer.ClipsDescendants = false
toastContainer.Parent = screenGui

local topSlab = makeGlass(container, {
    Size = UDim2.fromOffset(680, 62),
    Position = UDim2.fromOffset(0, 0),
    Radius = 10,
    Depth = 2,
    Lag = 0.32,
})

local dockSlab = makeGlass(container, {
    Size = UDim2.fromOffset(112, 370),
    Position = UDim2.fromOffset(0, 70),
    Radius = 10,
    Depth = 4,
    Lag = 0.22,
})

local mainSlab = makeGlass(container, {
    Size = UDim2.fromOffset(560, 330),
    Position = UDim2.fromOffset(120, 70),
    Radius = 10,
    Depth = 3,
    Lag = 0.27,
})

local statusSlab = makeGlass(container, {
    Size = UDim2.fromOffset(560, 32),
    Position = UDim2.fromOffset(120, 408),
    Radius = 8,
    Depth = 3,
    Lag = 0.17,
})

-- ------------------------------------------------------------------------------
-- Geometry Helpers
-- ------------------------------------------------------------------------------
local function makePrismMark(parent, size, pos)
    local wrapper = Instance.new("Frame")
    wrapper.Name = "PrismMark"
    wrapper.Size = size or UDim2.fromOffset(26, 26)
    wrapper.Position = pos or UDim2.fromOffset(0, 0)
    wrapper.BackgroundTransparency = 1
    wrapper.Parent = parent

    local diamond1 = Instance.new("Frame")
    diamond1.Size = UDim2.fromOffset(15, 15)
    diamond1.AnchorPoint = Vector2.new(0.5, 0.5)
    diamond1.Position = UDim2.new(0.40, 0, 0.50, 0)
    diamond1.Rotation = 45
    diamond1.BackgroundTransparency = 1
    diamond1.Parent = wrapper

    local d1Corner = Instance.new("UICorner")
    d1Corner.CornerRadius = UDim.new(0, 2)
    d1Corner.Parent = diamond1

    local d1Stroke = Instance.new("UIStroke")
    d1Stroke.Thickness = 1.2
    d1Stroke.Color = currentTheme.C1
    d1Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    d1Stroke.Parent = diamond1

    local diamond2 = Instance.new("Frame")
    diamond2.Size = UDim2.fromOffset(12, 12)
    diamond2.AnchorPoint = Vector2.new(0.5, 0.5)
    diamond2.Position = UDim2.new(0.60, 0, 0.50, 0)
    diamond2.Rotation = 45
    diamond2.BackgroundTransparency = 1
    diamond2.Parent = wrapper

    local d2Corner = Instance.new("UICorner")
    d2Corner.CornerRadius = UDim.new(0, 2)
    d2Corner.Parent = diamond2

    local d2Stroke = Instance.new("UIStroke")
    d2Stroke.Thickness = 1.2
    d2Stroke.Color = currentTheme.C2
    d2Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    d2Stroke.Parent = diamond2

    RegisterAccent(function(theme)
        d1Stroke.Color = theme.C1
        d2Stroke.Color = theme.C2
    end)

    return wrapper
end

-- ------------------------------------------------------------------------------
-- TOP Slab Elements & Drag Mechanism
-- ------------------------------------------------------------------------------
makePrismMark(topSlab.Content, UDim2.fromOffset(26, 26), UDim2.fromOffset(16, 18))

local hasSub = CONFIG.Sub and CONFIG.Sub ~= ""

local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "Title"
titleLabel.Size = UDim2.fromOffset(240, 22)
titleLabel.AnchorPoint = hasSub and Vector2.new(0, 0) or Vector2.new(0, 0.5)
titleLabel.Position = hasSub and UDim2.fromOffset(50, 11) or UDim2.new(0, 50, 0.5, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.Michroma
titleLabel.Text = CONFIG.Title
titleLabel.TextSize = 18
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = topSlab.Content

local titleGrad = Instance.new("UIGradient")
titleGrad.Color = currentColorSequence
titleGrad.Parent = titleLabel
RegisterAccent(function(_, seq)
    titleGrad.Color = seq
end)

local subLabel = nil
if hasSub then
    subLabel = Instance.new("TextLabel")
    subLabel.Name = "Subtitle"
    subLabel.Size = UDim2.fromOffset(240, 16)
    subLabel.Position = UDim2.fromOffset(50, 34)
    subLabel.BackgroundTransparency = 1
    subLabel.Font = Enum.Font.GothamMedium
    subLabel.Text = CONFIG.Sub
    subLabel.TextSize = 11
    subLabel.TextColor3 = Color3.fromRGB(186, 198, 220)
    subLabel.TextXAlignment = Enum.TextXAlignment.Left
    subLabel.Parent = topSlab.Content
end

local rightControls = Instance.new("Frame")
rightControls.Name = "RightControls"
rightControls.Size = UDim2.fromOffset(330, 36)
rightControls.AnchorPoint = Vector2.new(1, 0.5)
rightControls.Position = UDim2.new(1, -12, 0.5, 0)
rightControls.BackgroundTransparency = 1
rightControls.Parent = topSlab.Content

local rightLayout = Instance.new("UIListLayout")
rightLayout.FillDirection = Enum.FillDirection.Horizontal
rightLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
rightLayout.VerticalAlignment = Enum.VerticalAlignment.Center
rightLayout.SortOrder = Enum.SortOrder.LayoutOrder
rightLayout.Padding = UDim.new(0, 8)
rightLayout.Parent = rightControls

local function makeChip(name, initialText, order)
    local chip = Instance.new("Frame")
    chip.Name = name
    chip.Size = UDim2.fromOffset(68, 24)
    chip.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    chip.BackgroundTransparency = 0.95
    chip.LayoutOrder = order
    chip.Parent = rightControls

    local chipCorner = Instance.new("UICorner")
    chipCorner.CornerRadius = UDim.new(0, 6)
    chipCorner.Parent = chip

    local chipStroke = Instance.new("UIStroke")
    chipStroke.Thickness = 1
    chipStroke.Color = Color3.fromRGB(255, 255, 255)
    chipStroke.Transparency = 0.90
    chipStroke.Parent = chip

    local chipLabel = Instance.new("TextLabel")
    chipLabel.Name = "Label"
    chipLabel.Size = UDim2.new(1, 0, 1, 0)
    chipLabel.BackgroundTransparency = 1
    chipLabel.Font = Enum.Font.GothamMedium
    chipLabel.Text = initialText
    chipLabel.TextSize = 11
    chipLabel.TextColor3 = Color3.fromRGB(186, 198, 220)
    chipLabel.Parent = chip

    return chipLabel
end

local fpsChip = makeChip("FPSChip", "FPS 060", 1)
local pingChip = makeChip("PingChip", "PING 00", 2)
if IS_TOUCH then -- free the title bar for bigger buttons on phones
    fpsChip.Parent.Visible = false
    pingChip.Parent.Visible = false
end

local function makeTopButton(textChar, order, onClick)
    local btn = Instance.new("TextButton")
    btn.Name = "Button_" .. textChar
    btn.Size = IS_TOUCH and UDim2.fromOffset(34, 34) or UDim2.fromOffset(26, 26)
    btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    btn.BackgroundTransparency = 0.95
    btn.Font = Enum.Font.GothamMedium
    btn.Text = textChar
    btn.TextSize = IS_TOUCH and 16 or 13
    btn.TextColor3 = Color3.fromRGB(186, 198, 220)
    btn.AutoButtonColor = false
    btn.LayoutOrder = order
    btn.Parent = rightControls

    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 6)
    btnCorner.Parent = btn

    local btnStroke = Instance.new("UIStroke")
    btnStroke.Thickness = 1
    btnStroke.Color = Color3.fromRGB(255, 255, 255)
    btnStroke.Transparency = 0.90
    btnStroke.Parent = btn

    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 0.88, TextColor3 = Color3.fromRGB(236, 243, 255) }):Play()
    end)

    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 0.95, TextColor3 = Color3.fromRGB(186, 198, 220) }):Play()
    end)

    btn.MouseButton1Click:Connect(function()
        safeSpawn(onClick)
    end)

    return btn
end

makeTopButton("−", 1, function()
    userScaleMultiplier = math.clamp(userScaleMultiplier - 0.10, 0.40, 1.50)
    updateViewportScaling()
    saveSettings()
    UI:SetStatus("ปรับขนาดหน้าต่าง: " .. math.round(userScaleMultiplier * 100) .. "%")
end)

makeTopButton("+", 2, function()
    userScaleMultiplier = math.clamp(userScaleMultiplier + 0.10, 0.40, 1.50)
    updateViewportScaling()
    saveSettings()
    UI:SetStatus("ปรับขนาดหน้าต่าง: " .. math.round(userScaleMultiplier * 100) .. "%")
end)

local minimizeBtn = makeTopButton("▁", 3, function()
    UI:Minimize()
end)

makeTopButton("▾", 4, function()
    UI:Toggle(false)
end)

makeTopButton("✕", 5, function()
    UI:Destroy()
end)

-- Container Drag Logic via TOP slab
clampContainer = function(wanted)
    local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local s = containerScale.Scale
    local halfW, halfH = 340 * s, 220 * s
    local maxX = math.max(10, (vp.X / 2) - halfW - 10)
    local maxY = math.max(10, (vp.Y / 2) - halfH - 10)
    return Vector2.new(
        math.clamp(wanted.X, -maxX, maxX),
        math.clamp(wanted.Y, -maxY, maxY)
    )
end

containerPos = clampContainer(containerPos)
container.Position = UDim2.new(0.5, containerPos.X, 0.5, containerPos.Y)
for _, slab in ipairs(allSlabs) do
    slab.Follow = containerPos
end

local isDraggingContainer = false
local dragOrigin = Vector2.new(0, 0)
local containerOrigin = Vector2.new(0, 0)

topSlab.Surface.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isDraggingContainer = true
        dragOrigin = Vector2.new(input.Position.X, input.Position.Y)
        containerOrigin = containerPos
    end
end)

mainMaid:GiveTask(UserInputService.InputChanged:Connect(function(input)
    if isDraggingContainer and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local currentMouse = Vector2.new(input.Position.X, input.Position.Y)
        containerPos = clampContainer(containerOrigin + (currentMouse - dragOrigin))
        container.Position = UDim2.new(0.5, containerPos.X, 0.5, containerPos.Y)
    end
end))

mainMaid:GiveTask(UserInputService.InputEnded:Connect(function(input)
    if isDraggingContainer and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        isDraggingContainer = false
        saveSettings()
    end
end))

-- ------------------------------------------------------------------------------
-- Interactive Corner Resize Grip Handle & Touch Pinch
-- ------------------------------------------------------------------------------
local resizeGrip = Instance.new("Frame")
resizeGrip.Name = "ResizeGrip"
resizeGrip.Size = UDim2.fromOffset(32, 32)
resizeGrip.AnchorPoint = Vector2.new(1, 1)
resizeGrip.Position = UDim2.new(1, 0, 1, 0)
resizeGrip.BackgroundTransparency = 1
resizeGrip.ZIndex = 80
resizeGrip.Parent = container

local gripLabel = Instance.new("TextLabel")
gripLabel.Name = "GripIcon"
gripLabel.Size = UDim2.new(1, 0, 1, 0)
gripLabel.BackgroundTransparency = 1
gripLabel.Text = "◢"
gripLabel.TextColor3 = Color3.fromRGB(180, 200, 230)
gripLabel.TextTransparency = 0.50
gripLabel.Font = Enum.Font.GothamBold
gripLabel.TextSize = 18
gripLabel.TextXAlignment = Enum.TextXAlignment.Right
gripLabel.TextYAlignment = Enum.TextYAlignment.Bottom
gripLabel.ZIndex = 81
gripLabel.Parent = resizeGrip

local isResizing = false
local resizeStartPos = Vector2.zero
local resizeStartMultiplier = 1.0

resizeGrip.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isResizing = true
        resizeStartPos = Vector2.new(input.Position.X, input.Position.Y)
        resizeStartMultiplier = userScaleMultiplier
        gripLabel.TextColor3 = currentTheme.C2
        gripLabel.TextTransparency = 0.10
    end
end)

mainMaid:GiveTask(UserInputService.InputChanged:Connect(function(input)
    if isResizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local curPos = Vector2.new(input.Position.X, input.Position.Y)
        local delta = curPos - resizeStartPos
        local scaleDelta = (delta.X + delta.Y) / 450
        userScaleMultiplier = math.clamp(resizeStartMultiplier + scaleDelta, 0.40, 1.50)
        updateViewportScaling()
    end
end))

mainMaid:GiveTask(UserInputService.InputEnded:Connect(function(input)
    if isResizing and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        isResizing = false
        gripLabel.TextColor3 = Color3.fromRGB(180, 200, 230)
        gripLabel.TextTransparency = 0.50
        saveSettings()
        UI:SetStatus("ปรับขนาดหน้าต่างเป็น: " .. math.round(userScaleMultiplier * 100) .. "%")
    end
end))

-- Minimize / Expand: collapse to the title bar and back
local isMinimized = false
function UI:Minimize(state)
    if state == nil then state = not isMinimized end
    isMinimized = state
    for _, s in ipairs({ dockSlab, mainSlab, statusSlab }) do
        s.Root.Visible = not state
    end
    resizeGrip.Visible = not state
    minimizeBtn.Text = state and "▢" or "▁"
end
function UI:IsMinimized()
    return isMinimized
end

-- Mobile Two-Finger Pinch to Zoom
mainMaid:GiveTask(UserInputService.TouchPinch:Connect(function(touchPositions, scale, velocity, state)
    if not UI.Visible then return end
    if state == Enum.UserInputState.Change then
        local delta = (scale - 1) * 0.05
        userScaleMultiplier = math.clamp(userScaleMultiplier + delta, 0.40, 1.50)
        updateViewportScaling()
    elseif state == Enum.UserInputState.End then
        saveSettings()
        UI:SetStatus("ปรับขนาดหน้าต่างเป็น: " .. math.round(userScaleMultiplier * 100) .. "%")
    end
end))

-- ------------------------------------------------------------------------------
-- DOCK Slab & Lens Mechanism
-- ------------------------------------------------------------------------------
local dockLens = Instance.new("Frame")
dockLens.Name = "DockLens"
dockLens.Size = UDim2.new(1, -16, 0, 30)
dockLens.Position = UDim2.fromOffset(8, 14)
dockLens.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
dockLens.BackgroundTransparency = 0.94
dockLens.Parent = dockSlab.Content

local lensCorner = Instance.new("UICorner")
lensCorner.CornerRadius = UDim.new(0, 6)
lensCorner.Parent = dockLens

local lensStroke = Instance.new("UIStroke")
lensStroke.Thickness = 1.2
lensStroke.Color = currentTheme.C1
lensStroke.Transparency = 0.35
lensStroke.Parent = dockLens

RegisterAccent(function(theme)
    lensStroke.Color = theme.C1
end)

local sessionStart = os.clock()

local dockPlayer = Instance.new("TextLabel")
dockPlayer.Name = "DockPlayer"
dockPlayer.AnchorPoint = Vector2.new(0, 1)
dockPlayer.Position = UDim2.new(0, 10, 1, -28)
dockPlayer.Size = UDim2.new(1, -20, 0, 16)
dockPlayer.BackgroundTransparency = 1
dockPlayer.Font = Enum.Font.GothamMedium
dockPlayer.Text = localPlayer and localPlayer.DisplayName or ""
dockPlayer.TextSize = 12
dockPlayer.TextColor3 = Color3.fromRGB(236, 243, 255)
dockPlayer.TextXAlignment = Enum.TextXAlignment.Left
dockPlayer.TextTruncate = Enum.TextTruncate.AtEnd
dockPlayer.Parent = dockSlab.Content

local dockClock = Instance.new("TextLabel")
dockClock.Name = "DockClock"
dockClock.AnchorPoint = Vector2.new(0, 1)
dockClock.Position = UDim2.new(0, 10, 1, -10)
dockClock.Size = UDim2.new(1, -20, 0, 16)
dockClock.BackgroundTransparency = 1
dockClock.Font = Enum.Font.Michroma
dockClock.Text = "00:00:00"
dockClock.TextSize = 11
dockClock.TextColor3 = currentTheme.C1
dockClock.TextXAlignment = Enum.TextXAlignment.Left
dockClock.Parent = dockSlab.Content
RegisterAccent(function(theme)
    dockClock.TextColor3 = theme.C1
end)

local tabButtonsList = {}
local registeredTabs = {}
local activeTab = nil

-- ------------------------------------------------------------------------------
-- STATUS Slab Elements
-- ------------------------------------------------------------------------------
local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "StatusText"
statusLabel.Size = UDim2.new(0.65, 0, 1, 0)
statusLabel.Position = UDim2.fromOffset(14, 0)
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.GothamMedium
statusLabel.Text = "IDLE"
statusLabel.TextSize = 12
statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
statusLabel.TextColor3 = Color3.fromRGB(186, 198, 220)
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = statusSlab.Content

function UI:SetStatus(message)
    statusLabel.Text = tostring(message)
end

local activeCounterFrame = Instance.new("Frame")
activeCounterFrame.Name = "ActiveCounter"
activeCounterFrame.Size = UDim2.new(0.32, 0, 1, 0)
activeCounterFrame.AnchorPoint = Vector2.new(1, 0)
activeCounterFrame.Position = UDim2.new(1, -14, 0, 0)
activeCounterFrame.BackgroundTransparency = 1
activeCounterFrame.Parent = statusSlab.Content

local activeCounterLayout = Instance.new("UIListLayout")
activeCounterLayout.FillDirection = Enum.FillDirection.Horizontal
activeCounterLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
activeCounterLayout.VerticalAlignment = Enum.VerticalAlignment.Center
activeCounterLayout.SortOrder = Enum.SortOrder.LayoutOrder
activeCounterLayout.Padding = UDim.new(0, 8)
activeCounterLayout.Parent = activeCounterFrame

local pulseDot = Instance.new("Frame")
pulseDot.Name = "PulseDot"
pulseDot.Size = UDim2.fromOffset(7, 7)
pulseDot.BackgroundColor3 = currentTheme.C1
pulseDot.BackgroundTransparency = 0.2
pulseDot.LayoutOrder = 1
pulseDot.Parent = activeCounterFrame

local dotCorner = Instance.new("UICorner")
dotCorner.CornerRadius = UDim.new(1, 0)
dotCorner.Parent = pulseDot

RegisterAccent(function(theme)
    pulseDot.BackgroundColor3 = theme.C1
end)

local activeCountLabel = Instance.new("TextLabel")
activeCountLabel.Name = "CountLabel"
activeCountLabel.Size = UDim2.fromOffset(80, 20)
activeCountLabel.BackgroundTransparency = 1
activeCountLabel.Font = Enum.Font.Michroma
activeCountLabel.Text = "0 ACTIVE"
activeCountLabel.TextSize = 10
activeCountLabel.TextColor3 = Color3.fromRGB(236, 243, 255)
activeCountLabel.TextXAlignment = Enum.TextXAlignment.Right
activeCountLabel.LayoutOrder = 2
activeCountLabel.Parent = activeCounterFrame

local rimState = "Idle"

local function applyRimState()
    local color = Color3.fromRGB(255, 255, 255)
    if rimState == "Running" then
        color = currentTheme.C1
    elseif rimState == "Error" then
        color = Color3.fromRGB(255, 80, 90)
    end
    for _, slab in ipairs(allSlabs) do
        slab.RimStroke.Color = color
        if rimState == "Idle" and not slab.Locked then
            slab.RimStroke.Transparency = 0
        end
    end
end
RegisterAccent(applyRimState)

-- "Idle", "Running" or "Error". Toggles drive Idle/Running; Error sticks until cleared.
function UI:SetState(stateName)
    rimState = stateName
    applyRimState()
end

local totalActiveToggles = 0
local function updateActiveCounter(delta)
    totalActiveToggles = math.max(0, totalActiveToggles + delta)
    activeCountLabel.Text = string.format("%d ACTIVE", totalActiveToggles)
    if rimState ~= "Error" then
        UI:SetState(totalActiveToggles > 0 and "Running" or "Idle")
    end
end

-- ------------------------------------------------------------------------------
-- Floating 2K Button (always on screen, opens and closes the menu)
-- ------------------------------------------------------------------------------
local crackBurst -- assigned below, the button fires it on press

local ORB_SIZE = 60

local orb = Instance.new("Frame")
orb.Name = "PrismOrb"
orb.Size = UDim2.fromOffset(ORB_SIZE, ORB_SIZE)
orb.AnchorPoint = Vector2.new(0.5, 0.5)
orb.BackgroundColor3 = Color3.fromRGB(8, 11, 19)
orb.BackgroundTransparency = 0.10
orb.Active = true
orb.ZIndex = 40
orb.Parent = screenGui
mainMaid:GiveTask(orb)

local function placeOrb(wanted)
    local vp = camera.ViewportSize
    orbPos = Vector2.new(math.clamp(wanted.X, 34, vp.X - 34), math.clamp(wanted.Y, 34, vp.Y - 34))
    orb.Position = UDim2.fromOffset(orbPos.X, orbPos.Y)
end
placeOrb(orbPos)

local orbCorner = Instance.new("UICorner")
orbCorner.CornerRadius = UDim.new(1, 0)
orbCorner.Parent = orb

local orbScale = Instance.new("UIScale")
orbScale.Parent = orb

-- Shockwave rings
local orbRings = {}
for index = 1, 2 do
    local ring = Instance.new("Frame")
    ring.Name = "Ring" .. index
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.Position = UDim2.new(0.5, 0, 0.5, 0)
    ring.Size = UDim2.fromOffset(ORB_SIZE, ORB_SIZE)
    ring.BackgroundTransparency = 1
    ring.Parent = orb

    local ringCorner = Instance.new("UICorner")
    ringCorner.CornerRadius = UDim.new(1, 0)
    ringCorner.Parent = ring

    local ringStroke = Instance.new("UIStroke")
    ringStroke.Thickness = 1.5
    ringStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    ringStroke.Parent = ring

    orbRings[index] = { Frame = ring, Stroke = ringStroke, Phase = (index - 1) / 2 }
end
RegisterAccent(function(theme)
    orbRings[1].Stroke.Color = theme.C1
    orbRings[2].Stroke.Color = theme.C3
end)

local orbNoise = Instance.new("ImageLabel")
orbNoise.Name = "OrbNoise"
orbNoise.Size = UDim2.new(1, 0, 1, 0)
orbNoise.BackgroundTransparency = 1
orbNoise.Image = "rbxassetid://9968344227"
orbNoise.ScaleType = Enum.ScaleType.Tile
orbNoise.TileSize = UDim2.fromOffset(64, 64)
orbNoise.ImageTransparency = 0.90
orbNoise.Parent = orb

local orbNoiseCorner = Instance.new("UICorner")
orbNoiseCorner.CornerRadius = UDim.new(1, 0)
orbNoiseCorner.Parent = orbNoise

-- Diagonal shine that crosses the glass
local orbShine = Instance.new("Frame")
orbShine.Name = "Shine"
orbShine.Size = UDim2.new(1, 0, 1, 0)
orbShine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
orbShine.BorderSizePixel = 0
orbShine.Parent = orb

local orbShineCorner = Instance.new("UICorner")
orbShineCorner.CornerRadius = UDim.new(1, 0)
orbShineCorner.Parent = orbShine

local orbShineGrad = Instance.new("UIGradient")
orbShineGrad.Rotation = 35
orbShineGrad.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 1),
    NumberSequenceKeypoint.new(0.42, 1),
    NumberSequenceKeypoint.new(0.50, 0.55),
    NumberSequenceKeypoint.new(0.58, 1),
    NumberSequenceKeypoint.new(1, 1),
})
orbShineGrad.Parent = orbShine

local orbStroke = Instance.new("UIStroke")
orbStroke.Thickness = 2
orbStroke.Color = Color3.fromRGB(255, 255, 255)
orbStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
orbStroke.Parent = orb

local orbStrokeGrad = Instance.new("UIGradient")
orbStrokeGrad.Color = currentColorSequence
orbStrokeGrad.Parent = orbStroke
RegisterAccent(function(_, seq)
    orbStrokeGrad.Color = seq
end)

-- "2K": two colour-split copies behind a metallic face
local function makeOrbText(name, transparency)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.Michroma
    label.Text = "2K"
    label.TextSize = 20
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextTransparency = transparency
    label.Parent = orb
    return label
end

local orbSplitA = makeOrbText("SplitA", 0.30)
local orbSplitB = makeOrbText("SplitB", 0.30)
local orbFace = makeOrbText("Face", 0)

local orbFaceGrad = Instance.new("UIGradient")
orbFaceGrad.Parent = orbFace

RegisterAccent(function(theme)
    orbSplitA.TextColor3 = theme.C1
    orbSplitB.TextColor3 = theme.C3
    orbFaceGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.5, theme.C1),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
    })
end)

-- Spark circling the rim
local orbOrbit = Instance.new("Frame")
orbOrbit.Name = "Orbit"
orbOrbit.Size = UDim2.new(1, 0, 1, 0)
orbOrbit.BackgroundTransparency = 1
orbOrbit.Parent = orb

local orbSpark = Instance.new("Frame")
orbSpark.Name = "Spark"
orbSpark.AnchorPoint = Vector2.new(0.5, 0.5)
orbSpark.Position = UDim2.new(0.5, 0, 0, 0)
orbSpark.Size = UDim2.fromOffset(7, 7)
orbSpark.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
orbSpark.BorderSizePixel = 0
orbSpark.Parent = orbOrbit

local orbSparkCorner = Instance.new("UICorner")
orbSparkCorner.CornerRadius = UDim.new(1, 0)
orbSparkCorner.Parent = orbSpark

local orbSparkStroke = Instance.new("UIStroke")
orbSparkStroke.Thickness = 2
orbSparkStroke.Transparency = 0.45
orbSparkStroke.Parent = orbSpark
RegisterAccent(function(theme)
    orbSparkStroke.Color = theme.C1
end)

local function updateOrb(dt)
    local clock = os.clock()
    orbStrokeGrad.Rotation = (orbStrokeGrad.Rotation + dt * 120) % 360
    orbFaceGrad.Rotation = (orbFaceGrad.Rotation + dt * 90) % 360
    orbOrbit.Rotation = (orbOrbit.Rotation + dt * 150) % 360
    orbShineGrad.Offset = Vector2.new(((clock * 0.35) % 1) * 4 - 2, 0)

    for _, ring in ipairs(orbRings) do
        local phase = (clock / 1.9 + ring.Phase) % 1
        local size = ORB_SIZE + 34 * phase
        ring.Frame.Size = UDim2.fromOffset(size, size)
        ring.Stroke.Transparency = 0.25 + 0.75 * phase
    end

    local glitching = (clock % 3.2) < 0.14
    local split = glitching and (2 + math.random() * 2) or 1
    local lift = glitching and 1 or 0
    orbSplitA.Position = UDim2.fromOffset(-split, lift)
    orbSplitB.Position = UDim2.fromOffset(split, -lift)
end

local function tweenOrbScale(value)
    TweenService:Create(orbScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Scale = value,
    }):Play()
end

local isDraggingOrb = false
local isHoveringOrb = false
local orbDragStart = Vector2.new(0, 0)
local orbOrigin = Vector2.new(0, 0)
local orbTravelDist = 0

orb.MouseEnter:Connect(function()
    isHoveringOrb = true
    if not isDraggingOrb then tweenOrbScale(1.12) end
end)

orb.MouseLeave:Connect(function()
    isHoveringOrb = false
    if not isDraggingOrb then tweenOrbScale(1) end
end)

orb.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isDraggingOrb = true
        orbTravelDist = 0
        orbDragStart = Vector2.new(input.Position.X, input.Position.Y)
        orbOrigin = orbPos
        tweenOrbScale(0.9)
    end
end)

mainMaid:GiveTask(UserInputService.InputChanged:Connect(function(input)
    if isDraggingOrb and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local diff = Vector2.new(input.Position.X, input.Position.Y) - orbDragStart
        orbTravelDist = math.max(orbTravelDist, diff.Magnitude)
        if orbTravelDist > 6 then
            placeOrb(orbOrigin + diff)
        end
    end
end))

mainMaid:GiveTask(UserInputService.InputEnded:Connect(function(input)
    if isDraggingOrb and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        isDraggingOrb = false
        tweenOrbScale(isHoveringOrb and 1.12 or 1)
        if orbTravelDist <= 6 then
            crackBurst(orb.AbsolutePosition + orb.AbsoluteSize / 2)
            UI:Toggle()
        else
            saveSettings()
        end
    end
end))

-- ------------------------------------------------------------------------------
-- Glass Crack Burst
-- ------------------------------------------------------------------------------
crackBurst = function(origin)
    for _ = 1, 4 do
        local pos = origin
        local angle = math.random() * math.pi * 2
        for step = 1, 6 do
            angle = angle + (math.random() - 0.5) * 1.1
            local length = math.random(18, 46)
            local nextPos = pos + Vector2.new(math.cos(angle), math.sin(angle)) * length
            local mid = (pos + nextPos) / 2

            local seg = Instance.new("Frame")
            seg.Name = "Crack"
            seg.AnchorPoint = Vector2.new(0.5, 0.5)
            seg.Size = UDim2.fromOffset(length, 2)
            seg.Position = UDim2.fromOffset(mid.X, mid.Y + guiInset.Y)
            seg.Rotation = math.deg(angle)
            seg.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            seg.BackgroundTransparency = 1
            seg.BorderSizePixel = 0
            seg.ZIndex = 50
            seg.Parent = splinterLayer

            local grad = Instance.new("UIGradient")
            grad.Color = currentColorSequence
            grad.Parent = seg

            task.delay(step * 0.018, function()
                seg.BackgroundTransparency = 0.05
                local fade = TweenService:Create(seg, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    BackgroundTransparency = 1,
                })
                fade.Completed:Connect(function()
                    seg:Destroy()
                end)
                fade:Play()
            end)

            pos = nextPos
        end
    end
end

-- ------------------------------------------------------------------------------
-- Toast Notification System
-- ------------------------------------------------------------------------------
local activeToasts = {}

local function reflowToastStack()
    for index, toastRecord in ipairs(activeToasts) do
        local targetY = 440 - (#activeToasts - index + 1) * 72
        TweenService:Create(toastRecord.Slab.Root, TweenInfo.new(0.40, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Position = UDim2.fromOffset(0, targetY)
        }):Play()
    end
end

local function removeToast(toastRecord)
    local foundIndex = table.find(activeToasts, toastRecord)
    if not foundIndex then return end
    table.remove(activeToasts, foundIndex)

    local exitTween = TweenService:Create(toastRecord.Slab.Root, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
        Position = UDim2.fromOffset(320, toastRecord.Slab.Root.Position.Y.Offset)
    })
    exitTween:Play()
    exitTween.Completed:Connect(function()
        local slab = toastRecord.Slab
        slab.Unaccent()
        toastRecord.Unaccent()
        local at = table.find(allSurfaces, slab.Surface)
        if at then table.remove(allSurfaces, at) end
        slab.Root:Destroy()
    end)

    reflowToastStack()
end

function UI:Notify(options)
    options = options or {}
    local toastTitle = string.upper(options.Title or "SYSTEM")
    local toastDesc = options.Text or ""
    local duration = options.Duration or 3

    if #activeToasts >= 4 then
        removeToast(activeToasts[1])
    end

    local toastSlab = makeGlass(toastContainer, {
        Size = UDim2.fromOffset(280, 64),
        Position = UDim2.fromOffset(320, 368),
        Radius = 8,
        Depth = 0,
        Lag = 0,
        Track = false,
    })

    toastSlab.Content.Visible = true
    toastSlab.Specular.Offset = Vector2.new(-1, 0)

    local toastTitleLabel = Instance.new("TextLabel")
    toastTitleLabel.Size = UDim2.new(1, -24, 0, 18)
    toastTitleLabel.Position = UDim2.fromOffset(12, 10)
    toastTitleLabel.BackgroundTransparency = 1
    toastTitleLabel.Font = Enum.Font.Michroma
    toastTitleLabel.Text = toastTitle
    toastTitleLabel.TextSize = 12
    toastTitleLabel.TextColor3 = Color3.fromRGB(236, 243, 255)
    toastTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    toastTitleLabel.Parent = toastSlab.Content

    local toastBodyLabel = Instance.new("TextLabel")
    toastBodyLabel.Size = UDim2.new(1, -24, 0, 24)
    toastBodyLabel.Position = UDim2.fromOffset(12, 28)
    toastBodyLabel.BackgroundTransparency = 1
    toastBodyLabel.Font = Enum.Font.GothamMedium
    toastBodyLabel.Text = toastDesc
    toastBodyLabel.TextSize = 12
    toastBodyLabel.TextColor3 = Color3.fromRGB(186, 198, 220)
    toastBodyLabel.TextXAlignment = Enum.TextXAlignment.Left
    toastBodyLabel.TextWrapped = true
    toastBodyLabel.Parent = toastSlab.Content

    local progressBar = Instance.new("Frame")
    progressBar.Size = UDim2.new(1, 0, 0, 2)
    progressBar.Position = UDim2.new(0, 0, 1, -2)
    progressBar.BackgroundColor3 = currentTheme.C1
    progressBar.BorderSizePixel = 0
    progressBar.Parent = toastSlab.Content

    local unregisterBar = RegisterAccent(function(theme)
        progressBar.BackgroundColor3 = theme.C1
    end)

    TweenService:Create(progressBar, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
        Size = UDim2.new(0, 0, 0, 2)
    }):Play()

    TweenService:Create(toastSlab.Specular, TweenInfo.new(0.50, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Offset = Vector2.new(1, 0)
    }):Play()

    local record = { Slab = toastSlab, Unaccent = unregisterBar }
    table.insert(activeToasts, record)
    reflowToastStack()

    task.delay(duration, function()
        removeToast(record)
    end)
end

-- ------------------------------------------------------------------------------
-- Tab Switching & Row Entry Transition
-- ------------------------------------------------------------------------------
local isKeybindListeningGlobal = false

local function switchTab(tabRecord)
    if activeTab == tabRecord then return end
    local previousTab = activeTab
    activeTab = tabRecord

    local targetY = tabRecord.Button.Position.Y.Offset
    TweenService:Create(dockLens, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.fromOffset(8, targetY)
    }):Play()

    TweenService:Create(dockLens, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.new(1, -16, 0, 40)
    }):Play()

    task.delay(0.18, function()
        TweenService:Create(dockLens, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Size = UDim2.new(1, -16, 0, 30)
        }):Play()
    end)

    for _, registered in ipairs(registeredTabs) do
        local isCurrent = (registered == tabRecord)
        TweenService:Create(registered.Button, TweenInfo.new(0.2), {
            TextColor3 = isCurrent and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(214, 224, 240)
        }):Play()
    end

    if previousTab then
        previousTab.Page.Visible = false
    end

    tabRecord.Page.Visible = true

    local rowCount = math.min(#tabRecord.Rows, 8)
    for idx = 1, rowCount do
        local row = tabRecord.Rows[idx]
        row.Wrapper.Position = UDim2.new(0, 0, 0, 8)
        row.Wrapper.BackgroundTransparency = 1
        row.Stroke.Transparency = 1
        if row.Title then row.Title.TextTransparency = 1 end
        if row.Desc then row.Desc.TextTransparency = 1 end

        task.delay((idx - 1) * 0.02, function()
            TweenService:Create(row.Wrapper, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Position = UDim2.new(0, 0, 0, 0),
                BackgroundTransparency = 0.95,
            }):Play()
            TweenService:Create(row.Stroke, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Transparency = 0.93,
            }):Play()
            if row.Title then
                TweenService:Create(row.Title, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    TextTransparency = 0,
                }):Play()
            end
            if row.Desc then
                TweenService:Create(row.Desc, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    TextTransparency = 0,
                }):Play()
            end
        end)
    end

    for idx = 9, #tabRecord.Rows do
        local row = tabRecord.Rows[idx]
        row.Wrapper.Position = UDim2.new(0, 0, 0, 0)
        row.Wrapper.BackgroundTransparency = 0.95
        row.Stroke.Transparency = 0.93
        if row.Title then row.Title.TextTransparency = 0 end
        if row.Desc then row.Desc.TextTransparency = 0 end
    end
end

-- ------------------------------------------------------------------------------
-- Widget Builder Implementation
-- ------------------------------------------------------------------------------
local function createRowBase(parent, hasDesc, customHeight)
    local baseHeight = customHeight or (hasDesc and 52 or 40)
    if IS_TOUCH and not customHeight then baseHeight = baseHeight + 8 end

    local rowContainer = Instance.new("Frame")
    rowContainer.Name = "RowContainer"
    rowContainer.Size = UDim2.new(1, 0, 0, baseHeight)
    rowContainer.BackgroundTransparency = 1
    rowContainer.ClipsDescendants = false
    rowContainer.Parent = parent

    local inner = Instance.new("Frame")
    inner.Name = "Inner"
    inner.Size = UDim2.new(1, 0, 1, 0)
    inner.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    inner.BackgroundTransparency = 0.95
    inner.Parent = rowContainer

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = inner

    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1
    stroke.Color = Color3.fromRGB(255, 255, 255)
    stroke.Transparency = 0.93
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = inner

    inner.MouseEnter:Connect(function()
        TweenService:Create(inner, TweenInfo.new(0.15), { BackgroundTransparency = 0.90 }):Play()
    end)

    inner.MouseLeave:Connect(function()
        TweenService:Create(inner, TweenInfo.new(0.15), { BackgroundTransparency = 0.95 }):Play()
    end)

    return rowContainer, inner, stroke
end

local function attachLabels(inner, nameText, descText)
    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.Text = nameText or ""
    title.TextSize = 13
    title.TextColor3 = Color3.fromRGB(236, 243, 255)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.Parent = inner

    local desc = nil
    if descText and descText ~= "" then
        title.Size = UDim2.new(1, -75, 0, 18)
        title.Position = UDim2.fromOffset(12, 8)

        desc = Instance.new("TextLabel")
        desc.Name = "Desc"
        desc.Size = UDim2.new(1, -75, 0, 16)
        desc.Position = UDim2.fromOffset(12, 28)
        desc.BackgroundTransparency = 1
        desc.Font = Enum.Font.GothamMedium
        desc.Text = descText
        desc.TextSize = 11
        desc.TextColor3 = Color3.fromRGB(186, 198, 220)
        desc.TextXAlignment = Enum.TextXAlignment.Left
        desc.TextTruncate = Enum.TextTruncate.AtEnd
        desc.Parent = inner
    else
        title.Size = UDim2.new(1, -75, 1, 0)
        title.Position = UDim2.fromOffset(12, 0)
    end

    return title, desc
end

-- ------------------------------------------------------------------------------
-- Tab / Section Construction
-- ------------------------------------------------------------------------------
function UI:Tab(tabTitle)
    tabTitle = string.upper(tabTitle or "TAB")
    local tabIndex = #registeredTabs + 1

    local tabButton = Instance.new("TextButton")
    tabButton.Name = "TabBtn_" .. tabTitle
    tabButton.Size = UDim2.new(1, -16, 0, 30)
    tabButton.Position = UDim2.fromOffset(8, 14 + (tabIndex - 1) * 36)
    tabButton.BackgroundTransparency = 1
    tabButton.Font = Enum.Font.Michroma
    tabButton.Text = tabTitle
    tabButton.TextSize = 12
    tabButton.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    tabButton.TextStrokeTransparency = 0.55
    tabButton.TextColor3 = Color3.fromRGB(214, 224, 240)
    tabButton.AutoButtonColor = false
    tabButton.Parent = dockSlab.Content

    local pageFrame = Instance.new("ScrollingFrame")
    pageFrame.Name = "Page_" .. tabTitle
    pageFrame.Size = UDim2.new(1, 0, 1, 0)
    pageFrame.BackgroundTransparency = 1
    pageFrame.BorderSizePixel = 0
    pageFrame.ScrollBarThickness = 2
    pageFrame.ScrollBarImageColor3 = Color3.fromRGB(186, 198, 220)
    pageFrame.ScrollBarImageTransparency = 0.50
    pageFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    pageFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    pageFrame.Visible = false
    pageFrame.Parent = mainSlab.Content

    local pageLayout = Instance.new("UIListLayout")
    pageLayout.FillDirection = Enum.FillDirection.Vertical
    pageLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
    pageLayout.Padding = UDim.new(0, 8)
    pageLayout.Parent = pageFrame

    local pagePadding = Instance.new("UIPadding")
    pagePadding.PaddingTop = UDim.new(0, 12)
    pagePadding.PaddingBottom = UDim.new(0, 12)
    pagePadding.PaddingLeft = UDim.new(0, 12)
    pagePadding.PaddingRight = UDim.new(0, 12)
    pagePadding.Parent = pageFrame

    local tabRecord = {
        Button = tabButton,
        Page = pageFrame,
        Rows = {},
    }

    table.insert(registeredTabs, tabRecord)

    tabButton.MouseButton1Click:Connect(function()
        switchTab(tabRecord)
    end)

    if #registeredTabs == 1 then
        switchTab(tabRecord)
    end

    local TabApi = {}

    function TabApi:Section(sectionTitle)
        sectionTitle = string.upper(sectionTitle or "SECTION")

        local secFrame = Instance.new("Frame")
        secFrame.Name = "Section_" .. sectionTitle
        secFrame.Size = UDim2.new(1, 0, 0, 22)
        secFrame.BackgroundTransparency = 1
        secFrame.Parent = pageFrame

        local secLabel = Instance.new("TextLabel")
        secLabel.Name = "SecLabel"
        secLabel.Size = UDim2.fromOffset(200, 22)
        secLabel.BackgroundTransparency = 1
        secLabel.Font = Enum.Font.Michroma
        secLabel.Text = sectionTitle
        secLabel.TextSize = 10
        secLabel.TextColor3 = Color3.fromRGB(186, 198, 220)
        secLabel.TextXAlignment = Enum.TextXAlignment.Left
        secLabel.Parent = secFrame

        local hairline = Instance.new("Frame")
        hairline.Name = "Hairline"
        hairline.AnchorPoint = Vector2.new(0, 0.5)
        hairline.Position = UDim2.new(0, 204, 0.5, 0)
        hairline.Size = UDim2.new(1, -208, 0, 1)
        hairline.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        hairline.BorderSizePixel = 0
        hairline.Parent = secFrame

        local hairGrad = Instance.new("UIGradient")
        hairGrad.Color = currentColorSequence
        hairGrad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 0.85),
        })
        hairGrad.Parent = hairline
        RegisterAccent(function(_, seq)
            hairGrad.Color = seq
        end)

        local SecApi = {}

        local function registerRow(wrapper, stroke, titleObj, descObj)
            table.insert(tabRecord.Rows, {
                Wrapper = wrapper,
                Stroke = stroke,
                Title = titleObj,
                Desc = descObj,
            })
        end

        -- Widget: Toggle
        function SecApi:Toggle(opts)
            opts = opts or {}
            local state = (opts.Default == true)
            local hasDesc = (opts.Desc and opts.Desc ~= "")
            local row, inner, stroke = createRowBase(pageFrame, hasDesc)
            local titleObj, descObj = attachLabels(inner, opts.Name, opts.Desc)
            registerRow(inner, stroke, titleObj, descObj)

            local capsule = Instance.new("Frame")
            capsule.Name = "Capsule"
            capsule.Size = UDim2.fromOffset(44, 22)
            capsule.AnchorPoint = Vector2.new(1, 0.5)
            capsule.Position = UDim2.new(1, -12, 0.5, 0)
            capsule.BackgroundColor3 = Color3.fromRGB(20, 24, 35)
            capsule.BackgroundTransparency = 0.30
            capsule.Parent = inner

            local capCorner = Instance.new("UICorner")
            capCorner.CornerRadius = UDim.new(0, 11)
            capCorner.Parent = capsule

            local capStroke = Instance.new("UIStroke")
            capStroke.Thickness = 1
            capStroke.Color = Color3.fromRGB(255, 255, 255)
            capStroke.Transparency = 0.88
            capStroke.Parent = capsule

            local capFill = Instance.new("Frame")
            capFill.Name = "Fill"
            capFill.Size = UDim2.new(1, 0, 1, 0)
            capFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            capFill.BackgroundTransparency = state and 0 or 1
            capFill.BorderSizePixel = 0
            capFill.Parent = capsule

            local capFillCorner = Instance.new("UICorner")
            capFillCorner.CornerRadius = UDim.new(0, 11)
            capFillCorner.Parent = capFill

            local capFillGrad = Instance.new("UIGradient")
            capFillGrad.Color = currentColorSequence
            capFillGrad.Parent = capFill
            RegisterAccent(function(_, seq)
                capFillGrad.Color = seq
            end)

            local bead = Instance.new("Frame")
            bead.Name = "Bead"
            bead.Size = UDim2.fromOffset(16, 16)
            bead.AnchorPoint = Vector2.new(0, 0.5)
            bead.Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
            bead.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            bead.BorderSizePixel = 0
            bead.Parent = capsule

            local beadCorner = Instance.new("UICorner")
            beadCorner.CornerRadius = UDim.new(0, 8)
            beadCorner.Parent = bead

            local counts = opts.Count ~= false
            if state and counts then
                updateActiveCounter(1)
            end

            local function applyToggleVisual(isOn)
                TweenService:Create(capFill, TweenInfo.new(0.20), {
                    BackgroundTransparency = isOn and 0 or 1
                }):Play()

                TweenService:Create(bead, TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Size = UDim2.fromOffset(24, 16)
                }):Play()

                local targetPos = isOn and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
                TweenService:Create(bead, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                    Position = targetPos
                }):Play()

                task.delay(0.10, function()
                    TweenService:Create(bead, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                        Size = UDim2.fromOffset(16, 16)
                    }):Play()
                end)
            end

            local toggleApi = {}

            function toggleApi:Set(val, suppressCallback)
                val = (val == true)
                if state == val then return end
                state = val
                if counts then updateActiveCounter(state and 1 or -1) end
                applyToggleVisual(state)
                if state and opts.Crack ~= false then
                    crackBurst(capsule.AbsolutePosition + capsule.AbsoluteSize / 2)
                end
                if not suppressCallback then
                    safeSpawn(opts.Callback, state)
                end
            end

            function toggleApi:Get()
                return state
            end

            local clickDetector = Instance.new("TextButton")
            clickDetector.Size = UDim2.new(1, 0, 1, 0)
            clickDetector.BackgroundTransparency = 1
            clickDetector.Text = ""
            clickDetector.Parent = inner

            clickDetector.MouseButton1Click:Connect(function()
                toggleApi:Set(not state)
            end)

            return toggleApi
        end

        -- Widget: Slider
        function SecApi:Slider(opts)
            opts = opts or {}
            local minVal = opts.Min or 0
            local maxVal = opts.Max or 100
            local step = opts.Step or 1
            local suffix = opts.Suffix or ""
            local currentVal = math.clamp(opts.Default or minVal, minVal, maxVal)

            local row, inner, stroke = createRowBase(pageFrame, false, 50)
            local titleObj = attachLabels(inner, opts.Name, nil)
            titleObj.Size = UDim2.new(1, -135, 0, 20)
            titleObj.Position = UDim2.fromOffset(12, 6)
            registerRow(inner, stroke, titleObj, nil)

            local valLabel = Instance.new("TextLabel")
            valLabel.Name = "ValueLabel"
            valLabel.Size = UDim2.fromOffset(120, 20)
            valLabel.AnchorPoint = Vector2.new(1, 0)
            valLabel.Position = UDim2.new(1, -12, 0, 6)
            valLabel.BackgroundTransparency = 1
            valLabel.Font = Enum.Font.GothamMedium
            valLabel.Text = tostring(currentVal) .. suffix
            valLabel.TextSize = 12
            valLabel.TextColor3 = Color3.fromRGB(186, 198, 220)
            valLabel.TextXAlignment = Enum.TextXAlignment.Right
            valLabel.Parent = inner

            local tube = Instance.new("Frame")
            tube.Name = "Tube"
            tube.Size = UDim2.new(1, -24, 0, 6)
            tube.Position = UDim2.fromOffset(12, 32)
            tube.BackgroundColor3 = Color3.fromRGB(30, 35, 48)
            tube.BackgroundTransparency = 0.50
            tube.Parent = inner

            local tubeCorner = Instance.new("UICorner")
            tubeCorner.CornerRadius = UDim.new(0, 3)
            tubeCorner.Parent = tube

            local tubeStroke = Instance.new("UIStroke")
            tubeStroke.Thickness = 1
            tubeStroke.Color = Color3.fromRGB(255, 255, 255)
            tubeStroke.Transparency = 0.94
            tubeStroke.Parent = tube

            local range = (maxVal > minVal) and (maxVal - minVal) or 1
            local initialPct = (currentVal - minVal) / range

            local fill = Instance.new("Frame")
            fill.Name = "Fill"
            fill.Size = UDim2.new(initialPct, 0, 1, 0)
            fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            fill.BorderSizePixel = 0
            fill.Parent = tube

            local fillCorner = Instance.new("UICorner")
            fillCorner.CornerRadius = UDim.new(0, 3)
            fillCorner.Parent = fill

            local fillGrad = Instance.new("UIGradient")
            fillGrad.Color = currentColorSequence
            fillGrad.Parent = fill
            RegisterAccent(function(_, seq)
                fillGrad.Color = seq
            end)

            local thumb = Instance.new("Frame")
            thumb.Name = "Thumb"
            thumb.Size = UDim2.fromOffset(14, 14)
            thumb.AnchorPoint = Vector2.new(0.5, 0.5)
            thumb.Position = UDim2.new(initialPct, 0, 0.5, 0)
            thumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            thumb.BackgroundTransparency = 0.15
            thumb.Parent = tube

            local thumbCorner = Instance.new("UICorner")
            thumbCorner.CornerRadius = UDim.new(0, 7)
            thumbCorner.Parent = thumb

            local thumbStroke = Instance.new("UIStroke")
            thumbStroke.Thickness = 1.2
            thumbStroke.Color = currentTheme.C1
            thumbStroke.Transparency = 0.35
            thumbStroke.Parent = thumb
            RegisterAccent(function(theme)
                thumbStroke.Color = theme.C1
            end)

            local isDraggingSlider = false

            local function updateSliderPct(pct, suppressCallback)
                pct = math.clamp(pct, 0, 1)
                local snapped = minVal + math.floor(pct * range / step + 0.5) * step
                snapped = math.clamp(tonumber(string.format("%.4f", snapped)), minVal, maxVal)
                local changed = snapped ~= currentVal
                currentVal = snapped

                local clampedPct = (currentVal - minVal) / range
                valLabel.Text = tostring(currentVal) .. suffix

                TweenService:Create(fill, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Size = UDim2.new(clampedPct, 0, 1, 0)
                }):Play()

                TweenService:Create(thumb, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Position = UDim2.new(clampedPct, 0, 0.5, 0)
                }):Play()

                if changed and not suppressCallback then
                    safeSpawn(opts.Callback, currentVal)
                end
            end

            inner.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    isDraggingSlider = true
                    pageFrame.ScrollingEnabled = false
                    local mouseX = input.Position.X
                    local tubeLeft = tube.AbsolutePosition.X
                    local tubeWidth = tube.AbsoluteSize.X
                    updateSliderPct((mouseX - tubeLeft) / tubeWidth)
                end
            end)

            mainMaid:GiveTask(UserInputService.InputChanged:Connect(function(input)
                if isDraggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                    local mouseX = input.Position.X
                    local tubeLeft = tube.AbsolutePosition.X
                    local tubeWidth = tube.AbsoluteSize.X
                    updateSliderPct((mouseX - tubeLeft) / tubeWidth)
                end
            end))

            mainMaid:GiveTask(UserInputService.InputEnded:Connect(function(input)
                if isDraggingSlider and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
                    isDraggingSlider = false
                    pageFrame.ScrollingEnabled = true
                end
            end))

            local sliderApi = {}

            function sliderApi:Set(val, suppressCallback)
                val = math.clamp(val, minVal, maxVal)
                local pct = (val - minVal) / range
                updateSliderPct(pct, suppressCallback)
            end

            function sliderApi:Get()
                return currentVal
            end

            return sliderApi
        end

        -- Widget: Button
        function SecApi:Button(opts)
            opts = opts or {}
            local hasDesc = (opts.Desc and opts.Desc ~= "")
            local row, inner, stroke = createRowBase(pageFrame, hasDesc)
            local titleObj, descObj = attachLabels(inner, opts.Name, opts.Desc)
            registerRow(inner, stroke, titleObj, descObj)

            local sweepFrame = Instance.new("Frame")
            sweepFrame.Name = "Sweep"
            sweepFrame.Size = UDim2.new(1, 0, 1, 0)
            sweepFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            sweepFrame.BackgroundTransparency = 0
            sweepFrame.BorderSizePixel = 0
            sweepFrame.Parent = inner

            local sweepCorner = Instance.new("UICorner")
            sweepCorner.CornerRadius = UDim.new(0, 6)
            sweepCorner.Parent = sweepFrame

            local sweepGrad = Instance.new("UIGradient")
            sweepGrad.Offset = Vector2.new(-1, 0)
            sweepGrad.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.40, 1),
                NumberSequenceKeypoint.new(0.50, 0.75),
                NumberSequenceKeypoint.new(0.60, 1),
                NumberSequenceKeypoint.new(1, 1),
            })
            sweepGrad.Parent = sweepFrame

            local btnClick = Instance.new("TextButton")
            btnClick.Size = UDim2.new(1, 0, 1, 0)
            btnClick.BackgroundTransparency = 1
            btnClick.Text = ""
            btnClick.Parent = inner

            btnClick.MouseButton1Click:Connect(function()
                inner.Position = UDim2.fromOffset(0, 1)
                task.delay(0.08, function()
                    inner.Position = UDim2.fromOffset(0, 0)
                end)

                sweepGrad.Offset = Vector2.new(-1, 0)
                local sweepTween = TweenService:Create(sweepGrad, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Offset = Vector2.new(1, 0)
                })
                sweepTween:Play()
                sweepTween.Completed:Connect(function()
                    sweepGrad.Offset = Vector2.new(-1, 0)
                end)

                safeSpawn(opts.Callback)
            end)
        end

        -- Widget: Dropdown
        function SecApi:Dropdown(opts)
            opts = opts or {}
            local optionsList = opts.Options or {}
            local selectedVal = opts.Default or optionsList[1] or ""
            local isOpen = false
            local baseHeight = 40

            local row, inner, stroke = createRowBase(pageFrame, false, baseHeight)
            row.ClipsDescendants = true
            inner.ClipsDescendants = true

            local titleObj = attachLabels(inner, opts.Name, nil)
            titleObj.Size = UDim2.new(0.50, 0, 0, baseHeight)
            registerRow(inner, stroke, titleObj, nil)

            local dropdownDisplay = Instance.new("Frame")
            dropdownDisplay.Name = "DropdownDisplay"
            dropdownDisplay.Size = UDim2.new(0.46, 0, 0, baseHeight)
            dropdownDisplay.AnchorPoint = Vector2.new(1, 0)
            dropdownDisplay.Position = UDim2.new(1, -12, 0, 0)
            dropdownDisplay.BackgroundTransparency = 1
            dropdownDisplay.Parent = inner

            local selectedLabel = Instance.new("TextLabel")
            selectedLabel.Name = "SelectedLabel"
            selectedLabel.Size = UDim2.new(1, -22, 1, 0)
            selectedLabel.BackgroundTransparency = 1
            selectedLabel.Font = Enum.Font.GothamMedium
            selectedLabel.Text = tostring(selectedVal)
            selectedLabel.TextSize = 12
            selectedLabel.TextColor3 = Color3.fromRGB(236, 243, 255)
            selectedLabel.TextXAlignment = Enum.TextXAlignment.Right
            selectedLabel.Parent = dropdownDisplay

            local arrowLabel = Instance.new("TextLabel")
            arrowLabel.Name = "Arrow"
            arrowLabel.Size = UDim2.fromOffset(16, 16)
            arrowLabel.AnchorPoint = Vector2.new(1, 0.5)
            arrowLabel.Position = UDim2.new(1, 0, 0.5, 0)
            arrowLabel.BackgroundTransparency = 1
            arrowLabel.Font = Enum.Font.GothamMedium
            arrowLabel.Text = "v"
            arrowLabel.TextSize = 11
            arrowLabel.TextColor3 = Color3.fromRGB(186, 198, 220)
            arrowLabel.Parent = dropdownDisplay

            local optionsHolder = Instance.new("Frame")
            optionsHolder.Name = "OptionsHolder"
            optionsHolder.Position = UDim2.fromOffset(8, baseHeight + 4)
            optionsHolder.Size = UDim2.new(1, -16, 0, #optionsList * 30)
            optionsHolder.BackgroundTransparency = 1
            optionsHolder.Parent = inner

            local optionsLayout = Instance.new("UIListLayout")
            optionsLayout.FillDirection = Enum.FillDirection.Vertical
            optionsLayout.SortOrder = Enum.SortOrder.LayoutOrder
            optionsLayout.Padding = UDim.new(0, 2)
            optionsLayout.Parent = optionsHolder

            local function toggleDropdown(openState)
                isOpen = openState
                local expandedHeight = baseHeight + 8 + (#optionsList * 30)
                local targetHeight = isOpen and expandedHeight or baseHeight

                TweenService:Create(row, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                    Size = UDim2.new(1, 0, 0, targetHeight)
                }):Play()

                TweenService:Create(arrowLabel, TweenInfo.new(0.30, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                    Rotation = isOpen and 180 or 0
                }):Play()
            end

            local dropdownApi = {}

            local function rebuildOptionButtons()
                for _, child in ipairs(optionsHolder:GetChildren()) do
                    if child:IsA("TextButton") then
                        child:Destroy()
                    end
                end

                for idx, optName in ipairs(optionsList) do
                    local optBtn = Instance.new("TextButton")
                    optBtn.Name = "Opt_" .. tostring(optName)
                    optBtn.Size = UDim2.new(1, 0, 0, 28)
                    optBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                    optBtn.BackgroundTransparency = 0.97
                    optBtn.Font = Enum.Font.GothamMedium
                    optBtn.Text = "   " .. tostring(optName)
                    optBtn.TextSize = 12
                    optBtn.TextColor3 = (optName == selectedVal) and Color3.fromRGB(236, 243, 255) or Color3.fromRGB(186, 198, 220)
                    optBtn.TextXAlignment = Enum.TextXAlignment.Left
                    optBtn.AutoButtonColor = false
                    optBtn.LayoutOrder = idx
                    optBtn.Parent = optionsHolder

                    local optCorner = Instance.new("UICorner")
                    optCorner.CornerRadius = UDim.new(0, 4)
                    optCorner.Parent = optBtn

                    optBtn.MouseEnter:Connect(function()
                        TweenService:Create(optBtn, TweenInfo.new(0.15), { BackgroundTransparency = 0.90 }):Play()
                    end)

                    optBtn.MouseLeave:Connect(function()
                        TweenService:Create(optBtn, TweenInfo.new(0.15), { BackgroundTransparency = 0.97 }):Play()
                    end)

                    optBtn.MouseButton1Click:Connect(function()
                        dropdownApi:Set(optName)
                        toggleDropdown(false)
                    end)
                end
            end

            rebuildOptionButtons()

            local headerClick = Instance.new("TextButton")
            headerClick.Size = UDim2.new(1, 0, 0, baseHeight)
            headerClick.BackgroundTransparency = 1
            headerClick.Text = ""
            headerClick.Parent = inner

            headerClick.MouseButton1Click:Connect(function()
                toggleDropdown(not isOpen)
            end)

            function dropdownApi:Set(val, suppressCallback)
                selectedVal = val
                selectedLabel.Text = tostring(val)
                rebuildOptionButtons()
                if not suppressCallback then
                    safeSpawn(opts.Callback, selectedVal)
                end
            end

            function dropdownApi:Get()
                return selectedVal
            end

            function dropdownApi:SetOptions(newOpts)
                optionsList = newOpts or {}
                if not table.find(optionsList, selectedVal) then
                    selectedVal = optionsList[1] or ""
                    selectedLabel.Text = tostring(selectedVal)
                end
                optionsHolder.Size = UDim2.new(1, -16, 0, #optionsList * 30)
                rebuildOptionButtons()
                if isOpen then
                    toggleDropdown(true)
                end
            end

            return dropdownApi
        end

        -- Widget: Keybind
        function SecApi:Keybind(opts)
            opts = opts or {}
            local boundKey = opts.Default or Enum.KeyCode.F
            local isListening = false

            local row, inner, stroke = createRowBase(pageFrame, false)
            local titleObj = attachLabels(inner, opts.Name, nil)
            registerRow(inner, stroke, titleObj, nil)

            local chip = Instance.new("Frame")
            chip.Name = "KeyChip"
            chip.Size = UDim2.fromOffset(78, 24)
            chip.AnchorPoint = Vector2.new(1, 0.5)
            chip.Position = UDim2.new(1, -12, 0.5, 0)
            chip.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            chip.BackgroundTransparency = 0.95
            chip.Parent = inner

            local chipCorner = Instance.new("UICorner")
            chipCorner.CornerRadius = UDim.new(0, 6)
            chipCorner.Parent = chip

            local chipStroke = Instance.new("UIStroke")
            chipStroke.Thickness = 1
            chipStroke.Color = Color3.fromRGB(255, 255, 255)
            chipStroke.Transparency = 0.88
            chipStroke.Parent = chip

            local chipLabel = Instance.new("TextLabel")
            chipLabel.Size = UDim2.new(1, 0, 1, 0)
            chipLabel.BackgroundTransparency = 1
            chipLabel.Font = Enum.Font.GothamMedium
            chipLabel.Text = boundKey.Name
            chipLabel.TextSize = 11
            chipLabel.TextColor3 = Color3.fromRGB(236, 243, 255)
            chipLabel.Parent = chip

            local chipButton = Instance.new("TextButton")
            chipButton.Size = UDim2.new(1, 0, 1, 0)
            chipButton.BackgroundTransparency = 1
            chipButton.Text = ""
            chipButton.Parent = chip

            chipButton.MouseButton1Click:Connect(function()
                if isListening then return end
                isListening = true
                isKeybindListeningGlobal = true
                chipLabel.Text = "..."
                TweenService:Create(chipStroke, TweenInfo.new(0.2), { Color = currentTheme.C1, Transparency = 0.3 }):Play()
            end)

            mainMaid:GiveTask(UserInputService.InputBegan:Connect(function(input, gpe)
                if isListening then
                    if input.UserInputType == Enum.UserInputType.Keyboard then
                        if input.KeyCode == Enum.KeyCode.Escape then
                            chipLabel.Text = boundKey.Name
                        else
                            boundKey = input.KeyCode
                            chipLabel.Text = boundKey.Name
                            safeSpawn(opts.Changed, boundKey)
                        end
                        isListening = false
                        task.defer(function()
                            isKeybindListeningGlobal = false
                        end)
                        TweenService:Create(chipStroke, TweenInfo.new(0.2), { Color = Color3.fromRGB(255, 255, 255), Transparency = 0.88 }):Play()
                    end
                else
                    if not gpe and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == boundKey then
                        safeSpawn(opts.Callback, boundKey)
                    end
                end
            end))

            local keybindApi = {}

            function keybindApi:Set(newKey)
                boundKey = newKey
                chipLabel.Text = boundKey.Name
            end

            function keybindApi:Get()
                return boundKey
            end

            return keybindApi
        end

        -- Widget: Label
        function SecApi:Label(textString)
            local row, inner, stroke = createRowBase(pageFrame, false)
            local titleObj = attachLabels(inner, textString, nil)
            titleObj.TextColor3 = Color3.fromRGB(186, 198, 220)
            registerRow(inner, stroke, titleObj, nil)
        end

        return SecApi
    end

    return TabApi
end

-- ------------------------------------------------------------------------------
-- Open / Close Transition & Splinter Physics
-- ------------------------------------------------------------------------------
local isAnimatingTransition = false

function UI:Toggle(targetState)
    if isAnimatingTransition then return end
    if targetState == nil then
        targetState = not UI.Visible
    end
    if targetState == UI.Visible then return end

    isAnimatingTransition = true

    if targetState then
        UI.Visible = true
        container.Visible = true

        TweenService:Create(blurEffect, TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = UI.Frost
        }):Play()

        local containerCenter = Vector2.new(340, 220)
        local totalSlabs = #allSlabs
        local landedCount = 0

        for idx, slab in ipairs(allSlabs) do
            local slabCenter = Vector2.new(slab.Base.X.Offset + slab.Root.Size.X.Offset / 2, slab.Base.Y.Offset + slab.Root.Size.Y.Offset / 2)
            local outward = slabCenter - containerCenter
            outward = (outward.Magnitude < 1) and Vector2.new(0, -1) or outward.Unit

            local startOffset = outward * 220
            local rotSign = (idx % 2 == 1) and 1 or -1

            slab.Locked = true
            slab.Sweeping = true
            slab.Root.Position = UDim2.new(slab.Base.X.Scale, slab.Base.X.Offset + startOffset.X, slab.Base.Y.Scale, slab.Base.Y.Offset + startOffset.Y)
            slab.Root.Rotation = rotSign * 14
            slab.Scale.Scale = 0.90
            slab.Surface.BackgroundTransparency = UI.TintAlpha
            for _, layer in ipairs(slab.Layers) do
                layer.Visible = true
            end
            slab.Content.Visible = false
            slab.RimStroke.Transparency = 0
            slab.InnerStroke.Transparency = 0.93
            for _, fStroke in ipairs(slab.FringeStrokes) do
                fStroke.Transparency = 0.72
            end
            slab.Specular.Offset = Vector2.new(-1, 0)

            task.delay((idx - 1) * 0.06, function()
                local moveTween = TweenService:Create(slab.Root, TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                    Position = slab.Base,
                    Rotation = 0,
                })
                TweenService:Create(slab.Scale, TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                    Scale = 1,
                }):Play()

                moveTween.Completed:Connect(function()
                    slab.Content.Visible = true
                    slab.Locked = false
                    slab.Blend = 0
                    slab.LastOffset = Vector2.new(9999, 9999)

                    local sweep = TweenService:Create(slab.Specular, TweenInfo.new(0.50, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                        Offset = Vector2.new(1, 0)
                    })
                    sweep.Completed:Connect(function()
                        slab.Sweeping = false
                    end)
                    sweep:Play()

                    landedCount = landedCount + 1
                    if landedCount == totalSlabs then
                        isAnimatingTransition = false
                    end
                end)
                moveTween:Play()
            end)
        end
    else
        for sIdx = 1, 26 do
            local randomSlab = allSlabs[math.random(1, #allSlabs)]
            local absP = randomSlab.Root.AbsolutePosition
            local absS = randomSlab.Root.AbsoluteSize

            local randX = absP.X + math.random(8, math.max(10, absS.X - 8))
            local randY = absP.Y + math.random(8, math.max(10, absS.Y - 8))

            local splinter = Instance.new("Frame")
            splinter.Name = "Splinter"
            splinter.AnchorPoint = Vector2.new(0.5, 0.5)
            splinter.Size = UDim2.fromOffset(math.random(3, 7), math.random(18, 60))
            splinter.Position = UDim2.fromOffset(randX, randY + guiInset.Y)
            splinter.ZIndex = 50
            splinter.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            splinter.BackgroundTransparency = 0.50
            splinter.Rotation = math.random(-180, 180)
            splinter.BorderSizePixel = 0
            splinter.Parent = splinterLayer

            local sCorner = Instance.new("UICorner")
            sCorner.CornerRadius = UDim.new(0, 2)
            sCorner.Parent = splinter

            local sStroke = Instance.new("UIStroke")
            sStroke.Thickness = 1
            sStroke.Color = currentTheme.C1
            sStroke.Transparency = 0.50
            sStroke.Parent = splinter

            local scatterAngle = math.rad(math.random(0, 360))
            local scatterDist = math.random(180, 340)
            local endPos = UDim2.fromOffset(randX + math.cos(scatterAngle) * scatterDist, randY + guiInset.Y + math.sin(scatterAngle) * scatterDist)
            local endRot = splinter.Rotation + math.random(-180, 180)

            local spinTween = TweenService:Create(splinter, TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                Position = endPos,
                Rotation = endRot,
                BackgroundTransparency = 1,
            })
            local strokeFade = TweenService:Create(sStroke, TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                Transparency = 1,
            })

            spinTween:Play()
            strokeFade:Play()

            spinTween.Completed:Connect(function()
                splinter:Destroy()
            end)
        end

        local fade = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        for _, slab in ipairs(allSlabs) do
            slab.Locked = true
            slab.Content.Visible = false
            for _, layer in ipairs(slab.Layers) do
                layer.Visible = false
            end
            TweenService:Create(slab.Surface, fade, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(slab.RimStroke, fade, { Transparency = 1 }):Play()
            TweenService:Create(slab.InnerStroke, fade, { Transparency = 1 }):Play()
            for _, fStroke in ipairs(slab.FringeStrokes) do
                TweenService:Create(fStroke, fade, { Transparency = 1 }):Play()
            end
        end

        TweenService:Create(blurEffect, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = 0
        }):Play()

        task.delay(0.26, function()
            container.Visible = false
            UI.Visible = false
            isAnimatingTransition = false
        end)
    end
end

-- ------------------------------------------------------------------------------
-- Toggle Key Listener
-- ------------------------------------------------------------------------------
mainMaid:GiveTask(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or isKeybindListeningGlobal then return end
    if input.KeyCode == UI.ToggleKey then
        UI:Toggle()
    end
end))

-- ------------------------------------------------------------------------------
-- Per-Frame Update (RenderStepped)
-- ------------------------------------------------------------------------------
local virtualLight = Vector2.new(0, 0)
local fpsFrameCount = 0
local fpsTimeElapsed = 0

mainMaid:GiveTask(RunService.RenderStepped:Connect(function(dt)
    updateOrb(dt)
    if not UI.Visible then return end

    local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
    if vp.X <= 0 or vp.Y <= 0 then return end

    fpsFrameCount = fpsFrameCount + 1
    fpsTimeElapsed = fpsTimeElapsed + dt
    if fpsTimeElapsed >= 0.50 then
        local currentFPS = math.floor(fpsFrameCount / fpsTimeElapsed)
        fpsFrameCount = 0
        fpsTimeElapsed = 0

        local currentPing = 0
        pcall(function()
            currentPing = math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue())
        end)

        fpsChip.Text = string.format("FPS %03d", math.clamp(currentFPS, 0, 999))
        pingChip.Text = string.format("PING %02d", math.clamp(currentPing, 0, 999))

        local up = math.floor(os.clock() - sessionStart)
        dockClock.Text = string.format("%02d:%02d:%02d", up // 3600, (up % 3600) // 60, up % 60)
    end

    local mousePos = UserInputService:GetMouseLocation() - guiInset
    local clampedDt = math.clamp(dt, 0, 0.10)
    local lightLerpFactor = 1 - (1 - 0.18) ^ (clampedDt * 60)
    virtualLight = virtualLight:Lerp(mousePos, lightLerpFactor)

    local vpCenter = vp / 2
    local norm = Vector2.new((mousePos.X - vpCenter.X) / vpCenter.X, (mousePos.Y - vpCenter.Y) / vpCenter.Y)
    local activeScale = containerScale.Scale

    local wave = 0.50 + 0.50 * math.sin(os.clock() * 4.5)
    pulseDot.BackgroundTransparency = 0.20 + 0.55 * wave

    for _, slab in ipairs(allSlabs) do
        local lagAlpha = 1 - (1 - slab.Lag) ^ (clampedDt * 60)
        slab.Follow = slab.Follow:Lerp(containerPos, lagAlpha)

        if not slab.Locked then
            if rimState ~= "Idle" then
                slab.RimStroke.Transparency = 0.05 + 0.45 * wave
            end
            slab.Blend = math.min(1, slab.Blend + clampedDt * 5)
            local inertia = (slab.Follow - containerPos) / activeScale
            local parallax = UI.Parallax and (norm * slab.Depth) or Vector2.new(0, 0)
            local totalOffset = (parallax + inertia) * slab.Blend

            if (totalOffset - slab.LastOffset).Magnitude >= 0.05 then
                slab.LastOffset = totalOffset
                slab.Root.Position = UDim2.new(
                    slab.Base.X.Scale,
                    slab.Base.X.Offset + totalOffset.X,
                    slab.Base.Y.Scale,
                    slab.Base.Y.Offset + totalOffset.Y
                )
            end
        end

        local slabAbsCentre = slab.Root.AbsolutePosition + slab.Root.AbsoluteSize / 2
        local slabAbsWidth = math.max(1, slab.Root.AbsoluteSize.X)

        if not slab.Sweeping then
            local specOffset = math.clamp((virtualLight.X - slabAbsCentre.X) / slabAbsWidth, -1, 1)
            slab.Specular.Offset = Vector2.new(specOffset, 0)
        end

        local deltaX = virtualLight.X - slabAbsCentre.X
        local deltaY = virtualLight.Y - slabAbsCentre.Y
        local angleDeg = math.deg(math.atan2(deltaY, deltaX))

        slab.Rim.Rotation = angleDeg
        for _, fGrad in ipairs(slab.Fringe) do
            fGrad.Rotation = angleDeg
        end
    end
end))

-- ------------------------------------------------------------------------------
-- Teardown API
-- ------------------------------------------------------------------------------
function UI:Destroy()
    mainMaid:Destroy()
    genv.__TwoKPrism = nil
end

genv.__TwoKPrism = UI

container.Visible = false

-- ==============================================================================
-- Library API (served by 2K AI as /prism.luau)
-- local UI = loadstring(game:HttpGet(".../prism.luau"))()
-- UI:SetTitle("2K | Game")  local T = UI:Tab("FARM")  local S = T:Section("AUTO")
-- S:Toggle / S:Slider / S:Dropdown / S:Button / S:Keybind / S:Label   then UI:Toggle(true)
-- ==============================================================================
function UI:SetTitle(text)
    titleLabel.Text = tostring(text or CONFIG.Title)
end

-- Ready-made SETTINGS tab: theme, scale, frost, glass, parallax, toggle key, destroy
function UI:AddSettingsTab()
    local settingsTab = UI:Tab("SETTINGS")
    local settingsSection = settingsTab:Section("WINDOW")

    settingsSection:Dropdown({
        Name = "ชุดสีธีม (THEME)",
        Options = { "Green", "Forest", "Mint", "Emerald" },
        Default = UI.CurrentThemeName,
        Callback = function(themeName)
            UI:SetAccent(themeName)
            UI:SetStatus("เปลี่ยนชุดสีธีมเป็น: " .. themeName)
            UI:Notify({
                Title = "THEME CHANGED",
                Text = "ใช้โทนสี " .. themeName .. " กับทุกองค์ประกอบแล้ว",
                Duration = 3,
            })
        end,
    })

    settingsSection:Slider({
        Name = "ขนาดหน้าต่าง UI (UI SCALE)",
        Min = 40,
        Max = 150,
        Step = 5,
        Default = math.floor(userScaleMultiplier * 100 + 0.5),
        Suffix = "%",
        Callback = function(val)
            userScaleMultiplier = val / 100
            updateViewportScaling()
            saveSettings()
            UI:SetStatus("ปรับขนาด UI เป็น: " .. val .. "%")
        end,
    })

    settingsSection:Slider({
        Name = "ระดับความเบลอ (FROST)",
        Min = 0,
        Max = 24,
        Step = 1,
        Default = UI.Frost,
        Suffix = " px",
        Callback = function(val)
            UI.Frost = val
            saveSettings()
            if blurEffect and UI.Visible then
                blurEffect.Size = val
            end
            UI:SetStatus("ปรับค่าความเบลอพื้นหลังเป็น: " .. val .. " px")
        end,
    })

    settingsSection:Slider({
        Name = "ความโปร่งใสกระจก (GLASS)",
        Min = 5,
        Max = 70,
        Step = 1,
        Default = math.floor(UI.TintAlpha * 100 + 0.5),
        Suffix = "%",
        Callback = function(val)
            UI.TintAlpha = val / 100
            saveSettings()
            for _, surf in ipairs(allSurfaces) do
                surf.BackgroundTransparency = UI.TintAlpha
            end
            UI:SetStatus("ปรับระดับความเข้มกระจกเป็น: " .. val .. "%")
        end,
    })

    settingsSection:Toggle({
        Name = "เอฟเฟกต์พารัลแลกซ์ 3 มิติ (PARALLAX)",
        Desc = "เปิด/ปิด การเคลื่อนไหวมิติตามตำแหน่งเคอร์เซอร์",
        Default = UI.Parallax,
        Count = false,
        Crack = false,
        Callback = function(val)
            UI.Parallax = val
            saveSettings()
            UI:SetStatus("ระบบพารัลแลกซ์ 3 มิติ: " .. (val and "เปิดใช้งาน" or "ปิดการทำงาน"))
        end,
    })

    settingsSection:Keybind({
        Name = "ปุ่มเปิด/ปิดเมนู (TOGGLE KEY)",
        Default = UI.ToggleKey,
        Changed = function(newKey)
            UI.ToggleKey = newKey
            saveSettings()
            UI:Notify({
                Title = "TOGGLE KEY",
                Text = "เปลี่ยนปุ่มเปิด/ปิดเมนูเป็น " .. newKey.Name,
                Duration = 3,
            })
        end,
    })

    settingsSection:Button({
        Name = "ทำลายสคริปต์ (DESTROY UI)",
        Desc = "ปิดการทำงาน ลบอินเทอร์เฟซ และคืนค่าทรัพยากรทั้งหมด",
        Callback = function()
            UI:Destroy()
        end,
    })
    return settingsTab
end

return UI
end
-- ===== END EMBEDDED PRISM UI LIBRARY =====

local UI: any = (function()
    local TS=game:GetService("TweenService")
    local Core=game:GetService("CoreGui")
    local PlayerGui=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local preview=env.__MoyXHubUIOnly
    if preview then pcall(function() preview:Destroy() end);env.__MoyXHubUIOnly=nil end
    local u:any=loadPrism()
    local root=Core:FindFirstChild("TwoKPrism") or PlayerGui:FindFirstChild("TwoKPrism")
    if not root then
        root=Core:WaitForChild("TwoKPrism",5) or PlayerGui:WaitForChild("TwoKPrism",5)
    end
    assert(root,"Prism UI root unavailable in CoreGui and PlayerGui")
    local c=root:WaitForChild("Container") :: Frame
    local orb=root:WaitForChild("PrismOrb") :: Frame
    local green=Color3.fromRGB(45,210,105)
    local greenLight=Color3.fromRGB(145,255,185)
    local white=Color3.fromRGB(235,255,242)
    local con:{RBXScriptConnection}={}
    local function bind(signal:RBXScriptSignal,fn:any) table.insert(con,signal:Connect(fn)) end
    local function gradient(obj:Instance)
        local gr=Instance.new("UIGradient");gr.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,white),ColorSequenceKeypoint.new(.48,green),ColorSequenceKeypoint.new(1,greenLight)});gr.Rotation=25;gr.Parent=obj
    end
    local function mark(parent:GuiObject,name:string,n:number,z:number)
        local l=Instance.new("TextLabel");l.Name=name;l.BackgroundTransparency=1;l.Size=UDim2.fromScale(1,1);l.Text="K";l.Font=Enum.Font.GothamBlack;l.TextSize=n;l.TextColor3=Color3.new(1,1,1);l.ZIndex=z;l.Parent=parent;gradient(l)
    end
    local function style(v:Instance)
        if v:IsA("GuiObject") and (v.Name=="Sheen" or v.Name=="Specular" or v.Name=="Noise") then v.Visible=false
        elseif v:IsA("Frame") and v.Name=="Surface" then v.BackgroundColor3=Color3.fromRGB(10,29,19);v.BackgroundTransparency=.09
        elseif v:IsA("UIGradient") and (v.Parent and (v.Parent:IsA("UIStroke") or v.Parent.Name=="Title")) then v.Color=ColorSequence.new(green,greenLight)
        elseif v:IsA("TextLabel") or v:IsA("TextButton") then
            local v:any=v
            if v.Font==Enum.Font.Michroma or v.Name=="SecLabel" then v.Font=Enum.Font.SourceSansSemibold end
            if v.Name=="SecLabel" then v.TextSize=16 end
            if v.Name=="Desc" then v.Font=Enum.Font.SourceSans;v.TextSize=13 end
            if v.Name=="Title" and v.Parent and v.Parent.Name=="Inner" then v.Font=Enum.Font.SourceSansSemibold;v.TextSize=15 end
        end
    end
    u:SetAccent("Green");u.Parallax=false;u.ToggleKey=Enum.KeyCode.LeftAlt
    local title=root:FindFirstChild("Title",true) :: TextLabel
    assert(title and title.Parent,"Prism UI: Title missing")
    local hdr=title.Parent :: Frame
    local prismMark=hdr:FindFirstChild("PrismMark") :: Frame
    if prismMark then
        for _,v in ipairs(prismMark:GetChildren()) do if v:IsA("GuiObject") then v.Visible=false end end
        mark(prismMark,"MoyMark",19,prismMark.ZIndex+4)
    end
    for _,name in ipairs({"SplitA","SplitB","Face","Orbit","OrbNoise","Shine"}) do local v=orb:FindFirstChild(name);if v and v:IsA("GuiObject") then v.Visible=false end end
    mark(orb,"MoyOrbLogo",25,orb.ZIndex+12)
    local setTitle=u.SetTitle
    u.SetTitle=function(self:any,_name:string)
        setTitle(self,_name)
        title.Font=Enum.Font.SourceSansBold;title.TextSize=20;title.TextColor3=white;title.TextScaled=false;title.TextTruncate=Enum.TextTruncate.AtEnd
    end
    u:SetTitle("K | คนใต้เนทีฟ")
    local effects=root:FindFirstChild("SplinterLayer")
    if effects then
        local function quiet(v:Instance) if v:IsA("GuiObject") then v.Visible=false end end
        for _,v in ipairs(effects:GetDescendants()) do quiet(v) end;bind(effects.DescendantAdded,quiet)
    end
    local rc=hdr:FindFirstChild("RightControls") :: Frame
    assert(rc,"Prism UI: RightControls missing")
    local ll=rc:FindFirstChildOfClass("UIListLayout")
    if ll then ll.Padding=UDim.new(0,6) end
    rc.Size=UDim2.fromOffset(330,38)
    local function line(parent:GuiObject,x:number,y:number,w:number,h:number,rot:number,col:Color3)
        local a=Instance.new("Frame");a.BackgroundColor3=col;a.BorderSizePixel=0;a.AnchorPoint=Vector2.new(.5,.5);a.Position=UDim2.fromOffset(x,y);a.Size=UDim2.fromOffset(w,h);a.Rotation=rot;a.ZIndex=parent.ZIndex+2;a.Parent=parent;local cr=Instance.new("UICorner");cr.CornerRadius=UDim.new(0,2);cr.Parent=a
    end
    local minus=rc:FindFirstChild("Button_−") :: GuiObject;local plus=rc:FindFirstChild("Button_+") :: GuiObject;if minus then minus.Visible=false end;if plus then plus.Visible=false end
    local defs:any={{"Button_▁","ย่อ","min",Color3.fromRGB(120,245,160)},{"Button_▾","ซ่อน","hide",Color3.fromRGB(75,215,125)},{"Button_✕","ปิด UI","close",Color3.fromRGB(180,255,200)}}
    for _,d in ipairs(defs) do
        local b=rc:FindFirstChild(d[1]) :: TextButton
        if not b then continue end
        b.Size=UDim2.fromOffset(54,36);b.Text="";b.BackgroundColor3=Color3.fromRGB(15,55,32);b.BackgroundTransparency=.08;b.AutoButtonColor=false
        local f=Instance.new("Frame");f.Name="MoyControlDesign";f.Size=UDim2.fromScale(1,1);f.BackgroundTransparency=1;f.ZIndex=b.ZIndex+1;f.Active=false;f.Parent=b
        local col=d[4];local l=Instance.new("TextLabel");l.BackgroundTransparency=1;l.Size=UDim2.new(1,0,0,15);l.Position=UDim2.new(0,0,1,-17);l.Text=d[2];l.Font=Enum.Font.SourceSansSemibold;l.TextSize=13;l.TextColor3=col;l.ZIndex=f.ZIndex+2;l.Parent=f
        if d[3]=="min" then line(f,27,10,13,2,0,col) elseif d[3]=="hide" then line(f,23.5,9,10,2,45,col);line(f,30.5,9,10,2,-45,col) else line(f,27,10,13,2,45,col);line(f,27,10,13,2,-45,col) end
        local st=b:FindFirstChildOfClass("UIStroke");if st then st.Color=col;st.Transparency=.55 end
        bind(b.MouseEnter,function() if b.Parent then TS:Create(b,TweenInfo.new(.15),{BackgroundColor3=Color3.fromRGB(25,90,50)}):Play() end end)
        bind(b.MouseLeave,function() if b.Parent then TS:Create(b,TweenInfo.new(.15),{BackgroundColor3=Color3.fromRGB(15,55,32)}):Play() end end)
    end
    for _,v in ipairs(root:GetDescendants()) do style(v) end
    bind(root.DescendantAdded,function(v) task.defer(function() if v.Parent then style(v) end end) end)
    local base=c.Position
    local tween:Tween?=nil
    local opening=false
    u.Toggle=function(self:any,show:boolean?)
        local yes=if show==nil then not self.Visible else show
        if tween then tween:Cancel();tween=nil end
        if yes then
            if c.Visible and self.Visible and not opening then return end
            self.Visible=true;c.Visible=true
            for _,v in ipairs(c:GetChildren()) do local x=v:FindFirstChild("Content");if x and x:IsA("GuiObject") then x.Visible=true end end
            opening=true;c.Position=base+UDim2.fromOffset(0,42)
            local t=TS:Create(c,TweenInfo.new(.42,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Position=base});tween=t;t:Play()
            t.Completed:Once(function() if tween==t then opening=false;tween=nil end end)
        else
            if not opening then base=c.Position end
            opening=false;self.Visible=false;c.Visible=false;c.Position=base
        end
    end
    u.Root=root
    local oldDestroy=u.Destroy
    u.Destroy=function(self:any)
        for _,v in ipairs(con) do v:Disconnect() end
        if tween then tween:Cancel() end
        oldDestroy(self)
    end
    -- Keep the library's responsive settings; fit smaller displays when possible.
    local cam=workspace.CurrentCamera
    local function fit()
        if not cam then return end
        local v=cam.ViewportSize
        if v.X<760 or v.Y<500 then pcall(function() u:SetScale(math.max(.48,math.min(.95,(v.X-20)/680,(v.Y-20)/440))) end) end
    end
    if cam then bind(cam:GetPropertyChangedSignal("ViewportSize"),fit);fit() end
    u.Visible=false;c.Visible=false
    return u
end)()

env.__MoyXHubUIOnly=UI

local Main = UI:Tab("MAIN")

-- Tutorial Autoplay: visible tutorial guidance only.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local section = Main:Section("Tutorial")
local running = false
local epoch = 0
local activeTool: Tool? = nil
local lastStatus = ""
local toggle: any
local function status(message: string)
    if message == lastStatus then return end
    lastStatus = message
    UI:SetStatus(message)
end
local function stopMotion()
    local held = activeTool
    activeTool = nil
    if held then pcall(function() held:Deactivate() end) end
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root and root:IsA("BasePart") then hum:MoveTo(root.Position) end
        hum:Move(Vector3.zero)
    end
end
local function halt(message: string)
    running = false
    epoch += 1
    stopMotion()
    if toggle then toggle:Set(false, true) end
    status(message)
end
local function visible(obj: Instance): boolean
    local cur: Instance? = obj
    while cur do
        if cur:IsA("GuiObject") and not cur.Visible then return false end
        if cur:IsA("ScreenGui") then return cur.Enabled end
        cur = cur.Parent
    end
    return false
end
local function guidance(): (string, string, string)
    local gui = player:FindFirstChildOfClass("PlayerGui")
    local root = gui and gui:FindFirstChild("NS_TutorialSay")
    local say = root and root:FindFirstChild("Say", true)
    if not say or not visible(say) then return "", "", "" end
    local top = say:FindFirstChild("Top")
    local row = say:FindFirstChild("Row")
    local heading = ""
    local action = ""
    local key = ""
    if top then
        for _,v in ipairs(top:GetChildren()) do
            if v:IsA("TextLabel") and visible(v) then heading = v.Text; break end
        end
    end
    if row then
        for _,v in ipairs(row:GetChildren()) do
            if v:IsA("TextLabel") and visible(v) and v.Text ~= "" then action = v.Text; break end
        end
        local k = row:FindFirstChild("Key")
        if k then
            local label = k:FindFirstChildWhichIsA("TextLabel", true)
            if label and visible(label) then key = label.Text end
        end
    end
    return heading, action, key
end
local function marker(): BasePart?
    local folder = workspace:FindFirstChild("NS_TutorialGuide")
    local spot = folder and folder:FindFirstChild("Spot")
    local part = spot and spot:FindFirstChild("Spot")
    return if part and part:IsA("BasePart") then part else nil
end
local function has(s: string, word: string): boolean
    return string.find(s, word, 1, true) ~= nil
end
-- Shared land vehicle Tween + Noclip (only the player's own driven vehicle).
local vehicleTravelBusy=false
local function drivenVehicle(h:any):any
    local seat=h and h.SeatPart
    local v=seat and seat:FindFirstAncestorOfClass("Model")
    local kind=v and v:GetAttribute("VehicleType")
    if v and v.Parent==workspace:FindFirstChild("Vehicles") and v.PrimaryPart
        and v:GetAttribute("OwnerUserId")==player.UserId and v:GetAttribute("Driver")==player.UserId
        and v:GetAttribute("Impounded")~=true
        and (kind=="Motorbike" or kind=="Bike2T" or kind=="FamilyTrike" or kind=="GiftBike") then
        return v
    end
    return nil
end
local function vehicleFly(target:Vector3,valid:()->boolean,speed:number): (boolean,any)
    if vehicleTravelBusy then return false,"รถกำลังเดินทางในระบบอื่น" end
    local c=player.Character
    local h=c and c:FindFirstChildOfClass("Humanoid")
    local root=c and c:FindFirstChild("HumanoidRootPart")
    local v=drivenVehicle(h)
    if not v or not root or not root:IsA("BasePart") or not h then return false,"ต้องขับรถของตนเองที่รองรับ" end
    local seat=h.SeatPart
    local base=v.PrimaryPart
    local pivot=v:GetPivot()
    local rp=RaycastParams.new()
    rp.FilterType=Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances={v,c}
    rp.RespectCanCollide=true
    local function floor(at:Vector3)
        return workspace:Raycast(at+Vector3.new(0,20,0),Vector3.new(0,-60,0),rp)
    end
    local offset=pivot.Position-root.Position
    local xz=target+Vector3.new(offset.X,0,offset.Z)
    local ground=floor(xz)
    local under=floor(pivot.Position)
    if not ground or not under or ground.Material==Enum.Material.Water or under.Material==Enum.Material.Water or ground.Normal.Y<.65 then return false,"ไม่มีพื้นสำหรับจอดรถ" end
    local clearance=math.clamp(pivot.Position.Y-under.Position.Y,.5,6)
    local dest=Vector3.new(xz.X,ground.Position.Y+clearance,xz.Z)
    local high=math.max(pivot.Position.Y,dest.Y)+12
    local rotation=pivot-pivot.Position
    local saved:{[BasePart]:boolean}={}
    local value=Instance.new("CFrameValue")
    value.Value=pivot
    local tween:Tween?=nil
    local expected=pivot.Position
    local maxDeviation=0
    vehicleTravelBusy=true
    local function ready()
        return valid() and player.Character==c and h.Health>0 and h.SeatPart==seat and drivenVehicle(h)==v
            and not player:GetAttribute("Jailed") and (player:GetAttribute("ArrestState") or "")==""
    end
    local ok,a,b=xpcall(function()
        for _,m in ipairs({v,c}) do
            for _,part in ipairs(m:GetDescendants()) do
                if part:IsA("BasePart") then saved[part]=part.CanCollide;part.CanCollide=false end
            end
        end
        local deadline=os.clock()+120
        for _,point in ipairs({Vector3.new(expected.X,high,expected.Z),Vector3.new(dest.X,high,dest.Z),dest}) do
            if not ready() then return false,"ยกเลิกเดินทางด้วยรถ" end
            local length=(point-expected).Magnitude
            if length>.05 then
                local motion=game:GetService("TweenService"):Create(value,TweenInfo.new(length/math.clamp(speed,1,40),Enum.EasingStyle.Linear),{Value=CFrame.new(point)*rotation})
                tween=motion
                motion:Play()
                repeat
                    game:GetService("RunService").Heartbeat:Wait()
                    if not ready() or os.clock()>deadline then return false,"หยุดเดินทางด้วยรถ" end
                    local deviation=(v:GetPivot().Position-expected).Magnitude
                    maxDeviation=math.max(maxDeviation,deviation)
                    if deviation>9 then return false,"เกมดึงตำแหน่งรถกลับ" end
                    expected=value.Value.Position
                    v:PivotTo(value.Value)
                    base.AssemblyLinearVelocity=Vector3.zero
                    base.AssemblyAngularVelocity=Vector3.zero
                until motion.PlaybackState==Enum.PlaybackState.Completed
                tween=nil
            end
        end
        return true,nil
    end,function(e)return tostring(e)end)
    if tween then tween:Cancel() end
    value:Destroy()
    for part,old in pairs(saved) do if part.Parent then pcall(function()part.CanCollide=old end) end end
    if base and base.Parent then base.AssemblyLinearVelocity=Vector3.zero;base.AssemblyAngularVelocity=Vector3.zero end
    if ok and a==true then
        task.wait(.5)
        local err=(Vector2.new(root.Position.X,root.Position.Z)-Vector2.new(target.X,target.Z)).Magnitude
        vehicleTravelBusy=false
        if not ready() or err>5 then return false,"รถลงจอดไม่ตรงจุดหรือหลุดจากเบาะ" end
        return true,{vehicle=v.Name,distanceError=err,maxDeviation=maxDeviation,speed=math.min(speed,40)}
    end
    vehicleTravelBusy=false
    return false,if ok then b else tostring(a)
end
UI.VehicleTravel={State=function() return {busy=vehicleTravelBusy,available=drivenVehicle(player.Character and player.Character:FindFirstChildOfClass("Humanoid"))~=nil,speed=40} end,
    RunOnce=function(target:Vector3,guard:()->boolean) return vehicleFly(target,guard,40) end}

local function run(id: number)
    local previous = ""
    local attempts = 0
    local actedAt = 0
    local best = math.huge
    local progressAt = os.clock()
    local warpedTarget: BasePart? = nil
    local warpedPosition: Vector3? = nil
    while running and id == epoch and UI.Root.Parent do
        if game.PlaceId ~= 129481103505596 then halt("หยุด: ไม่ใช่แมพนี้"); break end
        local heading, action, key = guidance()
        local signature = heading .. "|" .. action .. "|" .. key
        if previous ~= signature then
            previous = signature
            attempts = 0
            actedAt = 0
            best = math.huge
            progressAt = os.clock()
            warpedTarget = nil
            warpedPosition = nil
        end
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local target = marker()
        if not hum or hum.Health <= 0 or not hrp or not hrp:IsA("BasePart") then
            status("รอตัวละคร")
        elseif heading == "" or action == "" then
            status("รอบทสอน")
        elseif has(action, "เดิน") and target then
            local d = Vector3.new(hrp.Position.X-target.Position.X, 0, hrp.Position.Z-target.Position.Z).Magnitude
            if d < best - .6 then best = d; progressAt = os.clock() end
            if d > 1.8 then
                if char then
                    local position = target.Position
                    if warpedTarget ~= target or not warpedPosition or (position-warpedPosition).Magnitude > 2 then
                        local params = RaycastParams.new()
                        params.FilterType = Enum.RaycastFilterType.Exclude
                        params.FilterDescendantsInstances = {char, target}
                        local floorHit = workspace:Raycast(position + Vector3.new(0, 8, 0), Vector3.new(0, -24, 0), params)
                        if not floorHit or floorHit.Material == Enum.Material.Water or not floorHit.Instance.CanCollide then
                            halt("หยุด: ไม่พบพื้นปลอดภัยที่จุดหมาย"); break
                        end
                        hum:MoveTo(hrp.Position)
                        local landing = Vector3.new(position.X, floorHit.Position.Y + hum.HipHeight + hrp.Size.Y/2, position.Z)
                        if hum.SeatPart then
                            local ok,why=vehicleFly(landing,function()return running and id==epoch end,40)
                            if not ok then halt(tostring(why));break end
                        else
                            char:PivotTo(char:GetPivot() + (landing-hrp.Position))
                        end
                        warpedTarget = target
                        warpedPosition = position
                        progressAt = os.clock()
                        status(heading .. " | วาร์ปไปจุดหมาย")
                    elseif os.clock()-progressAt > 12 then
                        halt("หยุด: เกมไม่ยืนยันตำแหน่ง"); break
                    end
                end
            else
                status(heading .. " | ถึงจุดหมาย")
                if os.clock() - progressAt > 12 then halt("หยุด: รอขั้นตอนถัดไป"); break end
            end
        elseif has(action,"กดค้างไว้") and has(key,"คลิก") then
            local tool = char and char:FindFirstChildOfClass("Tool")
            if not tool or not tool.Enabled then
                status("รออุปกรณ์ตกปลา")
            elseif attempts > 0 and os.clock()-actedAt >= 8 then
                halt("หยุด: เกมไม่ยืนยันการเหวี่ยงเบ็ด"); break
            elseif attempts == 0 then
                attempts = 1
                status(heading .. " | เรียกอุปกรณ์โดยตรง")
                activeTool = tool
                tool:Activate()
                local untilTime = os.clock() + .85
                while running and id == epoch and os.clock() < untilTime do task.wait(.05) end
                if activeTool == tool then activeTool = nil; tool:Deactivate() end
                if not running or id ~= epoch then break end
                actedAt = os.clock()
            else
                status(heading .. " | รอเกมยืนยัน")
            end
        elseif has(action,"ปลากิน") and has(key,"คลิก") then
            local tool = char and char:FindFirstChildOfClass("Tool")
            if not tool or not tool.Enabled then
                status("รออุปกรณ์ตกปลา")
            elseif attempts == 0 then
                attempts = 1
                actedAt = os.clock()
                status(heading .. " | ดึงเบ็ด")
                activeTool = tool
                tool:Activate()
                task.wait(.12)
                if activeTool == tool then
                    activeTool = nil
                    tool:Deactivate()
                end
            elseif os.clock() - actedAt > 8 then
                halt("หยุด: เกมไม่ยืนยันการดึงเบ็ด"); break
            else
                status(heading .. " | รอผลการดึงเบ็ด")
            end
        elseif has(action,"รอ") then
            status(heading .. " | " .. action)
        else
            status("รอผู้เล่น: " .. action)
        end
        task.wait(.25)
    end
    if id == epoch then running=false; stopMotion() end
end
toggle = section:Toggle({
    Name="Tutorial Autoplay",
    Default=false,
    Callback=function(on: boolean)
        if not on then halt("Tutorial Autoplay: ปิด"); return end
        if running then return end
        running=true
        epoch+=1
        local id=epoch
        task.spawn(function()
            local ok, err=pcall(run,id)
            if not ok and id==epoch then
                halt("Tutorial: หยุดเนื่องจากข้อผิดพลาด")
                warn("[MoyXHub Tutorial]",err)
            end
        end)
    end,
})
local originalDestroy=UI.Destroy
UI.Destroy=function(self:any)
    running=false
    epoch+=1
    stopMotion()
    originalDestroy(self)
end

-- Normal rod fishing: real cast, server bite, actual minigame.
do
    local sectionRod=UI:Tab("Rod"):Section("Fishing")
    local busy=false
    local enabled=false
    local generation=0
    local rodToggle:any
    local function loadModule(parent:Instance,name:string):any
        local m=parent:FindFirstChild(name)
        assert(m and m:IsA("ModuleScript"),"Missing module: "..name)
        return require(m)
    end
    local function castOnce(alive:()->boolean,progress:any)
        local rs=game:GetService("ReplicatedStorage")
        local rem=rs:FindFirstChild("Remotes")
        local char=player.Character
        local rod=char and char:FindFirstChildOfClass("Tool")
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health>0 and (not rod or not rod:GetAttribute("RodLevel")) then
            local bag=player:FindFirstChildOfClass("Backpack")
            if bag then
                for _,tool in ipairs(bag:GetChildren()) do
                    if tool:IsA("Tool") and tool:GetAttribute("RodLevel") then
                        hum:EquipTool(tool)
                        task.wait(.4)
                        if tool.Parent==char then rod=tool end
                        break
                    end
                end
            end
        end
        if not rem or not rod or not rod:GetAttribute("RodLevel") or not root or not root:IsA("BasePart") or not hum or hum.Health<=0 then
            return false,"กรุณาถือเบ็ดตกปลา"
        end
        if rod:GetAttribute("CastState") or rod:GetAttribute("Reeling") or player:GetAttribute("AutoFishOn") then
            return false,"มีการตกปลาอยู่แล้ว"
        end
        local countBefore=tonumber(player:GetAttribute("BucketCount")) or 0
        local bucketCapacity=tonumber(player:GetAttribute("BucketCap")) or 0
        if bucketCapacity<=countBefore then return false,"ถังปลาเต็มหรือไม่พร้อม" end
        local function valid()
            return alive() and rod.Parent==char and player.Character==char and hum.Health>0
        end
        local charge=rem:FindFirstChild("FishCharge")
        local cast=rem:FindFirstChild("CastLine")
        local hook=rem:FindFirstChild("HookFish")
        local result=rem:FindFirstChild("MinigameResult")
        local cancel=rem:FindFirstChild("CancelCast")
        local event=rem:FindFirstChild("FishingEvent")
        if not charge or not charge:IsA("RemoteEvent") or not cast or not cast:IsA("RemoteFunction") or not hook or not hook:IsA("RemoteFunction") or not result or not result:IsA("RemoteFunction") or not cancel or not cancel:IsA("RemoteFunction") or not event or not event:IsA("RemoteEvent") then
            return false,"ไม่พบ Remote ตกปลา"
        end
        local rules=loadModule(rs.Shared,"CastRules")
        local config=loadModule(rs.Shared.Config,"Fishing")
        local mini=loadModule(player.PlayerScripts.Fishing,"Minigame")
        local bar=loadModule(player.PlayerScripts.Ui.CentreBar,"CentreBar")
        local gui=player.PlayerGui:FindFirstChild("FishingUI")
        if not gui or mini.isRunning() then return false,"มินิเกมไม่พร้อม" end
        local block=rules.why(player,char,nil,rules.nearHole(root.Position))
        if block then return false,tostring(block) end
        local id:any=nil
        local charging=false
        local completed=false
        local ownMini=false
        local driver:RBXScriptConnection?=nil
        local events:any={}
        local conn=event.OnClientEvent:Connect(function(kind,data)
            if type(data)=="table" then table.insert(events,{kind=kind,data=data}) end
        end)
        local ok,success,detail=xpcall(function()
            local cam=workspace.CurrentCamera
            local look=cam and cam.CFrame.LookVector or root.CFrame.LookVector
            local flat=Vector3.new(look.X,0,look.Z)
            if flat.Magnitude<.001 then return false,"ทิศทางไม่พร้อม" end
            local rods=loadModule(rs.Shared.Config,"Rods")
            local level=tonumber(rod:GetAttribute("RodLevel")) or 1
            local rodConfig=rods.Levels[level]
            if not rodConfig or not rodConfig.cast then return false,"ไม่พบระยะเบ็ด" end
            local minRange,maxRange=rodConfig.cast.min,rodConfig.cast.max
            local ray=RaycastParams.new()
            ray.FilterType=Enum.RaycastFilterType.Exclude
            ray.FilterDescendantsInstances={char}
            ray.IgnoreWater=false
            ray.RespectCanCollide=true
            local function waterAt(d:Vector3,dist:number)
                local pos=root.Position+d*dist
                local hit=workspace:Raycast(pos+Vector3.new(0,10,0),Vector3.new(0,-40,0),ray)
                return hit and hit.Material==Enum.Material.Water and hit.Position or nil
            end
            local direction:Vector3?=nil
            local power=0
            local best=-math.huge
            local nearby=false
            for i=0,31 do
                local a=i*math.pi/16
                local d=rules.aimFor(player,char,Vector3.new(math.cos(a),0,math.sin(a)))
                for _,dist in ipairs({4,6,8,10,12}) do if waterAt(d,dist) then nearby=true;break end end
                for fraction=.25,1,.125 do
                    local dist=minRange+(maxRange-minRange)*fraction
                    if dist<=30 and waterAt(d,dist) and waterAt(d,math.max(1,dist-1)) and waterAt(d,dist+1) then
                        local score=flat.Unit:Dot(d)*2-dist*.035
                        if score>best then best=score;direction=d;power=fraction end
                    end
                end
            end
            if not nearby or not direction then return false,"ไม่พบน้ำใกล้ตัวในระยะเบ็ด" end
            progress("Charging")
            charging=true
            charge:FireServer(true)
            local began=os.clock()
            local duration=tonumber(config.CHARGE_TIME) or 1.2
            while valid() and os.clock()-began<duration*power do task.wait(.02) end
            if not valid() then return false,"หยุดชาร์จ" end
            local reply=cast:InvokeServer(math.clamp((os.clock()-began)/duration,0,1),direction)
            if type(reply)~="table" or not reply.ok or not reply.args or not reply.args.castId then
                return false,type(reply)=="table" and tostring(reply.key) or "Cast failed"
            end
            charging=false
            id=reply.args.castId
            progress("Waiting for bite")
            local bite=false
            local index=1
            local deadline=os.clock()+65
            while valid() and os.clock()<deadline and not bite do
                while index<=#events do
                    local e=events[index];index+=1
                    if e.data.castId==id then
                        if e.kind=="Bite" then bite=true;break end
                        if e.kind=="Lost" or e.kind=="Ended" then return false,tostring(e.data.key or e.kind) end
                    end
                end
                if not bite then task.wait(.03) end
            end
            if not bite or not valid() then return false,"No bite" end
            progress("Hook")
            local h=hook:InvokeServer(id)
            if type(h)~="table" or not h.ok or not h.args or not h.args.params then
                return false,type(h)=="table" and tostring(h.key) or "Hook failed"
            end
            progress("Reeling")
            ownMini=true
            -- Feedback tracking: steer the actual reel using visible game state.
            local lastZone:number?=nil
            local lastFish:number?=nil
            local zoneVelocity=0
            local fishVelocity=0
            local hold=true
            local lastToggle=0
            local started=os.clock()
            local trackedTime=0
            local insideTime=0
            local errorSum=0
            local switches=0
            driver=game:GetService("RunService").Heartbeat:Connect(function(dt)
                if not valid() or os.clock()-started>55 then mini.abort();return end
                if not mini.isRunning() then return end
                local parts=bar.parts()
                if not parts or not parts.zone or not parts.fish then mini.hold(true);return end
                local w=tonumber(parts.width) or 0
                if w<=0 then return end
                local zoneWidth=parts.zone.Size.X.Scale
                if zoneWidth<=0 then return end
                local z=parts.zone.Position.X.Scale+parts.zone.Position.X.Offset/w+zoneWidth/2
                local fish=math.clamp(parts.fish.Position.X.Scale+(parts.fish.Position.X.Offset+parts.fish.Size.X.Offset/2)/w,0,1)
                local step=math.clamp(dt,.008,.1)
                local alpha=1-math.exp(-step/.065)
                if lastZone then
                    zoneVelocity+=alpha*(math.clamp((z-lastZone)/step,-1,1)-zoneVelocity)
                end
                if lastFish then
                    fishVelocity+=alpha*(math.clamp((fish-lastFish)/step,-2,2)-fishVelocity)
                end
                lastZone=z;lastFish=fish
                local err=fish-z
                trackedTime+=step
                errorSum+=math.abs(err)*step
                if math.abs(err)<=zoneWidth/2 then insideTime+=step end
                local half=math.min(zoneWidth/2,.5)
                local predicted=math.clamp(fish+fishVelocity*.12,half,1-half)
                local desired=math.clamp((predicted-z)*6+fishVelocity*.35,-.5,.5)
                local control=desired-zoneVelocity
                local want=if control>.025 then true elseif control<-.025 then false else hold
                if want~=hold and os.clock()-lastToggle>=.04 then
                    hold=want;lastToggle=os.clock();switches+=1
                end
                mini.hold(hold)
            end)
            local won,toggles,steps=mini.run(h.args.params,gui,function(v)
                if rod.Parent then rod:SetAttribute("ReelHold",v) end
            end)
            print("[MXH Reel]", "won",won,"tracked",trackedTime,"insidePct",math.floor(100*insideTime/math.max(trackedTime,.001)+.5),"meanError",errorSum/math.max(trackedTime,.001),"switches",switches,"steps",steps)
            ownMini=false
            if driver then driver:Disconnect();driver=nil end
            if rod.Parent then rod:SetAttribute("ReelHold",nil) end
            if not valid() then return false,"Stopped" end
            progress("Submitting actual result")
            local response=result:InvokeServer(id,won,toggles or {},steps or 0)
            completed=true
            if type(response)~="table" or not response.ok then return false,type(response)=="table" and tostring(response.key) or "Result rejected" end
            local untilTime=os.clock()+3
            repeat
                for _,e in ipairs(events) do
                    if e.kind=="Caught" and e.data.fish then
                        progress("Putting fish in bucket")
                        local untilHeld=os.clock()+3
                        local held=char:FindFirstChild("HeldFish")
                        while valid() and not held and os.clock()<untilHeld do
                            task.wait(.1);held=char:FindFirstChild("HeldFish")
                        end
                        if not held or held:GetAttribute("BucketOk")~=true then return false,"ปลาที่จับได้ไม่สามารถใส่ถังได้" end
                        local count=tonumber(player:GetAttribute("BucketCount")) or 0
                        local cap=tonumber(player:GetAttribute("BucketCap")) or 0
                        local bucket=rem:FindFirstChild("FishBucket")
                        if cap<=count or not bucket or not bucket:IsA("RemoteFunction") then return false,"ถังเต็มหรือไม่พร้อม" end
                        local put=bucket:InvokeServer("Put")
                        if type(put)~="table" or not put.ok then return false,type(put)=="table" and tostring(put.key) or "Put rejected" end
                        local untilPut=os.clock()+3
                        repeat
                            if (tonumber(player:GetAttribute("BucketCount")) or 0)>count then return true,e.data.fish end
                            task.wait(.1)
                        until os.clock()>=untilPut
                        return false,"ยังไม่ยืนยันจำนวนปลาในถัง"
                    end
                end
                task.wait(.05)
            until os.clock()>=untilTime
            return false,"No Caught event"
        end,function(e) return debug.traceback(tostring(e),2) end)
        conn:Disconnect()
        if driver then driver:Disconnect() end
        if ownMini then pcall(mini.abort) end
        if rod.Parent then pcall(function() rod:SetAttribute("ReelHold",nil) end) end
        if charging then pcall(function() charge:FireServer(false) end) end
        if id and not completed then pcall(function() cancel:InvokeServer() end) end
        if not ok then return false,tostring(success) end
        return success,detail
    end
    local function runOnce(alive:()->boolean,progress:any)
        if busy then return false,"Busy" end
        busy=true
        local ok,success,detail=pcall(castOnce,alive,progress or function() end)
        busy=false
        if not ok then return false,tostring(success) end
        return success,detail
    end
    -- One controller: normal fishing, full bucket sale, and return.
    local function sellTrip(alive:()->boolean,progress:any)
        local c=player.Character
        local root=c and c:FindFirstChild("HumanoidRootPart")
        local h=c and c:FindFirstChildOfClass("Humanoid")
        local rem=game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
        local bucket=rem and rem:FindFirstChild("FishBucket")
        if not c or not root or not root:IsA("BasePart") or not h or h.Health<=0 or (h.SeatPart and not drivenVehicle(h)) or not bucket or not bucket:IsA("RemoteFunction") then
            return false,"ตัวละครหรือระบบขายไม่พร้อม"
        end
        if c:FindFirstChild("HeldFish") then return false,"ยังถือปลาอยู่" end
        local count=tonumber(player:GetAttribute("BucketCount")) or 0
        if count<=0 then return false,"ไม่มีปลาให้ขาย" end
        local origin=root.CFrame
        local auto=h.AutoRotate
        local saved:any={}
        local function valid()
            return alive() and player.Character==c and root.Parent==c and h.Health>0 and (not h.SeatPart or drivenVehicle(h)~=nil)
        end
        local function restore()
            for part,old in pairs(saved) do
                if part.Parent then pcall(function() part.CanCollide=old end) end
            end
            table.clear(saved)
            if h.Parent then h.AutoRotate=auto end
            if root.Parent then root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero end
        end
        local npc:any=nil
        local closest=math.huge
        local folder=workspace:FindFirstChild("RoleNPCs")
        if folder then
            for _,v in ipairs(folder:GetChildren()) do
                if v:IsA("Model") and v:GetAttribute("Role")=="fish_buyer" and v:GetAttribute("NS_Asleep")~=true then
                    local prompt=v:FindFirstChildWhichIsA("ProximityPrompt",true)
                    local d=(v:GetPivot().Position-root.Position).Magnitude
                    if prompt and prompt.Enabled and d<closest then npc=v;closest=d end
                end
            end
        end
        if not npc then return false,"ไม่มีร้านรับซื้อปลาเปิดอยู่" end
        local function landing()
            local center=npc:GetPivot().Position
            local ray=RaycastParams.new()
            ray.FilterType=Enum.RaycastFilterType.Exclude
            ray.FilterDescendantsInstances={c,npc}
            ray.IgnoreWater=true;ray.RespectCanCollide=true
            local best:Vector3?=nil
            local score=math.huge
            for i=0,15 do
                local a=i*math.pi/8
                local at=center+Vector3.new(math.cos(a)*5,0,math.sin(a)*5)
                local hit=workspace:Raycast(at+Vector3.new(0,10,0),Vector3.new(0,-25,0),ray)
                if hit and hit.Normal.Y>.85 and math.abs(hit.Position.Y-center.Y)<4 then
                    local v=hit.Position+Vector3.new(0,h.HipHeight+root.Size.Y/2,0)
                    local d=(v-root.Position).Magnitude
                    if d<score then best=v;score=d end
                end
            end
            return best
        end
        local function fly(target:Vector3)
            if h.SeatPart then return vehicleFly(target,valid,40) end
            local expected=root.Position
            local start=expected
            local high=math.max(start.Y,target.Y)+12
            local rot=root.CFrame-root.Position
            for _,v in ipairs(c:GetDescendants()) do
                if v:IsA("BasePart") then saved[v]=v.CanCollide;v.CanCollide=false end
            end
            h.AutoRotate=false
            for _,point in ipairs({Vector3.new(start.X,high,start.Z),Vector3.new(target.X,high,target.Z),target}) do
                while (point-expected).Magnitude>.12 do
                    if not valid() then return false,"หยุดการบิน" end
                    local dt=game:GetService("RunService").Heartbeat:Wait()
                    if (root.Position-expected).Magnitude>9 then return false,"เกมดึงตำแหน่งกลับ" end
                    local delta=point-expected
                    expected+=delta.Unit*math.min(delta.Magnitude,50*math.min(dt,.1))
                    root.AssemblyLinearVelocity=Vector3.zero
                    root.AssemblyAngularVelocity=Vector3.zero
                    root.CFrame=CFrame.new(expected)*rot
                end
            end
            return true,nil
        end
        local ok,success,detail=xpcall(function()
            local travelled=closest>8
            if travelled then
                local target=landing()
                if not target then return false,"ไม่พบพื้นที่ลงจอด" end
                progress("บินไปร้าน "..npc.Name)
                local went,why=fly(target)
                restore()
                if not went then return false,why end
            end
            if not valid() then return false,"หยุดก่อนขาย" end
            local shopDistance=(root.Position-npc:GetPivot().Position).Magnitude
            if shopDistance>9 then return false,"อยู่นอกระยะร้าน" end
            local prompt=npc:FindFirstChildWhichIsA("ProximityPrompt",true)
            if not prompt or not prompt.Enabled or npc:GetAttribute("NS_Asleep")==true then return false,"ร้านปิด" end
            progress("ขายปลา")
            local money=tonumber(player:GetAttribute("Money")) or 0
            local response=bucket:InvokeServer("Sell")
            if type(response)~="table" or not response.ok then
                return false,type(response)=="table" and tostring(response.key) or "ขายไม่สำเร็จ"
            end
            local deadline=os.clock()+3
            repeat
                if (tonumber(player:GetAttribute("BucketCount")) or 0)<count and (tonumber(player:GetAttribute("Money")) or 0)>money then break end
                if not valid() then return false,"หยุดหลังขาย" end
                task.wait(.1)
            until os.clock()>=deadline
            local after=tonumber(player:GetAttribute("BucketCount")) or 0
            local newMoney=tonumber(player:GetAttribute("Money")) or 0
            if after>=count or newMoney<=money then return false,"ไม่พบการยืนยันยอดขาย" end
            if not valid() then return false,"หยุดหลังขาย" end
            if travelled then
                progress("บินกลับจุดตกปลา")
                local back,why=fly(origin.Position)
                restore()
                if not back then return false,why end
            end
            if (root.Position-origin.Position).Magnitude>3 then return false,"กลับไม่ถึงจุดเดิม" end
            return true,{shop=npc.Name,sold=count-after,earned=newMoney-money,before=count,after=after,returnError=(root.Position-origin.Position).Magnitude}
        end,function(e) return debug.traceback(tostring(e),2) end)
        restore()
        if not ok then return false,tostring(success) end
        return success,detail
    end
    local stage="Idle"
    local lastResult:any=nil
    local lastSale:any=nil
    local saleCount=0
    local testThreshold:number?=nil
    local uiAlive=true
    UI.Root.AncestryChanged:Connect(function(_,parent)
        if parent==nil then uiAlive=false;enabled=false;generation+=1 end
    end)
    local destroyUI=UI.Destroy
    UI.Destroy=function(self:any)
        uiAlive=false;enabled=false;generation+=1
        destroyUI(self)
    end
    local function setEnabled(on:boolean)
        if enabled==on then return end
        generation+=1
        enabled=on
        stage=on and "Queued" or "Idle"
    end
    rodToggle=sectionRod:Toggle({
        Name="Auto Fishing & Sell (ไม่ใช้ตั๋ว)",
        Default=false,
        Callback=setEnabled,
    })
    UI.NormalFishing={
        RunOnce=runOnce,
        SetEnabled=setEnabled,
        Toggle=rodToggle,
        State=function() return {enabled=enabled,busy=busy,stage=stage,lastResult=lastResult,lastSale=lastSale,saleCount=saleCount,testThreshold=testThreshold} end,
        SetTestThreshold=function(n:number?) if not enabled and not busy then testThreshold=n;return true end return false end,
    }
    -- Persistent worker, initialized from the same context as the hub.
    local failStreak=0
    local fatalReasons={["กรุณาถือเบ็ดตกปลา"]=true,["ไม่พบ Remote ตกปลา"]=true,["ไม่พบน้ำใกล้ตัวในระยะเบ็ด"]=true,["ไม่พบระยะเบ็ด"]=true,["ไม่พบความจุถังปลา"]=true}
    task.spawn(function()
        while uiAlive do
            if enabled and not busy then
                local token=generation
                local function alive() return uiAlive and enabled and token==generation end
                local function progress(s:string)
                    stage=s
                    print("[MXH Rod]",s)
                end
                local cap=tonumber(player:GetAttribute("BucketCap")) or 0
                local count=tonumber(player:GetAttribute("BucketCount")) or 0
                local limit=if testThreshold then math.clamp(testThreshold,1,math.max(1,cap)) else cap
                local ok,detail
                local selling=false
                if cap>0 and count>=limit then
                    selling=true
                    busy=true
                    local callOK,a,b=pcall(sellTrip,alive,progress)
                    busy=false
                    ok=callOK and a==true
                    detail=if callOK then b else tostring(a)
                    lastSale={ok=ok,detail=detail,count=player:GetAttribute("BucketCount")}
                    if ok then saleCount+=1 end
                elseif cap<=0 then
                    ok=false;detail="ไม่พบความจุถังปลา"
                else
                    ok,detail=runOnce(alive,progress)
                end
                lastResult={ok=ok,detail=detail,count=player:GetAttribute("BucketCount")}
                print("[MXH Rod]",ok,detail)
                if token==generation then
                    if ok then failStreak=0 else failStreak+=1 end
                    local fatal=not ok and detail~="No bite" and (selling or cap<=0 or fatalReasons[tostring(detail)]==true or failStreak>=3)
                    if fatal then
                        enabled=false
                        failStreak=0
                        stage=tostring(detail)
                        pcall(function() rodToggle:Set(false,true) end)
                    else
                        stage=if ok then "Cooldown" else "Retry: "..tostring(detail)
                        task.wait(1)
                    end
                end
            else
                task.wait(.1)
            end
        end
    end)
end

-- Waypoint travel uses the same Fly + Noclip movement as fish sale.
do
    local nav=UI:Tab("Waypoint"):Section("Travel")
    local flightSpeed=50
    local alive=true
    local enabled=false
    local busy=false
    local generation=0
    local stage="Idle"
    local remaining:number?=nil
    local lastResult:any=nil
    local navToggle:any
    local function stop()
        local c=player.Character
        local h=c and c:FindFirstChildOfClass("Humanoid")
        local r=c and c:FindFirstChild("HumanoidRootPart")
        if h and r and r:IsA("BasePart") then h:MoveTo(r.Position);h:Move(Vector3.zero) end
    end
    local function update(s:string)
        stage=s
        print("[MXH Waypoint]",s)
        pcall(function() UI:SetStatus(s) end)
    end
    local function setEnabled(on:boolean)
        if enabled==on then return end
        generation+=1
        enabled=on
        if not on then stop();stage="Idle" else stage="Queued" end
    end
    local function travel(token:number)
        local c=player.Character
        local h=c and c:FindFirstChildOfClass("Humanoid")
        local r=c and c:FindFirstChild("HumanoidRootPart")
        if not h or not r or not r:IsA("BasePart") then return false,"ตัวละครไม่พร้อม" end
        local function valid()
            return alive and enabled and generation==token and player.Character==c and h.Health>0 and (not h.SeatPart or drivenVehicle(h)~=nil) and not player:GetAttribute("Jailed") and not running
        end
        local function conflict()
            local rod=UI.NormalFishing.State()
            return rod.enabled or rod.busy or running or player:GetAttribute("AutoFishOn")==true
        end
        local function pin():Vector2?
            local value=player:GetAttribute("Waypoint")
            return if typeof(value)=="Vector2" then value else nil
        end
        local function distance(v:Vector2)
            return (Vector2.new(r.Position.X,r.Position.Z)-v).Magnitude
        end
        local ray=RaycastParams.new()
        ray.FilterType=Enum.RaycastFilterType.Exclude
        ray.FilterDescendantsInstances={c}
        ray.IgnoreWater=false
        ray.RespectCanCollide=true
        local function ground(v:Vector2):Vector3?
            local hit=workspace:Raycast(Vector3.new(v.X,math.max(r.Position.Y+80,120),v.Y),Vector3.new(0,-250,0),ray)
            if hit and hit.Material~=Enum.Material.Water and hit.Normal.Y>.55 then return hit.Position end
            return nil
        end
        if not valid() or conflict() then
            return false,("Waypoint blocked: alive=%s enabled=%s token=%s char=%s HP=%s seat=%s owned=%s jail=%s tutorial=%s rod=%s autoFish=%s"):format(tostring(alive),tostring(enabled),tostring(generation==token),tostring(player.Character==c),tostring(h.Health),tostring(h.SeatPart~=nil),tostring(drivenVehicle(h)~=nil),tostring(player:GetAttribute("Jailed")),tostring(running),tostring(UI.NormalFishing.State().enabled or UI.NormalFishing.State().busy),tostring(player:GetAttribute("AutoFishOn")))
        end
        local target=pin()
        if not target then return false,"ยังไม่ได้ปักหมุด" end
        local function pinStillValid():boolean
            local now=pin()
            return now==target or (now==nil and distance(target)<=12)
        end
        remaining=distance(target)
        if remaining<=5 then return true,{distance=remaining,x=target.X,z=target.Y,alreadyThere=true} end
        local dest=ground(target)
        if not dest then return false,"หมุดไม่มีพื้นลงจอดหรือยังไม่โหลด" end
        local landing=dest+Vector3.new(0,h.HipHeight+r.Size.Y/2,0)
        if h.SeatPart then
            update("กำลัง Tween รถไปหมุด")
            local ok,why=vehicleFly(landing,function() return valid() and not conflict() and pinStillValid() end,40)
            remaining=distance(target)
            if not ok then return false,why end
            if remaining>5 then return false,"ยังไม่ถึงหมุด (เหลือ "..math.floor(remaining).." studs)" end
            return true,{distance=remaining,vehicle=why}
        end
        local start=r.Position
        local high=math.max(start.Y,landing.Y)+12
        local rot=r.CFrame-r.Position
        local saved:{[BasePart]:boolean}={}
        local auto=h.AutoRotate
        local maxDeviation=0
        local began=os.clock()
        local expected=start
        local function restore()
            for part,oldValue in pairs(saved) do
                if part.Parent then pcall(function() part.CanCollide=oldValue end) end
            end
            table.clear(saved)
            if h.Parent then h.AutoRotate=auto end
            if r.Parent then r.AssemblyLinearVelocity=Vector3.zero;r.AssemblyAngularVelocity=Vector3.zero end
        end
        local ok,success,detail=xpcall(function()
            update("กำลังบินไปหมุด")
            h.AutoRotate=false
            for _,v in ipairs(c:GetDescendants()) do
                if v:IsA("BasePart") then saved[v]=v.CanCollide;v.CanCollide=false end
            end
            for _,point in ipairs({Vector3.new(start.X,high,start.Z),Vector3.new(landing.X,high,landing.Z),landing}) do
                while (point-expected).Magnitude>.12 do
                    if not valid() or conflict() then return false,"ยกเลิกหรือระบบอื่นกำลังทำงาน" end
                    if not pinStillValid() then return false,"หมุดถูกเปลี่ยนหรือลบ" end
                    if os.clock()-began>180 then return false,"หมดเวลาเดินทาง" end
                    local dt=game:GetService("RunService").Heartbeat:Wait()
                    if not valid() or conflict() or not pinStillValid() then return false,"ยกเลิกการบิน" end
                    local deviation=(r.Position-expected).Magnitude
                    maxDeviation=math.max(maxDeviation,deviation)
                    if deviation>9 then return false,"เกมดึงตำแหน่งกลับ" end
                    local delta=point-expected
                    expected+=delta.Unit*math.min(delta.Magnitude,flightSpeed*math.min(dt,.1))
                    r.AssemblyLinearVelocity=Vector3.zero
                    r.AssemblyAngularVelocity=Vector3.zero
                    r.CFrame=CFrame.new(expected)*rot
                    remaining=distance(target)
                end
            end
            return true,nil
        end,function(e) return debug.traceback(tostring(e),2) end)
        restore()
        if not ok then return false,tostring(success) end
        if not success then return false,detail end
        task.wait(.5)
        if not valid() then return false,"ยกเลิก" end
        remaining=distance(target)
        if remaining>5 or math.abs(r.Position.Y-landing.Y)>5 then return false,"ยังไม่ถึงจุดลงจอด" end
        return true,{distance=remaining,x=target.X,z=target.Y,maxDeviation=maxDeviation,seconds=os.clock()-began,speed=flightSpeed}
    end
    navToggle=nav:Toggle({Name="บินไปยังหมุดอัตโนมัติ",Default=false,Callback=setEnabled})
    UI.WaypointTravel={
        Toggle=navToggle,
        State=function() return {enabled=enabled,busy=busy,stage=stage,remaining=remaining,lastResult=lastResult} end,
    }
    UI.Root.AncestryChanged:Connect(function(_,parent)
        if parent==nil then alive=false;enabled=false;generation+=1;if busy then stop() end end
    end)
    local priorDestroy=UI.Destroy
    UI.Destroy=function(self:any)
        alive=false;enabled=false;generation+=1;if busy then stop() end
        priorDestroy(self)
    end
    task.spawn(function()
        while alive do
            if enabled and not busy then
                busy=true
                local token=generation
                local ok,a,b=pcall(travel,token)
                if token==generation then
                    stop()
                    enabled=false
                    lastResult={ok=ok and a==true,detail=if ok then b else tostring(a)}
                    update(if ok and a==true then "ถึงหมุดแล้ว" else tostring(lastResult.detail))
                    pcall(function() navToggle:Set(false,true) end)
                end
                busy=false
            end
            task.wait(.1)
        end
    end)
end

-- Durian: use actual orchard cut, pickup and buyer responses.
do
    local sec=UI:Tab("Durian"):Section("Harvest")
    local enabled=false
    local busy=false
    local alive=true
    local generation=0
    local stage="Idle"
    local lastResult:any=nil
    local sales=0
    local totalEarned=0
    local button:any
    local rs=game:GetService("ReplicatedStorage")
    local heartbeat=game:GetService("RunService").Heartbeat
    local function statusNow(s:string)
        stage=s
        print("[MXH Durian]",s)
        pcall(function() UI:SetStatus(s) end)
    end
    local function setEnabled(on:boolean)
        if on==enabled then return end
        enabled=on;generation+=1
        stage=if on then "Queued" else "Idle"
    end
    local POLICE_CLEAR=70
    local OWNER_CLEAR=40
    local function threatDistances(pos:Vector3):(number,number)
        local pd,od=math.huge,math.huge
        local function dist(a:Vector3):number
            return (Vector2.new(a.X,a.Z)-Vector2.new(pos.X,pos.Z)).Magnitude
        end
        for _,name in ipairs({"PoliceNPCs","MarinePoliceNPCs","OrchardOwners"}) do
            local f=workspace:FindFirstChild(name)
            if f then
                for _,v in ipairs(f:GetChildren()) do
                    if v:IsA("Model") then
                        local root=v:FindFirstChild("HumanoidRootPart",true)
                        if root and root:IsA("BasePart") then
                            if name=="OrchardOwners" then od=math.min(od,dist(root.Position))
                            else pd=math.min(pd,dist(root.Position)) end
                        end
                    end
                end
            end
        end
        for _,v in ipairs(game:GetService("Players"):GetPlayers()) do
            if v~=player and v:GetAttribute("PoliceOnDuty")==true then
                local root=v.Character and v.Character:FindFirstChild("HumanoidRootPart")
                if root and root:IsA("BasePart") then pd=math.min(pd,dist(root.Position)) end
            end
        end
        return pd,od
    end
    local function clearAt(pos:Vector3):boolean
        if not workspace:FindFirstChild("PoliceNPCs") then return false end
        local a,b=threatDistances(pos)
        return a>=POLICE_CLEAR and b>=OWNER_CLEAR
    end
    local function chooseFruit():any
        local c=player.Character
        local r=c and c:FindFirstChild("HumanoidRootPart")
        local h=c and c:FindFirstChildOfClass("Humanoid")
        local folder=workspace:FindFirstChild("OrchardFruit")
        if not c or not r or not r:IsA("BasePart") or not h or not folder then return nil end
        local excluded={c,folder}
        local map=workspace:FindFirstChild("Map")
        local vegetation=map and map:FindFirstChild("Vegetation")
        if vegetation then table.insert(excluded,vegetation) end
        for _,name in ipairs({"PoliceNPCs","MarinePoliceNPCs","OrchardOwners"}) do local f=workspace:FindFirstChild(name);if f then table.insert(excluded,f) end end
        local ray=RaycastParams.new()
        ray.FilterType=Enum.RaycastFilterType.Exclude
        ray.FilterDescendantsInstances=excluded
        ray.IgnoreWater=false
        ray.RespectCanCollide=true
        local best:any=nil
        local score=math.huge
        for _,v in ipairs(folder:GetChildren()) do
            local tip=v:GetAttribute("Tip")
            if v:IsA("Model") and v:GetAttribute("TreeType")=="Durian" and typeof(tip)=="Vector3" and not v:GetAttribute("SackTc") and clearAt(tip) then
                local delta=Vector3.new(r.Position.X-tip.X,0,r.Position.Z-tip.Z)
                local offset=if delta.Magnitude>.1 then delta.Unit*3 else Vector3.new(3,0,0)
                local xz=tip+offset
                local hit=workspace:Raycast(Vector3.new(xz.X,tip.Y+8,xz.Z),Vector3.new(0,-70,0),ray)
                if hit and hit.Material~=Enum.Material.Water and hit.Normal.Y>.7 then
                    local land=hit.Position+Vector3.new(0,h.HipHeight+r.Size.Y/2,0)
                    if (land+Vector3.new(0,1.5,0)-tip).Magnitude<=15.5 and clearAt(land) then
                        local dist=(r.Position-land).Magnitude
                        if dist<score then
                            local pd,od=threatDistances(land)
                            best={fruit=v,tip=tip,land=land,police=pd,owner=od,distance=dist}
                            score=dist
                        end
                    end
                end
            end
        end
        return best
    end
    local function cycle(token:number)
        local c=player.Character
        local r=c and c:FindFirstChild("HumanoidRootPart")
        local h=c and c:FindFirstChildOfClass("Humanoid")
        if not c or not r or not r:IsA("BasePart") or not h then return false,"ตัวละครไม่พร้อม" end
        local function valid()
            local rod=UI.NormalFishing.State()
            local nav=UI.WaypointTravel.State()
            return alive and enabled and token==generation and player.Character==c and h.Health>0 and (not h.SeatPart or drivenVehicle(h)~=nil) and not player:GetAttribute("Jailed") and not running and not rod.enabled and not rod.busy and not nav.enabled and not nav.busy
        end
        local function waitValid(n:number)
            local t=os.clock()+n
            repeat if not valid() then return false end;task.wait(.1) until os.clock()>=t
            return valid()
        end
        local function fly(dest:Vector3)
            if h.SeatPart then return vehicleFly(dest,valid,40) end
            local saved:{[BasePart]:boolean}={}
            local auto=h.AutoRotate
            local expected=r.Position
            local rot=r.CFrame-r.Position
            local high=math.max(expected.Y,dest.Y)+12
            local maxError=0
            local began=os.clock()
            local ok,a,b=xpcall(function()
                h.AutoRotate=false
                for _,v in ipairs(c:GetDescendants()) do if v:IsA("BasePart") then saved[v]=v.CanCollide;v.CanCollide=false end end
                for _,point in ipairs({Vector3.new(expected.X,high,expected.Z),Vector3.new(dest.X,high,dest.Z),dest}) do
                    while (point-expected).Magnitude>.12 do
                        if not valid() then return false,"ยกเลิก" end
                        if os.clock()-began>90 then return false,"หมดเวลาเดินทาง" end
                        local dt=heartbeat:Wait()
                        if not valid() then return false,"ยกเลิก" end
                        local e=(r.Position-expected).Magnitude
                        maxError=math.max(maxError,e)
                        if e>9 then return false,"เกมดึงตำแหน่งกลับ" end
                        local delta=point-expected
                        expected+=delta.Unit*math.min(delta.Magnitude,40*math.min(dt,.1))
                        r.AssemblyLinearVelocity=Vector3.zero
                        r.AssemblyAngularVelocity=Vector3.zero
                        r.CFrame=CFrame.new(expected)*rot
                    end
                end
                return true,nil
            end,function(e) return tostring(e) end)
            for v,old in pairs(saved) do if v.Parent then pcall(function() v.CanCollide=old end) end end
            if h.Parent then h.AutoRotate=auto end
            if r.Parent then r.AssemblyLinearVelocity=Vector3.zero;r.AssemblyAngularVelocity=Vector3.zero end
            if not ok then return false,tostring(a) end
            if not a then return false,b end
            if not waitValid(.7) then return false,"ยกเลิก" end
            if (r.Position-dest).Magnitude>5 then return false,"ลงจอดไม่สำเร็จ" end
            print("[MXH Durian Flight]",maxError)
            return true,nil
        end
        local rem=rs:WaitForChild("Remotes",5)
        if not rem then return false,"ไม่พบ Remotes" end
        local function invoke(name:string,...:any):any
            local f=rem:FindFirstChild(name)
            if not f or not f:IsA("RemoteFunction") then return {ok=false,key="MISSING_REMOTE"} end
            return f:InvokeServer(...)
        end
        local function reason(v:any):string
            return if type(v)=="table" then tostring(v.key) else "NO_RESPONSE"
        end
        local function accepted(v:any):boolean return type(v)=="table" and v.ok==true end
        if not valid() then return false,"ระบบอื่นกำลังทำงาน" end
        local id=c:GetAttribute("HarvestFruit")
        if not id then
            if (tonumber(player:GetAttribute("WantedStars")) or 0)>0 then
                statusNow("รอดาวหมายจับลด")
                local t=os.clock()+120
                while valid() and (tonumber(player:GetAttribute("WantedStars")) or 0)>0 and os.clock()<t do task.wait(.25) end
                if not valid() or (tonumber(player:GetAttribute("WantedStars")) or 0)>0 then return false,"ดาวยังไม่หายหรือยกเลิก" end
            end
            local choice=chooseFruit()
            if not choice then return false,"ไม่พบต้นทุเรียนที่ห่างตำรวจและเจ้าของสวน" end
            local fruit=choice.fruit
            if (r.Position-choice.land).Magnitude>5 then
                statusNow(("บินไปต้นที่ห่างตำรวจ %.0f studs"):format(math.min(choice.police,9999)))
                local ok,why=fly(choice.land)
                if not ok then return false,why end
            end
            if not fruit.Parent or not clearAt(choice.tip) or not clearAt(r.Position) then return false,"ตำรวจหรือเจ้าของสวนเข้าใกล้" end
            if h.SeatPart then return false,"ถึงต้นทุเรียนแล้ว: ลงรถเพื่อสอย แล้วเปิดระบบต่อ" end
            local pole=player.Backpack:FindFirstChild("Durian Pole") or c:FindFirstChild("Durian Pole")
            if not pole or not pole:IsA("Tool") then return false,"ไม่มีไม้สอยทุเรียน" end
            h:EquipTool(pole)
            if not waitValid(.4) then return false,"ยกเลิก" end
            id=fruit.Name
            local tip=fruit:GetAttribute("Tip")
            if typeof(tip)~="Vector3" then return false,"ไม่พบขั้วทุเรียน" end
            local flat=(Vector2.new(r.Position.X,r.Position.Z)-Vector2.new(tip.X,tip.Z)).Magnitude
            if flat>5 then
                h:MoveTo(Vector3.new(tip.X,r.Position.Y,tip.Z))
                local t=os.clock()+2
                while valid() and os.clock()<t and (Vector2.new(r.Position.X,r.Position.Z)-Vector2.new(tip.X,tip.Z)).Magnitude>4 do task.wait(.1) end
                h:MoveTo(r.Position)
            end
            if not valid() then return false,"ยกเลิก" end
            if not clearAt(tip) or not clearAt(r.Position) then return false,"ตำรวจหรือเจ้าของสวนเข้าใกล้" end
            statusNow("กำลังสอยทุเรียน")
            local a=invoke("StartCut",id)
            if not accepted(a) then return false,reason(a) end
            local t=tonumber(a.args and a.args.cutTime)
            if not t or t<=0 or t>20 then invoke("CancelCut");return false,"เวลาสอยไม่ถูกต้อง" end
            local deadline=os.clock()+t+.12
            while os.clock()<deadline do
                if not valid() or not clearAt(tip) or not clearAt(r.Position) then invoke("CancelCut");return false,"หยุดสอย: ตำรวจหรือเจ้าของสวนเข้าใกล้" end
                task.wait(.1)
            end
            if not valid() or not clearAt(tip) or not clearAt(r.Position) then invoke("CancelCut");return false,"หยุดสอย: พื้นที่ไม่ปลอดภัย" end
            local b=invoke("FinishCut",id)
            if not accepted(b) then return false,reason(b) end
            local dropped:Model?=nil
            local deadline=os.clock()+3
            repeat
                local f=workspace:FindFirstChild("OrchardDropped")
                local candidate=f and f:FindFirstChild(id)
                if candidate and candidate:IsA("Model") then dropped=candidate end
                task.wait(.05)
            until dropped or not valid() or os.clock()>deadline
            if not dropped then return false,"ไม่พบลูกทุเรียนที่ตก" end
            local endTime=(tonumber(dropped:GetAttribute("FallT0")) or workspace:GetServerTimeNow())+(tonumber(dropped:GetAttribute("FallEnd")) or .8)+.12
            while valid() and workspace:GetServerTimeNow()<endTime do task.wait(.05) end
            if not valid() or not dropped.Parent or (r.Position-dropped:GetPivot().Position).Magnitude>8 then return false,"เก็บไม่ได้: ผลหายหรือไกลเกินไป" end
            if not clearAt(r.Position) or not clearAt(dropped:GetPivot().Position) then return false,"หยุดเก็บ: ตำรวจหรือเจ้าของสวนเข้าใกล้" end
            statusNow("เก็บทุเรียน")
            local pickup=invoke("PickUpFruit",id)
            if not accepted(pickup) then return false,reason(pickup) end
            if not waitValid(.4) or c:GetAttribute("HarvestFruit")~=id then return false,"เกมไม่ยืนยันว่าถือทุเรียน" end
        end
        local function buyerPosition():Vector3?
            local map=workspace:FindFirstChild("Map")
            local island=map and map:FindFirstChild("Island")
            local islet=island and island:FindFirstChild("BuyerIslet")
            local buyer=islet and islet:FindFirstChild("Buyer_RubberDurian")
            local prompt=buyer and buyer:FindFirstChildWhichIsA("ProximityPrompt",true)
            local parent=prompt and prompt.Parent
            if parent and parent:IsA("Attachment") then return parent.WorldPosition end
            if parent and parent:IsA("BasePart") then return parent.Position end
            return nil
        end
        local shop=buyerPosition()
        if not shop or (r.Position-shop).Magnitude>10 then
            statusNow("บินไปร้านรับซื้อทุเรียน")
            -- Previously confirmed landing near live buyer prompt, not obsolete config fallback.
            local ok,why=fly(Vector3.new(-756.923,9.198,1270.371))
            if not ok then return false,why end
            shop=buyerPosition()
        end
        if not shop or (r.Position-shop).Magnitude>10 then return false,"ไม่พบจุดขายจริงในระยะ" end
        local function saleReady():boolean
            local point=buyerPosition()
            return valid() and point~=nil and (r.Position-point).Magnitude<=10
                and c:GetAttribute("HarvestFruit")==id
                and (player:GetAttribute("ArrestState") or "")==""
                and not player:GetAttribute("CuffTugRole")
                and r.AssemblyLinearVelocity.Magnitude<2
        end
        local attempt=0
        local function retryable(reply:any):boolean
            local key=reason(reply)
            return key=="TOO_FAST" or key=="BUSY" or key=="COOLDOWN" or key=="TRY_AGAIN"
        end
        statusNow("พักหลังลงจอด")
        if not waitValid(6) then return false,"ยกเลิก" end
        while valid() and c:GetAttribute("HarvestFruit")==id do
            local point=buyerPosition()
            if not point or (r.Position-point).Magnitude>10 then return false,"อยู่นอกระยะร้าน: ยังถือทุเรียน" end
            if not saleReady() then
                statusNow("รอพร้อมขาย")
                local readyUntil=os.clock()+60
                repeat task.wait(.25) until not valid() or c:GetAttribute("HarvestFruit")~=id or saleReady() or os.clock()>readyUntil
                if not valid() or c:GetAttribute("HarvestFruit")~=id then break end
                if not saleReady() then return false,"รอพร้อมขายนานเกินไป" end
                if not waitValid(3) then break end
            end
            if saleReady() then
                attempt+=1
                if attempt>20 then return false,"ลองขายเกิน 20 ครั้ง" end
                statusNow(("ลองขายทุเรียน ครั้งที่ %d"):format(attempt))
                local q=invoke("QuoteFruit")
                if accepted(q) then
                    local found=false
                    for _,item in ipairs(q.data and q.data.items or {}) do
                        if item.id==id and item.typeId=="Durian" then found=true end
                    end
                    if not found then return false,"ไม่พบ ID ทุเรียนในรายการขาย" end
                    if not saleReady() then continue end
                    local before=tonumber(player:GetAttribute("Money")) or 0
                    local starsAtSale=player:GetAttribute("WantedStars")
                    local s=invoke("SellFruit",{id})
                    if accepted(s) then
                        local deadline=os.clock()+5
                        repeat task.wait(.15) until ((tonumber(player:GetAttribute("Money")) or 0)>before and c:GetAttribute("HarvestFruit")~=id) or os.clock()>deadline or player.Character~=c
                        local earned=(tonumber(player:GetAttribute("Money")) or 0)-before
                        if earned<=0 or c:GetAttribute("HarvestFruit")==id then return false,"ขายตอบรับแล้ว แต่ข้อมูลยังไม่ยืนยัน: หยุดป้องกันขายซ้ำ" end
                        sales+=1;totalEarned+=earned
                        return true,{id=id,earned=earned,starsAtSale=starsAtSale,sales=sales,attempts=attempt}
                    end
                    if not retryable(s) then return false,"ขายไม่สำเร็จ: "..reason(s) end
                    statusNow("รอลองขายใหม่: "..reason(s))
                else
                    if not retryable(q) then return false,"ขอราคาไม่สำเร็จ: "..reason(q) end
                    statusNow("รอลองขอราคาใหม่: "..reason(q))
                end
            end
            if not waitValid(6) then break end
        end
        return false,"หยุดรอขาย: ยกเลิกหรือไม่ได้ถือทุเรียนลูกเดิมแล้ว"
    end
    button=sec:Toggle({Name="ขโมยทุเรียนและขายอัตโนมัติ",Default=false,Callback=setEnabled})
    UI.Durian={Toggle=button,Preview=function()
        local v=chooseFruit()
        if not v then return {ok=false,reason="No clear fruit"} end
        return {ok=true,id=v.fruit.Name,land=tostring(v.land),police=math.min(v.police,9999),owner=math.min(v.owner,9999),distance=v.distance}
    end,State=function() return {enabled=enabled,busy=busy,stage=stage,lastResult=lastResult,sales=sales,totalEarned=totalEarned,policeClear=POLICE_CLEAR,ownerClear=OWNER_CLEAR} end}
    UI.Root.AncestryChanged:Connect(function(_,parent) if parent==nil then alive=false;enabled=false;generation+=1 end end)
    local prior=UI.Destroy
    UI.Destroy=function(self:any) alive=false;enabled=false;generation+=1;prior(self) end
    task.spawn(function()
        while alive do
            if enabled and not busy then
                busy=true
                local token=generation
                local ok,a,b=pcall(cycle,token)
                lastResult={ok=ok and a==true,detail=if ok then b else tostring(a)}
                if token==generation then
                    if not lastResult.ok then
                        enabled=false;statusNow(tostring(lastResult.detail));pcall(function() button:Set(false,true) end)
                    else
                        statusNow("ขายทุเรียนสำเร็จ")
                        task.wait(1)
                    end
                end
                busy=false
            end
            task.wait(.1)
        end
    end)
end

-- Cuff Pull: observe the game's real UI, call its existing press callback.
do
    local sec=UI:Tab("Escape"):Section("Cuff Pull")
    local ps=player:WaitForChild("PlayerScripts")
    local cbFolder=ps:WaitForChild("Ui"):WaitForChild("CentreBar")
    local cb=require(if cbFolder:IsA("ModuleScript") then cbFolder else cbFolder:WaitForChild("CentreBar"))
    local rs=game:GetService("RunService")
    local alive=true
    local enabled=false
    local stage="Idle"
    local presses=0
    local lastResult:any=nil
    local current:any=nil
    local busy=false
    local seenResult:any=nil
    local oldShow=cb.show
    local oldSet=cb.set
    local function statusNow(s:string)
        stage=s
        pcall(function() UI:SetStatus(s) end)
        print("[MXH Escape]",s)
    end
    local function pauseWorkers()
        if UI.Durian.State().enabled then UI.Durian.Toggle:Set(false,false) end
        if UI.NormalFishing.State().enabled then UI.NormalFishing.Toggle:Set(false,false) end
        if UI.WaypointTravel.State().enabled then UI.WaypointTravel.Toggle:Set(false,false) end
    end
    local function show(kind:any,opts:any,...:any)
        local result=oldShow(kind,opts,...)
        if result and kind=="cuff" and type(opts)=="table" and type(opts.onPull)=="function" then
            current={callback=opts.onPull,zone=opts.zone,window=opts.zoneWidth,sweep=nil,beat=0,pressed=-1,dim=false,lastPress=-math.huge}
        end
        return result
    end
    local function set(opts:any,...:any)
        local result=oldSet(opts,...)
        if current and cb.kind()=="cuff" and type(opts)=="table" then
            if type(opts.zone)=="number" then current.zone=opts.zone end
            if type(opts.zoneWidth)=="number" then current.window=opts.zoneWidth end
            if type(opts.sweep)=="number" then current.sweep=opts.sweep end
            if type(opts.dim)=="boolean" then current.dim=opts.dim end
            if type(opts.results)=="table" then current.beat=#opts.results end
        end
        return result
    end
    cb.show=show
    cb.set=set
    local function policeClear(pos:Vector3):number
        local closest=math.huge
        local function add(root:any)
            if root and root:IsA("BasePart") then
                local v=root.Position
                closest=math.min(closest,(Vector2.new(v.X,v.Z)-Vector2.new(pos.X,pos.Z)).Magnitude)
            end
        end
        for _,name in ipairs({"PoliceNPCs","MarinePoliceNPCs"}) do
            local f=workspace:FindFirstChild(name)
            if f then for _,v in ipairs(f:GetChildren()) do if v:IsA("Model") then add(v:FindFirstChild("HumanoidRootPart",true)) end end end
        end
        for _,v in ipairs(game:GetService("Players"):GetPlayers()) do
            if v~=player and v:GetAttribute("PoliceOnDuty")==true then add(v.Character and v.Character:FindFirstChild("HumanoidRootPart")) end
        end
        return closest
    end
    local function escape()
        if busy then return end
        busy=true
        local c=player.Character
        local r=c and c:FindFirstChild("HumanoidRootPart")
        local h=c and c:FindFirstChildOfClass("Humanoid")
        local saved:{[BasePart]:boolean}={}
        local auto=h and h.AutoRotate
        local function valid()
            return alive and enabled and c~=nil and player.Character==c and r~=nil and h~=nil and h.Health>0 and (not h.SeatPart or drivenVehicle(h)~=nil) and not player:GetAttribute("Jailed") and (player:GetAttribute("ArrestState") or "")==""
        end
        local ok,a,b=xpcall(function()
            pauseWorkers()
            statusNow("รอเกมปล่อยตัว")
            local t=os.clock()+5
            repeat task.wait(.1) until (valid() and not player:GetAttribute("CuffTugRole") and not UI.Durian.State().busy and not UI.NormalFishing.State().busy and not UI.WaypointTravel.State().busy) or not alive or not enabled or os.clock()>t
            if not valid() or player:GetAttribute("CuffTugRole") or UI.Durian.State().busy or UI.NormalFishing.State().busy or UI.WaypointTravel.State().busy then return false,"ยังไม่หลุดจากการจับ" end
            if not workspace:FindFirstChild("PoliceNPCs") then return false,"ไม่พบข้อมูลตำรวจ" end
            local pin=player:GetAttribute("Waypoint")
            local candidates={}
            if typeof(pin)=="Vector2" then table.insert(candidates,pin) end
            -- Known public in-game landing locations, not official safe zones.
            for _,v in ipairs({Vector2.new(-756.923,1270.371),Vector2.new(-23.4,238.45),Vector2.new(-37.54,-47.24)}) do table.insert(candidates,v) end
            local rp=RaycastParams.new()
            rp.FilterType=Enum.RaycastFilterType.Exclude
            rp.FilterDescendantsInstances={c}
            rp.IgnoreWater=false
            rp.RespectCanCollide=true
            local best:any=nil
            local bestDist=math.huge
            for _,v in ipairs(candidates) do
                local hit=workspace:Raycast(Vector3.new(v.X,100,v.Y),Vector3.new(0,-170,0),rp)
                if hit and hit.Material~=Enum.Material.Water and hit.Normal.Y>.7 then
                    local land=hit.Position+Vector3.new(0,h.HipHeight+r.Size.Y/2,0)
                    local dist=(land-r.Position).Magnitude
                    if dist<bestDist and policeClear(land)>=250 then best=land;bestDist=dist end
                end
            end
            if not best then return false,"ไม่พบจุดลงจอดห่างตำรวจ 250 studs" end
            statusNow("กำลังไปจุดพักที่ตรวจสอบแล้ว")
            if h.SeatPart then return vehicleFly(best,function()return valid() and policeClear(best)>=250 end,40) end
            local expected=r.Position
            local rot=r.CFrame-r.Position
            local high=math.max(expected.Y,best.Y)+12
            h.AutoRotate=false
            for _,v in ipairs(c:GetDescendants()) do if v:IsA("BasePart") then saved[v]=v.CanCollide;v.CanCollide=false end end
            local deadline=os.clock()+90
            local lastPolice=0
            for _,dest in ipairs({Vector3.new(expected.X,high,expected.Z),Vector3.new(best.X,high,best.Z),best}) do
                while (expected-dest).Magnitude>.12 do
                    if not valid() or os.clock()>deadline then return false,"ยกเลิกเดินทาง: จุดพักไม่ผ่านเกณฑ์" end
                    if os.clock()-lastPolice>=.3 then
                        lastPolice=os.clock()
                        if policeClear(best)<250 then return false,"ยกเลิกเดินทาง: จุดพักไม่ผ่านเกณฑ์" end
                    end
                    local dt=rs.Heartbeat:Wait()
                    if not valid() then return false,"ยกเลิก" end
                    if (r.Position-expected).Magnitude>9 then return false,"เกมดึงตำแหน่งกลับ" end
                    local delta=dest-expected
                    expected+=delta.Unit*math.min(delta.Magnitude,40*math.min(dt,.1))
                    r.AssemblyLinearVelocity=Vector3.zero;r.AssemblyAngularVelocity=Vector3.zero
                    r.CFrame=CFrame.new(expected)*rot
                end
            end
            return true,{position=tostring(best),police=policeClear(best)}
        end,function(e)return tostring(e)end)
        for v,old in pairs(saved) do if v.Parent then pcall(function()v.CanCollide=old end) end end
        if h and h.Parent and auto~=nil then h.AutoRotate=auto end
        if r and r.Parent then r.AssemblyLinearVelocity=Vector3.zero;r.AssemblyAngularVelocity=Vector3.zero end
        lastResult={ok=ok and a==true,detail=if ok then b else tostring(a)}
        statusNow(if lastResult.ok then "ถึงจุดพักแล้ว" else tostring(lastResult.detail))
        busy=false
    end
    local toggle=sec:Toggle({Name="เล่นมินิเกมดิ้นและไปจุดพัก",Default=false,Callback=function(v:boolean) enabled=v;stage=if v then "รอมินิเกม" else "Idle" end})
    local conn=rs.Heartbeat:Connect(function()
        if not alive or not enabled then return end
        local role=player:GetAttribute("CuffTugRole")
        local gameMode=player:GetAttribute("CuffTugGame")
        local result=player:GetAttribute("CuffTugResult")
        if result==nil then seenResult=nil end
        if role=="thief" and gameMode=="pull" and result==nil then
            if stage~="กำลังดิ้น" then pauseWorkers();statusNow("กำลังดิ้น") end
            local m=current
            if m and cb.kind()=="cuff" and type(m.zone)=="number" and type(m.sweep)=="number" and type(m.window)=="number" and not m.dim and m.beat~=m.pressed and os.clock()-m.lastPress>=.45 and math.abs(m.zone-m.sweep)<=m.window*.32 then
                m.pressed=m.beat;m.lastPress=os.clock()
                presses+=1
                pcall(m.callback)
            end
        end
        if result=="thief" and seenResult~=result and (role=="thief" or stage=="กำลังดิ้น") then
            seenResult=result
            task.spawn(escape)
        elseif result=="officer" and stage=="กำลังดิ้น" then
            lastResult={ok=false,detail="แพ้มินิเกม"};statusNow("แพ้มินิเกม")
        end
    end)
    UI.Escape={Toggle=toggle,State=function() return {enabled=enabled,busy=busy,stage=stage,presses=presses,lastResult=lastResult,hooked=cb.show==show and cb.set==set} end}
    local function cleanup()
        if not alive then return end
        alive=false;enabled=false;conn:Disconnect()
        if cb.show==show then cb.show=oldShow end
        if cb.set==set then cb.set=oldSet end
    end
    UI.Root.AncestryChanged:Connect(function(_,parent) if parent==nil then cleanup() end end)
    local prior=UI.Destroy
    UI.Destroy=function(self:any) cleanup();prior(self) end
end

UI:AddSettingsTab()
UI:SetStatus("พร้อมใช้งาน")
UI:Toggle(true)
task.defer(function() if UI.Root.Parent then UI:Toggle(true) end end)
