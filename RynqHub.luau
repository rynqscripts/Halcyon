--[[
    RYNQ HUB
    Universal client-side utility hub powered by your Halcyon fork.

    Executor:
    loadstring(game:HttpGet("https://raw.githubusercontent.com/rynqscripts/Halcyon/main/RynqHub.luau"))()

    The library itself is loaded from this fork's dist/Halcyon.luau.
    No key system or signup is required.
]]

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local VirtualUser = game:GetService("VirtualUser")
local Workspace = game:GetService("Workspace")

local LIBRARY_URL = "https://raw.githubusercontent.com/rynqscripts/Halcyon/main/dist/Halcyon.luau"
local player = Players.LocalPlayer

local function loadHalcyon()
    local source = game:HttpGet(LIBRARY_URL)
    local chunk, compileError = loadstring(source, "Halcyon")
    if not chunk then
        error("RYNQ could not compile Halcyon: " .. tostring(compileError), 0)
    end
    return chunk()
end

local Halcyon = loadHalcyon()
Halcyon:SetTheme("OLED")
Halcyon:SetAccent(Color3.fromRGB(255, 255, 255))
Halcyon:SetNotificationDefaults({
    Duration = 5,
    Position = "TopRight",
    MaxVisible = 3,
    Progress = true,
    Style = "Accent",
})

local Window = Halcyon:CreateWindow({
    Title = "RYNQ HUB",
    Subtitle = "UNIVERSAL CLIENT UTILITIES",
    Version = "1.0.0",
    Icon = "gamepad-2",
    Folder = "RynqHub",
    Size = Vector2.new(790, 560),
    SidebarWidth = 205,
    Preset = "Glass",
    Theme = "OLED",
    HeaderStyle = "Tall",
    TabIndicator = "Pill",
    OpenAnimation = "Rise",
    ToggleKey = Enum.KeyCode.RightShift,
    OpenButton = true,
    Search = true,
    Favourites = true,
    TabReorder = true,
    NotificationCenter = true,
    CommandPalette = true,
    Configs = { PerGame = "Universe" },
    Profile = true,
    SafeStatusColors = true,
    Debug = false,
})

if not Window then
    return
end

local connections = {}
local originalHumanoidValues = {}
local movement = {
    walkEnabled = false,
    walkSpeed = 32,
    jumpEnabled = false,
    jumpPower = 65,
}
local visualState = {
    fullbright = false,
    originalLighting = nil,
}
local originalFov = nil
local currentCamera = Workspace.CurrentCamera
if currentCamera then
    originalFov = currentCamera.FieldOfView
end

local function keep(connection)
    table.insert(connections, connection)
    return connection
end

local function humanoid()
    local character = player.Character
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function rememberHumanoid(target)
    if target and not originalHumanoidValues[target] then
        originalHumanoidValues[target] = {
            WalkSpeed = target.WalkSpeed,
            UseJumpPower = target.UseJumpPower,
            JumpPower = target.JumpPower,
            JumpHeight = target.JumpHeight,
        }
    end
end

local function applyMovement()
    local target = humanoid()
    if not target then
        return
    end

    if movement.walkEnabled then
        rememberHumanoid(target)
        target.WalkSpeed = movement.walkSpeed
    else
        local saved = originalHumanoidValues[target]
        if saved then
            target.WalkSpeed = saved.WalkSpeed
        end
    end

    if movement.jumpEnabled then
        rememberHumanoid(target)
        target.UseJumpPower = true
        target.JumpPower = movement.jumpPower
    else
        local saved = originalHumanoidValues[target]
        if saved then
            target.UseJumpPower = saved.UseJumpPower
            target.JumpPower = saved.JumpPower
            target.JumpHeight = saved.JumpHeight
        end
    end
end

local function restoreHumanoids()
    for target, saved in pairs(originalHumanoidValues) do
        if target and target.Parent then
            pcall(function()
                target.WalkSpeed = saved.WalkSpeed
                target.UseJumpPower = saved.UseJumpPower
                target.JumpPower = saved.JumpPower
                target.JumpHeight = saved.JumpHeight
            end)
        end
    end
    table.clear(originalHumanoidValues)
end

local function setFullbright(enabled)
    if enabled then
        if not visualState.originalLighting then
            visualState.originalLighting = {
                Ambient = Lighting.Ambient,
                OutdoorAmbient = Lighting.OutdoorAmbient,
                Brightness = Lighting.Brightness,
                ClockTime = Lighting.ClockTime,
                GlobalShadows = Lighting.GlobalShadows,
                FogEnd = Lighting.FogEnd,
            }
        end
        Lighting.Ambient = Color3.fromRGB(190, 190, 190)
        Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190)
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 100000
        visualState.fullbright = true
    else
        local saved = visualState.originalLighting
        if saved then
            Lighting.Ambient = saved.Ambient
            Lighting.OutdoorAmbient = saved.OutdoorAmbient
            Lighting.Brightness = saved.Brightness
            Lighting.ClockTime = saved.ClockTime
            Lighting.GlobalShadows = saved.GlobalShadows
            Lighting.FogEnd = saved.FogEnd
        end
        visualState.originalLighting = nil
        visualState.fullbright = false
    end
end

local function notify(title, content, kind)
    Window:Notify({
        Title = title,
        Content = content,
        Kind = kind or "info",
        Duration = 5,
    })
end

-- HOME
local Home = Window:Home({
    Title = "Welcome to Rynq",
    Icon = "house",
    Performance = true,
    ServerHop = false,
    Updates = false,
})
local intro = Home:Section({ Title = "Rynq Hub", Icon = "flame" })
intro:Paragraph({
    Title = "Universal utility hub",
    Content = "A clean collection of client-side player, camera and visual controls. Press RightShift to hide or show the hub.",
    Icon = "sparkles",
})
intro:Button({
    Title = "Restore default settings",
    Description = "Turns off hub effects and restores your original values",
    Icon = "refresh-ccw",
    Callback = function()
        movement.walkEnabled = false
        movement.jumpEnabled = false
        applyMovement()
        setFullbright(false)
        if Workspace.CurrentCamera and originalFov then
            Workspace.CurrentCamera.FieldOfView = originalFov
        end
        notify("Defaults restored", "Your original movement, lighting and camera values were restored.", "success")
    end,
})

-- PLAYER
local PlayerTab = Window:Tab({
    Title = "Player",
    Icon = "user-round",
    Group = "Features",
    Description = "Movement and character controls",
})

local Movement = PlayerTab:Section({ Title = "Movement", Icon = "footprints" })
Movement:Toggle({
    Title = "Custom walk speed",
    Description = "Applies your chosen speed to your character",
    Flag = "WalkSpeedEnabled",
    Favourite = true,
    Callback = function(enabled)
        movement.walkEnabled = enabled
        applyMovement()
    end,
})
Movement:Slider({
    Title = "Walk speed",
    Min = 16,
    Max = 120,
    Step = 1,
    Default = movement.walkSpeed,
    Suffix = " st/s",
    Flag = "WalkSpeed",
    ShowWhen = "WalkSpeedEnabled",
    Callback = function(value)
        movement.walkSpeed = value
        if movement.walkEnabled then
            applyMovement()
        end
    end,
})
Movement:Toggle({
    Title = "Infinite jump",
    Description = "Allows another jump while airborne",
    Flag = "InfiniteJump",
    Favourite = true,
    Callback = function(enabled)
        movement.jumpEnabled = enabled
    end,
})
Movement:Slider({
    Title = "Jump power",
    Min = 35,
    Max = 150,
    Step = 1,
    Default = movement.jumpPower,
    Suffix = " power",
    Flag = "JumpPower",
    ShowWhen = "InfiniteJump",
    Callback = function(value)
        movement.jumpPower = value
        if movement.jumpEnabled then
            applyMovement()
        end
    end,
})

local Character = PlayerTab:Section({ Title = "Character", Icon = "user", Side = "Right" })
Character:Button({
    Title = "Reset character",
    Description = "Respawn at the current game's spawn point",
    Icon = "refresh-cw",
    Variant = "Danger",
    Confirm = true,
    Callback = function()
        local target = humanoid()
        if target then
            target.Health = 0
        end
    end,
})
Character:Paragraph({
    Title = "Client-side changes",
    Content = "Movement settings affect your local character. A game server may override them or prevent them from working.",
    Icon = "info",
})

-- VISUALS
local VisualsTab = Window:Tab({
    Title = "Visuals",
    Icon = "eye",
    Group = "Features",
    Description = "Camera and lighting options",
})

local LightingSection = VisualsTab:Section({ Title = "Lighting", Icon = "sun" })
LightingSection:Toggle({
    Title = "Fullbright",
    Description = "Brightens the world and removes local shadows",
    Flag = "Fullbright",
    Favourite = true,
    Callback = function(enabled)
        setFullbright(enabled)
    end,
})

local CameraSection = VisualsTab:Section({ Title = "Camera", Icon = "camera", Side = "Right" })
CameraSection:Slider({
    Title = "Field of view",
    Min = 40,
    Max = 120,
    Step = 1,
    Default = originalFov or 70,
    Suffix = "°",
    Flag = "FieldOfView",
    Favourite = true,
    Callback = function(value)
        local camera = Workspace.CurrentCamera
        if camera then
            camera.FieldOfView = value
        end
    end,
})
CameraSection:Button({
    Title = "Reset field of view",
    Icon = "refresh-cw",
    Callback = function()
        if originalFov and Workspace.CurrentCamera then
            Workspace.CurrentCamera.FieldOfView = originalFov
            local handle = Window.Flags.FieldOfView
            if handle then
                handle:SetSilent(originalFov)
            end
        end
    end,
})

-- UTILITY
local UtilityTab = Window:Tab({
    Title = "Utility",
    Icon = "wrench",
    Group = "Tools",
    Description = "Session and quality-of-life actions",
})

local Session = UtilityTab:Section({ Title = "Session", Icon = "server" })
Session:Button({
    Title = "Rejoin server",
    Description = "Reconnect to this experience",
    Icon = "rotate-cw",
    Callback = function()
        local ok, problem = pcall(function()
            TeleportService:Teleport(game.PlaceId, player)
        end)
        if not ok then
            notify("Rejoin failed", tostring(problem), "danger")
        end
    end,
})
Session:Button({
    Title = "Copy server ID",
    Description = "Copies this server's JobId when clipboard access is available",
    Icon = "copy",
    Callback = function()
        if typeof(setclipboard) == "function" then
            setclipboard(game.JobId)
            notify("Server ID copied", "The current JobId is on your clipboard.", "success")
        else
            notify("Clipboard unavailable", "Your executor does not expose setclipboard.", "warning")
        end
    end,
})

local Quality = UtilityTab:Section({ Title = "Quality of life", Icon = "coffee", Side = "Right" })
local antiAfkConnection
Quality:Toggle({
    Title = "Anti-AFK",
    Description = "Prevents the client idle kick where supported",
    Flag = "AntiAFK",
    Callback = function(enabled)
        if antiAfkConnection then
            antiAfkConnection:Disconnect()
            antiAfkConnection = nil
        end
        if enabled then
            antiAfkConnection = player.Idled:Connect(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new())
            end)
        end
    end,
})

-- SETTINGS AND ABOUT
Window:SettingsTab({ Personalise = true })
local AboutTab = Window:Tab({
    Title = "About",
    Icon = "info",
    Group = "More",
})
local About = AboutTab:Section({ Title = "RYNQ HUB", Icon = "flame" })
About:Paragraph({
    Title = "Rynq Universal",
    Content = "Version 1.0.0 • Powered by Halcyon 2.4 • Built for PC and mobile layouts.",
    Icon = "badge-check",
})
About:Link({
    Title = "Halcyon source",
    Url = "https://github.com/rynqscripts/Halcyon",
    Icon = "github",
})
About:Link({
    Title = "Halcyon documentation",
    Url = "https://scriptsfordays.github.io/Halcyon-Docs/",
    Icon = "book-open",
})

-- Character lifecycle and infinite jump.
keep(player.CharacterAdded:Connect(function(character)
    local target = character:WaitForChild("Humanoid", 8)
    if target then
        task.wait(0.15)
        applyMovement()
    end
end))

keep(UserInputService.JumpRequest:Connect(function()
    if not movement.jumpEnabled then
        return
    end
    local target = humanoid()
    if target and target.Health > 0 then
        target:ChangeState(Enum.HumanoidStateType.Jumping)
        if movement.jumpPower > 0 then
            target.UseJumpPower = true
            target.JumpPower = movement.jumpPower
        end
    end
end))

keep(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    currentCamera = Workspace.CurrentCamera
end))

Window.OnUnload:Connect(function()
    for _, connection in ipairs(connections) do
        if connection and connection.Connected then
            connection:Disconnect()
        end
    end
    if antiAfkConnection then
        antiAfkConnection:Disconnect()
        antiAfkConnection = nil
    end

    movement.walkEnabled = false
    movement.jumpEnabled = false
    applyMovement()
    restoreHumanoids()
    setFullbright(false)

    if Workspace.CurrentCamera and originalFov then
        Workspace.CurrentCamera.FieldOfView = originalFov
    end
end)

-- Configs are loaded only after every flagged control exists.
Window:LoadAutoload()
notify("RYNQ HUB loaded", "Press RightShift to toggle the interface.", "success")
