# Galaxy UI

A modular Roblox Luau interface library focused on customization, live player tools, and a compact loading experience.

> Current release: **1.0.0**. This is the first functional foundation, not a claim that every feature of every competing library has already been surpassed.

## Installation

Place `src/GalaxyUI.lua` in a **ModuleScript** named `GalaxyUI`, then require it from a client `LocalScript`.

```lua
local Galaxy = require(path.to.GalaxyUI)

local UI = Galaxy.new({
    Name = "MyGalaxy",
    Title = "My Script",
    Subtitle = "Made with Galaxy UI",
    ToggleKey = Enum.KeyCode.RightControl,
    UnlockMouse = true,
    CornerRadius = 14,
    Theme = {
        Accent = Color3.fromRGB(145, 90, 255),
        Background = Color3.fromRGB(12, 12, 19),
    },
})

local Main = UI:CreateTab("Main", "house")
local General = Main:CreateSection("General")

General:CreateButton({
    Name = "Notify",
    Icon = "bell",
    Callback = function()
        UI:Notify({ Title = "Galaxy", Content = "It works!" })
    end,
})

General:CreateToggle({
    Name = "Example toggle",
    Default = false,
    Callback = function(enabled)
        print("Enabled:", enabled)
    end,
})

General:CreateSlider({
    Name = "Walk speed",
    Min = 0,
    Max = 100,
    Step = 1,
    Default = 16,
    Callback = function(value)
        print(value)
    end,
})

General:CreateDropdown({
    Name = "Mode",
    Options = { "Normal", "Fast", "Ultra" },
    Default = "Normal",
    Callback = print,
})

General:CreateInput({
    Name = "Player name",
    Placeholder = "Enter a name",
    Callback = function(text, enterPressed)
        print(text, enterPressed)
    end,
})

General:CreateKeybind({
    Name = "Action key",
    Default = Enum.KeyCode.G,
    Callback = function(key)
        print("Pressed", key.Name)
    end,
})
```

## Custom image background

The content area can use a Roblox image asset as its background. Set the image when creating the window:

```lua
local UI = Galaxy.new({
    Title = "My interface",
    BackgroundImage = "rbxassetid://1234567890",
    BackgroundImageTransparency = 0.2,
    BackgroundImageScaleType = Enum.ScaleType.Crop,
    BackgroundOverlayColor = Color3.fromRGB(12, 8, 24),
    BackgroundOverlayTransparency = 0.35,
})
```

You can also change it while the interface is open:

```lua
UI:SetBackground("rbxassetid://1234567890", 0.15,
    Color3.fromRGB(10, 10, 20), 0.4)

UI:SetBackgroundTransparency(0.25)
UI:SetBackgroundOverlay(Color3.fromRGB(20, 0, 35), 0.5)

-- Remove the image and restore the solid background:
UI:SetBackground(nil)
```

`BackgroundImage` accepts a numeric asset ID, an `rbxassetid://` content ID, or another Roblox-supported image content ID. Roblox does **not** display arbitrary external HTTPS image URLs directly in an `ImageLabel`; upload the image to Roblox and use its asset ID. `BackgroundImageScaleType` accepts an `Enum.ScaleType` such as `Crop`, `Fit`, or `Stretch`.

## Live PlayerDropdown

The player selector tracks `Players.PlayerAdded` and `Players.PlayerRemoving`, sorts current players, supports a selection limit, and remembers selected UserIds when someone leaves. If the same UserId joins again, the new Player instance is reselected.

```lua
General:CreatePlayerDropdown({
    Name = "Target players",
    MaxPlayers = 3,
    KeepSelection = true,
    Notify = true,
    NotifyJoins = false,
    Callback = function(selectedPlayers)
        for _, player in ipairs(selectedPlayers) do
            print(player.Name, player.UserId)
        end
    end,
    OnPlayerLeave = function(player)
        print("Left:", player.Name)
    end,
    OnPlayerRejoin = function(player)
        print("Returned and reselected:", player.Name)
    end,
})
```

Returned methods: `Get()`, `GetUserIds()`, `SetMaxPlayers(number)`, `Clear()`, and `Refresh()`.

## Loading card

The loading UI is intentionally a centered card, not a full-screen blocker. You can set the icon, title, description, size, and progress while loading.

```lua
local loading = UI:CreateLoadingScreen({
    Title = "My Script",
    Description = "Loading modules...",
    Icon = "rbxassetid://123456789",
})

loading:SetProgress(0.35, "Preparing interface")
loading:SetProgress(0.75, "Almost ready")
loading:SetProgress(1, "Done")
loading:Destroy()
```

## Current components

- Window with draggable top bar, close button, sidebar, scrolling tabs, and toggle key.
- Theme overrides and runtime `SetTheme`.
- Customizable image background with image opacity, color overlay, scale type, and runtime setters.
- Tabs and sections with optional Lucide icons (for example `CreateTab("Main", "house")`). Buttons also accept `Icon = "bell"`.
- Optional mouse unlock with `UnlockMouse = true`; the previous mouse state is restored when the window is hidden or destroyed.
- Button, toggle, slider, text input, dropdown, live player dropdown, keybind, color swatch, label, and paragraph.
- Stacked notifications.
- Compact customizable loading card with progress.
- Cleanup through `UI:Destroy()`.

## Notes / roadmap

This project is being built iteratively. The current color picker is a programmable color swatch (not yet a full HSV editor), and the layout currently uses a single-column section flow. Planned improvements include multi-select generic dropdowns, full HSV color editor, config persistence, search, responsive/mobile layout, full HSV color editor, config persistence, search, responsive/mobile layout, keybind modes, section columns, themes/presets, and accessibility polish.

Use only in experiences where you have permission. This library is a UI framework; callbacks should implement your own game logic.


## Full showcase

A complete client-side example is available at [examples/Showcase.client.lua](examples/Showcase.client.lua). It demonstrates every component currently exposed by the library, including the live PlayerDropdown, loading card, notifications, inputs, theme configuration, and cleanup.

### Run the showcase in Roblox Studio

1. Create a **ModuleScript** named `GalaxyUI` inside `ReplicatedStorage`.
2. Copy the contents of `src/GalaxyUI.lua` into that ModuleScript.
3. Create a **LocalScript** inside `StarterPlayer > StarterPlayerScripts`.
4. Copy `examples/Showcase.client.lua` into the LocalScript.
5. Press Play. Use **RightControl** to hide/show the window.

The showcase uses print/notification callbacks for demonstration; it does not modify other players or implement game-specific actions.

## Current API boundaries

This example covers what exists in the current source; it does not imply that unfinished features are already implemented. In this version, the color picker is a programmable color swatch rather than a full HSV editor, configuration persistence is not implemented, and runtime theme updates do not yet recolor every existing control. These are planned library improvements.
