--[[
    GALAXY UI - SHOWCASE
    Put GalaxyUI.lua inside ReplicatedStorage as a ModuleScript named "GalaxyUI".
    Put this file in StarterPlayerScripts as a LocalScript.
    This example demonstrates every public control currently implemented.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Galaxy = require(ReplicatedStorage:WaitForChild("GalaxyUI"))

-- Create the window first so the compact loading card can sit above it.
local UI = Galaxy.new({
    Name = "GalaxyShowcase",
    UnlockMouse = true,
    Title = "GALAXY UI",
    Subtitle = "Component showcase • v" .. Galaxy.Version,
    Size = UDim2.fromOffset(820, 560),
    SidebarWidth = 185,
    CornerRadius = 16,
    DisplayOrder = 100,
    ToggleKey = Enum.KeyCode.RightControl,

    Theme = {
        Background = Color3.fromRGB(12, 12, 19),
        Surface = Color3.fromRGB(20, 19, 31),
        SurfaceAlt = Color3.fromRGB(29, 26, 43),
        SurfaceHover = Color3.fromRGB(42, 36, 61),
        Accent = Color3.fromRGB(151, 100, 255),
        Accent2 = Color3.fromRGB(89, 174, 255),
        Text = Color3.fromRGB(247, 244, 255),
        Muted = Color3.fromRGB(165, 157, 185),
        Border = Color3.fromRGB(66, 54, 91),
        Success = Color3.fromRGB(83, 218, 151),
        Warning = Color3.fromRGB(255, 190, 90),
        Danger = Color3.fromRGB(255, 100, 125),
    },
})

-- Compact loading card: it does not cover the entire screen.
local Loading = UI:CreateLoadingScreen({
    Title = "Galaxy UI Showcase",
    Description = "Preparing components...",
    Icon = "rbxassetid://0", -- Replace with your own image asset ID.
    Size = UDim2.fromOffset(390, 160),
})

Loading:SetProgress(0.2, "Creating navigation")
task.wait(0.15)

-- Tabs
local MainTab = UI:CreateTab("Overview", "house")
local ControlsTab = UI:CreateTab("Components", "sliders-horizontal")
local PlayersTab = UI:CreateTab("Players", "users")
local VisualTab = UI:CreateTab("Appearance", "palette")
local SettingsTab = UI:CreateTab("Settings", "settings")

Loading:SetProgress(0.45, "Building component showcase")
task.wait(0.15)

-- OVERVIEW TAB
local Welcome = MainTab:CreateSection("Welcome to Galaxy UI")

Welcome:CreateParagraph({
    Title = "A library showcase",
    Content = "This place demonstrates the controls that are currently implemented in GalaxyUI.lua. Use the sidebar to explore each category. Press RightControl to hide or show the window.",
})

local StatusLabel = Welcome:CreateLabel("Status: ready")

Welcome:CreateButton({
    Name = "Send test notification",
    Icon = "bell",
    Callback = function()
        UI:Notify({
            Title = "Galaxy UI",
            Content = "Notifications are working correctly.",
            Duration = 4,
        })
        StatusLabel:Set("Status: notification sent")
    end,
})

local InfoSection = MainTab:CreateSection("Quick information")
InfoSection:CreateParagraph({
    Title = "Player selector",
    Content = "The Players tab contains a live server player list. Selected players are tracked by UserId so the selection can be restored if they reconnect.",
})
InfoSection:CreateLabel("Library version: " .. tostring(Galaxy.Version))

Loading:SetProgress(0.65, "Adding controls and callbacks")
task.wait(0.15)

-- COMPONENTS TAB
local BasicSection = ControlsTab:CreateSection("Basic controls")

BasicSection:CreateButton({
    Name = "Button • click me",
    Icon = "mouse-pointer-click",
    Callback = function()
        print("[Galaxy Showcase] Button clicked")
        UI:Notify({ Title = "Button", Content = "You clicked the example button." })
    end,
})

local ExampleToggle = BasicSection:CreateToggle({
    Name = "Toggle • example state",
    Default = true,
    Callback = function(enabled)
        print("[Galaxy Showcase] Toggle:", enabled)
        StatusLabel:Set("Example toggle: " .. (enabled and "ON" or "OFF"))
    end,
})

local ExampleSlider = BasicSection:CreateSlider({
    Name = "Slider • 0 to 100",
    Min = 0,
    Max = 100,
    Step = 5,
    Default = 35,
    Callback = function(value)
        print("[Galaxy Showcase] Slider:", value)
    end,
})

local InputSection = ControlsTab:CreateSection("Text and selection")

local ExampleInput = InputSection:CreateInput({
    Name = "Your text",
    Placeholder = "Type something and press Enter...",
    Default = "",
    Callback = function(text, enterPressed)
        print("[Galaxy Showcase] Input:", text, "Enter:", enterPressed)
        if enterPressed then
            UI:Notify({ Title = "Input received", Content = text ~= "" and text or "(empty)" })
        end
    end,
})

local ExampleDropdown = InputSection:CreateDropdown({
    Name = "Select a mode",
    Options = { "Default", "Compact", "Expanded", "Experimental" },
    Default = "Default",
    Callback = function(value)
        print("[Galaxy Showcase] Dropdown:", value)
    end,
})

InputSection:CreateButton({
    Name = "Refresh dropdown options",
    Callback = function()
        ExampleDropdown:Refresh({ "Default", "Performance", "Visual", "Custom" })
        UI:Notify({ Title = "Dropdown", Content = "Options refreshed." })
    end,
})

local KeySection = ControlsTab:CreateSection("Keyboard")

local ExampleKeybind = KeySection:CreateKeybind({
    Name = "Example keybind",
    Default = Enum.KeyCode.G,
    Changed = function(key)
        print("[Galaxy Showcase] Key changed to:", key.Name)
    end,
    Callback = function(key)
        UI:Notify({
            Title = "Keybind activated",
            Content = "You pressed " .. key.Name,
        })
    end,
})

-- PLAYERS TAB
local PlayerSection = PlayersTab:CreateSection("Live server players")

PlayerSection:CreateParagraph({
    Title = "How it works",
    Content = "The list refreshes when players join or leave. Select a player to track them. If they leave, Galaxy keeps their UserId selected; if that same account returns, the new Player instance is selected again.",
})

local SelectedPlayersLabel = PlayerSection:CreateLabel("Selected players: 0")

local PlayerSelector = PlayerSection:CreatePlayerDropdown({
    Name = "Select players",
    MaxPlayers = 3,
    MaxHeight = 220,
    KeepSelection = true,
    Notify = true,
    NotifyJoins = false,

    Callback = function(players)
        SelectedPlayersLabel:Set("Selected players: " .. tostring(#players))
        local names = {}
        for _, player in ipairs(players) do
            table.insert(names, player.Name)
        end
        print("[Galaxy Showcase] Selected:", table.concat(names, ", "))
    end,

    OnPlayerLeave = function(player)
        print("[Galaxy Showcase] Selected player left:", player.Name, player.UserId)
    end,

    OnPlayerRejoin = function(player)
        print("[Galaxy Showcase] Player returned and was reselected:", player.Name, player.UserId)
    end,
})

PlayerSection:CreateButton({
    Name = "Show selected UserIds",
    Callback = function()
        local ids = PlayerSelector:GetUserIds()
        print("[Galaxy Showcase] Selected UserIds:", table.concat(ids, ", "))
        UI:Notify({
            Title = "Selected players",
            Content = tostring(#ids) .. " player(s) currently selected.",
        })
    end,
})

PlayerSection:CreateButton({
    Name = "Clear player selection",
    Callback = function()
        PlayerSelector:Clear()
    end,
})

PlayerSection:CreateButton({
    Name = "Refresh player list manually",
    Callback = function()
        PlayerSelector:Refresh()
    end,
})

-- APPEARANCE TAB
local ThemeSection = VisualTab:CreateSection("Theme and color")

ThemeSection:CreateParagraph({
    Title = "Theme customization",
    Content = "Colors can be supplied in Galaxy.new({ Theme = { ... } }). The color swatch below demonstrates the current ColorPicker API, which can be changed programmatically.",
})

local AccentPicker = ThemeSection:CreateColorPicker({
    Name = "Accent swatch",
    Default = Color3.fromRGB(151, 100, 255),
    Callback = function(color)
        print("[Galaxy Showcase] Swatch color:", color)
    end,
})

local BackgroundInput = ThemeSection:CreateInput({
    Name = "Background image asset ID",
    Placeholder = "Roblox image asset ID...",
    Default = "",
    Callback = function(value, enterPressed)
        if enterPressed and value ~= "" then
            UI:SetBackground(value, 0.18, Color3.fromRGB(12, 8, 24), 0.38)
            UI:Notify({
                Title = "Background",
                Content = "Image background configured. Use a Roblox image asset ID.",
            })
        end
    end,
})

ThemeSection:CreateButton({
    Name = "Remove background image",
    Callback = function()
        UI:SetBackground(nil)
        UI:Notify({ Title = "Background", Content = "Solid background restored." })
    end,
})

ThemeSection:CreateButton({
    Name = "Make background darker",
    Callback = function()
        UI:SetBackgroundOverlay(Color3.fromRGB(8, 5, 18), 0.25)
    end,
})

ThemeSection:CreateButton({
    Name = "Set swatch to cyan",
    Callback = function()
        AccentPicker:Set(Color3.fromRGB(70, 205, 255))
        UI:Notify({ Title = "Color swatch", Content = "The sample swatch was changed to cyan." })
    end,
})

ThemeSection:CreateButton({
    Name = "Set swatch back to violet",
    Callback = function()
        AccentPicker:Set(Color3.fromRGB(151, 100, 255))
    end,
})

-- SETTINGS TAB
local SettingsSection = SettingsTab:CreateSection("Window settings")

SettingsSection:CreateButton({
    Name = "Hide window (RightControl to show)",
    Callback = function()
        UI:SetVisible(false)
    end,
})

SettingsSection:CreateButton({
    Name = "Show window",
    Callback = function()
        UI:SetVisible(true)
    end,
})

SettingsSection:CreateButton({
    Name = "Send warning notification",
    Callback = function()
        UI:Notify({
            Title = "Example warning",
            Content = "This is a demonstration notification.",
            Color = Color3.fromRGB(255, 190, 90),
            Duration = 5,
        })
    end,
})

SettingsSection:CreateButton({
    Name = "Print current example values",
    Callback = function()
        print("Toggle:", ExampleToggle:Get())
        print("Slider:", ExampleSlider:Get())
        print("Input:", ExampleInput:Get())
        print("Dropdown:", ExampleDropdown:Get())
        print("Keybind:", ExampleKeybind:Get().Name)
        print("Selected UserIds:", table.concat(PlayerSelector:GetUserIds(), ", "))
    end,
})

SettingsSection:CreateParagraph({
    Title = "Cleanup",
    Content = "UI:Destroy() disconnects the library's registered connections and removes its ScreenGui. Call it when your experience no longer needs this interface.",
})

SettingsSection:CreateButton({
    Name = "Destroy Galaxy UI",
    Callback = function()
        UI:Destroy()
    end,
})

Loading:SetProgress(0.9, "Finishing setup")
task.wait(0.2)
Loading:SetProgress(1, "Ready")
task.wait(0.25)
Loading:Destroy()

UI:Notify({
    Title = "Galaxy UI loaded",
    Content = "Showcase ready. Explore the tabs to test the available components.",
    Duration = 5,
})
