
local Env = (type(getgenv) == "function" and getgenv()) or _G
if type(Env.ProScriptWarZESP_Cleanup) == "function" then
    pcall(Env.ProScriptWarZESP_Cleanup)
end

-- Services
local Services = {
    Players = game:GetService("Players"),
    TweenService = game:GetService("TweenService"),
    UserInputService = game:GetService("UserInputService"),
    RunService = game:GetService("RunService"),
    Lighting = game:GetService("Lighting"),
    Workspace = game:GetService("Workspace"),
    CoreGui = game:GetService("CoreGui"),
    VirtualUser = game:GetService("VirtualUser"),
    SoundService = game:GetService("SoundService"),
    GuiService = game:GetService("GuiService"),
}

local LocalPlayer = Services.Players.LocalPlayer or Services.Players.PlayerAdded:Wait()
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = Services.Workspace.CurrentCamera

local BIND_NAME = "ProScriptHub_WarZ_IndirectESP"
local Alive = true
local Connections = {}

local function TrackConn(conn)
    if conn then
        table.insert(Connections, conn)
    end
    return conn
end

-- Resolve safest writable GUI container (gethui -> CoreGui -> PlayerGui)
local function GetExternalGuiParent()
    local okHui, hui = pcall(function()
        return (type(gethui) == "function") and gethui() or nil
    end)
    if okHui and hui then
        return hui
    end

    local okCore = pcall(function()
        local probe = Instance.new("Folder")
        probe.Parent = Services.CoreGui
        probe:Destroy()
    end)
    if okCore then
        return Services.CoreGui
    end

    return PlayerGui
end

-- Some executors isolate BillboardGui/Highlight inside gethui(), so keep
-- 3D Adornee overlays in CoreGui (if writable) or PlayerGui outside Workspace.
local function GetWorldOverlayParent()
    local okCore = pcall(function()
        local probe = Instance.new("Folder")
        probe.Parent = Services.CoreGui
        probe:Destroy()
    end)
    if okCore then
        return Services.CoreGui
    end
    return PlayerGui
end

local function CleanupOldArtifacts()
    local containers = { PlayerGui }
    pcall(function()
        if type(gethui) == "function" then
            table.insert(containers, gethui())
        end
    end)
    pcall(function()
        table.insert(containers, Services.CoreGui)
    end)

    for _, parentObj in ipairs(containers) do
        pcall(function()
            local oldGui = parentObj and parentObj:FindFirstChild("ProScriptHub")
            if oldGui then oldGui:Destroy() end
            local oldFolder = parentObj and parentObj:FindFirstChild("ProScriptWarZOverlays")
            if oldFolder then oldFolder:Destroy() end
        end)
    end

    local oldBlur = Services.Lighting:FindFirstChild("ProScriptBlur")
    if oldBlur then oldBlur:Destroy() end
end

CleanupOldArtifacts()

local TargetGuiParent = GetExternalGuiParent()
local OverlayParent = GetWorldOverlayParent()

-- Configuration
local Config = {
    -- Master & Engine
    ESPMaster = true,
    ESPRenderMode = "ผสม (2D+BB)", -- "2D ScreenGui" | "Billboard (นิ่งสุด)" | "ผสม (2D+BB)"
    ESPTeamCheck = true,
    ESPSkipDisconnected = true,
    ESPUseTeamColor = false,
    ESPRainbow = false,

    -- Colors & Styling
    ESPColor = Color3.fromRGB(62, 235, 130),
    ESPItemColor = Color3.fromRGB(255, 215, 65),
    ESPNPCColor = Color3.fromRGB(255, 85, 85),
    ESPThickness = 2,
    ESPTextSize = 12,

    -- Player ESP Elements
    ESPBox = true,
    ESPBoxStyle = "กรอบมุม", -- "กรอบเต็ม" | "กรอบมุม"
    ESPBoxFill = false,
    ESPHeadDot = true,
    ESPSkeleton = false,
    ESPSkeletonDist = 120,
    ESPTracer = false,
    ESPTracerOrigin = "ล่างจอ", -- "ล่างจอ" | "กลางจอ" | "บนจอ"
    ESPNameDist = true,
    ESPWeapon = true,
    ESPHealth = true,
    ESPOffscreen = true,
    ESPMaxDist = 1200,

    -- Anti-Jitter Tuning
    ESPSmooth = 18, -- 0 = instant, 10-30 = silky smooth
    ESPDeadzone = 0.75, -- pixels

    -- Indirect Chams (Adornee outside Workspace)
    ESPChams = false,
    ESPChamsMode = "Adornment 3D", -- "Adornment 3D" | "Highlight โควตา"
    ESPChamsAlpha = 0.65,
    ESPHighlightCap = 20, -- Safe cap below Roblox ~31 Highlight limit
    ESPBox3D = false,

    -- Radar & Proximity Alert
    RadarEnabled = false,
    RadarSize = 140,
    RadarRange = 200,
    RadarShowWorld = true,
    AlertEnabled = true,
    AlertRadius = 80,
    AlertSound = false,

    -- WarZ Map & Loot Filters
    ESPWorldDrops = true,
    ESPPendingDrops = true,
    ESPCrates = true,
    ESPVehicles = false,
    ESPLockers = false,
    ESPFurnaces = false,
    ESPBarricades = false,
    ESPPostBoxes = false,
    ESPBosses = true,
    ESPHumanoidNPC = true,
    ESPServiceNPC = false,
    ESPItemMaxDist = 450,
    ESPMaxWorldLabels = 45,

    -- Performance & Throttle
    TextThrottle = 0.14, -- seconds between text/weapon/HP refreshes
    ReduceEffects = false,
    LowGraphics = false,
    FPSBoost = false,

    -- UI & Settings
    AntiAFK = true,
    UIBlur = false,
    UITransparency = 0.04,
    LightSoftTheme = false,
    UIFontScale = 100,
}

-- Theme Palette (Dark Emerald matching ProScript Hub)
local Theme = {
    Background = Color3.fromRGB(13, 18, 15),
    Sidebar = Color3.fromRGB(17, 24, 20),
    ColumnBg = Color3.fromRGB(20, 29, 24),
    CardBg = Color3.fromRGB(26, 38, 31),
    CardHover = Color3.fromRGB(32, 47, 38),
    CardStroke = Color3.fromRGB(40, 64, 49),
    AccentLight = Color3.fromRGB(72, 232, 134),
    AccentDark = Color3.fromRGB(38, 194, 98),
    Stroke = Color3.fromRGB(48, 86, 62),
    TextPrimary = Color3.fromRGB(242, 252, 245),
    TextSecondary = Color3.fromRGB(168, 202, 178),
    DangerBg = Color3.fromRGB(64, 22, 28),
    DangerHover = Color3.fromRGB(220, 48, 60),
    DangerStroke = Color3.fromRGB(235, 75, 85),
    DangerIcon = Color3.fromRGB(255, 105, 115),
}

local ColorPresets = {
    { Name = "เขียว", Color = Color3.fromRGB(62, 235, 130) },
    { Name = "เหลือง", Color = Color3.fromRGB(255, 215, 65) },
    { Name = "แดง", Color = Color3.fromRGB(255, 75, 85) },
    { Name = "ฟ้า", Color = Color3.fromRGB(55, 195, 255) },
    { Name = "ม่วง", Color = Color3.fromRGB(185, 105, 255) },
    { Name = "ชมพู", Color = Color3.fromRGB(255, 105, 195) },
    { Name = "ส้ม", Color = Color3.fromRGB(255, 145, 50) },
    { Name = "ขาว", Color = Color3.fromRGB(255, 255, 255) },
}

local Typography = {
    FontHeading = Enum.Font.GothamBlack,
    FontBold = Enum.Font.GothamBold,
    FontMedium = Enum.Font.GothamMedium,
    TitleSize = 17,
    SubTitleSize = 12,
    SectionHeader = 15,
    TabText = 13,
    ItemTitle = 13,
    ItemDesc = 11,
    ControlText = 12,
    ProfileTitle = 13,
    ProfileSub = 11,
}

local SmoothInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local FastInfo = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function Tween(inst, info, props)
    local tw = Services.TweenService:Create(inst, info, props)
    tw:Play()
    return tw
end

-- Runtime State Bucket (keeps top-level local count low)
local State = {
    isWindowOpen = true,
    isMinimized = false,
    visSeq = 0,
    savedSize = UDim2.new(0, 730, 0, 450),
    baseScale = 1,
    activeTab = nil,
    lastTextUpdate = 0,
    lastWorldTextUpdate = 0,
    lastHighlightUpdate = 0,
    lastWorldScan = 0,
    lastAlertSound = 0,
    lastFrameTime = os.clock(),
    playerPool = {},
    worldObjects = {}, -- [Instance] = { kind, label, colorOverride, adornee, bb, txt, dot }
    worldLabelsSorted = {},
    radarPlayerDots = {},
    radarWorldDots = {},
    highlightPool = {},
    trackedFolders = {},
    folderConns = {},
    fxBackup = {
        savedLighting = false,
        globalShadows = true,
        fogEnd = 100000,
        postEffects = {},
        particles = {},
        parts = {},
        decals = {},
    },
    registeredTexts = {},
    transparentFrames = { Main = {}, Sub = {}, Columns = {}, Cards = {} },
    allTabs = {},
}

-- =========================================================================
-- UI ROOT & WORLD OVERLAY CONTAINER
-- =========================================================================
local UI = {}

UI.BlurEffect = Instance.new("BlurEffect")
UI.BlurEffect.Name = "ProScriptBlur"
UI.BlurEffect.Size = 12
UI.BlurEffect.Enabled = Config.UIBlur
UI.BlurEffect.Parent = Services.Lighting

UI.WorldFolder = Instance.new("Folder")
UI.WorldFolder.Name = "ProScriptWarZOverlays"
UI.WorldFolder.Parent = OverlayParent

UI.ScreenGui = Instance.new("ScreenGui")
UI.ScreenGui.Name = "ProScriptHub"
UI.ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
UI.ScreenGui.DisplayOrder = 999999999
UI.ScreenGui.ResetOnSpawn = false
UI.ScreenGui.IgnoreGuiInset = true

pcall(function()
    if syn and syn.protect_gui then
        syn.protect_gui(UI.ScreenGui)
    end
end)
UI.ScreenGui.Parent = TargetGuiParent

-- ESP Layer (lowest ZIndex inside ScreenGui so menu always stays above)
UI.ESPContainer = Instance.new("Frame")
UI.ESPContainer.Name = "ProScriptESPContainer"
UI.ESPContainer.Parent = UI.ScreenGui
UI.ESPContainer.BackgroundTransparency = 1
UI.ESPContainer.BorderSizePixel = 0
UI.ESPContainer.Size = UDim2.new(1, 0, 1, 0)
UI.ESPContainer.ZIndex = 1

-- Subtle Alert Sound (built-in client wav, no external HTTP needed)
UI.AlertSound = Instance.new("Sound")
UI.AlertSound.Name = "ProScriptAlertPing"
UI.AlertSound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
UI.AlertSound.Volume = 0.25
UI.AlertSound.Parent = UI.ScreenGui

-- Font & Transparency helpers
local function RegisterText(label, baseSize)
    label.TextSize = baseSize
    table.insert(State.registeredTexts, { Instance = label, BaseSize = baseSize })
end

local function ApplyFontScale(scalePercent)
    Config.UIFontScale = scalePercent
    local mult = scalePercent / 100
    for _, item in ipairs(State.registeredTexts) do
        if item.Instance and item.Instance.Parent then
            item.Instance.TextSize = math.clamp(math.floor(item.BaseSize * mult + 0.5), 10, 26)
        end
    end
end

local function ApplyTransparency(val)
    Config.UITransparency = val
    local subTrans = math.clamp(val * 0.85, 0, 0.88)
    local cardTrans = math.clamp(val * 0.65, 0, 0.82)
    for _, f in ipairs(State.transparentFrames.Main) do
        f.BackgroundTransparency = val
    end
    for _, f in ipairs(State.transparentFrames.Sub) do
        f.BackgroundTransparency = subTrans
    end
    for _, f in ipairs(State.transparentFrames.Columns) do
        f.BackgroundTransparency = subTrans
    end
    for _, f in ipairs(State.transparentFrames.Cards) do
        f.BackgroundTransparency = cardTrans
    end
end

-- Direct drag utility (no Tween spam per touch event -> smooth on mobile)
local function MakeDraggable(handle, targetFrame, onTapCallback)
    local dragging = false
    local activeInput = nil
    local dragStart = nil
    local startPos = nil
    local movedDist = 0

    TrackConn(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            activeInput = input
            dragStart = input.Position
            startPos = targetFrame.Position
            movedDist = 0

            local endConn
            endConn = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    if endConn then endConn:Disconnect() end
                    if activeInput == input then
                        dragging = false
                        activeInput = nil
                        if onTapCallback and movedDist < 10 then
                            onTapCallback()
                        end
                    end
                end
            end)
        end
    end))

    TrackConn(Services.UserInputService.InputChanged:Connect(function(input)
        if dragging and (input == activeInput
            or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - dragStart
            movedDist = delta.Magnitude
            targetFrame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end))
end

local DefaultLogo = "rbxassetid://10723414902"
local LogoUrl = "https://i.postimg.cc/BQHJQMyH/loko-kemm-ng-P-re-xng-por-Hub-(1).png"
local DefaultOpenBtnPos = UDim2.new(0.28, 0, 0.08, 0)
local DefaultW, DefaultH = 730, 450
local MinW, MinH = 540, 320
local MaxW, MaxH = 960, 620

-- Floating Toggle Button
UI.OpenButton = Instance.new("TextButton")
UI.OpenButton.Name = "OpenButton"
UI.OpenButton.Parent = UI.ScreenGui
UI.OpenButton.AnchorPoint = Vector2.new(0.5, 0.5)
UI.OpenButton.BackgroundColor3 = Theme.Background
UI.OpenButton.BackgroundTransparency = 0.04
UI.OpenButton.Position = DefaultOpenBtnPos
UI.OpenButton.Size = UDim2.fromOffset(54, 54)
UI.OpenButton.AutoButtonColor = false
UI.OpenButton.Text = ""
UI.OpenButton.ZIndex = 200
do
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(1, 0)
    c.Parent = UI.OpenButton

    local st = Instance.new("UIStroke")
    st.Color = Theme.AccentLight
    st.Thickness = 2.2
    st.Transparency = 0.08
    st.Parent = UI.OpenButton

    UI.OpenLogo = Instance.new("ImageLabel")
    UI.OpenLogo.Parent = UI.OpenButton
    UI.OpenLogo.BackgroundTransparency = 1
    UI.OpenLogo.Position = UDim2.fromOffset(3, 3)
    UI.OpenLogo.Size = UDim2.new(1, -6, 1, -6)
    UI.OpenLogo.Image = DefaultLogo
    UI.OpenLogo.ScaleType = Enum.ScaleType.Fit
    UI.OpenLogo.ZIndex = 201

    local lc = Instance.new("UICorner")
    lc.CornerRadius = UDim.new(1, 0)
    lc.Parent = UI.OpenLogo

    UI.OpenStatusDot = Instance.new("Frame")
    UI.OpenStatusDot.Parent = UI.OpenButton
    UI.OpenStatusDot.BackgroundColor3 = Theme.AccentLight
    UI.OpenStatusDot.Position = UDim2.new(1, -13, 1, -13)
    UI.OpenStatusDot.Size = UDim2.fromOffset(12, 12)
    UI.OpenStatusDot.ZIndex = 202

    local dc = Instance.new("UICorner")
    dc.CornerRadius = UDim.new(1, 0)
    dc.Parent = UI.OpenStatusDot

    local dst = Instance.new("UIStroke")
    dst.Color = Theme.Background
    dst.Thickness = 2
    dst.Parent = UI.OpenStatusDot
end

-- Main Window Frame
UI.MainFrame = Instance.new("Frame")
UI.MainFrame.Name = "MainFrame"
UI.MainFrame.Parent = UI.ScreenGui
UI.MainFrame.BackgroundColor3 = Theme.Background
UI.MainFrame.BackgroundTransparency = Config.UITransparency
UI.MainFrame.BorderSizePixel = 0
UI.MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
UI.MainFrame.Position = UDim2.fromScale(0.5, 0.5)
UI.MainFrame.Size = UDim2.fromOffset(DefaultW, DefaultH)
UI.MainFrame.ClipsDescendants = true
UI.MainFrame.Visible = true
UI.MainFrame.Active = true
UI.MainFrame.ZIndex = 100
table.insert(State.transparentFrames.Main, UI.MainFrame)

UI.MainScale = Instance.new("UIScale")
UI.MainScale.Parent = UI.MainFrame

local function GetResponsiveBaseScale()
    local cam = Services.Workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local sx = vp.X < 780 and math.clamp((vp.X - 24) / DefaultW, 0.48, 1) or 1
    local sy = vp.Y < 490 and math.clamp((vp.Y - 24) / DefaultH, 0.55, 1) or 1
    return math.min(sx, sy)
end

State.baseScale = GetResponsiveBaseScale()
UI.MainScale.Scale = State.baseScale

local function BindViewportWatcher()
    local cam = Services.Workspace.CurrentCamera
    if cam then
        TrackConn(cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
            State.baseScale = GetResponsiveBaseScale()
            if UI.MainFrame.Visible then
                UI.MainScale.Scale = State.baseScale
            end
        end))
    end
end
BindViewportWatcher()

TrackConn(Services.Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    Camera = Services.Workspace.CurrentCamera
    BindViewportWatcher()
end))

do
    local mc = Instance.new("UICorner")
    mc.CornerRadius = UDim.new(0, 14)
    mc.Parent = UI.MainFrame

    local ms = Instance.new("UIStroke")
    ms.Color = Theme.Stroke
    ms.Thickness = 1.8
    ms.Transparency = 0.15
    ms.Parent = UI.MainFrame
end

local function SetWindowVisible(show)
    State.visSeq = State.visSeq + 1
    local mySeq = State.visSeq
    State.isWindowOpen = show
    State.baseScale = GetResponsiveBaseScale()

    if show then
        UI.MainFrame.Visible = true
        UI.MainScale.Scale = State.baseScale * 0.93
        Tween(UI.MainScale, SmoothInfo, { Scale = State.baseScale })
        Tween(UI.OpenButton, FastInfo, { Size = UDim2.fromOffset(54, 54) })
        Tween(UI.OpenStatusDot, FastInfo, { BackgroundColor3 = Theme.AccentLight })
        if Config.UIBlur and not State.isMinimized then
            UI.BlurEffect.Enabled = true
            Tween(UI.BlurEffect, SmoothInfo, { Size = 12 })
        end
    else
        Tween(UI.MainScale, FastInfo, { Scale = State.baseScale * 0.93 })
        Tween(UI.OpenButton, FastInfo, { Size = UDim2.fromOffset(48, 48) })
        Tween(UI.OpenStatusDot, FastInfo, { BackgroundColor3 = Theme.DangerHover })
        if Config.UIBlur then
            Tween(UI.BlurEffect, FastInfo, { Size = 0 })
            task.delay(0.15, function()
                if Alive and mySeq == State.visSeq and not State.isWindowOpen then
                    UI.BlurEffect.Enabled = false
                end
            end)
        end
        task.delay(0.13, function()
            if Alive and mySeq == State.visSeq and not State.isWindowOpen then
                UI.MainFrame.Visible = false
            end
        end)
    end
end

MakeDraggable(UI.OpenButton, UI.OpenButton, function()
    SetWindowVisible(not State.isWindowOpen)
end)

-- Top Header Bar
UI.TopBar = Instance.new("Frame")
UI.TopBar.Name = "TopBar"
UI.TopBar.Parent = UI.MainFrame
UI.TopBar.BackgroundColor3 = Theme.Sidebar
UI.TopBar.BackgroundTransparency = Config.UITransparency * 0.85
UI.TopBar.BorderSizePixel = 0
UI.TopBar.Size = UDim2.new(1, 0, 0, 56)
UI.TopBar.Active = true
table.insert(State.transparentFrames.Sub, UI.TopBar)

UI.TopFix = Instance.new("Frame")
UI.TopFix.Parent = UI.TopBar
UI.TopFix.BackgroundColor3 = Theme.Sidebar
UI.TopFix.BackgroundTransparency = Config.UITransparency * 0.85
UI.TopFix.BorderSizePixel = 0
UI.TopFix.Position = UDim2.new(0, 0, 1, -14)
UI.TopFix.Size = UDim2.new(1, 0, 0, 14)
table.insert(State.transparentFrames.Sub, UI.TopFix)

UI.TopDivider = Instance.new("Frame")
UI.TopDivider.Parent = UI.TopBar
UI.TopDivider.BackgroundColor3 = Theme.Stroke
UI.TopDivider.BackgroundTransparency = 0.55
UI.TopDivider.BorderSizePixel = 0
UI.TopDivider.Position = UDim2.new(0, 0, 1, -1)
UI.TopDivider.Size = UDim2.new(1, 0, 0, 1)

do
    local tc = Instance.new("UICorner")
    tc.CornerRadius = UDim.new(0, 14)
    tc.Parent = UI.TopBar

    UI.HeaderLogo = Instance.new("ImageLabel")
    UI.HeaderLogo.Parent = UI.TopBar
    UI.HeaderLogo.BackgroundColor3 = Theme.CardBg
    UI.HeaderLogo.Position = UDim2.new(0, 14, 0.5, -19)
    UI.HeaderLogo.Size = UDim2.fromOffset(38, 38)
    UI.HeaderLogo.Image = DefaultLogo

    local hlc = Instance.new("UICorner")
    hlc.CornerRadius = UDim.new(1, 0)
    hlc.Parent = UI.HeaderLogo

    local hls = Instance.new("UIStroke")
    hls.Color = Theme.AccentLight
    hls.Thickness = 1.5
    hls.Parent = UI.HeaderLogo

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Parent = UI.TopBar
    titleLbl.BackgroundTransparency = 1
    titleLbl.Position = UDim2.fromOffset(62, 8)
    titleLbl.Size = UDim2.new(1, -170, 0, 22)
    titleLbl.Font = Typography.FontHeading
    titleLbl.Text = "เรื่องโปร Hub | WarZ ESP"
    titleLbl.TextColor3 = Theme.TextPrimary
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(titleLbl, Typography.TitleSize)

    local creditBtn = Instance.new("TextButton")
    creditBtn.Parent = UI.TopBar
    creditBtn.BackgroundTransparency = 1
    creditBtn.Position = UDim2.fromOffset(62, 30)
    creditBtn.Size = UDim2.new(1, -170, 0, 18)
    creditBtn.Font = Typography.FontMedium
    creditBtn.Text = "ช่องนี้เรื่องโปร | ดิสคอร์ด: https://discord.gg/gZpkSgmR8"
    creditBtn.TextColor3 = Theme.AccentLight
    creditBtn.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(creditBtn, Typography.SubTitleSize)

    TrackConn(creditBtn.MouseButton1Click:Connect(function()
        pcall(function()
            if type(setclipboard) == "function" then
                setclipboard("https://discord.gg/gZpkSgmR8")
                creditBtn.Text = "คัดลอกลิงก์ดิสคอร์ดเรียบร้อยแล้ว!"
                task.delay(1.5, function()
                    if Alive and creditBtn.Parent then
                        creditBtn.Text = "ช่องนี้เรื่องโปร | ดิสคอร์ด: https://discord.gg/gZpkSgmR8"
                    end
                end)
            end
        end)
    end))
end

MakeDraggable(UI.TopBar, UI.MainFrame)

-- Load custom logo asynchronously without stalling UI creation
task.spawn(function()
    pcall(function()
        local getAsset = getcustomasset or getsynasset
        if getAsset and type(writefile) == "function" and type(isfile) == "function" then
            local fname = "ProScript_Logo_V3.png"
            if not isfile(fname) then
                writefile(fname, game:HttpGet(LogoUrl))
            end
            local customId = getAsset(fname)
            if Alive and customId then
                UI.OpenLogo.Image = customId
                UI.HeaderLogo.Image = customId
            end
        end
    end)
end)

-- Minimize / Close Buttons
UI.MinimizeButton = Instance.new("TextButton")
UI.MinimizeButton.Parent = UI.TopBar
UI.MinimizeButton.BackgroundColor3 = Theme.CardBg
UI.MinimizeButton.BackgroundTransparency = 0.1
UI.MinimizeButton.Position = UDim2.new(1, -92, 0.5, -17)
UI.MinimizeButton.Size = UDim2.fromOffset(34, 34)
UI.MinimizeButton.AutoButtonColor = false
UI.MinimizeButton.Text = ""

UI.CloseButton = Instance.new("TextButton")
UI.CloseButton.Parent = UI.TopBar
UI.CloseButton.BackgroundColor3 = Theme.DangerBg
UI.CloseButton.BackgroundTransparency = 0.08
UI.CloseButton.Position = UDim2.new(1, -48, 0.5, -17)
UI.CloseButton.Size = UDim2.fromOffset(34, 34)
UI.CloseButton.AutoButtonColor = false
UI.CloseButton.Text = ""

UI.BodyFrame = Instance.new("Frame")
UI.BodyFrame.Name = "BodyFrame"
UI.BodyFrame.Parent = UI.MainFrame
UI.BodyFrame.BackgroundTransparency = 1
UI.BodyFrame.Position = UDim2.fromOffset(0, 56)
UI.BodyFrame.Size = UDim2.new(1, 0, 1, -56)

UI.ResizeHandle = Instance.new("TextButton")
UI.ResizeHandle.Parent = UI.MainFrame
UI.ResizeHandle.BackgroundTransparency = 1
UI.ResizeHandle.Position = UDim2.new(1, -24, 1, -24)
UI.ResizeHandle.Size = UDim2.fromOffset(24, 24)
UI.ResizeHandle.AutoButtonColor = false
UI.ResizeHandle.Text = ""
UI.ResizeHandle.ZIndex = 115

do
    local minC = Instance.new("UICorner")
    minC.CornerRadius = UDim.new(0, 9)
    minC.Parent = UI.MinimizeButton
    local minS = Instance.new("UIStroke")
    minS.Color = Theme.Stroke
    minS.Thickness = 1.2
    minS.Transparency = 0.25
    minS.Parent = UI.MinimizeButton

    local barH = Instance.new("Frame")
    barH.Parent = UI.MinimizeButton
    barH.AnchorPoint = Vector2.new(0.5, 0.5)
    barH.BackgroundColor3 = Theme.TextPrimary
    barH.BorderSizePixel = 0
    barH.Position = UDim2.fromScale(0.5, 0.5)
    barH.Size = UDim2.fromOffset(14, 2.5)
    Instance.new("UICorner", barH).CornerRadius = UDim.new(1, 0)

    local barV = Instance.new("Frame")
    barV.Parent = UI.MinimizeButton
    barV.AnchorPoint = Vector2.new(0.5, 0.5)
    barV.BackgroundColor3 = Theme.TextPrimary
    barV.BorderSizePixel = 0
    barV.Position = UDim2.fromScale(0.5, 0.5)
    barV.Size = UDim2.fromOffset(2.5, 0)
    barV.Visible = false
    Instance.new("UICorner", barV).CornerRadius = UDim.new(1, 0)

    TrackConn(UI.MinimizeButton.MouseEnter:Connect(function()
        Tween(UI.MinimizeButton, FastInfo, { BackgroundColor3 = Theme.AccentDark })
        Tween(barH, FastInfo, { BackgroundColor3 = Theme.Background })
        Tween(barV, FastInfo, { BackgroundColor3 = Theme.Background })
    end))
    TrackConn(UI.MinimizeButton.MouseLeave:Connect(function()
        Tween(UI.MinimizeButton, FastInfo, { BackgroundColor3 = Theme.CardBg })
        Tween(barH, FastInfo, { BackgroundColor3 = Theme.TextPrimary })
        Tween(barV, FastInfo, { BackgroundColor3 = Theme.TextPrimary })
    end))

    TrackConn(UI.MinimizeButton.MouseButton1Click:Connect(function()
        State.isMinimized = not State.isMinimized
        if State.isMinimized then
            State.savedSize = UI.MainFrame.Size
            UI.BodyFrame.Visible = false
            UI.ResizeHandle.Visible = false
            UI.TopDivider.Visible = false
            UI.TopFix.Visible = false
            barV.Visible = true
            Tween(barV, FastInfo, { Size = UDim2.fromOffset(2.5, 14) })
            Tween(UI.MainFrame, SmoothInfo, { Size = UDim2.fromOffset(State.savedSize.X.Offset, 56) })
            if Config.UIBlur then Tween(UI.BlurEffect, FastInfo, { Size = 0 }) end
        else
            Tween(barV, FastInfo, { Size = UDim2.fromOffset(2.5, 0) })
            task.delay(0.12, function()
                if Alive and not State.isMinimized then barV.Visible = false end
            end)
            UI.TopDivider.Visible = true
            UI.TopFix.Visible = true
            Tween(UI.MainFrame, SmoothInfo, { Size = State.savedSize })
            if Config.UIBlur then
                UI.BlurEffect.Enabled = true
                Tween(UI.BlurEffect, SmoothInfo, { Size = 12 })
            end
            task.delay(0.12, function()
                if Alive and not State.isMinimized then
                    UI.BodyFrame.Visible = true
                    UI.ResizeHandle.Visible = true
                end
            end)
        end
    end))

    Instance.new("UICorner", UI.CloseButton).CornerRadius = UDim.new(0, 9)
    local clsS = Instance.new("UIStroke")
    clsS.Color = Theme.DangerStroke
    clsS.Thickness = 1.3
    clsS.Transparency = 0.15
    clsS.Parent = UI.CloseButton

    local xl1 = Instance.new("Frame")
    xl1.Parent = UI.CloseButton
    xl1.AnchorPoint = Vector2.new(0.5, 0.5)
    xl1.BackgroundColor3 = Theme.DangerIcon
    xl1.BorderSizePixel = 0
    xl1.Position = UDim2.fromScale(0.5, 0.5)
    xl1.Size = UDim2.fromOffset(16, 2.5)
    xl1.Rotation = 45
    Instance.new("UICorner", xl1).CornerRadius = UDim.new(1, 0)

    local xl2 = Instance.new("Frame")
    xl2.Parent = UI.CloseButton
    xl2.AnchorPoint = Vector2.new(0.5, 0.5)
    xl2.BackgroundColor3 = Theme.DangerIcon
    xl2.BorderSizePixel = 0
    xl2.Position = UDim2.fromScale(0.5, 0.5)
    xl2.Size = UDim2.fromOffset(16, 2.5)
    xl2.Rotation = -45
    Instance.new("UICorner", xl2).CornerRadius = UDim.new(1, 0)

    TrackConn(UI.CloseButton.MouseEnter:Connect(function()
        Tween(UI.CloseButton, FastInfo, { BackgroundColor3 = Theme.DangerHover })
        Tween(xl1, FastInfo, { BackgroundColor3 = Color3.new(1, 1, 1) })
        Tween(xl2, FastInfo, { BackgroundColor3 = Color3.new(1, 1, 1) })
    end))
    TrackConn(UI.CloseButton.MouseLeave:Connect(function()
        Tween(UI.CloseButton, FastInfo, { BackgroundColor3 = Theme.DangerBg })
        Tween(xl1, FastInfo, { BackgroundColor3 = Theme.DangerIcon })
        Tween(xl2, FastInfo, { BackgroundColor3 = Theme.DangerIcon })
    end))
    TrackConn(UI.CloseButton.MouseButton1Click:Connect(function()
        SetWindowVisible(false)
    end))

    -- Resize grips
    local g1 = Instance.new("Frame")
    g1.Parent = UI.ResizeHandle
    g1.AnchorPoint = Vector2.new(0.5, 0.5)
    g1.BackgroundColor3 = Theme.AccentLight
    g1.BorderSizePixel = 0
    g1.Position = UDim2.fromScale(0.6, 0.6)
    g1.Rotation = -45
    g1.Size = UDim2.fromOffset(12, 2)

    local g2 = Instance.new("Frame")
    g2.Parent = UI.ResizeHandle
    g2.AnchorPoint = Vector2.new(0.5, 0.5)
    g2.BackgroundColor3 = Theme.AccentLight
    g2.BorderSizePixel = 0
    g2.Position = UDim2.fromScale(0.75, 0.75)
    g2.Rotation = -45
    g2.Size = UDim2.fromOffset(6, 2)

    local isResizing, rInput, rStart, initSize = false, nil, nil, nil
    TrackConn(UI.ResizeHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            isResizing = true
            rInput = input
            rStart = input.Position
            initSize = UI.MainFrame.Size
            local ec
            ec = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    if ec then ec:Disconnect() end
                    isResizing = false
                    rInput = nil
                end
            end)
        end
    end))
    TrackConn(Services.UserInputService.InputChanged:Connect(function(input)
        if isResizing and not State.isMinimized and (input == rInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - rStart
            local div = UI.MainScale.Scale > 0 and UI.MainScale.Scale or 1
            local newW = math.clamp(initSize.X.Offset + (delta.X / div), MinW, MaxW)
            local newH = math.clamp(initSize.Y.Offset + (delta.Y / div), MinH, MaxH)
            UI.MainFrame.Size = UDim2.fromOffset(newW, newH)
            State.savedSize = UI.MainFrame.Size
        end
    end))
end

-- Sidebar & Profile Card
UI.Sidebar = Instance.new("Frame")
UI.Sidebar.Parent = UI.BodyFrame
UI.Sidebar.BackgroundColor3 = Theme.Sidebar
UI.Sidebar.BackgroundTransparency = Config.UITransparency * 0.85
UI.Sidebar.BorderSizePixel = 0
UI.Sidebar.Position = UDim2.fromOffset(10, 10)
UI.Sidebar.Size = UDim2.new(0, 174, 1, -20)
table.insert(State.transparentFrames.Sub, UI.Sidebar)

Instance.new("UICorner", UI.Sidebar).CornerRadius = UDim.new(0, 11)
do
    local ss = Instance.new("UIStroke")
    ss.Color = Theme.Stroke
    ss.Thickness = 1.1
    ss.Transparency = 0.3
    ss.Parent = UI.Sidebar
end

UI.SidebarScroll = Instance.new("ScrollingFrame")
UI.SidebarScroll.Parent = UI.Sidebar
UI.SidebarScroll.Active = true
UI.SidebarScroll.BackgroundTransparency = 1
UI.SidebarScroll.BorderSizePixel = 0
UI.SidebarScroll.Position = UDim2.fromOffset(8, 8)
UI.SidebarScroll.Size = UDim2.new(1, -16, 1, -68)
UI.SidebarScroll.CanvasSize = UDim2.fromOffset(0, 260)
UI.SidebarScroll.ScrollBarThickness = 2
UI.SidebarScroll.ScrollBarImageColor3 = Theme.AccentLight

do
    local sl = Instance.new("UIListLayout")
    sl.Parent = UI.SidebarScroll
    sl.SortOrder = Enum.SortOrder.LayoutOrder
    sl.Padding = UDim.new(0, 6)
    TrackConn(sl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        UI.SidebarScroll.CanvasSize = UDim2.fromOffset(0, sl.AbsoluteContentSize.Y + 12)
    end))

    local prof = Instance.new("Frame")
    prof.Parent = UI.Sidebar
    prof.BackgroundColor3 = Theme.CardBg
    prof.BackgroundTransparency = Config.UITransparency * 0.65
    prof.Position = UDim2.new(0, 8, 1, -54)
    prof.Size = UDim2.new(1, -16, 0, 46)
    table.insert(State.transparentFrames.Cards, prof)
    Instance.new("UICorner", prof).CornerRadius = UDim.new(0, 9)
    local ps = Instance.new("UIStroke")
    ps.Color = Theme.CardStroke
    ps.Thickness = 1
    ps.Transparency = 0.35
    ps.Parent = prof

    local av = Instance.new("ImageLabel")
    av.Parent = prof
    av.BackgroundColor3 = Theme.Background
    av.Position = UDim2.new(0, 7, 0.5, -16)
    av.Size = UDim2.fromOffset(32, 32)
    av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=150&h=150"
    Instance.new("UICorner", av).CornerRadius = UDim.new(1, 0)

    local pn = Instance.new("TextLabel")
    pn.Parent = prof
    pn.BackgroundTransparency = 1
    pn.Position = UDim2.fromOffset(46, 6)
    pn.Size = UDim2.new(1, -52, 0, 17)
    pn.Font = Typography.FontBold
    pn.Text = string.sub(LocalPlayer.Name, 1, 5) .. "***"
    pn.TextColor3 = Theme.TextPrimary
    pn.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(pn, Typography.ProfileTitle)

    UI.ProfileStatus = Instance.new("TextLabel")
    UI.ProfileStatus.Parent = prof
    UI.ProfileStatus.BackgroundTransparency = 1
    UI.ProfileStatus.Position = UDim2.fromOffset(46, 23)
    UI.ProfileStatus.Size = UDim2.new(1, -52, 0, 16)
    UI.ProfileStatus.Font = Typography.FontMedium
    UI.ProfileStatus.Text = "ESP: พร้อมใช้งาน"
    UI.ProfileStatus.TextColor3 = Theme.AccentLight
    UI.ProfileStatus.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(UI.ProfileStatus, Typography.ProfileSub)
end

UI.PagesHolder = Instance.new("Frame")
UI.PagesHolder.Parent = UI.BodyFrame
UI.PagesHolder.BackgroundTransparency = 1
UI.PagesHolder.Position = UDim2.fromOffset(194, 10)
UI.PagesHolder.Size = UDim2.new(1, -204, 1, -20)

-- =========================================================================
-- UI COMPONENT BUILDERS
-- =========================================================================
local Components = {}

function Components.CreateTab(tabName, orderIdx, leftHeader, rightHeader)
    local btn = Instance.new("TextButton")
    btn.Name = tabName .. "Tab"
    btn.Parent = UI.SidebarScroll
    btn.BackgroundColor3 = Theme.CardBg
    btn.BackgroundTransparency = Config.UITransparency * 0.65
    btn.BorderSizePixel = 0
    btn.Size = UDim2.new(1, 0, 0, 40)
    btn.AutoButtonColor = false
    btn.Text = ""
    btn.LayoutOrder = orderIdx
    table.insert(State.transparentFrames.Cards, btn)
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

    local pill = Instance.new("Frame")
    pill.Parent = btn
    pill.AnchorPoint = Vector2.new(0, 0.5)
    pill.BackgroundColor3 = Theme.TextSecondary
    pill.Position = UDim2.new(0, 10, 0.5, 0)
    pill.Size = UDim2.fromOffset(4, 14)
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

    local lbl = Instance.new("TextLabel")
    lbl.Parent = btn
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.fromOffset(22, 0)
    lbl.Size = UDim2.new(1, -28, 1, 0)
    lbl.Font = Typography.FontBold
    lbl.Text = tabName
    lbl.TextColor3 = Theme.TextSecondary
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(lbl, Typography.TabText)

    local page = Instance.new("Frame")
    page.Parent = UI.PagesHolder
    page.BackgroundTransparency = 1
    page.Size = UDim2.fromScale(1, 1)
    page.Visible = false

    local function BuildColumn(headerText, pos, size)
        local box = Instance.new("Frame")
        box.Parent = page
        box.BackgroundColor3 = Theme.ColumnBg
        box.BackgroundTransparency = Config.UITransparency * 0.85
        box.Position = pos
        box.Size = size
        table.insert(State.transparentFrames.Columns, box)
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 11)
        local st = Instance.new("UIStroke")
        st.Color = Theme.Stroke
        st.Thickness = 1.1
        st.Transparency = 0.3
        st.Parent = box

        local hl = Instance.new("TextLabel")
        hl.Parent = box
        hl.BackgroundTransparency = 1
        hl.Position = UDim2.fromOffset(14, 9)
        hl.Size = UDim2.new(1, -28, 0, 22)
        hl.Font = Typography.FontHeading
        hl.Text = headerText
        hl.TextColor3 = Theme.AccentLight
        hl.TextXAlignment = Enum.TextXAlignment.Left
        RegisterText(hl, Typography.SectionHeader)

        local div = Instance.new("Frame")
        div.Parent = box
        div.BackgroundColor3 = Theme.Stroke
        div.BackgroundTransparency = 0.55
        div.BorderSizePixel = 0
        div.Position = UDim2.fromOffset(12, 34)
        div.Size = UDim2.new(1, -24, 0, 1)

        local scroll = Instance.new("ScrollingFrame")
        scroll.Parent = box
        scroll.Active = true
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.Position = UDim2.fromOffset(8, 40)
        scroll.Size = UDim2.new(1, -16, 1, -48)
        scroll.CanvasSize = UDim2.fromOffset(0, 200)
        scroll.ScrollBarThickness = 2
        scroll.ScrollBarImageColor3 = Theme.AccentLight

        local list = Instance.new("UIListLayout")
        list.Parent = scroll
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Padding = UDim.new(0, 7)
        TrackConn(list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            scroll.CanvasSize = UDim2.fromOffset(0, list.AbsoluteContentSize.Y + 14)
        end))

        return scroll
    end

    local entry = {
        Button = btn,
        Label = lbl,
        Pill = pill,
        Page = page,
        Left = BuildColumn(leftHeader, UDim2.fromScale(0, 0), UDim2.new(0.5, -5, 1, 0)),
        Right = BuildColumn(rightHeader, UDim2.new(0.5, 5, 0, 0), UDim2.new(0.5, -5, 1, 0)),
    }
    table.insert(State.allTabs, entry)

    TrackConn(btn.MouseButton1Click:Connect(function()
        State.activeTab = entry
        for _, item in ipairs(State.allTabs) do
            item.Page.Visible = false
            Tween(item.Button, FastInfo, { BackgroundColor3 = Theme.CardBg })
            Tween(item.Label, FastInfo, { TextColor3 = Theme.TextSecondary })
            Tween(item.Pill, FastInfo, { BackgroundColor3 = Theme.TextSecondary, Size = UDim2.fromOffset(4, 14) })
        end
        page.Visible = true
        page.Position = UDim2.fromOffset(0, 4)
        Tween(page, SmoothInfo, { Position = UDim2.fromOffset(0, 0) })
        Tween(btn, FastInfo, { BackgroundColor3 = Theme.AccentDark })
        Tween(lbl, FastInfo, { TextColor3 = Theme.Background })
        Tween(pill, FastInfo, { BackgroundColor3 = Theme.Background, Size = UDim2.fromOffset(4, 22) })
    end))

    return entry
end

local function CreateCard(parent, height)
    local card = Instance.new("Frame")
    card.Parent = parent
    card.BackgroundColor3 = Theme.CardBg
    card.BackgroundTransparency = Config.UITransparency * 0.65
    card.Size = UDim2.new(1, 0, 0, height)
    table.insert(State.transparentFrames.Cards, card)
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)
    local st = Instance.new("UIStroke")
    st.Color = Theme.CardStroke
    st.Thickness = 1
    st.Transparency = 0.4
    st.Parent = card
    return card
end

function Components.CreateToggle(parent, titleText, descText, defaultVal, callback)
    local card = CreateCard(parent, 58)

    local t = Instance.new("TextLabel")
    t.Parent = card
    t.BackgroundTransparency = 1
    t.Position = UDim2.fromOffset(11, 6)
    t.Size = UDim2.new(1, -64, 0, 19)
    t.Font = Typography.FontBold
    t.Text = titleText
    t.TextColor3 = Theme.TextPrimary
    t.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(t, Typography.ItemTitle)

    local d = Instance.new("TextLabel")
    d.Parent = card
    d.BackgroundTransparency = 1
    d.Position = UDim2.fromOffset(11, 26)
    d.Size = UDim2.new(1, -64, 0, 26)
    d.Font = Typography.FontMedium
    d.Text = descText
    d.TextColor3 = Theme.TextSecondary
    d.TextWrapped = true
    d.TextXAlignment = Enum.TextXAlignment.Left
    d.TextYAlignment = Enum.TextYAlignment.Top
    RegisterText(d, Typography.ItemDesc)

    local sw = Instance.new("TextButton")
    sw.Parent = card
    sw.BackgroundColor3 = defaultVal and Theme.AccentDark or Theme.Sidebar
    sw.Position = UDim2.new(1, -49, 0.5, -11)
    sw.Size = UDim2.fromOffset(40, 22)
    sw.AutoButtonColor = false
    sw.Text = ""
    Instance.new("UICorner", sw).CornerRadius = UDim.new(1, 0)
    local sws = Instance.new("UIStroke")
    sws.Color = defaultVal and Theme.AccentLight or Theme.Stroke
    sws.Thickness = 1
    sws.Transparency = 0.35
    sws.Parent = sw

    local dot = Instance.new("Frame")
    dot.Parent = sw
    dot.BackgroundColor3 = defaultVal and Theme.Background or Theme.TextSecondary
    dot.Position = defaultVal and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)
    dot.Size = UDim2.fromOffset(18, 18)
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

    local toggled = defaultVal or false
    local function ApplyVisual(state)
        toggled = state
        Tween(sw, SmoothInfo, { BackgroundColor3 = state and Theme.AccentDark or Theme.Sidebar })
        Tween(sws, SmoothInfo, { Color = state and Theme.AccentLight or Theme.Stroke })
        Tween(dot, SmoothInfo, {
            Position = state and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9),
            BackgroundColor3 = state and Theme.Background or Theme.TextSecondary,
        })
    end

    TrackConn(sw.MouseButton1Click:Connect(function()
        ApplyVisual(not toggled)
        if callback then callback(toggled) end
    end))

    return ApplyVisual
end

function Components.CreateSlider(parent, titleText, minVal, maxVal, defaultVal, decimals, callback)
    local card = CreateCard(parent, 54)
    decimals = decimals or 0
    local mult = 10 ^ decimals

    local t = Instance.new("TextLabel")
    t.Parent = card
    t.BackgroundTransparency = 1
    t.Position = UDim2.fromOffset(11, 6)
    t.Size = UDim2.new(0.7, 0, 0, 19)
    t.Font = Typography.FontBold
    t.Text = titleText
    t.TextColor3 = Theme.TextPrimary
    t.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(t, Typography.ItemTitle)

    local fmt = decimals > 0 and ("%." .. decimals .. "f") or "%d"
    local valLbl = Instance.new("TextLabel")
    valLbl.Parent = card
    valLbl.BackgroundTransparency = 1
    valLbl.Position = UDim2.new(0.7, 0, 0, 6)
    valLbl.Size = UDim2.new(0.3, -11, 0, 19)
    valLbl.Font = Typography.FontHeading
    valLbl.Text = string.format(fmt, defaultVal)
    valLbl.TextColor3 = Theme.AccentLight
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    RegisterText(valLbl, Typography.ItemTitle)

    local bar = Instance.new("TextButton")
    bar.Parent = card
    bar.BackgroundColor3 = Theme.Sidebar
    bar.Position = UDim2.fromOffset(11, 34)
    bar.Size = UDim2.new(1, -22, 0, 8)
    bar.AutoButtonColor = false
    bar.Text = ""
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local pct = math.clamp((defaultVal - minVal) / math.max(maxVal - minVal, 1e-6), 0, 1)
    local fill = Instance.new("Frame")
    fill.Parent = bar
    fill.BackgroundColor3 = Theme.AccentDark
    fill.Size = UDim2.fromScale(pct, 1)
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Parent = bar
    knob.BackgroundColor3 = Theme.AccentLight
    knob.Position = UDim2.new(pct, -7, 0.5, -7)
    knob.Size = UDim2.fromOffset(14, 14)
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local sliding = false
    local function UpdateFromInput(input)
        local sx = bar.AbsoluteSize.X
        if sx <= 0 then return end
        local r = math.clamp((input.Position.X - bar.AbsolutePosition.X) / sx, 0, 1)
        local raw = minVal + (maxVal - minVal) * r
        local v = math.floor(raw * mult + 0.5) / mult
        valLbl.Text = string.format(fmt, v)
        fill.Size = UDim2.fromScale(r, 1)
        knob.Position = UDim2.new(r, -7, 0.5, -7)
        if callback then callback(v) end
    end

    TrackConn(bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            parent.ScrollingEnabled = false
            UpdateFromInput(input)
        end
    end))
    TrackConn(Services.UserInputService.InputEnded:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch) then
            sliding = false
            parent.ScrollingEnabled = true
        end
    end))
    TrackConn(Services.UserInputService.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            UpdateFromInput(input)
        end
    end))
end

function Components.CreateSelector(parent, titleText, options, defaultIdx, callback)
    local card = CreateCard(parent, 60)
    defaultIdx = defaultIdx or 1

    local t = Instance.new("TextLabel")
    t.Parent = card
    t.BackgroundTransparency = 1
    t.Position = UDim2.fromOffset(11, 5)
    t.Size = UDim2.new(1, -22, 0, 18)
    t.Font = Typography.FontBold
    t.Text = titleText
    t.TextColor3 = Theme.TextPrimary
    t.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(t, Typography.ItemTitle)

    local holder = Instance.new("Frame")
    holder.Parent = card
    holder.BackgroundColor3 = Theme.Sidebar
    holder.Position = UDim2.fromOffset(11, 27)
    holder.Size = UDim2.new(1, -22, 0, 26)
    Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 6)

    local n = #options
    local btns = {}
    for i, labelText in ipairs(options) do
        local b = Instance.new("TextButton")
        b.Parent = holder
        b.Position = UDim2.fromScale((i - 1) / n, 0)
        b.Size = UDim2.fromScale(1 / n, 1)
        b.AutoButtonColor = false
        b.Font = Typography.FontBold
        b.Text = labelText
        b.BackgroundColor3 = (i == defaultIdx) and Theme.AccentDark or Theme.Sidebar
        b.TextColor3 = (i == defaultIdx) and Theme.Background or Theme.TextSecondary
        RegisterText(b, n >= 3 and 10 or Typography.ControlText)
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        btns[i] = b

        TrackConn(b.MouseButton1Click:Connect(function()
            for j, ob in ipairs(btns) do
                local active = (j == i)
                Tween(ob, FastInfo, {
                    BackgroundColor3 = active and Theme.AccentDark or Theme.Sidebar,
                    TextColor3 = active and Theme.Background or Theme.TextSecondary,
                })
            end
            if callback then callback(labelText) end
        end))
    end
end

function Components.CreateColorPalette(parent, titleText, presets, defaultIdx, callback)
    local card = CreateCard(parent, 64)
    defaultIdx = defaultIdx or 1

    local t = Instance.new("TextLabel")
    t.Parent = card
    t.BackgroundTransparency = 1
    t.Position = UDim2.fromOffset(11, 5)
    t.Size = UDim2.new(0.68, 0, 0, 18)
    t.Font = Typography.FontBold
    t.Text = titleText
    t.TextColor3 = Theme.TextPrimary
    t.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(t, Typography.ItemTitle)

    local selLbl = Instance.new("TextLabel")
    selLbl.Parent = card
    selLbl.BackgroundTransparency = 1
    selLbl.Position = UDim2.new(0.68, 0, 0, 5)
    selLbl.Size = UDim2.new(0.32, -11, 0, 18)
    selLbl.Font = Typography.FontBold
    selLbl.Text = presets[defaultIdx].Name
    selLbl.TextColor3 = presets[defaultIdx].Color
    selLbl.TextXAlignment = Enum.TextXAlignment.Right
    RegisterText(selLbl, Typography.ControlText)

    local row = Instance.new("Frame")
    row.Parent = card
    row.BackgroundTransparency = 1
    row.Position = UDim2.fromOffset(11, 30)
    row.Size = UDim2.new(1, -22, 0, 26)

    local layout = Instance.new("UIListLayout")
    layout.Parent = row
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 6)

    local strokes = {}
    for idx, preset in ipairs(presets) do
        local sw = Instance.new("TextButton")
        sw.Parent = row
        sw.BackgroundColor3 = preset.Color
        sw.Size = UDim2.fromOffset(21, 21)
        sw.AutoButtonColor = false
        sw.Text = ""
        Instance.new("UICorner", sw).CornerRadius = UDim.new(1, 0)
        local st = Instance.new("UIStroke")
        st.Color = Color3.new(1, 1, 1)
        st.Thickness = (idx == defaultIdx) and 2.2 or 0
        st.Parent = sw
        strokes[idx] = st

        TrackConn(sw.MouseButton1Click:Connect(function()
            for j, ost in ipairs(strokes) do
                ost.Thickness = (j == idx) and 2.2 or 0
            end
            selLbl.Text = preset.Name
            selLbl.TextColor3 = preset.Color
            if callback then callback(preset.Color) end
        end))
    end
end

function Components.CreateButton(parent, titleText, btnLabel, callback)
    local card = CreateCard(parent, 46)

    local t = Instance.new("TextLabel")
    t.Parent = card
    t.BackgroundTransparency = 1
    t.Position = UDim2.fromOffset(11, 0)
    t.Size = UDim2.new(0.56, 0, 1, 0)
    t.Font = Typography.FontBold
    t.Text = titleText
    t.TextColor3 = Theme.TextPrimary
    t.TextXAlignment = Enum.TextXAlignment.Left
    RegisterText(t, Typography.ItemTitle)

    local btn = Instance.new("TextButton")
    btn.Parent = card
    btn.BackgroundColor3 = Theme.AccentDark
    btn.Position = UDim2.new(0.58, 0, 0.5, -14)
    btn.Size = UDim2.new(0.42, -11, 0, 28)
    btn.AutoButtonColor = false
    btn.Font = Typography.FontBold
    btn.Text = btnLabel
    btn.TextColor3 = Theme.Background
    RegisterText(btn, Typography.ControlText)
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    TrackConn(btn.MouseButton1Click:Connect(function()
        Tween(btn, FastInfo, { BackgroundColor3 = Theme.AccentLight })
        task.delay(0.14, function()
            if Alive and btn.Parent then
                Tween(btn, FastInfo, { BackgroundColor3 = Theme.AccentDark })
            end
        end)
        if callback then callback(btn) end
    end))
end

-- =========================================================================
-- MINI-RADAR & PROXIMITY ALERT HUD
-- =========================================================================
do
    local radar = Instance.new("Frame")
    radar.Name = "ProScriptRadar"
    radar.Parent = UI.ScreenGui
    radar.BackgroundColor3 = Color3.fromRGB(11, 16, 13)
    radar.BackgroundTransparency = 0.22
    radar.Position = UDim2.new(0, 14, 1, -162)
    radar.Size = UDim2.fromOffset(Config.RadarSize, Config.RadarSize)
    radar.Visible = Config.RadarEnabled
    radar.Active = true
    radar.ClipsDescendants = true
    radar.ZIndex = 20
    Instance.new("UICorner", radar).CornerRadius = UDim.new(1, 0)

    local rStroke = Instance.new("UIStroke")
    rStroke.Color = Theme.AccentLight
    rStroke.Thickness = 1.6
    rStroke.Transparency = 0.25
    rStroke.Parent = radar

    local hLine = Instance.new("Frame")
    hLine.Parent = radar
    hLine.BackgroundColor3 = Theme.Stroke
    hLine.BackgroundTransparency = 0.45
    hLine.BorderSizePixel = 0
    hLine.AnchorPoint = Vector2.new(0.5, 0.5)
    hLine.Position = UDim2.fromScale(0.5, 0.5)
    hLine.Size = UDim2.new(1, -12, 0, 1)

    local vLine = Instance.new("Frame")
    vLine.Parent = radar
    vLine.BackgroundColor3 = Theme.Stroke
    vLine.BackgroundTransparency = 0.45
    vLine.BorderSizePixel = 0
    vLine.AnchorPoint = Vector2.new(0.5, 0.5)
    vLine.Position = UDim2.fromScale(0.5, 0.5)
    vLine.Size = UDim2.new(0, 1, 1, -12)

    local ring = Instance.new("Frame")
    ring.Parent = radar
    ring.BackgroundTransparency = 1
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.Position = UDim2.fromScale(0.5, 0.5)
    ring.Size = UDim2.fromScale(0.5, 0.5)
    Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
    local rs = Instance.new("UIStroke")
    rs.Color = Theme.Stroke
    rs.Thickness = 1
    rs.Transparency = 0.5
    rs.Parent = ring

    local meDot = Instance.new("Frame")
    meDot.Parent = radar
    meDot.AnchorPoint = Vector2.new(0.5, 0.5)
    meDot.Position = UDim2.fromScale(0.5, 0.5)
    meDot.Size = UDim2.fromOffset(6, 6)
    meDot.BackgroundColor3 = Color3.new(1, 1, 1)
    meDot.ZIndex = 25
    Instance.new("UICorner", meDot).CornerRadius = UDim.new(1, 0)

    MakeDraggable(radar, radar)
    UI.Radar = radar
    UI.RadarStroke = rStroke

    -- Pre-allocate pooled dots for radar (max 32 players, max 24 world objects)
    for i = 1, 32 do
        local d = Instance.new("Frame")
        d.Parent = radar
        d.AnchorPoint = Vector2.new(0.5, 0.5)
        d.Size = UDim2.fromOffset(6, 6)
        d.BorderSizePixel = 0
        d.Visible = false
        d.ZIndex = 23
        Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
        State.radarPlayerDots[i] = d
    end
    for i = 1, 24 do
        local d = Instance.new("Frame")
        d.Parent = radar
        d.AnchorPoint = Vector2.new(0.5, 0.5)
        d.Size = UDim2.fromOffset(4, 4)
        d.BorderSizePixel = 0
        d.Visible = false
        d.ZIndex = 22
        State.radarWorldDots[i] = d
    end

    -- Proximity Alert Pill
    local alert = Instance.new("Frame")
    alert.Name = "ProScriptAlert"
    alert.Parent = UI.ScreenGui
    alert.AnchorPoint = Vector2.new(0.5, 0)
    alert.Position = UDim2.new(0.5, 0, 0, 14)
    alert.Size = UDim2.fromOffset(230, 30)
    alert.BackgroundColor3 = Color3.fromRGB(36, 14, 18)
    alert.BackgroundTransparency = 0.18
    alert.Visible = false
    alert.ZIndex = 30
    Instance.new("UICorner", alert).CornerRadius = UDim.new(1, 0)
    local aStroke = Instance.new("UIStroke")
    aStroke.Color = Color3.fromRGB(255, 85, 95)
    aStroke.Thickness = 1.5
    aStroke.Parent = alert

    local aLbl = Instance.new("TextLabel")
    aLbl.Parent = alert
    aLbl.BackgroundTransparency = 1
    aLbl.Size = UDim2.fromScale(1, 1)
    aLbl.Font = Typography.FontBold
    aLbl.TextSize = 12
    aLbl.TextColor3 = Color3.fromRGB(255, 225, 225)
    aLbl.Text = ""
    aLbl.ZIndex = 31

    UI.AlertPill = alert
    UI.AlertLabel = aLbl
end

-- =========================================================================
-- GRAPHICS / LAG REDUCTION WITH CLEAN BACKUP & RESTORE
-- =========================================================================
local function EnsureLightingBackup()
    local bk = State.fxBackup
    if bk.savedLighting then return end
    bk.savedLighting = true
    bk.globalShadows = Services.Lighting.GlobalShadows
    bk.fogEnd = Services.Lighting.FogEnd
    for _, ef in ipairs(Services.Lighting:GetChildren()) do
        if ef:IsA("PostEffect") and ef.Name ~= "ProScriptBlur" then
            bk.postEffects[ef] = ef.Enabled
        end
    end
end

local function ApplyReduceEffects(enabled)
    if enabled then
        for _, obj in ipairs(Services.Workspace:GetDescendants()) do
            if obj:IsA("ParticleEmitter") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
                if State.fxBackup.particles[obj] == nil then
                    State.fxBackup.particles[obj] = obj.Enabled
                end
                obj.Enabled = false
            end
        end
    else
        for obj, old in pairs(State.fxBackup.particles) do
            if obj and obj.Parent then
                pcall(function() obj.Enabled = old end)
            end
        end
        table.clear(State.fxBackup.particles)
    end
end

local function ApplyLowGraphics(enabled)
    EnsureLightingBackup()
    if enabled then
        Services.Lighting.GlobalShadows = false
        local myChar = LocalPlayer.Character
        for _, obj in ipairs(Services.Workspace:GetDescendants()) do
            if obj:IsA("BasePart") and not (myChar and obj:IsDescendantOf(myChar)) then
                if not State.fxBackup.parts[obj] then
                    State.fxBackup.parts[obj] = { M = obj.Material, R = obj.Reflectance }
                end
                obj.Material = Enum.Material.SmoothPlastic
                obj.Reflectance = 0
            elseif obj:IsA("Decal") or obj:IsA("Texture") then
                if State.fxBackup.decals[obj] == nil then
                    State.fxBackup.decals[obj] = obj.Transparency
                end
                obj.Transparency = 1
            end
        end
    else
        Services.Lighting.GlobalShadows = State.fxBackup.globalShadows
        for obj, old in pairs(State.fxBackup.parts) do
            if obj and obj.Parent then
                pcall(function()
                    obj.Material = old.M
                    obj.Reflectance = old.R
                end)
            end
        end
        table.clear(State.fxBackup.parts)
        for obj, old in pairs(State.fxBackup.decals) do
            if obj and obj.Parent then
                pcall(function() obj.Transparency = old end)
            end
        end
        table.clear(State.fxBackup.decals)
    end
end

local function ApplyFPSBoost(enabled)
    EnsureLightingBackup()
    if enabled then
        Services.Lighting.FogEnd = 9e9
        for _, ef in ipairs(Services.Lighting:GetChildren()) do
            if ef:IsA("PostEffect") and ef.Name ~= "ProScriptBlur" then
                if State.fxBackup.postEffects[ef] == nil then
                    State.fxBackup.postEffects[ef] = ef.Enabled
                end
                ef.Enabled = false
            end
        end
    else
        Services.Lighting.FogEnd = State.fxBackup.fogEnd
        for ef, old in pairs(State.fxBackup.postEffects) do
            if ef and ef.Parent then
                pcall(function() ef.Enabled = old end)
            end
        end
    end
end

-- =========================================================================
-- INDIRECT ESP ENGINE (WARZ-AWARE, POOLED, CAMERA-SYNCED)
-- =========================================================================
local ESP = {}

local EXCLUDED_FOLDERS = {
    WarZDisconnectedActors = true,
    WarZPreviewWorld1 = true,
    WarZFrontendStage = true,
}

local R15_BONES = {
    { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}

local R6_BONES = {
    { "Head", "Torso" },
    { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
    { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}

function ESP.IsExcluded(inst)
    local cur = inst
    while cur and cur ~= Services.Workspace do
        if EXCLUDED_FOLDERS[cur.Name] then
            return true
        end
        cur = cur.Parent
    end
    return false
end

function ESP.GetCharacter(plr)
    if not plr then return nil end
    local char = plr.Character
    if char and char.Parent and not ESP.IsExcluded(char) then
        return char
    end
    -- Fallback for custom rigs placed directly in Workspace by player name
    local wsChar = Services.Workspace:FindFirstChild(plr.Name)
    if wsChar and wsChar:IsA("Model") and not ESP.IsExcluded(wsChar) then
        return wsChar
    end
    return nil
end

function ESP.GetRoot(model)
    if not model then return nil end
    if model:IsA("BasePart") then return model end
    if not model:IsA("Model") then return nil end
    return model:FindFirstChild("HumanoidRootPart")
        or model.PrimaryPart
        or model:FindFirstChild("UpperTorso")
        or model:FindFirstChild("Torso")
        or model:FindFirstChild("Head")
        or model:FindFirstChildWhichIsA("BasePart")
end

function ESP.GetHealthInfo(char, hum)
    if hum then
        local maxHp = math.max(hum.MaxHealth, 1)
        local hp = math.clamp(hum.Health, 0, maxHp)
        return hp, maxHp, hp > 0
    end
    local attrHp = char and (char:GetAttribute("Health") or char:GetAttribute("HP"))
    local attrMax = char and (char:GetAttribute("MaxHealth") or char:GetAttribute("MaxHP")) or 100
    local isDead = char and (char:GetAttribute("IsDead") == true or char:GetAttribute("Dead") == true)
    if type(attrHp) == "number" then
        return math.clamp(attrHp, 0, math.max(attrMax, 1)), math.max(attrMax, 1), (attrHp > 0 and not isDead)
    end
    return 100, 100, not isDead
end

function ESP.GetEquippedWeaponName(char)
    if not char then return nil end
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then return tool.Name end
    local attr = char:GetAttribute("EquippedWeapon")
        or char:GetAttribute("Weapon")
        or char:GetAttribute("GunName")
        or char:GetAttribute("ActiveItem")
    if type(attr) == "string" and attr ~= "" then
        return attr
    end
    return nil
end

function ESP.IsTeammate(plr)
    if not Config.ESPTeamCheck then return false end
    if plr.Team ~= nil and LocalPlayer.Team ~= nil and plr.Team == LocalPlayer.Team then
        return true
    end
    for _, attrName in ipairs({ "PartyId", "SquadId", "WarZPartyId" }) do
        local a = plr:GetAttribute(attrName)
        local b = LocalPlayer:GetAttribute(attrName)
        if a ~= nil and b ~= nil and a ~= "" and a ~= 0 and a ~= "None" and a == b then
            return true
        end
    end
    return false
end

function ESP.GetPlayerColor(plr, rainbowCol)
    if Config.ESPRainbow then
        return rainbowCol
    end
    if Config.ESPUseTeamColor and plr and plr.TeamColor then
        return plr.TeamColor.Color
    end
    return Config.ESPColor
end

local function DrawLine2D(lineFrame, p1x, p1y, p2x, p2y, thickness, color)
    local dx = p2x - p1x
    local dy = p2y - p1y
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist < 1.5 then
        lineFrame.Visible = false
        return
    end
    lineFrame.Visible = true
    lineFrame.BackgroundColor3 = color
    lineFrame.Position = UDim2.fromOffset((p1x + p2x) * 0.5, (p1y + p2y) * 0.5)
    lineFrame.Size = UDim2.fromOffset(dist, thickness)
    lineFrame.Rotation = math.deg(math.atan2(dy, dx))
end

local function CreateArrowWidget(parent)
    local holder = Instance.new("Frame")
    holder.Parent = parent
    holder.AnchorPoint = Vector2.new(0.5, 0.5)
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.fromOffset(18, 18)
    holder.Visible = false
    holder.ZIndex = 5

    -- Font-independent sharp '>' chevron pointing right at Rotation = 0
    local top = Instance.new("Frame")
    top.Parent = holder
    top.AnchorPoint = Vector2.new(0.5, 0.5)
    top.BorderSizePixel = 0
    top.Position = UDim2.fromOffset(9, 6)
    top.Size = UDim2.fromOffset(11, 2.5)
    top.Rotation = 35
    Instance.new("UICorner", top).CornerRadius = UDim.new(1, 0)

    local bot = Instance.new("Frame")
    bot.Parent = holder
    bot.AnchorPoint = Vector2.new(0.5, 0.5)
    bot.BorderSizePixel = 0
    bot.Position = UDim2.fromOffset(9, 12)
    bot.Size = UDim2.fromOffset(11, 2.5)
    bot.Rotation = -35
    Instance.new("UICorner", bot).CornerRadius = UDim.new(1, 0)

    local distLbl = Instance.new("TextLabel")
    distLbl.Parent = parent
    distLbl.AnchorPoint = Vector2.new(0.5, 0.5)
    distLbl.BackgroundTransparency = 1
    distLbl.Font = Typography.FontBold
    distLbl.TextSize = 10
    distLbl.TextStrokeTransparency = 0.25
    distLbl.Size = UDim2.fromOffset(52, 14)
    distLbl.Visible = false
    distLbl.ZIndex = 5

    return { Holder = holder, Top = top, Bot = bot, DistLbl = distLbl }
end

function ESP.CreatePlayerPool(plr)
    local holder = Instance.new("Frame")
    holder.Name = "P_" .. tostring(plr.UserId)
    holder.Parent = UI.ESPContainer
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.fromScale(1, 1)
    holder.Visible = false

    local box = Instance.new("Frame")
    box.Parent = holder
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 0
    box.Visible = false

    local boxStroke = Instance.new("UIStroke")
    boxStroke.Color = Config.ESPColor
    boxStroke.Thickness = Config.ESPThickness
    boxStroke.Parent = box

    local corners = {}
    local specs = {
        { A = Vector2.new(0, 0), P = UDim2.fromScale(0, 0), H = true },
        { A = Vector2.new(0, 0), P = UDim2.fromScale(0, 0), H = false },
        { A = Vector2.new(1, 0), P = UDim2.fromScale(1, 0), H = true },
        { A = Vector2.new(1, 0), P = UDim2.fromScale(1, 0), H = false },
        { A = Vector2.new(0, 1), P = UDim2.fromScale(0, 1), H = true },
        { A = Vector2.new(0, 1), P = UDim2.fromScale(0, 1), H = false },
        { A = Vector2.new(1, 1), P = UDim2.fromScale(1, 1), H = true },
        { A = Vector2.new(1, 1), P = UDim2.fromScale(1, 1), H = false },
    }
    for i, sp in ipairs(specs) do
        local ln = Instance.new("Frame")
        ln.Parent = box
        ln.AnchorPoint = sp.A
        ln.Position = sp.P
        ln.BorderSizePixel = 0
        ln.Visible = false
        corners[i] = { Frame = ln, IsHoriz = sp.H }
    end

    local hbBg = Instance.new("Frame")
    hbBg.Parent = box
    hbBg.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
    hbBg.BackgroundTransparency = 0.25
    hbBg.BorderSizePixel = 0
    hbBg.Position = UDim2.fromOffset(-7, 0)
    hbBg.Size = UDim2.new(0, 3.5, 1, 0)
    hbBg.Visible = false

    local hbFill = Instance.new("Frame")
    hbFill.Parent = hbBg
    hbFill.BorderSizePixel = 0
    hbFill.AnchorPoint = Vector2.new(0, 1)
    hbFill.Position = UDim2.fromScale(0, 1)
    hbFill.Size = UDim2.fromScale(1, 1)

    local hpTxt = Instance.new("TextLabel")
    hpTxt.Parent = hbBg
    hpTxt.BackgroundTransparency = 1
    hpTxt.Position = UDim2.fromOffset(-34, -4)
    hpTxt.Size = UDim2.fromOffset(30, 12)
    hpTxt.Font = Typography.FontBold
    hpTxt.TextColor3 = Color3.new(1, 1, 1)
    hpTxt.TextStrokeTransparency = 0.2
    hpTxt.TextSize = 10
    hpTxt.TextXAlignment = Enum.TextXAlignment.Right

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Parent = box
    nameLbl.BackgroundTransparency = 1
    nameLbl.Position = UDim2.new(0.5, -110, 0, -19)
    nameLbl.Size = UDim2.fromOffset(220, 16)
    nameLbl.Font = Typography.FontBold
    nameLbl.TextStrokeTransparency = 0.18
    nameLbl.TextSize = Config.ESPTextSize
    nameLbl.Visible = false

    local wepLbl = Instance.new("TextLabel")
    wepLbl.Parent = box
    wepLbl.BackgroundTransparency = 1
    wepLbl.Position = UDim2.new(0.5, -100, 1, 2)
    wepLbl.Size = UDim2.fromOffset(200, 14)
    wepLbl.Font = Typography.FontMedium
    wepLbl.TextColor3 = Color3.fromRGB(232, 244, 236)
    wepLbl.TextStrokeTransparency = 0.2
    wepLbl.TextSize = math.max(Config.ESPTextSize - 1, 9)
    wepLbl.Visible = false

    local headDot = Instance.new("Frame")
    headDot.Parent = holder
    headDot.AnchorPoint = Vector2.new(0.5, 0.5)
    headDot.BackgroundTransparency = 0.2
    headDot.Visible = false
    Instance.new("UICorner", headDot).CornerRadius = UDim.new(1, 0)
    local hds = Instance.new("UIStroke")
    hds.Color = Color3.new(1, 1, 1)
    hds.Thickness = 1
    hds.Parent = headDot

    local tracer = Instance.new("Frame")
    tracer.Parent = holder
    tracer.AnchorPoint = Vector2.new(0.5, 0.5)
    tracer.BorderSizePixel = 0
    tracer.Visible = false

    local skelLines = {}
    for i = 1, #R15_BONES do
        local ln = Instance.new("Frame")
        ln.Parent = holder
        ln.AnchorPoint = Vector2.new(0.5, 0.5)
        ln.BorderSizePixel = 0
        ln.Visible = false
        skelLines[i] = ln
    end

    local arrow = CreateArrowWidget(UI.ESPContainer)

    -- Indirect BillboardGui (parented OUTSIDE Workspace via Adornee)
    local bb = Instance.new("BillboardGui")
    bb.Name = "BB_" .. tostring(plr.UserId)
    bb.Parent = UI.WorldFolder
    bb.AlwaysOnTop = true
    bb.LightInfluence = 0
    bb.ResetOnSpawn = false
    bb.StudsOffset = Vector3.new(0, 3.35, 0)
    bb.Size = UDim2.fromOffset(180, 44)
    bb.Enabled = false

    local bbName = Instance.new("TextLabel")
    bbName.Parent = bb
    bbName.BackgroundTransparency = 1
    bbName.Size = UDim2.new(1, 0, 0, 16)
    bbName.Font = Typography.FontBold
    bbName.TextStrokeTransparency = 0.18
    bbName.TextSize = Config.ESPTextSize

    local bbBarBg = Instance.new("Frame")
    bbBarBg.Parent = bb
    bbBarBg.AnchorPoint = Vector2.new(0.5, 0)
    bbBarBg.Position = UDim2.new(0.5, 0, 0, 18)
    bbBarBg.Size = UDim2.fromOffset(76, 4)
    bbBarBg.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
    bbBarBg.BackgroundTransparency = 0.25
    bbBarBg.BorderSizePixel = 0

    local bbBarFill = Instance.new("Frame")
    bbBarFill.Parent = bbBarBg
    bbBarFill.BorderSizePixel = 0
    bbBarFill.Size = UDim2.fromScale(1, 1)

    local bbWep = Instance.new("TextLabel")
    bbWep.Parent = bb
    bbWep.BackgroundTransparency = 1
    bbWep.Position = UDim2.fromOffset(0, 24)
    bbWep.Size = UDim2.new(1, 0, 0, 14)
    bbWep.Font = Typography.FontMedium
    bbWep.TextColor3 = Color3.fromRGB(235, 245, 238)
    bbWep.TextStrokeTransparency = 0.2
    bbWep.TextSize = math.max(Config.ESPTextSize - 1, 9)

    -- Indirect 3D Adornments (no Workspace parenting, no 31-Highlight limit)
    local chamAdorn = Instance.new("BoxHandleAdornment")
    chamAdorn.Name = "Cham_" .. tostring(plr.UserId)
    chamAdorn.Parent = UI.WorldFolder
    chamAdorn.AlwaysOnTop = true
    chamAdorn.ZIndex = 2
    chamAdorn.Size = Vector3.new(2.8, 5.4, 1.8)
    chamAdorn.CFrame = CFrame.new(0, -0.2, 0)
    chamAdorn.Transparency = Config.ESPChamsAlpha
    chamAdorn.Visible = false

    local box3D = Instance.new("BoxHandleAdornment")
    box3D.Name = "B3D_" .. tostring(plr.UserId)
    box3D.Parent = UI.WorldFolder
    box3D.AlwaysOnTop = true
    box3D.ZIndex = 1
    box3D.Size = Vector3.new(3.4, 5.8, 2.2)
    box3D.CFrame = CFrame.new(0, -0.2, 0)
    box3D.Transparency = 0.88
    box3D.Visible = false

    local entry = {
        Holder = holder,
        Box = box,
        BoxStroke = boxStroke,
        Corners = corners,
        HealthBG = hbBg,
        HealthFill = hbFill,
        HPText = hpTxt,
        NameLbl = nameLbl,
        WeaponLbl = wepLbl,
        HeadDot = headDot,
        Tracer = tracer,
        SkelLines = skelLines,
        Arrow = arrow,
        BB = bb,
        BBName = bbName,
        BBBarBg = bbBarBg,
        BBBarFill = bbBarFill,
        BBWep = bbWep,
        ChamAdorn = chamAdorn,
        Box3D = box3D,
        -- Smoothed screen box coordinates
        sx = nil, sy = nil, sw = nil, sh = nil,
        -- Cached slow-refresh data
        cachedNameText = "",
        cachedWepText = "",
        cachedHpRatio = 1,
        cachedHpText = "100%",
        cachedDistMeters = 0,
    }
    State.playerPool[plr] = entry
    return entry
end

function ESP.HidePlayerEntry(entry)
    entry.Holder.Visible = false
    entry.Arrow.Holder.Visible = false
    entry.Arrow.DistLbl.Visible = false
    entry.BB.Enabled = false
    entry.ChamAdorn.Visible = false
    entry.Box3D.Visible = false
    entry.sx = nil
end

function ESP.DestroyPlayerPool(plr)
    local entry = State.playerPool[plr]
    if not entry then return end
    pcall(function() entry.Holder:Destroy() end)
    pcall(function() entry.Arrow.Holder:Destroy() end)
    pcall(function() entry.Arrow.DistLbl:Destroy() end)
    pcall(function() entry.BB:Destroy() end)
    pcall(function() entry.ChamAdorn:Destroy() end)
    pcall(function() entry.Box3D:Destroy() end)
    State.playerPool[plr] = nil
end

-- Pooled Highlight manager (strictly capped so engine never flickers)
local function GetHighlightFromPool(idx)
    local hl = State.highlightPool[idx]
    if not hl or not hl.Parent then
        hl = Instance.new("Highlight")
        hl.Name = "HL_" .. tostring(idx)
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.OutlineTransparency = 0.08
        hl.Parent = UI.WorldFolder
        State.highlightPool[idx] = hl
    end
    return hl
end

-- =========================================================================
-- WARZ WORLD OBJECT TRACKER (EVENT-DRIVEN, ZERO WORKSPACE SPAM)
-- =========================================================================
local WORLD_FOLDER_MAP = {
    WarZWorldDrops = { Kind = "Drop", Prefix = "ของตก", Color = Color3.fromRGB(255, 215, 65) },
    WarZSummonCrates = { Kind = "Crate", Prefix = "กล่อง/แอร์ดรอป", Color = Color3.fromRGB(255, 160, 45) },
    WarZVehicles = { Kind = "Vehicle", Prefix = "รถ", Color = Color3.fromRGB(70, 200, 255) },
    WarZLockers = { Kind = "Locker", Prefix = "ล็อกเกอร์", Color = Color3.fromRGB(165, 130, 255) },
    WarZFurnaces = { Kind = "Furnace", Prefix = "เตาหลอม", Color = Color3.fromRGB(255, 115, 65) },
    WarZBarricades = { Kind = "Barricade", Prefix = "บาริเคด", Color = Color3.fromRGB(190, 190, 190) },
    WarZBossHitProxies = { Kind = "Boss", Prefix = "บอส", Color = Color3.fromRGB(255, 60, 75) },
}

local function IsWorldKindEnabled(kind)
    if not Config.ESPMaster then return false end
    if kind == "Drop" then return Config.ESPWorldDrops end
    if kind == "PendingDrop" then return Config.ESPPendingDrops end
    if kind == "Crate" then return Config.ESPCrates end
    if kind == "Vehicle" then return Config.ESPVehicles end
    if kind == "Locker" then return Config.ESPLockers end
    if kind == "Furnace" then return Config.ESPFurnaces end
    if kind == "Barricade" then return Config.ESPBarricades end
    if kind == "PostBox" then return Config.ESPPostBoxes end
    if kind == "Boss" then return Config.ESPBosses end
    if kind == "HumanoidNPC" then return Config.ESPHumanoidNPC end
    if kind == "ServiceNPC" then return Config.ESPServiceNPC end
    return false
end

local function GetWorldKindColor(kind, fallback)
    if kind == "Drop" or kind == "PendingDrop" or kind == "Crate" then
        return Config.ESPItemColor
    elseif kind == "Boss" or kind == "HumanoidNPC" then
        return Config.ESPNPCColor
    end
    return fallback
end

local function RemoveWorldObj(obj)
    local rec = State.worldObjects[obj]
    if not rec then return end
    if rec.bb then
        pcall(function() rec.bb:Destroy() end)
    end
    State.worldObjects[obj] = nil
end

local function RegisterWorldObj(obj, kind, labelPrefix, defaultColor)
    if not obj or State.worldObjects[obj] or ESP.IsExcluded(obj) then return end
    if not (obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Tool")) then return end
    if obj == LocalPlayer.Character then return end

    local adornee = ESP.GetRoot(obj)
    if not adornee then return end

    local displayName = obj.Name
    if kind == "ServiceNPC" then
        displayName = string.find(obj.Name, "Vault") and "NPC ตู้เซฟ" or "NPC ร้านค้า"
    elseif kind == "PostBox" then
        displayName = "ตู้ไปรษณีย์"
    elseif kind == "Boss" then
        displayName = labelPrefix
    else
        displayName = labelPrefix .. ": " .. string.sub(obj.Name, 1, 18)
    end

    local bb = Instance.new("BillboardGui")
    bb.Parent = UI.WorldFolder
    bb.Adornee = adornee
    bb.AlwaysOnTop = true
    bb.LightInfluence = 0
    bb.ResetOnSpawn = false
    bb.StudsOffset = Vector3.new(0, 2.2, 0)
    bb.Size = UDim2.fromOffset(150, 20)
    bb.Enabled = false

    local txt = Instance.new("TextLabel")
    txt.Parent = bb
    txt.BackgroundTransparency = 1
    txt.Size = UDim2.fromScale(1, 1)
    txt.Font = Typography.FontBold
    txt.TextSize = math.max(Config.ESPTextSize - 1, 9)
    txt.TextStrokeTransparency = 0.22
    txt.TextColor3 = GetWorldKindColor(kind, defaultColor)
    txt.Text = displayName

    State.worldObjects[obj] = {
        kind = kind,
        baseName = displayName,
        defaultColor = defaultColor,
        adornee = adornee,
        bb = bb,
        txt = txt,
    }
end

local function AttachFolderWatchers(folder, meta)
    if State.trackedFolders[folder] then return end
    State.trackedFolders[folder] = true

    for _, child in ipairs(folder:GetChildren()) do
        RegisterWorldObj(child, meta.Kind, meta.Prefix, meta.Color)
    end

    table.insert(State.folderConns, folder.ChildAdded:Connect(function(child)
        task.defer(function()
            if Alive and child.Parent == folder then
                RegisterWorldObj(child, meta.Kind, meta.Prefix, meta.Color)
            end
        end)
    end))
    table.insert(State.folderConns, folder.ChildRemoved:Connect(function(child)
        RemoveWorldObj(child)
    end))
end

local function ClassifyWorkspaceChild(child)
    if not child or ESP.IsExcluded(child) then return end
    local name = child.Name

    local folderMeta = WORLD_FOLDER_MAP[name]
    if folderMeta and child:IsA("Folder") then
        AttachFolderWatchers(child, folderMeta)
        return
    end

    local myPendingName = "WarZPendingDrops_" .. tostring(LocalPlayer.UserId)
    if name == myPendingName and child:IsA("Folder") then
        AttachFolderWatchers(child, { Kind = "PendingDrop", Prefix = "ของรอเก็บ", Color = Color3.fromRGB(255, 235, 90) })
        return
    end

    if child:IsA("Model") then
        if string.sub(name, 1, 12) == "WarZShopNPC_" or string.sub(name, 1, 13) == "WarZVaultNPC_" then
            RegisterWorldObj(child, "ServiceNPC", "NPC", Color3.fromRGB(115, 255, 210))
            return
        end
        if not Services.Players:GetPlayerFromCharacter(child) and child ~= LocalPlayer.Character then
            local hum = child:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                RegisterWorldObj(child, "HumanoidNPC", "ซอมบี้/บอท", Config.ESPNPCColor)
            end
        end
    elseif child:IsA("BasePart") and string.sub(name, 1, 16) == "WarZPostBoxZone_" then
        RegisterWorldObj(child, "PostBox", "ตู้ไปรษณีย์", Color3.fromRGB(140, 215, 255))
    elseif child:IsA("Tool") then
        RegisterWorldObj(child, "Drop", "ไอเทม", Config.ESPItemColor)
    end
end

function ESP.RescanWorkspace()
    for obj, rec in pairs(State.worldObjects) do
        if not obj or not obj.Parent or ESP.IsExcluded(obj) then
            RemoveWorldObj(obj)
        elseif not rec.adornee or not rec.adornee.Parent then
            local newRoot = ESP.GetRoot(obj)
            if newRoot then
                rec.adornee = newRoot
                rec.bb.Adornee = newRoot
            else
                RemoveWorldObj(obj)
            end
        end
    end
    for _, child in ipairs(Services.Workspace:GetChildren()) do
        ClassifyWorkspaceChild(child)
    end
end

ESP.RescanWorkspace()

TrackConn(Services.Workspace.ChildAdded:Connect(function(child)
    task.defer(function()
        if Alive and child.Parent == Services.Workspace then
            ClassifyWorkspaceChild(child)
        end
    end)
end))
TrackConn(Services.Workspace.ChildRemoved:Connect(function(child)
    RemoveWorldObj(child)
    if State.trackedFolders[child] then
        State.trackedFolders[child] = nil
    end
end))

for _, plr in ipairs(Services.Players:GetPlayers()) do
    if plr ~= LocalPlayer then
        ESP.CreatePlayerPool(plr)
    end
end
TrackConn(Services.Players.PlayerAdded:Connect(function(plr)
    if plr ~= LocalPlayer then
        ESP.CreatePlayerPool(plr)
    end
end))
TrackConn(Services.Players.PlayerRemoving:Connect(function(plr)
    ESP.DestroyPlayerPool(plr)
end))

-- =========================================================================
-- CAMERA-SYNCED RENDER LOOP (SMOOTH, NO JITTER, THROTTLED TEXT)
-- =========================================================================
local function UpdateESPRender()
    if not Alive then return end
    Camera = Services.Workspace.CurrentCamera
    if not Camera then return end

    local now = os.clock()
    local dt = math.clamp(now - State.lastFrameTime, 0.001, 0.1)
    State.lastFrameTime = now

    local camCF = Camera.CFrame
    local camPos = camCF.Position
    local vp = Camera.ViewportSize
    local guiOffset = UI.ESPContainer.AbsolutePosition
    local ox, oy = guiOffset.X, guiOffset.Y

    local myChar = ESP.GetCharacter(LocalPlayer)
    local myRoot = ESP.GetRoot(myChar)
    local originPos = myRoot and myRoot.Position or camPos

    local rainbowCol = Color3.fromHSV((now * 0.25) % 1, 0.85, 1)
    local doTextRefresh = (now - State.lastTextUpdate) >= Config.TextThrottle
    if doTextRefresh then
        State.lastTextUpdate = now
    end

    local use2D = (Config.ESPRenderMode ~= "Billboard (นิ่งสุด)")
    local useBB = (Config.ESPRenderMode ~= "2D ScreenGui")
    local isCorner = (Config.ESPBoxStyle == "กรอบมุม")
    local smoothAlpha = (Config.ESPSmooth <= 0) and 1 or (1 - math.exp(-Config.ESPSmooth * dt))
    local deadzone = Config.ESPDeadzone
    local tracerStartY = (Config.ESPTracerOrigin == "กลางจอ") and (vp.Y * 0.5)
        or ((Config.ESPTracerOrigin == "บนจอ") and 8 or (vp.Y - 10))
    local tracerStartX = vp.X * 0.5

    -- Radar basis vectors on XZ plane
    local radarVisible = Config.ESPMaster and Config.RadarEnabled
    UI.Radar.Visible = radarVisible
    local radarRadius = Config.RadarSize * 0.5
    local radarMaxPx = radarRadius - 6
    local fVec = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z)
    local rVec = Vector3.new(camCF.RightVector.X, 0, camCF.RightVector.Z)
    if fVec.Magnitude > 1e-4 then fVec = fVec.Unit end
    if rVec.Magnitude > 1e-4 then rVec = rVec.Unit end
    local rDotIdx = 0

    -- Proximity alert tracking
    local closestDist = math.huge
    local closestName = nil
    local closestDir = ""

    -- Highlight quota candidate list
    local needHLUpdate = Config.ESPMaster and Config.ESPChams and (Config.ESPChamsMode == "Highlight โควตา")
        and (now - State.lastHighlightUpdate >= 0.25)
    local hlCandidates = needHLUpdate and {} or nil

    -- 1. Players
    local activePlayerCount = 0
    for _, plr in ipairs(Services.Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local entry = State.playerPool[plr] or ESP.CreatePlayerPool(plr)
            if not Config.ESPMaster or ESP.IsTeammate(plr) then
                ESP.HidePlayerEntry(entry)
                continue
            end

            local char = ESP.GetCharacter(plr)
            if not char or (Config.ESPSkipDisconnected and ESP.IsExcluded(char)) then
                ESP.HidePlayerEntry(entry)
                continue
            end

            local root = ESP.GetRoot(char)
            if not root then
                ESP.HidePlayerEntry(entry)
                continue
            end

            local hum = char:FindFirstChildOfClass("Humanoid")
            local hp, maxHp, isAlive = ESP.GetHealthInfo(char, hum)
            if not isAlive then
                ESP.HidePlayerEntry(entry)
                continue
            end

            local rootPos = root.Position
            local worldDist = (rootPos - originPos).Magnitude
            local meters = math.floor(worldDist * 0.28 + 0.5)
            if meters > Config.ESPMaxDist then
                ESP.HidePlayerEntry(entry)
                continue
            end

            activePlayerCount = activePlayerCount + 1
            local col = ESP.GetPlayerColor(plr, rainbowCol)

            -- Refresh slow text/weapon/HP cache
            if doTextRefresh or entry.cachedNameText == "" then
                local hpRatio = math.clamp(hp / maxHp, 0, 1)
                entry.cachedHpRatio = hpRatio
                entry.cachedHpText = tostring(math.floor(hpRatio * 100 + 0.5)) .. "%"
                entry.cachedDistMeters = meters
                local disp = (plr.DisplayName and plr.DisplayName ~= "") and plr.DisplayName or plr.Name
                entry.cachedNameText = string.format("%s [%d ม.]", disp, meters)
                if Config.ESPWeapon then
                    local wn = ESP.GetEquippedWeaponName(char)
                    entry.cachedWepText = wn and ("[" .. wn .. "]") or ""
                else
                    entry.cachedWepText = ""
                end
            end

            -- Radar dot
            if radarVisible and rDotIdx < #State.radarPlayerDots then
                local dVec = rootPos - originPos
                local fwd = dVec.X * fVec.X + dVec.Z * fVec.Z
                local rgt = dVec.X * rVec.X + dVec.Z * rVec.Z
                local scale = radarMaxPx / math.max(Config.RadarRange / 0.28, 1)
                local px = rgt * scale
                local py = -fwd * scale
                local mag = math.sqrt(px * px + py * py)
                if mag > radarMaxPx then
                    px = (px / mag) * radarMaxPx
                    py = (py / mag) * radarMaxPx
                end
                rDotIdx = rDotIdx + 1
                local rd = State.radarPlayerDots[rDotIdx]
                rd.Visible = true
                rd.BackgroundColor3 = col
                rd.Position = UDim2.fromOffset(radarRadius + px, radarRadius + py)
            end

            -- Proximity alert check
            if Config.AlertEnabled and meters <= Config.AlertRadius and meters < closestDist then
                closestDist = meters
                closestName = (plr.DisplayName ~= "" and plr.DisplayName or plr.Name)
                local rel = camCF:PointToObjectSpace(rootPos)
                if math.abs(rel.X) > math.abs(rel.Z) then
                    closestDir = (rel.X > 0) and "ขวา" or "ซ้าย"
                else
                    closestDir = (rel.Z < 0) and "หน้า" or "หลัง"
                end
            end

            -- 3D Adornee Chams & 3D Box
            local useAdornCham = Config.ESPChams and (Config.ESPChamsMode == "Adornment 3D")
            if useAdornCham then
                entry.ChamAdorn.Adornee = root
                entry.ChamAdorn.Color3 = col
                entry.ChamAdorn.Transparency = Config.ESPChamsAlpha
                entry.ChamAdorn.Visible = true
            else
                entry.ChamAdorn.Visible = false
            end

            if Config.ESPBox3D then
                entry.Box3D.Adornee = root
                entry.Box3D.Color3 = col
                entry.Box3D.Visible = true
            else
                entry.Box3D.Visible = false
            end

            if hlCandidates then
                table.insert(hlCandidates, { Char = char, Dist = meters, Color = col })
            end

            -- Billboard Mode (rock-solid C++ anchored outside Workspace)
            if useBB and (Config.ESPNameDist or Config.ESPHealth or Config.ESPWeapon) then
                entry.BB.Adornee = root
                entry.BB.Enabled = true
                entry.BBName.Visible = Config.ESPNameDist
                if Config.ESPNameDist then
                    entry.BBName.Text = entry.cachedNameText
                    entry.BBName.TextColor3 = col
                    entry.BBName.TextSize = Config.ESPTextSize
                end
                entry.BBBarBg.Visible = Config.ESPHealth
                if Config.ESPHealth then
                    local hr = entry.cachedHpRatio
                    entry.BBBarFill.Size = UDim2.fromScale(hr, 1)
                    entry.BBBarFill.BackgroundColor3 = Color3.fromRGB(255 * (1 - hr), 235 * hr, 70)
                end
                entry.BBWep.Visible = Config.ESPWeapon and entry.cachedWepText ~= ""
                if entry.BBWep.Visible then
                    entry.BBWep.Text = entry.cachedWepText
                    entry.BBWep.TextSize = math.max(Config.ESPTextSize - 1, 9)
                end
            else
                entry.BB.Enabled = false
            end

            -- Screen-Space Projection (Real Head & Foot world points -> zero fake scaling!)
            local head = char:FindFirstChild("Head")
            local topWorld = head and (head.Position + Vector3.new(0, 0.72, 0)) or (rootPos + Vector3.new(0, 2.55, 0))
            local botWorld = rootPos - Vector3.new(0, 3.05, 0)

            local topSP, topOn = Camera:WorldToViewportPoint(topWorld)
            local botSP, botOn = Camera:WorldToViewportPoint(botWorld)
            local midSP, midOn = Camera:WorldToViewportPoint(rootPos)

            local validScreen = (midSP.Z > 0.1 and topSP.Z > 0.1 and botSP.Z > 0.1)
                and (midOn or topOn or botOn)
                and (midSP.X > -60 and midSP.X < vp.X + 60 and midSP.Y > -60 and midSP.Y < vp.Y + 60)

            if validScreen then
                entry.Arrow.Holder.Visible = false
                entry.Arrow.DistLbl.Visible = false

                if use2D then
                    entry.Holder.Visible = true
                    local rawH = math.clamp(math.abs(botSP.Y - topSP.Y), 10, 420)
                    local rawW = math.clamp(rawH * 0.58, 7, 260)
                    local rawX = midSP.X - ox - (rawW * 0.5)
                    local rawY = math.min(topSP.Y, botSP.Y) - oy

                    -- Anti-jitter exponential smoothing + sub-pixel deadzone
                    if entry.sx == nil or math.abs(rawX - entry.sx) > 120 or math.abs(rawY - entry.sy) > 120 then
                        entry.sx, entry.sy, entry.sw, entry.sh = rawX, rawY, rawW, rawH
                    else
                        local tx = entry.sx + (rawX - entry.sx) * smoothAlpha
                        local ty = entry.sy + (rawY - entry.sy) * smoothAlpha
                        local tw = entry.sw + (rawW - entry.sw) * smoothAlpha
                        local th = entry.sh + (rawH - entry.sh) * smoothAlpha
                        if math.abs(tx - entry.sx) >= deadzone then entry.sx = tx end
                        if math.abs(ty - entry.sy) >= deadzone then entry.sy = ty end
                        if math.abs(tw - entry.sw) >= deadzone then entry.sw = tw end
                        if math.abs(th - entry.sh) >= deadzone then entry.sh = th end
                    end

                    local bx = math.floor(entry.sx + 0.5)
                    local by = math.floor(entry.sy + 0.5)
                    local bw = math.floor(entry.sw + 0.5)
                    local bh = math.floor(entry.sh + 0.5)

                    local show2DText = (Config.ESPRenderMode == "2D ScreenGui")
                    local showBoxFrame = Config.ESPBox or (show2DText and (Config.ESPHealth or Config.ESPNameDist or Config.ESPWeapon))
                    entry.Box.Visible = showBoxFrame
                    if showBoxFrame then
                        entry.Box.Position = UDim2.fromOffset(bx, by)
                        entry.Box.Size = UDim2.fromOffset(bw, bh)
                        if Config.ESPBox and Config.ESPBoxFill then
                            entry.Box.BackgroundColor3 = col
                            entry.Box.BackgroundTransparency = 0.85
                        else
                            entry.Box.BackgroundTransparency = 1
                        end

                        entry.BoxStroke.Enabled = Config.ESPBox and not isCorner
                        entry.BoxStroke.Color = col
                        entry.BoxStroke.Thickness = Config.ESPThickness

                        local clw = math.clamp(math.floor(bw * 0.27), 4, 28)
                        local clh = math.clamp(math.floor(bh * 0.22), 4, 28)
                        for _, c in ipairs(entry.Corners) do
                            c.Frame.Visible = Config.ESPBox and isCorner
                            if c.Frame.Visible then
                                c.Frame.BackgroundColor3 = col
                                c.Frame.Size = c.IsHoriz
                                    and UDim2.fromOffset(clw, Config.ESPThickness)
                                    or UDim2.fromOffset(Config.ESPThickness, clh)
                            end
                        end

                        if show2DText and Config.ESPHealth then
                            entry.HealthBG.Visible = true
                            local hr = entry.cachedHpRatio
                            entry.HealthFill.Size = UDim2.fromScale(1, hr)
                            entry.HealthFill.BackgroundColor3 = Color3.fromRGB(255 * (1 - hr), 235 * hr, 70)
                            entry.HPText.Text = entry.cachedHpText
                        else
                            entry.HealthBG.Visible = false
                        end

                        if show2DText and Config.ESPNameDist then
                            entry.NameLbl.Visible = true
                            entry.NameLbl.Text = entry.cachedNameText
                            entry.NameLbl.TextColor3 = col
                            entry.NameLbl.TextSize = Config.ESPTextSize
                        else
                            entry.NameLbl.Visible = false
                        end

                        if show2DText and Config.ESPWeapon and entry.cachedWepText ~= "" then
                            entry.WeaponLbl.Visible = true
                            entry.WeaponLbl.Text = entry.cachedWepText
                            entry.WeaponLbl.TextSize = math.max(Config.ESPTextSize - 1, 9)
                        else
                            entry.WeaponLbl.Visible = false
                        end
                    end

                    -- Head dot
                    if Config.ESPHeadDot and head then
                        local hsp, hOn = Camera:WorldToViewportPoint(head.Position)
                        if hOn and hsp.Z > 0.1 then
                            local ds = math.clamp(bw * 0.2, 5, 14)
                            entry.HeadDot.Visible = true
                            entry.HeadDot.BackgroundColor3 = col
                            entry.HeadDot.Size = UDim2.fromOffset(ds, ds)
                            entry.HeadDot.Position = UDim2.fromOffset(math.floor(hsp.X - ox + 0.5), math.floor(hsp.Y - oy + 0.5))
                        else
                            entry.HeadDot.Visible = false
                        end
                    else
                        entry.HeadDot.Visible = false
                    end

                    -- Tracer
                    if Config.ESPTracer then
                        DrawLine2D(entry.Tracer, tracerStartX - ox, tracerStartY - oy, bx + bw * 0.5, by + bh, Config.ESPThickness, col)
                    else
                        entry.Tracer.Visible = false
                    end

                    -- Skeleton (distance-capped to protect mobile FPS)
                    local bones = (Config.ESPSkeleton and meters <= Config.ESPSkeletonDist)
                        and (char:FindFirstChild("UpperTorso") and R15_BONES or R6_BONES)
                        or nil
                    for i, ln in ipairs(entry.SkelLines) do
                        local pair = bones and bones[i]
                        if pair then
                            local pA = char:FindFirstChild(pair[1])
                            local pB = char:FindFirstChild(pair[2])
                            if pA and pB then
                                local sA, onA = Camera:WorldToViewportPoint(pA.Position)
                                local sB, onB = Camera:WorldToViewportPoint(pB.Position)
                                if (onA or onB) and sA.Z > 0.1 and sB.Z > 0.1 then
                                    DrawLine2D(ln, sA.X - ox, sA.Y - oy, sB.X - ox, sB.Y - oy, math.max(Config.ESPThickness - 0.5, 1), col)
                                else
                                    ln.Visible = false
                                end
                            else
                                ln.Visible = false
                            end
                        else
                            ln.Visible = false
                        end
                    end
                else
                    entry.Holder.Visible = false
                    entry.sx = nil
                end
            else
                -- Off-screen indicator arrow (top-down camera-relative direction)
                entry.Holder.Visible = false
                entry.sx = nil
                if Config.ESPOffscreen then
                    local rel = camCF:PointToObjectSpace(rootPos)
                    local angle = math.atan2(rel.Z, rel.X)
                    local rx = math.min(vp.X, vp.Y) * 0.37
                    local ry = math.min(vp.X, vp.Y) * 0.34
                    local cx = vp.X * 0.5 - ox
                    local cy = vp.Y * 0.5 - oy
                    local ax = cx + math.cos(angle) * rx
                    local ay = cy + math.sin(angle) * ry

                    entry.Arrow.Holder.Visible = true
                    entry.Arrow.Holder.Position = UDim2.fromOffset(ax, ay)
                    entry.Arrow.Holder.Rotation = math.deg(angle)
                    entry.Arrow.Top.BackgroundColor3 = col
                    entry.Arrow.Bot.BackgroundColor3 = col

                    entry.Arrow.DistLbl.Visible = true
                    entry.Arrow.DistLbl.Text = tostring(meters) .. "ม."
                    entry.Arrow.DistLbl.TextColor3 = col
                    entry.Arrow.DistLbl.Position = UDim2.fromOffset(ax, ay + 16)
                else
                    entry.Arrow.Holder.Visible = false
                    entry.Arrow.DistLbl.Visible = false
                end
            end
        end
    end

    -- Hide unused radar player dots
    for i = rDotIdx + 1, #State.radarPlayerDots do
        State.radarPlayerDots[i].Visible = false
    end

    -- 2. Quota-capped Highlights (prevents flickering on 31-player servers)
    if needHLUpdate then
        State.lastHighlightUpdate = now
        table.sort(hlCandidates, function(a, b) return a.Dist < b.Dist end)
        local cap = math.clamp(Config.ESPHighlightCap, 1, 31)
        for i = 1, math.max(#State.highlightPool, math.min(#hlCandidates, cap)) do
            local cand = (i <= cap) and hlCandidates[i] or nil
            if cand then
                local hl = GetHighlightFromPool(i)
                hl.Adornee = cand.Char
                hl.FillColor = cand.Color
                hl.OutlineColor = cand.Color
                hl.FillTransparency = Config.ESPChamsAlpha
                hl.Enabled = true
            elseif State.highlightPool[i] then
                State.highlightPool[i].Enabled = false
                State.highlightPool[i].Adornee = nil
            end
        end
    elseif not (Config.ESPMaster and Config.ESPChams and Config.ESPChamsMode == "Highlight โควตา") then
        for _, hl in ipairs(State.highlightPool) do
            if hl.Enabled then
                hl.Enabled = false
                hl.Adornee = nil
            end
        end
    end

    -- 3. Proximity Alert Pill
    if Config.ESPMaster and Config.AlertEnabled and closestName then
        UI.AlertPill.Visible = true
        UI.AlertLabel.Text = string.format("ใกล้ตัว: %s (%d ม. • %s)", closestName, closestDist, closestDir)
        if Config.AlertSound and (now - State.lastAlertSound) >= 5 then
            State.lastAlertSound = now
            pcall(function() UI.AlertSound:Play() end)
        end
    else
        UI.AlertPill.Visible = false
    end

    -- 4. World Objects (Throttled, closest-capped Billboard labels + radar dots)
    if (now - State.lastWorldTextUpdate) >= 0.35 then
        State.lastWorldTextUpdate = now
        table.clear(State.worldLabelsSorted)
        for obj, rec in pairs(State.worldObjects) do
            if not obj or not obj.Parent or not rec.adornee or not rec.adornee.Parent then
                RemoveWorldObj(obj)
            elseif IsWorldKindEnabled(rec.kind) then
                local dist = (rec.adornee.Position - originPos).Magnitude
                local meters = math.floor(dist * 0.28 + 0.5)
                if meters <= Config.ESPItemMaxDist then
                    table.insert(State.worldLabelsSorted, { Rec = rec, Meters = meters, Pos = rec.adornee.Position })
                else
                    rec.bb.Enabled = false
                end
            else
                rec.bb.Enabled = false
            end
        end
        table.sort(State.worldLabelsSorted, function(a, b) return a.Meters < b.Meters end)

        local wDotIdx = 0
        for idx, item in ipairs(State.worldLabelsSorted) do
            local rec = item.Rec
            if idx <= Config.ESPMaxWorldLabels then
                rec.bb.Enabled = true
                rec.txt.TextColor3 = Config.ESPRainbow and rainbowCol or GetWorldKindColor(rec.kind, rec.defaultColor)
                rec.txt.Text = string.format("%s [%d ม.]", rec.baseName, item.Meters)
                rec.txt.TextSize = math.max(Config.ESPTextSize - 1, 9)
            else
                rec.bb.Enabled = false
            end

            if radarVisible and Config.RadarShowWorld and wDotIdx < #State.radarWorldDots then
                local dVec = item.Pos - originPos
                local fwd = dVec.X * fVec.X + dVec.Z * fVec.Z
                local rgt = dVec.X * rVec.X + dVec.Z * rVec.Z
                local scale = radarMaxPx / math.max(Config.RadarRange / 0.28, 1)
                local px = rgt * scale
                local py = -fwd * scale
                local mag = math.sqrt(px * px + py * py)
                if mag <= radarMaxPx then
                    wDotIdx = wDotIdx + 1
                    local wd = State.radarWorldDots[wDotIdx]
                    wd.Visible = true
                    wd.BackgroundColor3 = GetWorldKindColor(rec.kind, rec.defaultColor)
                    wd.Position = UDim2.fromOffset(radarRadius + px, radarRadius + py)
                end
            end
        end
        for i = wDotIdx + 1, #State.radarWorldDots do
            State.radarWorldDots[i].Visible = false
        end

        -- Status indicator
        UI.ProfileStatus.Text = Config.ESPMaster
            and string.format("ESP: %d คน | %d ของ", activePlayerCount, math.min(#State.worldLabelsSorted, Config.ESPMaxWorldLabels))
            or "ESP: ปิดชั่วคราว"
    end

    -- 5. Slow backup rescan every 3.5s for streamed folders/NPCs
    if (now - State.lastWorldScan) >= 3.5 then
        State.lastWorldScan = now
        ESP.RescanWorkspace()
    end
end

-- Bind AFTER Camera update to eliminate 1-frame lag/shaking
local boundOk = pcall(function()
    Services.RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value + 5, UpdateESPRender)
end)
if not boundOk then
    TrackConn(Services.RunService.RenderStepped:Connect(UpdateESPRender))
end

-- Anti-AFK
TrackConn(LocalPlayer.Idled:Connect(function()
    if Config.AntiAFK then
        pcall(function()
            Services.VirtualUser:CaptureController()
            Services.VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end))

-- =========================================================================
-- BUILD 5 ESP-ONLY TABS
-- =========================================================================
local TabMain = Components.CreateTab("ผู้เล่น (ESP)", 1, "โหมดแสดงผลและกรอบ 2D", "ข้อมูลตัวละคร & กันสั่น")
local TabChams = Components.CreateTab("ชามส์ & เรดาร์", 2, "ไฮไลท์ทางอ้อมนอก Workspace", "มินิเรดาร์ & แจ้งเตือน")
local TabWorld = Components.CreateTab("ไอเทม & แมพ", 3, "ของตก, กล่อง & รถ (WarZ)", "บอส, NPC & โครงสร้าง")
local TabPerf = Components.CreateTab("สี & ลดแลค", 4, "ปรับแต่งสี ESP ทั้งหมด", "ตั้งค่าความลื่น & บูสต์ FPS")
local TabSet = Components.CreateTab("ตั้งค่าเมนู", 5, "ธีม หน้าต่าง & ความคมชัด", "จัดการ & ล้างสคริปต์")

local ToggleMasterUI

-- TAB 1: ผู้เล่น (ESP)
ToggleMasterUI = Components.CreateToggle(TabMain.Left, "เปิด/ปิด มองทะลุทั้งหมด", "สวิตช์หลักของระบบ ESP (ปุ่มลัด Insert)", Config.ESPMaster, function(s)
    Config.ESPMaster = s
end)
Components.CreateSelector(TabMain.Left, "โหมดเรนเดอร์ (แก้สั่น)", { "2D ScreenGui", "Billboard (นิ่งสุด)", "ผสม (2D+BB)" }, 3, function(opt)
    Config.ESPRenderMode = opt
end)
Components.CreateToggle(TabMain.Left, "กรอบผู้เล่น (Box ESP)", "คำนวณจากพิกัดหัว-เท้าจริง ไม่ใช้สูตรคูณมั่ว", Config.ESPBox, function(s)
    Config.ESPBox = s
end)
Components.CreateSelector(TabMain.Left, "รูปแบบกรอบ 2D", { "กรอบเต็ม", "กรอบมุม" }, 2, function(opt)
    Config.ESPBoxStyle = opt
end)
Components.CreateToggle(TabMain.Left, "เติมพื้นหลังในกรอบ", "ระบายสีจางๆ ด้านในกรอบสี่เหลี่ยม", Config.ESPBoxFill, function(s)
    Config.ESPBoxFill = s
end)
Components.CreateToggle(TabMain.Left, "จุดตำแหน่งศีรษะ", "วงกลมเล็กชี้ตำแหน่งหัวผู้เล่น", Config.ESPHeadDot, function(s)
    Config.ESPHeadDot = s
end)
Components.CreateToggle(TabMain.Left, "โครงกระดูก (Skeleton)", "แสดงเส้นข้อต่อ R15/R6 เฉพาะระยะใกล้", Config.ESPSkeleton, function(s)
    Config.ESPSkeleton = s
end)
Components.CreateToggle(TabMain.Left, "เส้นนำสายตา (Tracer)", "ลากเส้นจากหน้าจอไปยังผู้เล่น", Config.ESPTracer, function(s)
    Config.ESPTracer = s
end)
Components.CreateSelector(TabMain.Left, "จุดเริ่มต้นเส้น Tracer", { "ล่างจอ", "กลางจอ", "บนจอ" }, 1, function(opt)
    Config.ESPTracerOrigin = opt
end)

Components.CreateToggle(TabMain.Right, "แสดงชื่อและระยะ (ม.)", "อัปเดตแบบ Throttle ลดภาระ CPU มือถือ", Config.ESPNameDist, function(s)
    Config.ESPNameDist = s
end)
Components.CreateToggle(TabMain.Right, "แสดงอาวุธที่ถืออยู่", "อ่านจาก Tool และ Attribute ของตัวละคร", Config.ESPWeapon, function(s)
    Config.ESPWeapon = s
end)
Components.CreateToggle(TabMain.Right, "แสดงหลอดเลือด", "แถบสีแดง-เขียวตามเปอร์เซ็นต์เลือดจริง", Config.ESPHealth, function(s)
    Config.ESPHealth = s
end)
Components.CreateToggle(TabMain.Right, "ลูกศรชี้เป้าหมายนอกจอ", "ชี้ทิศผู้เล่นที่อยู่ด้านหลังหรือขอบจอ", Config.ESPOffscreen, function(s)
    Config.ESPOffscreen = s
end)
Components.CreateToggle(TabMain.Right, "ซ่อนเพื่อนร่วมทีม/ปาร์ตี้", "เช็คทั้ง Team และ PartyId อัตโนมัติ", Config.ESPTeamCheck, function(s)
    Config.ESPTeamCheck = s
end)
Components.CreateToggle(TabMain.Right, "ข้ามตัวละครที่หลุด (WarZ)", "ไม่แสดงตัวที่ค้างอยู่ใน WarZDisconnectedActors", Config.ESPSkipDisconnected, function(s)
    Config.ESPSkipDisconnected = s
end)
Components.CreateSlider(TabMain.Right, "ระยะมองผู้เล่นสูงสุด (ม.)", 100, 3000, Config.ESPMaxDist, 0, function(v)
    Config.ESPMaxDist = v
end)
Components.CreateSlider(TabMain.Right, "ความนิ่งกันสั่น (Lerp)", 0, 35, Config.ESPSmooth, 0, function(v)
    Config.ESPSmooth = v
end)
Components.CreateSlider(TabMain.Right, "ระยะกันสั่น (Deadzone px)", 0, 3, Config.ESPDeadzone, 2, function(v)
    Config.ESPDeadzone = v
end)

-- TAB 2: ชามส์ & เรดาร์
Components.CreateToggle(TabChams.Left, "เปิด Chams (นอก Workspace)", "ผูก Adornee นอกตัวละคร ไม่ทิ้งไฟล์ใน Workspace", Config.ESPChams, function(s)
    Config.ESPChams = s
end)
Components.CreateSelector(TabChams.Left, "เอนจิน Chams", { "Adornment 3D", "Highlight โควตา" }, 1, function(opt)
    Config.ESPChamsMode = opt
end)
Components.CreateSlider(TabChams.Left, "โควตา Highlight สูงสุด", 5, 31, Config.ESPHighlightCap, 0, function(v)
    Config.ESPHighlightCap = v
end)
Components.CreateSlider(TabChams.Left, "ความโปร่งใส Chams", 0.1, 0.95, Config.ESPChamsAlpha, 2, function(v)
    Config.ESPChamsAlpha = v
end)
Components.CreateToggle(TabChams.Left, "กล่อง 3D ล้อมตัวละคร", "BoxHandleAdornment โปร่งบาง ไม่ติดเพดาน HL", Config.ESPBox3D, function(s)
    Config.ESPBox3D = s
end)

Components.CreateToggle(TabChams.Right, "เปิดมินิเรดาร์ 2D", "หน้าปัดลากย้ายได้ บอกทิศเทียบกับกล้อง", Config.RadarEnabled, function(s)
    Config.RadarEnabled = s
end)
Components.CreateSlider(TabChams.Right, "ขนาดเรดาร์ (px)", 100, 220, Config.RadarSize, 0, function(v)
    Config.RadarSize = v
    UI.Radar.Size = UDim2.fromOffset(v, v)
end)
Components.CreateSlider(TabChams.Right, "ระยะเรดาร์ (เมตร)", 50, 500, Config.RadarRange, 0, function(v)
    Config.RadarRange = v
end)
Components.CreateToggle(TabChams.Right, "แสดงจุดของ/NPC ในเรดาร์", "ปักหมุดของดรอปและบอสบนเรดาร์", Config.RadarShowWorld, function(s)
    Config.RadarShowWorld = s
end)
Components.CreateToggle(TabChams.Right, "แจ้งเตือนศัตรูใกล้ตัว", "แสดงป้ายด้านบนพร้อมทิศ หน้า/หลัง/ซ้าย/ขวา", Config.AlertEnabled, function(s)
    Config.AlertEnabled = s
end)
Components.CreateSlider(TabChams.Right, "ระยะแจ้งเตือน (เมตร)", 20, 250, Config.AlertRadius, 0, function(v)
    Config.AlertRadius = v
end)
Components.CreateToggle(TabChams.Right, "เสียงเตือนเบาๆ เมื่อใกล้", "ส่งเสียงปี๊บสั้น (คูลดาวน์ 5 วิ)", Config.AlertSound, function(s)
    Config.AlertSound = s
end)

-- TAB 3: ไอเทม & แมพ
Components.CreateToggle(TabWorld.Left, "ของตก (WarZWorldDrops)", "แสดงป้าย Billboard ของที่ดรอปบนพื้น", Config.ESPWorldDrops, function(s)
    Config.ESPWorldDrops = s
end)
Components.CreateToggle(TabWorld.Left, "ของรอเก็บ (PendingDrops)", "โฟลเดอร์ WarZPendingDrops ของไอดีเรา", Config.ESPPendingDrops, function(s)
    Config.ESPPendingDrops = s
end)
Components.CreateToggle(TabWorld.Left, "กล่อง/แอร์ดรอป (Crates)", "ติดตามโฟลเดอร์ WarZSummonCrates", Config.ESPCrates, function(s)
    Config.ESPCrates = s
end)
Components.CreateToggle(TabWorld.Left, "ยานพาหนะ (WarZVehicles)", "ระบุตำแหน่งรถยนต์และพาหนะ", Config.ESPVehicles, function(s)
    Config.ESPVehicles = s
end)
Components.CreateToggle(TabWorld.Left, "ล็อกเกอร์ (WarZLockers)", "ระบุตำแหน่งตู้เก็บของ", Config.ESPLockers, function(s)
    Config.ESPLockers = s
end)
Components.CreateToggle(TabWorld.Left, "ตู้ไปรษณีย์ (PostBoxZone)", "ระบุจุด WarZPostBoxZone_*", Config.ESPPostBoxes, function(s)
    Config.ESPPostBoxes = s
end)
Components.CreateSlider(TabWorld.Left, "ระยะแสดงของ/NPC (ม.)", 50, 1500, Config.ESPItemMaxDist, 0, function(v)
    Config.ESPItemMaxDist = v
end)

Components.CreateToggle(TabWorld.Right, "บอส (BossHitProxies)", "ติดตามโฟลเดอร์ WarZBossHitProxies", Config.ESPBosses, function(s)
    Config.ESPBosses = s
end)
Components.CreateToggle(TabWorld.Right, "ซอมบี้ / บอทที่มี Humanoid", "แสดงมอนสเตอร์ที่ยังมีชีวิตนอกเหนือผู้เล่น", Config.ESPHumanoidNPC, function(s)
    Config.ESPHumanoidNPC = s
end)
Components.CreateToggle(TabWorld.Right, "NPC ร้านค้า & ตู้เซฟ", "WarZShopNPC_* และ WarZVaultNPC_*", Config.ESPServiceNPC, function(s)
    Config.ESPServiceNPC = s
end)
Components.CreateToggle(TabWorld.Right, "เตาหลอม (WarZFurnaces)", "แสดงตำแหน่งเตาหลอมในแมพ", Config.ESPFurnaces, function(s)
    Config.ESPFurnaces = s
end)
Components.CreateToggle(TabWorld.Right, "บาริเคด (WarZBarricades)", "แสดงกำบัง/สิ่งปลูกสร้างผู้เล่น", Config.ESPBarricades, function(s)
    Config.ESPBarricades = s
end)
Components.CreateSlider(TabWorld.Right, "จำกัดจำนวนป้ายของสูงสุด", 10, 100, Config.ESPMaxWorldLabels, 0, function(v)
    Config.ESPMaxWorldLabels = v
end)

-- TAB 4: สี & ลดแลค
Components.CreateColorPalette(TabPerf.Left, "สีผู้เล่น (หลัก)", ColorPresets, 1, function(col)
    Config.ESPColor = col
    UI.RadarStroke.Color = col
end)
Components.CreateColorPalette(TabPerf.Left, "สีไอเทม & กล่อง", ColorPresets, 2, function(col)
    Config.ESPItemColor = col
end)
Components.CreateColorPalette(TabPerf.Left, "สีบอส & ซอมบี้", ColorPresets, 3, function(col)
    Config.ESPNPCColor = col
end)
Components.CreateToggle(TabPerf.Left, "โหมดสีรุ้ง RGB", "ไล่สีอัตโนมัติทุกองค์ประกอบ ESP", Config.ESPRainbow, function(s)
    Config.ESPRainbow = s
end)
Components.CreateToggle(TabPerf.Left, "ใช้สีตามทีมผู้เล่น", "ปรับตาม TeamColor ของ Roblox", Config.ESPUseTeamColor, function(s)
    Config.ESPUseTeamColor = s
end)
Components.CreateSlider(TabPerf.Left, "ความหนาเส้นและกรอบ", 1, 5, Config.ESPThickness, 0, function(v)
    Config.ESPThickness = v
end)
Components.CreateSlider(TabPerf.Left, "ขนาดตัวอักษร ESP", 9, 18, Config.ESPTextSize, 0, function(v)
    Config.ESPTextSize = v
end)

Components.CreateSlider(TabPerf.Right, "ความถี่อัปเดตข้อความ (วิ)", 0.05, 0.5, Config.TextThrottle, 2, function(v)
    Config.TextThrottle = v
end)
Components.CreateSlider(TabPerf.Right, "ระยะวาด Skeleton สูงสุด (ม.)", 30, 350, Config.ESPSkeletonDist, 0, function(v)
    Config.ESPSkeletonDist = v
end)
Components.CreateToggle(TabPerf.Right, "ลดเอฟเฟกต์อนุภาค (คืนค่าได้)", "ปิด Particle/Smoke/Fire/Sparkles ลดแลค", Config.ReduceEffects, ApplyReduceEffects)
Components.CreateToggle(TabPerf.Right, "ลดกราฟิกพื้นผิว (คืนค่าได้)", "ปิดเงา GlobalShadows และทำพื้นผิวเรียบ", Config.LowGraphics, ApplyLowGraphics)
Components.CreateToggle(TabPerf.Right, "บูสต์ FPS แสง/หมอก (คืนค่าได้)", "ปิด PostEffect และขยาย FogEnd", Config.FPSBoost, ApplyFPSBoost)

-- TAB 5: ตั้งค่าเมนู
Components.CreateSlider(TabSet.Left, "ขนาดตัวอักษรเมนู (%)", 90, 125, Config.UIFontScale, 0, ApplyFontScale)
Components.CreateSlider(TabSet.Left, "ความโปร่งใสพื้นหลัง (%)", 0, 80, 4, 0, function(v)
    ApplyTransparency(v / 100)
end)
Components.CreateToggle(TabSet.Left, "เบลอฉากหลังตอนเปิดเมนู", "ปิดเป็นค่าเริ่มต้นเพื่อความลื่น", Config.UIBlur, function(s)
    Config.UIBlur = s
    UI.BlurEffect.Enabled = s and State.isWindowOpen and not State.isMinimized
    if UI.BlurEffect.Enabled then
        Tween(UI.BlurEffect, SmoothInfo, { Size = 12 })
    end
end)
Components.CreateToggle(TabSet.Left, "ธีมเขียวซอฟต์สบายตา", "ปรับพื้นหลังให้อ่อนลงอ่านง่าย", Config.LightSoftTheme, function(s)
    Config.LightSoftTheme = s
    if s then
        Theme.Background = Color3.fromRGB(22, 32, 26)
        Theme.Sidebar = Color3.fromRGB(27, 40, 33)
        Theme.ColumnBg = Color3.fromRGB(31, 46, 37)
        Theme.CardBg = Color3.fromRGB(38, 56, 46)
    else
        Theme.Background = Color3.fromRGB(13, 18, 15)
        Theme.Sidebar = Color3.fromRGB(17, 24, 20)
        Theme.ColumnBg = Color3.fromRGB(20, 29, 24)
        Theme.CardBg = Color3.fromRGB(26, 38, 31)
    end
    Tween(UI.MainFrame, SmoothInfo, { BackgroundColor3 = Theme.Background })
    Tween(UI.OpenButton, SmoothInfo, { BackgroundColor3 = Theme.Background })
    for _, f in ipairs(State.transparentFrames.Sub) do
        Tween(f, SmoothInfo, { BackgroundColor3 = Theme.Sidebar })
    end
    for _, f in ipairs(State.transparentFrames.Columns) do
        Tween(f, SmoothInfo, { BackgroundColor3 = Theme.ColumnBg })
    end
    for _, c in ipairs(State.transparentFrames.Cards) do
        if not (State.activeTab and c == State.activeTab.Button) then
            Tween(c, SmoothInfo, { BackgroundColor3 = Theme.CardBg })
        end
    end
end)
Components.CreateToggle(TabSet.Left, "กันหลุดเมื่ออยู่นิ่ง (Anti-AFK)", "ป้องกันเซิร์ฟตัดเมื่อ AFK", Config.AntiAFK, function(s)
    Config.AntiAFK = s
end)

Components.CreateButton(TabSet.Right, "ช่องยูทูป: ช่องนี้เรื่องโปร", "เรื่องโปร Hub", function() end)
Components.CreateButton(TabSet.Right, "ดิสคอร์ดกลุ่มพูดคุย", "คัดลอกลิงก์", function(btn)
    pcall(function()
        if type(setclipboard) == "function" then
            setclipboard("https://discord.gg/gZpkSgmR8")
            btn.Text = "คัดลอกแล้ว!"
            task.delay(1.5, function()
                if Alive and btn.Parent then btn.Text = "คัดลอกลิงก์" end
            end)
        end
    end)
end)
Components.CreateButton(TabSet.Right, "รีสแกนวัตถุในแมพตอนนี้", "รีเฟรช ESP", function(btn)
    ESP.RescanWorkspace()
    btn.Text = "เรียบร้อย!"
    task.delay(1, function()
        if Alive and btn.Parent then btn.Text = "รีเฟรช ESP" end
    end)
end)
Components.CreateButton(TabSet.Right, "รีเซ็ตตำแหน่งปุ่มเปิดเมนู", "ซ้ายบน", function()
    Tween(UI.OpenButton, SmoothInfo, { Position = DefaultOpenBtnPos })
end)
Components.CreateButton(TabSet.Right, "คืนค่าขนาดหน้าต่าง", "ขนาดปกติ", function()
    State.savedSize = UDim2.fromOffset(DefaultW, DefaultH)
    Tween(UI.MainFrame, SmoothInfo, { Size = State.savedSize })
end)

-- Activate first tab by default
State.activeTab = TabMain
TabMain.Page.Visible = true
TabMain.Button.BackgroundColor3 = Theme.AccentDark
TabMain.Label.TextColor3 = Theme.Background
TabMain.Pill.BackgroundColor3 = Theme.Background
TabMain.Pill.Size = UDim2.fromOffset(4, 22)

-- PC hotkeys (RightControl = toggle menu, Insert = toggle ESP master)
TrackConn(Services.UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightControl then
        SetWindowVisible(not State.isWindowOpen)
    elseif input.KeyCode == Enum.KeyCode.Insert then
        Config.ESPMaster = not Config.ESPMaster
        if ToggleMasterUI then ToggleMasterUI(Config.ESPMaster) end
    end
end))

-- Full safe teardown
local function Cleanup()
    if not Alive then return end
    Alive = false
    pcall(function() Services.RunService:UnbindFromRenderStep(BIND_NAME) end)

    for _, conn in ipairs(Connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(Connections)

    for _, conn in ipairs(State.folderConns) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(State.folderConns)

    if Config.ReduceEffects then pcall(ApplyReduceEffects, false) end
    if Config.LowGraphics then pcall(ApplyLowGraphics, false) end
    if Config.FPSBoost then pcall(ApplyFPSBoost, false) end

    for plr in pairs(State.playerPool) do
        ESP.DestroyPlayerPool(plr)
    end
    for obj in pairs(State.worldObjects) do
        RemoveWorldObj(obj)
    end
    for _, hl in ipairs(State.highlightPool) do
        pcall(function() hl:Destroy() end)
    end
    table.clear(State.highlightPool)

    pcall(function() if UI.BlurEffect then UI.BlurEffect:Destroy() end end)
    pcall(function() if UI.WorldFolder then UI.WorldFolder:Destroy() end end)
    pcall(function() if UI.ScreenGui then UI.ScreenGui:Destroy() end end)

    Env.ProScriptWarZESP_Cleanup = nil
end

Env.ProScriptWarZESP_Cleanup = Cleanup

Components.CreateButton(TabSet.Right, "ปิดสคริปต์ถาวร", "ลบเมนู & ล้างค่า", Cleanup)
