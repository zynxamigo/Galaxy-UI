--[[
    GALAXY UI - Modular Roblox UI Library
    Version: 1.0.0
    Designed for Roblox Studio LocalScripts / ModuleScripts.
    No executor-only APIs or external dependencies.
]]

local Galaxy = {}
local TabMethods, SectionMethods
Galaxy.__index = Galaxy
Galaxy.Version = "1.1.0"

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

-- Optional Lucide icon pack (same icon data format used by Obsidian).
-- If the remote pack is unavailable, the library continues to work with Roblox asset IDs.
local LucideIcons
pcall(function()
    local source = game:HttpGet("https://raw.githubusercontent.com/deividcomsono/lucide-roblox-direct/refs/heads/main/source.lua")
    local chunk = assert(loadstring(source))
    LucideIcons = chunk()
end)

local function resolveIcon(iconName)
    if iconName == nil then return nil end

    if typeof(iconName) == "number" then
        return {
            Url = "rbxassetid://" .. tostring(iconName),
            ImageRectOffset = Vector2.zero,
            ImageRectSize = Vector2.zero,
        }
    end

    if typeof(iconName) ~= "string" or iconName == "" then return nil end

    if iconName:match("^%d+$") or iconName:match("^rbxassetid://") or iconName:match("^rbxthumb://") then
        local url = iconName:match("^%d+$") and ("rbxassetid://" .. iconName) or iconName
        return {
            Url = url,
            ImageRectOffset = Vector2.zero,
            ImageRectSize = Vector2.zero,
        }
    end

    if LucideIcons and LucideIcons.GetAsset then
        local ok, data = pcall(LucideIcons.GetAsset, iconName)
        if ok then return data end
    end

    return nil
end

local function applyIcon(image, iconName)
    local data = resolveIcon(iconName)
    if not data then
        image.Visible = false
        return false
    end

    image.Image = data.Url or ""
    image.ImageRectOffset = data.ImageRectOffset or Vector2.zero
    image.ImageRectSize = data.ImageRectSize or Vector2.zero
    image.Visible = true
    return true
end

local DEFAULT_THEME = {
    Background = Color3.fromRGB(13, 14, 20),
    Surface = Color3.fromRGB(20, 22, 31),
    SurfaceAlt = Color3.fromRGB(27, 30, 42),
    SurfaceHover = Color3.fromRGB(36, 40, 55),
    Accent = Color3.fromRGB(133, 92, 255),
    Accent2 = Color3.fromRGB(91, 160, 255),
    Text = Color3.fromRGB(245, 246, 255),
    Muted = Color3.fromRGB(151, 157, 177),
    Border = Color3.fromRGB(49, 53, 70),
    Success = Color3.fromRGB(75, 205, 135),
    Warning = Color3.fromRGB(255, 190, 75),
    Danger = Color3.fromRGB(255, 95, 115),
}

local function create(className, props, parent)
    local object = Instance.new(className)
    for key, value in pairs(props or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    return create("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, parent)
end

local function stroke(parent, color, transparency)
    return create("UIStroke", {
        Color = color or DEFAULT_THEME.Border,
        Transparency = transparency or 0,
        Thickness = 1,
    }, parent)
end

local function padding(parent, left, right, top, bottom)
    return create("UIPadding", {
        PaddingLeft = UDim.new(0, left or 10),
        PaddingRight = UDim.new(0, right or 10),
        PaddingTop = UDim.new(0, top or 8),
        PaddingBottom = UDim.new(0, bottom or 8),
    }, parent)
end

local function tween(object, duration, properties)
    local animation = TweenService:Create(object, TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), properties)
    animation:Play()
    return animation
end

local function makeText(parent, text, size, color, font)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Text = text or "",
        TextColor3 = color or DEFAULT_THEME.Text,
        TextSize = size or 14,
        Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
end

local function connectDrag(handle, target, connections)
    local dragging, dragInput, startPosition, startFrame
    local began = handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startPosition = input.Position
            startFrame = target.Position
            local ended
            ended = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if ended then ended:Disconnect() end
                end
            end)
            if connections then table.insert(connections, ended) end
        end
    end)
    local changed = handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    local globalChanged = UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - startPosition
            target.Position = UDim2.new(startFrame.X.Scale, startFrame.X.Offset + delta.X, startFrame.Y.Scale, startFrame.Y.Offset + delta.Y)
        end
    end)
    if connections then
        table.insert(connections, began)
        table.insert(connections, changed)
        table.insert(connections, globalChanged)
    end
end

local function mergeTheme(base, overrides)
    local result = {}
    for key, value in pairs(base) do result[key] = value end
    for key, value in pairs(overrides or {}) do
        if result[key] ~= nil and typeof(value) == "Color3" then result[key] = value end
    end
    return result
end

function Galaxy.new(config)
    config = config or {}
    local self = setmetatable({}, Galaxy)
    self.Theme = mergeTheme(DEFAULT_THEME, config.Theme)
    self.Config = config
    self.Connections = {}
    self.Tabs = {}
    self.Notifications = {}
    self.Destroyed = false
    self.Visible = true

    -- Optional cursor unlock while the window is visible.
    self.UnlockMouse = config.UnlockMouse == true
    self.OriginalMouseBehavior = UserInputService.MouseBehavior
    self.OriginalMouseIconEnabled = UserInputService.MouseIconEnabled

    self._UpdateMouse = function()
        if not self.UnlockMouse then return end

        if self.Visible then
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            UserInputService.MouseIconEnabled = true
        else
            UserInputService.MouseBehavior = self.OriginalMouseBehavior
            UserInputService.MouseIconEnabled = self.OriginalMouseIconEnabled
        end
    end

    local playerGui = LocalPlayer:WaitForChild("PlayerGui")
    local gui = create("ScreenGui", {
        Name = config.Name or "GalaxyUI",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = config.DisplayOrder or 50,
    }, playerGui)
    self.Gui = gui
    self._UpdateMouse()

    local main = create("Frame", {
        Name = "Main",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = config.Size or UDim2.fromOffset(760, 510),
        BackgroundColor3 = self.Theme.Background,
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, gui)
    corner(main, config.CornerRadius or 14)
    stroke(main, self.Theme.Border)
    self.Main = main

    local top = create("Frame", {
        Name = "Topbar",
        Size = UDim2.new(1, 0, 0, 54),
        BackgroundColor3 = self.Theme.Surface,
        BorderSizePixel = 0,
    }, main)
    self.Topbar = top
    top.BackgroundTransparency = config.PanelTransparency or 0.08
    top.ZIndex = 2
    local title = makeText(top, config.Title or "Galaxy UI", 16, self.Theme.Text, Enum.Font.GothamBold)
    title.Position = UDim2.fromOffset(18, 0)
    title.Size = UDim2.new(1, -150, 1, 0)
    local subtitle = makeText(top, config.Subtitle or "A customizable interface", 11, self.Theme.Muted)
    subtitle.Position = UDim2.new(0, 18, 0, 29)
    subtitle.Size = UDim2.new(1, -150, 0, 16)
    local close = create("TextButton", {
        Name = "Close",
        Text = "×",
        TextSize = 25,
        Font = Enum.Font.Gotham,
        TextColor3 = self.Theme.Muted,
        BackgroundColor3 = self.Theme.SurfaceAlt,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(34, 32),
        Position = UDim2.new(1, -46, 0, 11),
        AutoButtonColor = false,
    }, top)
    corner(close, 8)
    close.MouseButton1Click:Connect(function() self:Destroy() end)
    connectDrag(top, main, self.Connections)

    local sidebarWidth = config.IconSidebar and (config.IconSidebarWidth or 58) or (config.SidebarWidth or 174)
    local sidebar = create("Frame", {
        Name = "Sidebar", Position = UDim2.fromOffset(0, 54),
        Size = UDim2.new(0, sidebarWidth, 1, -54),
        BackgroundColor3 = self.Theme.Surface, BackgroundTransparency = config.PanelTransparency or 0.08,
        BorderSizePixel = 0, ZIndex = 2,
    }, main)
    self.Sidebar = sidebar
    local tabList = create("ScrollingFrame", {
        Name = "TabList",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 8),
        Size = UDim2.new(1, 0, 1, -16),
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = self.Theme.Accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, sidebar)
    padding(tabList, 9, 9, 4, 4)
    create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, tabList)
    self.TabList = tabList

    local content = create("Frame", {
        Name = "Content",
        Position = UDim2.new(0, sidebarWidth, 0, 54),
        Size = UDim2.new(1, -sidebarWidth, 1, -54),
        BackgroundColor3 = self.Theme.Background,
        BackgroundTransparency = config.BackgroundImage and 1 or (config.PanelTransparency or 0.08),
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, main)
    self.Content = content

    -- Optional content background image. Roblox ImageLabels require an asset
    -- content ID (for example rbxassetid://123); arbitrary HTTPS image URLs
    -- are not directly supported by the Roblox image renderer.
    local backgroundImage = create("ImageLabel", {
        Name = "CustomBackground",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0, 0),
        Image = "",
        ImageTransparency = math.clamp(tonumber(config.BackgroundImageTransparency) or 0, 0, 1),
        ScaleType = config.BackgroundImageScaleType or Enum.ScaleType.Crop,
        ZIndex = 0,
        Visible = config.BackgroundImage ~= nil and config.BackgroundImage ~= "",
    }, main)
    backgroundImage.Size = UDim2.fromScale(1, 1)
    if config.BackgroundImage then
        local imageValue = tostring(config.BackgroundImage)
        if imageValue:match("^%d+$") then
            imageValue = "rbxassetid://" .. imageValue
        elseif imageValue:match("^https?://") then
            warn("[Galaxy UI] BackgroundImage recebeu uma URL HTTPS. O Roblox não exibe URLs externas diretamente em ImageLabel; envie a imagem para o Roblox e use o ID do asset.")
        end
        backgroundImage.Image = imageValue
    end
    self.BackgroundImage = backgroundImage

    local backgroundOverlay = create("Frame", {
        Name = "BackgroundOverlay",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = config.BackgroundOverlayColor or self.Theme.Background,
        BackgroundTransparency = math.clamp(tonumber(config.BackgroundOverlayTransparency) or 1, 0, 1),
        BorderSizePixel = 0,
        ZIndex = 1,
    }, main)
    backgroundOverlay.Size = UDim2.fromScale(1, 1)
    backgroundOverlay.ZIndex = 1
    top.ZIndex = 2
    sidebar.ZIndex = 2
    content.ZIndex = 2
    self.IconSidebar = config.IconSidebar == true
    self.BackgroundOverlay = backgroundOverlay

    local notificationHost = create("Frame", {
        Name = "Notifications",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -18, 0, 18),
        Size = UDim2.fromOffset(300, 400),
        BackgroundTransparency = 1,
    }, gui)
    create("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }, notificationHost)
    self.NotificationHost = notificationHost

    if config.ToggleKey then
        table.insert(self.Connections, UserInputService.InputBegan:Connect(function(input, processed)
            if not processed and input.KeyCode == config.ToggleKey then self:SetVisible(not self.Visible) end
        end))
    end
    return self
end

function Galaxy:SetVisible(value)
    self.Visible = value == true
    if self.Main then self.Main.Visible = self.Visible end
    if self._UpdateMouse then self._UpdateMouse() end
end

function Galaxy:GetIcon(name)
    return resolveIcon(name)
end

-- Change the content area's background at runtime.
-- image accepts a Roblox asset ID/content ID. HTTPS URLs are warned about
-- because Roblox does not render arbitrary remote image URLs in ImageLabel.
function Galaxy:SetBackground(image, imageTransparency, overlayColor, overlayTransparency)
    if not self.BackgroundImage or not self.Content then return false end

    if image == nil or image == "" then
        self.BackgroundImage.Image = ""
        self.BackgroundImage.Visible = false
        self.Main.BackgroundTransparency = 0
        self.BackgroundOverlay.BackgroundTransparency = 1
    else
        local imageValue = tostring(image)
        if imageValue:match("^%d+$") then
            imageValue = "rbxassetid://" .. imageValue
        elseif imageValue:match("^https?://") then
            warn("[Galaxy UI] URLs HTTPS externas não são suportadas diretamente por ImageLabel. Use o ID de um asset enviado ao Roblox.")
        end
        self.BackgroundImage.Image = imageValue
        self.BackgroundImage.Visible = true
        self.Main.BackgroundTransparency = 1
    end

    if imageTransparency ~= nil then
        self.BackgroundImage.ImageTransparency = math.clamp(tonumber(imageTransparency) or 0, 0, 1)
    end
    if overlayColor and typeof(overlayColor) == "Color3" then
        self.BackgroundOverlay.BackgroundColor3 = overlayColor
    end
    if overlayTransparency ~= nil then
        self.BackgroundOverlay.BackgroundTransparency = math.clamp(tonumber(overlayTransparency) or 1, 0, 1)
    end
    return true
end

function Galaxy:SetBackgroundTransparency(value)
    if not self.BackgroundImage then return false end
    self.BackgroundImage.ImageTransparency = math.clamp(tonumber(value) or 0, 0, 1)
    return true
end

function Galaxy:SetBackgroundOverlay(color, transparency)
    if not self.BackgroundOverlay then return false end
    if typeof(color) == "Color3" then
        self.BackgroundOverlay.BackgroundColor3 = color
    end
    if transparency ~= nil then
        self.BackgroundOverlay.BackgroundTransparency = math.clamp(tonumber(transparency) or 1, 0, 1)
    end
    return true
end

function Galaxy:SetTheme(theme)
    self.Theme = mergeTheme(self.Theme, theme)
    local t = self.Theme
    self.Main.BackgroundColor3 = t.Background
    self.Topbar.BackgroundColor3 = t.Surface
    self.Sidebar.BackgroundColor3 = t.Surface
    self.Content.BackgroundColor3 = t.Background
    for _, tab in ipairs(self.Tabs) do
        tab.Button.TextColor3 = tab == self.SelectedTab and t.Text or t.Muted
        if tab.IconImage then
            tab.IconImage.ImageColor3 = tab == self.SelectedTab and t.Text or t.Muted
        end
        for _, section in ipairs(tab.Sections) do
            section.Frame.BackgroundColor3 = t.Surface
        end
    end
end

function Galaxy:Notify(options)
    options = options or {}
    local card = create("Frame", {
        BackgroundColor3 = self.Theme.Surface,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(290, 76),
        BackgroundTransparency = 0.04,
    }, self.NotificationHost)
    corner(card, 10)
    stroke(card, self.Theme.Border)
    local bar = create("Frame", {
        BackgroundColor3 = options.Color or self.Theme.Accent,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 3, 1, -18),
        Position = UDim2.fromOffset(0, 9),
    }, card)
    corner(bar, 3)
    local heading = makeText(card, options.Title or "Galaxy UI", 13, self.Theme.Text, Enum.Font.GothamBold)
    heading.Position = UDim2.fromOffset(14, 10)
    heading.Size = UDim2.new(1, -24, 0, 20)
    local body = makeText(card, options.Content or options.Description or "", 11, self.Theme.Muted)
    body.Position = UDim2.fromOffset(14, 32)
    body.Size = UDim2.new(1, -24, 0, 32)
    body.TextWrapped = true
    table.insert(self.Notifications, card)
    task.delay(options.Duration or 4, function()
        if card.Parent then
            tween(card, 0.2, { BackgroundTransparency = 1, Position = card.Position + UDim2.fromOffset(20, 0) })
            task.wait(0.22)
            card:Destroy()
        end
    end)
    return card
end

function Galaxy:CreateTab(name, icon)
    local tab = setmetatable({ Name = name, Sections = {}, Icon = icon }, TabMethods)
    local button = create("TextButton", {
        Name = name .. "Tab",
        Text = self.IconSidebar and "" or name,
        TextSize = 12,
        Font = Enum.Font.GothamSemibold,
        TextColor3 = self.Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundColor3 = self.Theme.Surface,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, self.IconSidebar and 42 or 38),
        AutoButtonColor = false,
    }, self.TabList)
    padding(button, self.IconSidebar and 0 or 10, self.IconSidebar and 0 or 8, 0, 0)
    corner(button, 8)
    if icon then
        local image = create("ImageLabel", {
            Name = "TabIcon",
            BackgroundTransparency = 1,
            ImageColor3 = self.Theme.Muted,
            ScaleType = Enum.ScaleType.Fit,
            Size = UDim2.fromOffset(self.IconSidebar and 20 or 16, self.IconSidebar and 20 or 16),
            Position = self.IconSidebar and UDim2.new(0.5, -10, 0.5, -10) or UDim2.new(0, 10, 0.5, -8),
        }, button)
        applyIcon(image, icon)
        if self.IconSidebar then
            local tip = create("TextLabel", {
                Name="TabTooltip", Text=name, Visible=false, ZIndex=50,
                BackgroundColor3=self.Theme.SurfaceAlt, TextColor3=self.Theme.Text,
                Font=Enum.Font.GothamSemibold, TextSize=11,
                AutomaticSize=Enum.AutomaticSize.X, Size=UDim2.fromOffset(0,28),
                Position=UDim2.new(1,8,0.5,-14),
            }, button)
            padding(tip,10,10,0,0); corner(tip,6); stroke(tip,self.Theme.Border)
            button.MouseEnter:Connect(function() tip.Visible=true; tween(button,0.12,{BackgroundTransparency=0.7}) end)
            button.MouseLeave:Connect(function() tip.Visible=false; if self.SelectedTab~=tab then tween(button,0.12,{BackgroundTransparency=1}) end end)
            tab.Tooltip=tip
        else
            button.TextXAlignment = Enum.TextXAlignment.Left
            button.Text = "      " .. name
        end
        tab.IconImage = image
    end
    tab.Button = button
    local page = create("ScrollingFrame", {
        Name = name .. "Page",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = self.Theme.Accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
    }, self.Content)
    padding(page, 16, 16, 16, 16)
    create("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, page)
    tab.Page = page
    function tab:CreateBlock(blockName, side)
        if not self._BlockColumns then
            local columns = create("Frame", {
                Name = "BlockColumns", BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            }, self.Page)
            local left = create("Frame", {
                Name = "LeftBlocks", BackgroundTransparency = 1,
                Size = UDim2.new(0.49, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            }, columns)
            local right = create("Frame", {
                Name = "RightBlocks", BackgroundTransparency = 1,
                Position = UDim2.new(0.51, 0, 0, 0),
                Size = UDim2.new(0.49, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            }, columns)
            create("UIListLayout", {Padding=UDim.new(0,12),SortOrder=Enum.SortOrder.LayoutOrder}, left)
            create("UIListLayout", {Padding=UDim.new(0,12),SortOrder=Enum.SortOrder.LayoutOrder}, right)
            self._BlockColumns = {Left=left,Right=right}
        end
        local block = self:CreateSection(blockName)
        local sideName = (tostring(side or "Left"):lower() == "right") and "Right" or "Left"
        block.Side = sideName
        block.Frame.Parent = self._BlockColumns[sideName]
        block.Frame.Size = UDim2.new(1, 0, 0, 40)
        return block
    end
    function tab:CreateTabbox(boxName)
        return self:CreateSection(boxName)
    end
    function tab:Select()
        for _, other in ipairs(self.Library.Tabs) do
            other.Page.Visible = false
            tween(other.Button, 0.15, { BackgroundTransparency = 1, TextColor3 = self.Library.Theme.Muted })
            if other.IconImage then other.IconImage.ImageColor3 = self.Library.Theme.Muted end
        end
        page.Visible = true
        page.Position = UDim2.fromOffset(0, 8)
        tween(page, 0.2, {Position = UDim2.fromOffset(0, 0)})
        tween(button, 0.18, { BackgroundColor3 = self.Library.Theme.Accent, BackgroundTransparency = self.Library.IconSidebar and 0.68 or 0.82, TextColor3 = self.Library.Theme.Text })
        if self.IconImage then self.IconImage.ImageColor3 = self.Library.Theme.Text end
        self.Library.SelectedTab = self
    end
    tab.Library = self
    button.MouseButton1Click:Connect(function() tab:Select() end)
    table.insert(self.Tabs, tab)
    if #self.Tabs == 1 then tab:Select() end
    return tab
end

function Galaxy:CreateLoadingScreen(options)
    options = options or {}
    local overlay = create("Frame", {
        Name = "LoadingCard",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = options.Size or UDim2.fromOffset(360, 150),
        BackgroundColor3 = self.Theme.Surface,
        BorderSizePixel = 0,
        ZIndex = 30,
    }, self.Gui)
    corner(overlay, 14)
    stroke(overlay, self.Theme.Border)
    local icon = create("ImageLabel", {
        BackgroundTransparency = 1,
        Image = options.Icon or "",
        Size = UDim2.fromOffset(42, 42),
        Position = UDim2.fromOffset(18, 18),
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 31,
    }, overlay)
    local heading = makeText(overlay, options.Title or "Loading...", 15, self.Theme.Text, Enum.Font.GothamBold)
    heading.Position = UDim2.fromOffset(options.Icon and 72 or 20, 20)
    heading.Size = UDim2.new(1, -90, 0, 24)
    heading.ZIndex = 31
    local detail = makeText(overlay, options.Description or "Preparing interface", 11, self.Theme.Muted)
    detail.Position = UDim2.fromOffset(options.Icon and 72 or 20, 47)
    detail.Size = UDim2.new(1, -90, 0, 22)
    detail.ZIndex = 31
    local track = create("Frame", {
        BackgroundColor3 = self.Theme.Background,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 20, 1, -35),
        Size = UDim2.new(1, -40, 0, 7),
        ZIndex = 31,
    }, overlay)
    corner(track, 5)
    local fill = create("Frame", {
        BackgroundColor3 = self.Theme.Accent,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(0, 1),
        ZIndex = 32,
    }, track)
    corner(fill, 5)
    local api = {}
    function api:SetProgress(value, message)
        tween(fill, 0.2, { Size = UDim2.fromScale(math.clamp(value, 0, 1), 1) })
        if message then detail.Text = message end
    end
    function api:SetIcon(asset) icon.Image = asset end
    function api:SetTitle(value) heading.Text = value end
    function api:Destroy()
        if overlay.Parent then
            tween(overlay, 0.2, { BackgroundTransparency = 1, Size = overlay.Size - UDim2.fromOffset(16, 16) })
            task.wait(0.22)
            overlay:Destroy()
        end
    end
    return api
end

TabMethods = {}
TabMethods.__index = TabMethods

function TabMethods:CreateSection(name)
    local section = { Name = name, Tab = self }
    local frame = create("Frame", {
        Name = name .. "Section",
        BackgroundColor3 = self.Library.Theme.Surface,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 40),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, self.Page)
    corner(frame, 10)
    stroke(frame, self.Library.Theme.Border)
    padding(frame, 12, 12, 10, 12)
    local heading = makeText(frame, name, 13, self.Library.Theme.Text, Enum.Font.GothamBold)
    heading.Size = UDim2.new(1, 0, 0, 22)
    local holder = create("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 28),
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, frame)
    create("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
    section.Frame = frame
    section.Holder = holder
    section.Library = self.Library
    table.insert(self.Sections, section)
    setmetatable(section, { __index = SectionMethods })
    return section
end

local function newControl(section, height)
    local frame = create("Frame", {
        BackgroundColor3 = section.Library.Theme.SurfaceAlt,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, height or 36),
    }, section.Holder)
    corner(frame, 7)
    return frame
end

SectionMethods = {}
SectionMethods.__index = SectionMethods

function SectionMethods:CreateLabel(text)
    local frame = newControl(self, 30)
    frame.BackgroundTransparency = 1
    local label = makeText(frame, text, 12, self.Library.Theme.Muted)
    label.Size = UDim2.fromScale(1, 1)
    return { Set = function(_, value) label.Text = value end }
end

function SectionMethods:CreateParagraph(options)
    options = options or {}
    local frame = newControl(self, 64)
    local title = makeText(frame, options.Title or "Information", 12, self.Library.Theme.Text, Enum.Font.GothamBold)
    title.Position = UDim2.fromOffset(10, 5)
    title.Size = UDim2.new(1, -20, 0, 18)
    local body = makeText(frame, options.Content or "", 11, self.Library.Theme.Muted)
    body.Position = UDim2.fromOffset(10, 25)
    body.Size = UDim2.new(1, -20, 0, 32)
    body.TextWrapped = true
    return { Set = function(_, value) body.Text = value end }
end

function SectionMethods:CreateButton(options)
    options = options or {}
    local frame = newControl(self, 36)
    local button = create("TextButton", {
        BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
        Text = options.Name or "Button", TextColor3 = self.Library.Theme.Text,
        Font = Enum.Font.GothamSemibold, TextSize = 12, AutoButtonColor = false,
    }, frame)
    if options.Icon then
        local iconImage = create("ImageLabel", {
            Name = "ButtonIcon",
            BackgroundTransparency = 1,
            ImageColor3 = self.Library.Theme.Accent2,
            ScaleType = Enum.ScaleType.Fit,
            Size = UDim2.fromOffset(15, 15),
            Position = UDim2.new(0, 10, 0.5, -7),
        }, button)
        applyIcon(iconImage, options.Icon)
        button.TextXAlignment = Enum.TextXAlignment.Left
        button.Text = "      " .. (options.Name or "Button")
    end
    button.MouseEnter:Connect(function() tween(frame, 0.12, { BackgroundColor3 = self.Library.Theme.SurfaceHover }) end)
    button.MouseLeave:Connect(function() tween(frame, 0.12, { BackgroundColor3 = self.Library.Theme.SurfaceAlt }) end)
    button.MouseButton1Click:Connect(function()
        if options.Callback then task.spawn(options.Callback) end
    end)
    return { SetText = function(_, value) button.Text = value end, Button = button }
end

function SectionMethods:CreateToggle(options)
    options = options or {}
    local value = options.Default == true
    local frame = newControl(self, 38)
    local label = makeText(frame, options.Name or "Toggle", 12, self.Library.Theme.Text)
    label.Position = UDim2.fromOffset(10, 0)
    label.Size = UDim2.new(1, -65, 1, 0)
    local switch = create("TextButton", {
        Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        BackgroundColor3 = value and self.Library.Theme.Accent or self.Library.Theme.Border,
        Size = UDim2.fromOffset(38, 20), Position = UDim2.new(1, -48, 0.5, -10),
    }, frame)
    corner(switch, 10)
    local knob = create("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
        Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, value and 21 or 3, 0.5, -7),
    }, switch)
    corner(knob, 8)
    local api = {}
    function api:Set(nextValue, silent)
        value = nextValue == true
        tween(switch, 0.15, { BackgroundColor3 = value and self.Library.Theme.Accent or self.Library.Theme.Border })
        tween(knob, 0.15, { Position = UDim2.new(0, value and 21 or 3, 0.5, -7) })
        if not silent and options.Callback then options.Callback(value) end
    end
    api.Library = self.Library
    function api:Get() return value end
    switch.MouseButton1Click:Connect(function() api:Set(not value) end)
    if options.Callback then task.defer(options.Callback, value) end
    return api
end

function SectionMethods:CreateSlider(options)
    options = options or {}
    local min = options.Min or 0
    local max = options.Max or 100
    assert(max >= min, "Slider Max must be greater than or equal to Min")
    local value = math.clamp(options.Default or min, min, max)
    local range = max - min
    local step = math.max(tonumber(options.Step) or 1, 0.000001)
    local frame = newControl(self, 54)
    local label = makeText(frame, options.Name or "Slider", 11, self.Library.Theme.Text)
    label.Position = UDim2.fromOffset(10, 3)
    label.Size = UDim2.new(1, -70, 0, 18)
    local valueLabel = makeText(frame, tostring(value), 11, self.Library.Theme.Muted)
    valueLabel.TextXAlignment = Enum.TextXAlignment.Right
    valueLabel.Position = UDim2.new(1, -58, 0, 3)
    valueLabel.Size = UDim2.fromOffset(48, 18)
    local track = create("TextButton", {
        Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        BackgroundColor3 = self.Library.Theme.Border,
        Position = UDim2.fromOffset(10, 31), Size = UDim2.new(1, -20, 0, 7),
    }, frame)
    corner(track, 5)
    local initialAlpha = range == 0 and 0 or (value - min) / range
    local fill = create("Frame", { BackgroundColor3 = self.Library.Theme.Accent, BorderSizePixel = 0, Size = UDim2.fromScale(initialAlpha, 1) }, track)
    corner(fill, 5)
    local dragging = false
    local function setFromX(x)
        if range == 0 or track.AbsoluteSize.X <= 0 then
            value = min
        else
            local alpha = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
            local nextValue = min + range * alpha
            value = math.clamp(min + math.floor((nextValue - min) / step + 0.5) * step, min, max)
        end
        local currentAlpha = range == 0 and 0 or (value - min) / range
        valueLabel.Text = tostring(value)
        tween(fill, 0.08, { Size = UDim2.fromScale(currentAlpha, 1) })
        if options.Callback then options.Callback(value) end
    end
    track.MouseButton1Down:Connect(function(x) dragging = true; setFromX(x) end)
    table.insert(self.Library.Connections, UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then setFromX(input.Position.X) end
    end))
    table.insert(self.Library.Connections, UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end))
    return {
        Get = function() return value end,
        Set = function(_, v, silent)
            value = math.clamp(tonumber(v) or min, min, max)
            if range > 0 then
                value = math.clamp(min + math.floor((value - min) / step + 0.5) * step, min, max)
            end
            local alpha = range == 0 and 0 or (value - min) / range
            valueLabel.Text = tostring(value)
            fill.Size = UDim2.fromScale(alpha, 1)
            if not silent and options.Callback then options.Callback(value) end
        end,
    }
end

function SectionMethods:CreateInput(options)
    options = options or {}
    local frame = newControl(self, 38)
    local box = create("TextBox", {
        BackgroundTransparency = 1, ClearTextOnFocus = false,
        Text = options.Default or "", PlaceholderText = options.Placeholder or options.Name or "Type here...",
        TextColor3 = self.Library.Theme.Text, PlaceholderColor3 = self.Library.Theme.Muted,
        Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0),
    }, frame)
    box.FocusLost:Connect(function(enterPressed)
        if options.Callback then options.Callback(box.Text, enterPressed) end
    end)
    return { Get = function() return box.Text end, Set = function(_, v) box.Text = tostring(v) end, TextBox = box }
end

function SectionMethods:CreateDropdown(options)
    options = options or {}
    local values = options.Options or {}
    local selected = options.Default
    local expanded = false
    local frame = newControl(self, 38)
    frame.ClipsDescendants = true
    local button = create("TextButton", {
        BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), AutoButtonColor = false,
    }, frame)
    local label = makeText(button, options.Name or "Dropdown", 11, self.Library.Theme.Text)
    label.Position = UDim2.fromOffset(10, 0)
    label.Size = UDim2.new(0.5, -10, 0, 36)
    local chosen = makeText(button, tostring(selected or "Select"), 11, self.Library.Theme.Muted)
    chosen.TextXAlignment = Enum.TextXAlignment.Right
    chosen.Position = UDim2.new(0.5, 0, 0, 0)
    chosen.Size = UDim2.new(0.5, -25, 0, 36)
    local list = create("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 38), Size = UDim2.new(1, -16, 0, 0) }, frame)
    create("UIListLayout", { Padding = UDim.new(0, 3) }, list)
    local function rebuild()
        for _, child in ipairs(list:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
        for _, item in ipairs(values) do
            local option = create("TextButton", {
                Text = tostring(item), TextSize = 11, Font = Enum.Font.Gotham,
                TextColor3 = self.Library.Theme.Text, BackgroundColor3 = self.Library.Theme.SurfaceHover,
                BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 27),
            }, list)
            corner(option, 6)
            option.MouseButton1Click:Connect(function()
                selected = item; chosen.Text = tostring(item)
                expanded = false; frame.Size = UDim2.new(1, 0, 0, 38)
                if options.Callback then options.Callback(item) end
            end)
        end
        list.Size = UDim2.new(1, -16, 0, #values * 30)
    end
    rebuild()
    button.MouseButton1Click:Connect(function()
        expanded = not expanded
        frame.Size = UDim2.new(1, 0, 0, expanded and (42 + #values * 30) or 38)
    end)
    return {
        Get = function() return selected end,
        Set = function(_, v) selected = v; chosen.Text = tostring(v); if options.Callback then options.Callback(v) end end,
        Refresh = function(_, newValues) values = newValues or {}; rebuild() end,
    }
end

function SectionMethods:CreatePlayerDropdown(options)
    options = options or {}
    local selected, selectedSet, departed = {}, {}, {}
    local expanded, maxPlayers = false, options.MaxPlayers or math.huge
    local rowHeight = options.RowHeight or 42
    local frame = newControl(self, 44)
    frame.ClipsDescendants = true
    local header = create("TextButton", {BackgroundColor3=self.Library.Theme.SurfaceHover, BackgroundTransparency=0.12, Text="", Size=UDim2.new(1,0,0,42), AutoButtonColor=false}, frame)
    corner(header,7)
    local title = makeText(header, options.Name or "Players", 12, self.Library.Theme.Text)
    title.Position=UDim2.fromOffset(11,0); title.Size=UDim2.new(0.5,-10,1,0)
    local summary=makeText(header,"0 selected   ▾",11,self.Library.Theme.Accent2)
    summary.TextXAlignment=Enum.TextXAlignment.Right; summary.Position=UDim2.new(0.5,0,0,0); summary.Size=UDim2.new(0.5,-12,1,0)
    local list=create("ScrollingFrame",{BackgroundTransparency=1,BorderSizePixel=0,Position=UDim2.fromOffset(7,48),Size=UDim2.new(1,-14,0,0),ScrollBarThickness=4,ScrollBarImageColor3=self.Library.Theme.Accent,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y},frame)
    create("UIListLayout",{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.Name},list)
    local api={}
    local function notify(action, display)
        if options.Notify == false then return end
        self.Library:Notify({Title=options.Name or "Players",Content=display.." "..action,Color=action=="left" and self.Library.Theme.Danger or self.Library.Theme.Success,Duration=3})
    end
    local function thumb(id)
        local ok,url=pcall(function() return Players:GetUserThumbnailAsync(id,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size48x48) end)
        return ok and url or ""
    end
    local function render()
        for _,v in ipairs(list:GetChildren()) do if v:IsA("Frame") then v:Destroy() end end
        local records={}
        for _,p in ipairs(Players:GetPlayers()) do table.insert(records,{UserId=p.UserId,Name=p.Name,DisplayName=p.DisplayName,Player=p,Online=true}) end
        for id,r in pairs(departed) do if selectedSet[id] then table.insert(records,r) end end
        table.sort(records,function(x,y) return x.Name:lower()<y.Name:lower() end)
        for _,r in ipairs(records) do
            local online=r.Online
            local chosen=selectedSet[r.UserId]==true
            local row=create("Frame",{BackgroundColor3=online and (chosen and self.Library.Theme.Accent or self.Library.Theme.SurfaceAlt) or self.Library.Theme.Danger,BackgroundTransparency=online and (chosen and 0.78 or 0) or 0.78,BorderSizePixel=0,Size=UDim2.new(1,-3,0,rowHeight)},list)
            corner(row,7)
            local avatar=create("ImageLabel",{Name="Avatar",BackgroundColor3=self.Library.Theme.SurfaceHover,Image=thumb(r.UserId),Size=UDim2.fromOffset(30,30),Position=UDim2.fromOffset(6,6),ScaleType=Enum.ScaleType.Crop},row)
            corner(avatar,15)
            local dot=create("Frame",{BackgroundColor3=online and self.Library.Theme.Success or self.Library.Theme.Danger,BorderSizePixel=0,Size=UDim2.fromOffset(8,8),Position=UDim2.fromOffset(29,28),ZIndex=3},row); corner(dot,5)
            local name=makeText(row,r.DisplayName.."  @"..r.Name,10,online and self.Library.Theme.Text or self.Library.Theme.Danger)
            name.Position=UDim2.fromOffset(44,0); name.Size=UDim2.new(1,-112,1,0)
            if not online then
                local offline=makeText(row,"OFFLINE",8,self.Library.Theme.Danger,Enum.Font.GothamBold)
                offline.TextXAlignment=Enum.TextXAlignment.Right; offline.Position=UDim2.new(1,-68,0,0); offline.Size=UDim2.fromOffset(62,rowHeight)
            else
                local choose=create("TextButton",{Name="SelectPlayer",Text=chosen and "SELECTED ✓" or "SELECT",TextSize=9,Font=Enum.Font.GothamBold,TextColor3=Color3.new(1,1,1),BackgroundColor3=chosen and self.Library.Theme.Success or self.Library.Theme.Accent,BorderSizePixel=0,AutoButtonColor=false,Size=UDim2.fromOffset(76,27),Position=UDim2.new(1,-82,0.5,-13)},row)
                corner(choose,6)
                choose.MouseEnter:Connect(function() tween(choose,0.12,{BackgroundColor3=self.Library.Theme.Accent2,Size=UDim2.fromOffset(80,29)}) end)
                choose.MouseLeave:Connect(function() tween(choose,0.12,{BackgroundColor3=chosen and self.Library.Theme.Success or self.Library.Theme.Accent,Size=UDim2.fromOffset(76,27)}) end)
                choose.MouseButton1Click:Connect(function()
                    if selectedSet[r.UserId] then
                        selectedSet[r.UserId]=nil; departed[r.UserId]=nil
                        for i,p in ipairs(selected) do if p.UserId==r.UserId then table.remove(selected,i); break end end
                    else
                        if #selected>=maxPlayers then self.Library:Notify({Title="Limite atingido",Content="Máximo: "..tostring(maxPlayers),Color=self.Library.Theme.Warning}); return end
                        selectedSet[r.UserId]=true; table.insert(selected,r.Player)
                    end
                    render(); if options.Callback then options.Callback(api:Get()) end
                end)
            end
        end
        summary.Text=tostring(#selected).." selected   "..(expanded and "▴" or "▾")
    end
    function api:Get()
        local out={}; for _,p in ipairs(selected) do if p and p.Parent==Players then table.insert(out,p) end end; return out
    end
    function api:GetUserIds()
        local out={}; for id in pairs(selectedSet) do table.insert(out,id) end; table.sort(out); return out
    end
    function api:Clear() table.clear(selected); table.clear(selectedSet); table.clear(departed); render(); if options.Callback then options.Callback({}) end end
    function api:Refresh() render() end
    function api:SetMaxPlayers(n) maxPlayers=math.max(0,tonumber(n) or math.huge); while #selected>maxPlayers do local p=table.remove(selected); selectedSet[p.UserId]=nil; departed[p.UserId]=nil end; render() end
    header.MouseButton1Click:Connect(function()
        expanded=not expanded
        local h=expanded and math.min(#Players:GetPlayers()*(rowHeight+5)+8,options.MaxHeight or 220) or 0
        tween(frame,0.2,{Size=UDim2.new(1,0,0,44+h)}); tween(list,0.2,{Size=UDim2.new(1,-14,0,h)})
        summary.Text=tostring(#selected).." selected   "..(expanded and "▴" or "▾")
    end)
    table.insert(self.Library.Connections,Players.PlayerAdded:Connect(function(p)
        if selectedSet[p.UserId] then
            local wasAway=departed[p.UserId]~=nil; departed[p.UserId]=nil; table.insert(selected,p)
            if wasAway then notify("rejoined",p.DisplayName); if options.OnPlayerRejoin then options.OnPlayerRejoin(p) end
            elseif options.NotifyJoins then notify("joined",p.DisplayName) end
        elseif options.NotifyJoins then notify("joined",p.DisplayName) end
        render()
    end))
    table.insert(self.Library.Connections,Players.PlayerRemoving:Connect(function(p)
        if selectedSet[p.UserId] then
            departed[p.UserId]={UserId=p.UserId,Name=p.Name,DisplayName=p.DisplayName,Player=p,Online=false}
            for i,v in ipairs(selected) do if v.UserId==p.UserId then table.remove(selected,i); break end end
            notify("left",p.DisplayName); if options.OnPlayerLeave then options.OnPlayerLeave(p) end
            render(); if options.Callback then options.Callback(api:Get()) end
        elseif options.Notify and options.NotifyJoins then notify("left",p.DisplayName) end
    end))
    render()
    return api
end
function SectionMethods:CreateKeybind(options)
    options = options or {}
    local key = options.Default or Enum.KeyCode.RightShift
    local listening = false
    local frame = newControl(self, 38)
    local label = makeText(frame, options.Name or "Keybind", 12, self.Library.Theme.Text)
    label.Position = UDim2.fromOffset(10, 0); label.Size = UDim2.new(1, -100, 1, 0)
    local button = create("TextButton", {
        Text = key.Name, TextSize = 11, Font = Enum.Font.GothamSemibold,
        TextColor3 = self.Library.Theme.Text, BackgroundColor3 = self.Library.Theme.SurfaceHover,
        BorderSizePixel = 0, Size = UDim2.fromOffset(76, 26), Position = UDim2.new(1, -86, 0.5, -13),
    }, frame)
    corner(button, 6)
    button.MouseButton1Click:Connect(function() listening = true; button.Text = "..." end)
    table.insert(self.Library.Connections, UserInputService.InputBegan:Connect(function(input, processed)
        if listening and input.UserInputType == Enum.UserInputType.Keyboard then
            key = input.KeyCode; listening = false; button.Text = key.Name
            if options.Changed then options.Changed(key) end
        elseif not processed and not listening and input.KeyCode == key then
            if options.Callback then options.Callback(key) end
        end
    end))
    return { Get = function() return key end, Set = function(_, value) key = value; button.Text = value.Name end }
end

function SectionMethods:CreateColorPicker(options)
    options = options or {}
    local value = options.Default or self.Library.Theme.Accent
    local frame = newControl(self, 38)
    local label = makeText(frame, options.Name or "Color", 12, self.Library.Theme.Text)
    label.Position = UDim2.fromOffset(10, 0); label.Size = UDim2.new(1, -60, 1, 0)
    local swatch = create("TextButton", {
        Text = "", BackgroundColor3 = value, BorderSizePixel = 0,
        Size = UDim2.fromOffset(34, 22), Position = UDim2.new(1, -44, 0.5, -11),
    }, frame)
    corner(swatch, 6)
    swatch.MouseButton1Click:Connect(function()
        if options.Callback then options.Callback(value) end
    end)
    return {
        Get = function() return value end,
        Set = function(_, color) if typeof(color) == "Color3" then value = color; swatch.BackgroundColor3 = color; if options.Callback then options.Callback(value) end end end,
    }
end

function Galaxy:Destroy()
    if self.Destroyed then return end
    self.Destroyed = true

    -- Restore the cursor state that was active before creating the window.
    if self.UnlockMouse then
        UserInputService.MouseBehavior = self.OriginalMouseBehavior
        UserInputService.MouseIconEnabled = self.OriginalMouseIconEnabled
    end

    for _, connection in ipairs(self.Connections) do pcall(function() connection:Disconnect() end) end
    if self.Gui then self.Gui:Destroy() end
end

-- Expose section methods after definitions are loaded.
setmetatable(Galaxy, { __call = function(_, config) return Galaxy.new(config) end })

return Galaxy
