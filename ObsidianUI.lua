--[[
    Obsidian UI Library  v1.0.0
    Single-file Roblox UI library (Luau).

    Features
        Windows      : draggable, resizable, minimizable, toggle key, mobile toggle button,
                       animated gradient border, drifting particles, global element search
        Tabs         : sidebar tabs with icons, one or two column pages, collapsible sections
        Elements     : Toggle, Slider, Dropdown (single / multi / searchable), Button (confirm mode),
                       Textbox, Keybind (Toggle / Hold / Always / Press), ColorPicker (HSV + alpha + hex),
                       Label, Paragraph, Divider; toggles accept Keybind and ColorPicker add-ons
        Overlays     : notifications (4 types, progress bar, click to dismiss), tooltips,
                       watermark (title / fps / ping), active keybind list
        Themes       : Obsidian, Midnight, Rose, Emerald, Light + live custom colors
        Configs      : JSON save / load / delete / autoload through the executor filesystem
        Lifecycle    : every connection and instance is tracked, Library:Unload() cleans everything,
                       re-executing the script unloads the previous copy first

    Quick start
        local Library = loadstring(readfile("ObsidianUI.lua"))()
        local Window  = Library:CreateWindow({ Title = "Obsidian" })
        local Tab     = Window:AddTab({ Name = "Main", Icon = "Combat" })
        local Section = Tab:AddSection({ Name = "Demo" })
        Section:AddToggle({ Text = "Enabled", Flag = "Enabled", Callback = print })
        Window:BuildSettingsTab()

    Tab icon asset ids in Library.Icons were taken from the source script this library
    was built from. They have not been verified here, replace them if one does not load.
]]

----------------------------------------------------------------------------------------------------
-- Services and environment
----------------------------------------------------------------------------------------------------

local cloneref = cloneref or function(instance)
    return instance
end

local function GetService(name)
    return cloneref(game:GetService(name))
end

local Players = GetService("Players")
local TweenService = GetService("TweenService")
local UserInputService = GetService("UserInputService")
local RunService = GetService("RunService")
local CoreGui = GetService("CoreGui")
local HttpService = GetService("HttpService")
local TextService = GetService("TextService")
local GuiService = GetService("GuiService")
local Stats = GetService("Stats")

local LocalPlayer = Players.LocalPlayer

local Env = (getgenv and getgenv()) or _G

local previous = Env.ObsidianLibrary
if type(previous) == "table" and type(previous.Unload) == "function" then
    pcall(previous.Unload, previous)
end

----------------------------------------------------------------------------------------------------
-- Library table, themes, icons
----------------------------------------------------------------------------------------------------

local Library = {
    Version = "1.0.0",
    Flags = {},
    Options = {},
    Windows = {},
    Keybinds = {},
    Connections = {},
    UnloadCallbacks = {},
    ThemeCallbacks = {},
    IgnoredFlags = {},
    Notifications = {},
    Unloaded = false,
    Visible = true,
    ToggleKey = Enum.KeyCode.RightShift,
    ThemeName = "Obsidian",
    ConfigFolder = "ObsidianUI",
    WatermarkText = "Obsidian",
    Icons = {
        Combat = "rbxassetid://10709818399",
        Visuals = "rbxassetid://95235861336970",
        Player = "rbxassetid://98376828270066",
        Utility = "rbxassetid://74631950400584",
        Settings = "rbxassetid://137945854328407",
        Close = "rbxassetid://5577404210",
    },
    Themes = {
        Obsidian = {
            Base = Color3.fromRGB(10, 10, 12),
            Surface = Color3.fromRGB(16, 16, 20),
            Elevated = Color3.fromRGB(22, 22, 28),
            Stroke = Color3.fromRGB(45, 45, 55),
            Accent = Color3.fromRGB(138, 43, 226),
            AccentDark = Color3.fromRGB(75, 0, 130),
            Text = Color3.fromRGB(245, 245, 250),
            TextMuted = Color3.fromRGB(130, 130, 140),
            Success = Color3.fromRGB(0, 220, 100),
            Warning = Color3.fromRGB(255, 184, 0),
            Danger = Color3.fromRGB(255, 69, 92),
            Info = Color3.fromRGB(0, 170, 255),
        },
        Midnight = {
            Base = Color3.fromRGB(8, 10, 18),
            Surface = Color3.fromRGB(13, 17, 28),
            Elevated = Color3.fromRGB(19, 24, 38),
            Stroke = Color3.fromRGB(38, 48, 72),
            Accent = Color3.fromRGB(64, 128, 255),
            AccentDark = Color3.fromRGB(24, 52, 128),
            Text = Color3.fromRGB(236, 242, 255),
            TextMuted = Color3.fromRGB(120, 134, 160),
            Success = Color3.fromRGB(0, 220, 120),
            Warning = Color3.fromRGB(255, 190, 40),
            Danger = Color3.fromRGB(255, 80, 96),
            Info = Color3.fromRGB(80, 200, 255),
        },
        Rose = {
            Base = Color3.fromRGB(14, 9, 12),
            Surface = Color3.fromRGB(22, 14, 18),
            Elevated = Color3.fromRGB(30, 19, 25),
            Stroke = Color3.fromRGB(62, 40, 50),
            Accent = Color3.fromRGB(255, 64, 129),
            AccentDark = Color3.fromRGB(136, 14, 79),
            Text = Color3.fromRGB(255, 240, 245),
            TextMuted = Color3.fromRGB(160, 125, 138),
            Success = Color3.fromRGB(60, 220, 130),
            Warning = Color3.fromRGB(255, 190, 60),
            Danger = Color3.fromRGB(255, 90, 90),
            Info = Color3.fromRGB(110, 190, 255),
        },
        Emerald = {
            Base = Color3.fromRGB(8, 13, 11),
            Surface = Color3.fromRGB(13, 20, 17),
            Elevated = Color3.fromRGB(19, 28, 24),
            Stroke = Color3.fromRGB(36, 58, 48),
            Accent = Color3.fromRGB(16, 185, 129),
            AccentDark = Color3.fromRGB(4, 95, 70),
            Text = Color3.fromRGB(236, 253, 245),
            TextMuted = Color3.fromRGB(120, 150, 138),
            Success = Color3.fromRGB(52, 211, 153),
            Warning = Color3.fromRGB(251, 191, 36),
            Danger = Color3.fromRGB(248, 113, 113),
            Info = Color3.fromRGB(56, 189, 248),
        },
        Light = {
            Base = Color3.fromRGB(240, 240, 245),
            Surface = Color3.fromRGB(230, 230, 238),
            Elevated = Color3.fromRGB(250, 250, 252),
            Stroke = Color3.fromRGB(200, 200, 212),
            Accent = Color3.fromRGB(124, 58, 237),
            AccentDark = Color3.fromRGB(91, 33, 182),
            Text = Color3.fromRGB(20, 20, 28),
            TextMuted = Color3.fromRGB(100, 100, 115),
            Success = Color3.fromRGB(22, 163, 74),
            Warning = Color3.fromRGB(217, 119, 6),
            Danger = Color3.fromRGB(220, 38, 38),
            Info = Color3.fromRGB(2, 132, 199),
        },
    },
}

local function CopyTable(source)
    local result = {}
    for key, value in pairs(source) do
        result[key] = value
    end
    return result
end

Library.Theme = CopyTable(Library.Themes.Obsidian)

local ThemeRegistry = setmetatable({}, { __mode = "k" })
local ThemeHooks = setmetatable({}, { __mode = "k" })

----------------------------------------------------------------------------------------------------
-- Generic helpers
----------------------------------------------------------------------------------------------------

function Library:_Connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(self.Connections, connection)
    return connection
end

function Library:_Safe(callback, ...)
    if type(callback) ~= "function" then
        return
    end
    local ok, err = pcall(callback, ...)
    if not ok then
        warn("[Obsidian] callback error: " .. tostring(err))
    end
end

local function New(class, props, children)
    local instance = Instance.new(class)
    if instance:IsA("GuiObject") then
        instance.BorderSizePixel = 0
    end
    if instance:IsA("GuiButton") then
        instance.AutoButtonColor = false
    end
    if class == "TextLabel" or class == "TextButton" or class == "TextBox" then
        instance.Font = Enum.Font.GothamMedium
        instance.TextSize = 13
        instance.Text = ""
    end
    if class == "TextLabel" or class == "ImageLabel" or class == "TextButton" or class == "ImageButton" then
        instance.BackgroundTransparency = 1
    end
    local parent
    if props then
        for key, value in pairs(props) do
            if key == "Parent" then
                parent = value
            else
                instance[key] = value
            end
        end
    end
    if children then
        for _, child in ipairs(children) do
            child.Parent = instance
        end
    end
    if parent then
        instance.Parent = parent
    end
    return instance
end

local function Themed(instance, map)
    local entry = ThemeRegistry[instance]
    if not entry then
        entry = {}
        ThemeRegistry[instance] = entry
    end
    for property, key in pairs(map) do
        entry[property] = key
        instance[property] = Library.Theme[key]
    end
    return instance
end

function Library:_Hook(owner, callback)
    local list = ThemeHooks[owner]
    if not list then
        list = {}
        ThemeHooks[owner] = list
    end
    table.insert(list, callback)
    callback()
end

function Library:UpdateTheme()
    for instance, map in pairs(ThemeRegistry) do
        for property, key in pairs(map) do
            pcall(function()
                instance[property] = self.Theme[key]
            end)
        end
    end
    for _, list in pairs(ThemeHooks) do
        for _, callback in ipairs(list) do
            pcall(callback)
        end
    end
    for _, callback in ipairs(self.ThemeCallbacks) do
        self:_Safe(callback, self.Theme)
    end
end

function Library:SetTheme(nameOrTable)
    if type(nameOrTable) == "string" then
        local preset = self.Themes[nameOrTable]
        if not preset then
            return false
        end
        self.ThemeName = nameOrTable
        self.Theme = CopyTable(preset)
    elseif type(nameOrTable) == "table" then
        for key, value in pairs(nameOrTable) do
            if typeof(value) == "Color3" and self.Theme[key] ~= nil then
                self.Theme[key] = value
            end
        end
    else
        return false
    end
    self:UpdateTheme()
    return true
end

function Library:OnThemeChanged(callback)
    table.insert(self.ThemeCallbacks, callback)
end

function Library:OnUnload(callback)
    table.insert(self.UnloadCallbacks, callback)
end

local function Tween(instance, duration, props, style, direction)
    local tween = TweenService:Create(
        instance,
        TweenInfo.new(duration or 0.18, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out),
        props
    )
    tween:Play()
    return tween
end

local function Corner(instance, radius)
    return New("UICorner", { Parent = instance, CornerRadius = UDim.new(0, radius) })
end

local function Stroke(instance, key, thickness, transparency)
    local stroke = New("UIStroke", {
        Parent = instance,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
    Themed(stroke, { Color = key })
    return stroke
end

local function Pad(instance, top, right, bottom, left)
    return New("UIPadding", {
        Parent = instance,
        PaddingTop = UDim.new(0, top or 0),
        PaddingRight = UDim.new(0, right or 0),
        PaddingBottom = UDim.new(0, bottom or 0),
        PaddingLeft = UDim.new(0, left or 0),
    })
end

local function List(instance, padding, direction)
    return New("UIListLayout", {
        Parent = instance,
        Padding = UDim.new(0, padding or 0),
        FillDirection = direction or Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
    })
end

local function Round(value, decimals)
    local multiplier = 10 ^ (decimals or 0)
    return math.floor(value * multiplier + 0.5) / multiplier
end

local function Normalize(opts)
    local result = {}
    if type(opts) == "string" then
        result.Text = opts
    elseif type(opts) == "table" then
        for key, value in pairs(opts) do
            result[key] = value
        end
    end
    if result.Text == nil then
        result.Text = result.Name or result.Title or ""
    end
    return result
end

local function IsPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function IsMove(input)
    return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end

-- Screen-space pointer position. The root gui ignores the top inset, so mouse positions use
-- GetMouseLocation (includes the inset) and touch positions get the inset added back.
local function PointerPosition(input)
    if input and input.UserInputType == Enum.UserInputType.Touch then
        local inset = GuiService:GetGuiInset()
        return Vector2.new(input.Position.X + inset.X, input.Position.Y + inset.Y)
    end
    return UserInputService:GetMouseLocation()
end

local function IsInside(gui, position)
    if not gui or not gui.Parent then
        return false
    end
    local origin, size = gui.AbsolutePosition, gui.AbsoluteSize
    return position.X >= origin.X and position.X <= origin.X + size.X
        and position.Y >= origin.Y and position.Y <= origin.Y + size.Y
end

local function IsVisibleChain(gui)
    local current = gui
    while current and current ~= game do
        if current:IsA("GuiObject") and not current.Visible then
            return false
        end
        if current:IsA("ScreenGui") then
            return current.Enabled
        end
        current = current.Parent
    end
    return current ~= nil
end

local function Viewport()
    local gui = Library.Gui
    if gui and gui.AbsoluteSize.X > 0 then
        return gui.AbsoluteSize
    end
    local camera = workspace.CurrentCamera
    if camera then
        return camera.ViewportSize
    end
    return Vector2.new(1280, 720)
end

local function ToHex(color)
    return string.format(
        "%02x%02x%02x",
        math.floor(color.R * 255 + 0.5),
        math.floor(color.G * 255 + 0.5),
        math.floor(color.B * 255 + 0.5)
    )
end

local function FromHex(text)
    local hex = string.gsub(text, "[#%s]", "")
    if #hex ~= 6 or string.find(hex, "[^%x]") then
        return nil
    end
    local r = tonumber(string.sub(hex, 1, 2), 16)
    local g = tonumber(string.sub(hex, 3, 4), 16)
    local b = tonumber(string.sub(hex, 5, 6), 16)
    return Color3.fromRGB(r, g, b)
end

local function BindDrag(area, apply, onStart, onEnd)
    area.InputBegan:Connect(function(input)
        if not IsPress(input) or Library.Unloaded then
            return
        end
        if onStart then
            onStart()
        end
        apply(PointerPosition(input))
        local moveConnection, endConnection
        moveConnection = UserInputService.InputChanged:Connect(function(change)
            if IsMove(change) then
                apply(PointerPosition(change))
            end
        end)
        endConnection = UserInputService.InputEnded:Connect(function(finished)
            if IsPress(finished) then
                moveConnection:Disconnect()
                endConnection:Disconnect()
                if onEnd then
                    onEnd()
                end
            end
        end)
    end)
end

local function MakeDraggable(frame, handle, options)
    options = options or {}
    handle.InputBegan:Connect(function(input)
        if not IsPress(input) or Library.Unloaded then
            return
        end
        if options.CanDrag and not options.CanDrag() then
            return
        end
        local startPointer = PointerPosition(input)
        local startPosition = frame.AbsolutePosition
        local moveConnection, endConnection
        moveConnection = UserInputService.InputChanged:Connect(function(change)
            if not IsMove(change) then
                return
            end
            local delta = PointerPosition(change) - startPointer
            if options.OnMove then
                options.OnMove(delta)
            end
            local viewport = Viewport()
            local size = frame.AbsoluteSize
            local x = math.clamp(startPosition.X + delta.X, 80 - size.X, viewport.X - 80)
            local y = math.clamp(startPosition.Y + delta.Y, 0, viewport.Y - 30)
            frame.Position = UDim2.fromOffset(x, y)
        end)
        endConnection = UserInputService.InputEnded:Connect(function(finished)
            if IsPress(finished) then
                moveConnection:Disconnect()
                endConnection:Disconnect()
                if options.OnEnd then
                    options.OnEnd()
                end
            end
        end)
    end)
end

local function MakeLabel(parent, text, size, position, font, textSize, colorKey)
    local label = New("TextLabel", {
        Parent = parent,
        Size = size or UDim2.new(1, 0, 1, 0),
        Position = position or UDim2.new(),
        Text = text or "",
        Font = font or Enum.Font.GothamMedium,
        TextSize = textSize or 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    Themed(label, { TextColor3 = colorKey or "Text" })
    return label
end

local function Chevron(parent, position, anchor)
    local holder = New("Frame", {
        Parent = parent,
        AnchorPoint = anchor or Vector2.new(0.5, 0.5),
        Position = position,
        Size = UDim2.fromOffset(12, 8),
        BackgroundTransparency = 1,
    })
    for _, side in ipairs({ -1, 1 }) do
        local stick = New("Frame", {
            Parent = holder,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(6 + side * 2.8, 4),
            Size = UDim2.fromOffset(7, 2),
            Rotation = -side * 45,
        })
        Themed(stick, { BackgroundColor3 = "TextMuted" })
        Corner(stick, 1)
    end
    return holder
end

local function DisplayKey(name)
    local map = {
        LeftShift = "LShift", RightShift = "RShift",
        LeftControl = "LCtrl", RightControl = "RCtrl",
        LeftAlt = "LAlt", RightAlt = "RAlt",
        Return = "Enter", Backspace = "Bksp", Space = "Space",
        Escape = "Esc", CapsLock = "Caps", Insert = "Ins", Delete = "Del",
        PageUp = "PgUp", PageDown = "PgDn",
    }
    return map[name] or name
end

local function ParseBind(name)
    if name == nil or name == "None" or name == "" then
        return nil
    end
    if string.sub(name, 1, 2) == "MB" then
        local mouseTypes = {
            [1] = Enum.UserInputType.MouseButton1,
            [2] = Enum.UserInputType.MouseButton2,
            [3] = Enum.UserInputType.MouseButton3,
        }
        local kind = mouseTypes[tonumber(string.sub(name, 3))]
        if kind then
            return { Mouse = kind, Name = name }
        end
        return nil
    end
    local ok, code = pcall(function()
        return Enum.KeyCode[name]
    end)
    if ok and code then
        return { Key = code, Name = name }
    end
    return nil
end

local function BindFromInput(input)
    if input.UserInputType == Enum.UserInputType.Keyboard then
        return { Key = input.KeyCode, Name = input.KeyCode.Name }
    end
    local mouseNames = {
        [Enum.UserInputType.MouseButton1] = "MB1",
        [Enum.UserInputType.MouseButton2] = "MB2",
        [Enum.UserInputType.MouseButton3] = "MB3",
    }
    local name = mouseNames[input.UserInputType]
    if name then
        return { Mouse = input.UserInputType, Name = name }
    end
    return nil
end

local function BindMatches(bind, input)
    if not bind then
        return false
    end
    if bind.Key then
        return input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == bind.Key
    end
    return input.UserInputType == bind.Mouse
end

----------------------------------------------------------------------------------------------------
-- Root gui and overlay
----------------------------------------------------------------------------------------------------

local function CreateRootGui()
    local gui = Instance.new("ScreenGui")
    gui.Name = HttpService:GenerateGUID(false)
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 999

    if syn and syn.protect_gui then
        pcall(syn.protect_gui, gui)
    end

    local parented = false
    if gethui then
        parented = pcall(function()
            gui.Parent = gethui()
        end)
    end
    if not parented or not gui.Parent then
        parented = pcall(function()
            gui.Parent = CoreGui
        end)
    end
    if not parented or not gui.Parent then
        gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end
    return gui
end

Library.Gui = CreateRootGui()

Library.Overlay = New("Frame", {
    Name = "Overlay",
    Parent = Library.Gui,
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    ZIndex = 100,
})

Library.NotifyHolder = New("Frame", {
    Name = "Notifications",
    Parent = Library.Overlay,
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -16, 1, -16),
    Size = UDim2.new(0, 300, 1, -32),
    BackgroundTransparency = 1,
    ZIndex = 20,
})
do
    local layout = List(Library.NotifyHolder, 0)
    layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
end

Library.TooltipFrame = New("Frame", {
    Name = "Tooltip",
    Parent = Library.Overlay,
    Size = UDim2.fromOffset(100, 28),
    Visible = false,
    ZIndex = 30,
})
Themed(Library.TooltipFrame, { BackgroundColor3 = "Elevated" })
Corner(Library.TooltipFrame, 6)
Stroke(Library.TooltipFrame, "Stroke", 1, 0)
Library.TooltipLabel = New("TextLabel", {
    Parent = Library.TooltipFrame,
    Position = UDim2.fromOffset(8, 5),
    Size = UDim2.new(1, -16, 1, -10),
    Font = Enum.Font.Gotham,
    TextSize = 12,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
})
Themed(Library.TooltipLabel, { TextColor3 = "Text" })

----------------------------------------------------------------------------------------------------
-- Popups and tooltips
----------------------------------------------------------------------------------------------------

function Library:_ClosePopup()
    local popup = self.ActivePopup
    if not popup then
        return
    end
    self.ActivePopup = nil
    if popup.OnClose then
        pcall(popup.OnClose)
    end
    if popup.Frame then
        popup.Frame:Destroy()
    end
end

function Library:_OpenPopup(frame, owner, update, onClose)
    self:_ClosePopup()
    frame.Parent = self.Overlay
    self.ActivePopup = { Frame = frame, Owner = owner, Update = update, OnClose = onClose }
    if update then
        update()
    end
end

function Library:_IsPopupOwner(owner)
    return self.ActivePopup ~= nil and self.ActivePopup.Owner == owner
end

local function PlacePopup(frame, owner, width, height, alignRight)
    local viewport = Viewport()
    local ownerPosition, ownerSize = owner.AbsolutePosition, owner.AbsoluteSize
    local x = alignRight and (ownerPosition.X + ownerSize.X - width) or ownerPosition.X
    local y = ownerPosition.Y + ownerSize.Y + 4
    if y + height > viewport.Y - 8 then
        y = math.max(8, ownerPosition.Y - height - 4)
    end
    x = math.clamp(x, 8, math.max(8, viewport.X - width - 8))
    frame.Position = UDim2.fromOffset(x, y)
end

function Library:_AttachTooltip(gui, text)
    if not text or text == "" then
        return
    end
    local target = { Text = text, Since = 0 }
    gui.MouseEnter:Connect(function()
        target.Since = os.clock()
        Library.TooltipTarget = target
    end)
    gui.MouseLeave:Connect(function()
        if Library.TooltipTarget == target then
            Library.TooltipTarget = nil
        end
    end)
end

function Library:_UpdateTooltip()
    local target = self.TooltipTarget
    local frame = self.TooltipFrame
    if target and not self.ActivePopup and os.clock() - target.Since > 0.4 then
        if self.TooltipShown ~= target then
            self.TooltipShown = target
            self.TooltipLabel.Text = target.Text
            local bounds = TextService:GetTextSize(target.Text, 12, Enum.Font.Gotham, Vector2.new(240, 10000))
            frame.Size = UDim2.fromOffset(bounds.X + 18, bounds.Y + 12)
        end
        local pointer = UserInputService:GetMouseLocation()
        local viewport = Viewport()
        local size = frame.AbsoluteSize
        local x = math.clamp(pointer.X + 14, 4, viewport.X - size.X - 4)
        local y = math.clamp(pointer.Y + 18, 4, viewport.Y - size.Y - 4)
        frame.Position = UDim2.fromOffset(x, y)
        frame.Visible = true
    else
        frame.Visible = false
        self.TooltipShown = nil
    end
end

----------------------------------------------------------------------------------------------------
-- Notifications
----------------------------------------------------------------------------------------------------

function Library:Notify(opts)
    if self.Unloaded then
        return nil
    end
    if type(opts) == "string" then
        opts = { Content = opts }
    end
    opts = opts or {}

    local title = opts.Title or "Notification"
    local content = opts.Content or opts.Text or ""
    local duration = opts.Duration or 4
    local kind = opts.Type or "Info"
    local colorKeys = { Info = "Info", Success = "Success", Warning = "Warning", Error = "Danger" }
    local colorKey = colorKeys[kind] or "Info"
    local width = 300

    local contentHeight = 0
    if content ~= "" then
        contentHeight = TextService:GetTextSize(content, 12, Enum.Font.Gotham, Vector2.new(width - 32, 10000)).Y
    end
    local height = 12 + 16 + (content ~= "" and (4 + contentHeight) or 0) + 14

    while #self.Notifications >= 6 do
        local oldest = table.remove(self.Notifications, 1)
        oldest.Dismiss()
    end

    self._notifyOrder = (self._notifyOrder or 0) + 1

    local wrapper = New("Frame", {
        Parent = self.NotifyHolder,
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        LayoutOrder = self._notifyOrder,
    })
    local card = New("TextButton", {
        Parent = wrapper,
        Position = UDim2.fromOffset(width + 40, 0),
        Size = UDim2.new(1, 0, 0, height),
    })
    card.BackgroundTransparency = 0
    Themed(card, { BackgroundColor3 = "Elevated" })
    Corner(card, 8)
    Stroke(card, "Stroke", 1, 0.1)

    local bar = New("Frame", {
        Parent = card,
        Position = UDim2.fromOffset(0, 8),
        Size = UDim2.new(0, 3, 1, -16),
    })
    Themed(bar, { BackgroundColor3 = colorKey })
    Corner(bar, 2)

    MakeLabel(card, title, UDim2.new(1, -28, 0, 16), UDim2.fromOffset(16, 10), Enum.Font.GothamBold, 13, "Text")
    if content ~= "" then
        local body = New("TextLabel", {
            Parent = card,
            Position = UDim2.fromOffset(16, 30),
            Size = UDim2.new(1, -32, 0, contentHeight),
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            Text = content,
        })
        Themed(body, { TextColor3 = "TextMuted" })
    end

    local progress
    if duration > 0 then
        progress = New("Frame", {
            Parent = card,
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0, 2),
        })
        Themed(progress, { BackgroundColor3 = colorKey })
    end

    local alive = true
    local handle = {}

    local function dismiss()
        if not alive then
            return
        end
        alive = false
        for index, entry in ipairs(Library.Notifications) do
            if entry == handle then
                table.remove(Library.Notifications, index)
                break
            end
        end
        Tween(card, 0.25, { Position = UDim2.fromOffset(width + 40, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        task.delay(0.22, function()
            if wrapper.Parent then
                Tween(wrapper, 0.2, { Size = UDim2.new(1, 0, 0, 0) })
            end
            task.delay(0.22, function()
                wrapper:Destroy()
            end)
        end)
    end

    handle.Dismiss = dismiss
    table.insert(self.Notifications, handle)

    Tween(wrapper, 0.25, { Size = UDim2.new(1, 0, 0, height + 8) })
    Tween(card, 0.35, { Position = UDim2.fromOffset(0, 0) })

    if progress then
        Tween(progress, duration, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
        task.delay(duration, dismiss)
    end

    card.MouseButton1Click:Connect(function()
        Library:_Safe(opts.Callback)
        dismiss()
    end)

    return handle
end

----------------------------------------------------------------------------------------------------
-- Watermark and keybind list
----------------------------------------------------------------------------------------------------

function Library:_BuildWatermark()
    local frame = New("Frame", {
        Name = "Watermark",
        Parent = self.Gui,
        Position = UDim2.fromOffset(12, 12),
        Size = UDim2.fromOffset(10, 26),
        AutomaticSize = Enum.AutomaticSize.X,
        ZIndex = 50,
        Visible = false,
    })
    Themed(frame, { BackgroundColor3 = "Surface" })
    Corner(frame, 6)
    Stroke(frame, "Stroke", 1, 0.1)
    Pad(frame, 0, 10, 0, 10)

    local accent = New("Frame", {
        Parent = frame,
        Size = UDim2.new(1, 0, 0, 2),
        Position = UDim2.fromOffset(0, 0),
    })
    Themed(accent, { BackgroundColor3 = "Accent" })

    local label = New("TextLabel", {
        Parent = frame,
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        Text = self.WatermarkText,
    })
    Themed(label, { TextColor3 = "Text" })

    MakeDraggable(frame, frame)
    self.WatermarkFrame = frame
    self.WatermarkLabel = label
    self._fpsTime = 0
    self._fpsFrames = 0
    self._fps = 60
    self._ping = 0
end

function Library:_UpdateWatermark(dt)
    self._fpsTime = self._fpsTime + dt
    self._fpsFrames = self._fpsFrames + 1
    if self._fpsTime < 0.5 then
        return
    end
    self._fps = math.floor(self._fpsFrames / self._fpsTime + 0.5)
    self._fpsTime = 0
    self._fpsFrames = 0
    local ok, ping = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    self._ping = (ok and ping) and math.floor(ping + 0.5) or 0
    if self.WatermarkFrame.Visible then
        self.WatermarkLabel.Text = string.format("%s  |  %d fps  |  %d ms", self.WatermarkText, self._fps, self._ping)
    end
end

function Library:SetWatermark(text)
    self.WatermarkText = tostring(text)
    self.WatermarkLabel.Text = string.format("%s  |  %d fps  |  %d ms", self.WatermarkText, self._fps, self._ping)
end

function Library:SetWatermarkVisible(state)
    self.WatermarkFrame.Visible = state and true or false
end

function Library:_BuildKeybindList()
    local frame = New("Frame", {
        Name = "KeybindList",
        Parent = self.Gui,
        Position = UDim2.new(0, 12, 0.4, 0),
        Size = UDim2.fromOffset(180, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 50,
        Visible = false,
    })
    Themed(frame, { BackgroundColor3 = "Surface" })
    Corner(frame, 6)
    Stroke(frame, "Stroke", 1, 0.1)
    List(frame, 0)

    local header = New("Frame", { Parent = frame, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 0 })
    Themed(header, { BackgroundColor3 = "Elevated" })
    Corner(header, 6)
    MakeLabel(header, "Keybinds", UDim2.new(1, -20, 1, 0), UDim2.fromOffset(10, 0), Enum.Font.GothamBold, 12, "Text")
    local line = New("Frame", {
        Parent = header,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 2),
    })
    Themed(line, { BackgroundColor3 = "Accent" })

    local container = New("Frame", {
        Parent = frame,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 1,
    })
    List(container, 2)
    Pad(container, 4, 10, 6, 10)

    MakeDraggable(frame, header)
    self.KeybindListFrame = frame
    self.KeybindListContainer = container
end

function Library:_RefreshKeybindList()
    local container = self.KeybindListContainer
    if not container then
        return
    end
    for _, child in ipairs(container:GetChildren()) do
        if child:IsA("TextLabel") then
            child:Destroy()
        end
    end
    local order = 0
    for _, keybind in ipairs(self.Keybinds) do
        if keybind.Bind and keybind.State and keybind.ShowInList ~= false then
            order = order + 1
            local label = New("TextLabel", {
                Parent = container,
                Size = UDim2.new(1, 0, 0, 16),
                Font = Enum.Font.Gotham,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                LayoutOrder = order,
                Text = string.format("[%s] %s (%s)", DisplayKey(keybind.Bind.Name), keybind.Text ~= "" and keybind.Text or "Keybind", keybind.Mode),
            })
            Themed(label, { TextColor3 = "Text" })
        end
    end
end

function Library:SetKeybindListVisible(state)
    self.KeybindListFrame.Visible = state and true or false
end

Library:_BuildWatermark()
Library:_BuildKeybindList()

----------------------------------------------------------------------------------------------------
-- Element base class
----------------------------------------------------------------------------------------------------

local Element = {}
Element.__index = Element

function Element:OnChanged(callback)
    table.insert(self.Listeners, callback)
    return self
end

function Element:_Sync()
    if self.Flag then
        Library.Flags[self.Flag] = self:GetValue()
    end
end

function Element:_Fire(...)
    if self.Callback then
        Library:_Safe(self.Callback, ...)
    end
    for _, listener in ipairs(self.Listeners) do
        Library:_Safe(listener, ...)
    end
end

function Element:_ApplyVisibility()
    if self.Root then
        self.Root.Visible = (not self._hidden) and (not self._filtered)
    end
    if self.Section then
        self.Section:_Refresh()
    end
end

function Element:SetVisible(state)
    self._hidden = not state
    self:_ApplyVisibility()
end

function Element:SetDisabled(state)
    self.Disabled = state and true or false
    if self.Blocker then
        self.Blocker.Visible = self.Disabled
    end
end

function Element:SetText(text)
    self.Text = tostring(text)
    self.SearchText = string.lower(self.Text)
    if self.Label then
        self.Label.Text = self.Text
    end
end

function Element:_Reserve(pixels)
    self.Reserved = (self.Reserved or 0) + pixels
    if self.Label then
        self.Label.Size = UDim2.new(1, -self.Reserved, 1, 0)
    end
end

function Element:Destroy()
    if self.Flag then
        Library.Options[self.Flag] = nil
        Library.Flags[self.Flag] = nil
    end
    if self._OnDestroy then
        self:_OnDestroy()
    end
    if self.Root then
        self.Root:Destroy()
    end
    if self.Section then
        for index, element in ipairs(self.Section.Elements) do
            if element == self then
                table.remove(self.Section.Elements, index)
                break
            end
        end
        self.Section:_Refresh()
    end
end

function Library:_RegisterOption(element)
    if not element.Flag then
        return
    end
    if self.Options[element.Flag] then
        warn("[Obsidian] duplicate flag '" .. tostring(element.Flag) .. "', the newest element wins")
    end
    self.Options[element.Flag] = element
    self.Flags[element.Flag] = element:GetValue()
end

function Library:GetOption(flag)
    return self.Options[flag]
end

----------------------------------------------------------------------------------------------------
-- Keybind builder (used standalone and as a toggle add-on)
----------------------------------------------------------------------------------------------------

function Library:_BuildKeybind(section, parent, opts, host, standalone)
    local keybind = setmetatable({
        Type = "Keybind",
        Section = section,
        Listeners = {},
        BindListeners = {},
        Callback = opts.Callback,
        Flag = opts.Flag,
        Text = opts.Text or "",
        Modes = opts.Modes or { "Toggle", "Hold", "Always" },
        State = false,
        ShowInList = opts.ShowInList,
    }, Element)

    keybind.Mode = opts.Mode or keybind.Modes[1]
    keybind.Bind = ParseBind(opts.Default)

    local button = New("TextButton", {
        Parent = parent,
        Size = UDim2.fromOffset(0, 20),
        AutomaticSize = Enum.AutomaticSize.X,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
    })
    button.BackgroundTransparency = 0
    if standalone then
        button.AnchorPoint = Vector2.new(1, 0.5)
        button.Position = UDim2.new(1, 0, 0.5, 0)
    end
    Themed(button, { BackgroundColor3 = "Surface" })
    Corner(button, 5)
    Stroke(button, "Stroke", 1, 0.2)
    Pad(button, 0, 8, 0, 8)
    New("UISizeConstraint", { Parent = button, MinSize = Vector2.new(38, 20) })

    keybind.Root = button
    keybind.Button = button
    if opts.Tooltip then
        Library:_AttachTooltip(button, opts.Tooltip)
    end

    local listening = false

    function keybind:_Paint()
        if listening then
            button.Text = "..."
            button.TextColor3 = Library.Theme.Accent
        else
            button.Text = self.Bind and DisplayKey(self.Bind.Name) or "None"
            button.TextColor3 = (self.State and self.Bind) and Library.Theme.Accent or Library.Theme.TextMuted
        end
    end
    Library:_Hook(keybind, function()
        keybind:_Paint()
    end)

    function keybind:GetValue()
        return self.Bind and self.Bind.Name or "None"
    end

    function keybind:GetState()
        return self.State
    end

    function keybind:OnBindChanged(callback)
        table.insert(self.BindListeners, callback)
        return self
    end

    function keybind:SetState(state, silent)
        state = state and true or false
        if state == self.State then
            return
        end
        self.State = state
        self:_Paint()
        Library:_RefreshKeybindList()
        if not silent then
            self:_Fire(state)
        end
    end

    function keybind:SetMode(mode, silent)
        local valid = false
        for _, candidate in ipairs(self.Modes) do
            if candidate == mode then
                valid = true
            end
        end
        if not valid then
            return
        end
        self.Mode = mode
        if mode == "Always" then
            self:SetState(true, silent)
        elseif self.State then
            self:SetState(false, silent)
        end
        Library:_RefreshKeybindList()
    end

    function keybind:SetBind(name, silent)
        self.Bind = ParseBind(name)
        if not self.Bind and self.Mode ~= "Always" and self.State then
            self:SetState(false, silent)
        end
        self:_Sync()
        self:_Paint()
        Library:_RefreshKeybindList()
        if not silent then
            for _, listener in ipairs(self.BindListeners) do
                Library:_Safe(listener, self:GetValue())
            end
        end
    end

    function keybind:Serialize()
        return { Key = self:GetValue(), Mode = self.Mode }
    end

    function keybind:Deserialize(data)
        if type(data) ~= "table" then
            return
        end
        self:SetMode(data.Mode)
        self:SetBind(data.Key)
    end

    function keybind:_OnDestroy()
        for index, candidate in ipairs(Library.Keybinds) do
            if candidate == self then
                table.remove(Library.Keybinds, index)
                break
            end
        end
        Library:_RefreshKeybindList()
    end

    button.MouseButton1Click:Connect(function()
        if keybind.Disabled then
            return
        end
        listening = true
        Library.Capturing = keybind
        keybind:_Paint()
    end)

    function keybind:_StopListening()
        listening = false
        self:_Paint()
    end

    button.MouseButton2Click:Connect(function()
        if keybind.Disabled or #keybind.Modes < 2 then
            return
        end
        if Library:_IsPopupOwner(button) then
            Library:_ClosePopup()
            return
        end
        local popup = New("Frame", {
            Name = "ModePopup",
            Size = UDim2.fromOffset(96, #keybind.Modes * 24 + 8),
            ZIndex = 10,
        })
        Themed(popup, { BackgroundColor3 = "Surface" })
        Corner(popup, 6)
        Stroke(popup, "Stroke", 1, 0)
        Pad(popup, 4, 4, 4, 4)
        List(popup, 0)
        for index, mode in ipairs(keybind.Modes) do
            local item = New("TextButton", {
                Parent = popup,
                Size = UDim2.new(1, 0, 0, 24),
                Text = mode,
                LayoutOrder = index,
                Font = Enum.Font.GothamMedium,
                TextSize = 12,
            })
            Themed(item, { TextColor3 = mode == keybind.Mode and "Accent" or "Text" })
            item.MouseButton1Click:Connect(function()
                keybind:SetMode(mode)
                Library:_ClosePopup()
            end)
        end
        Library:_OpenPopup(popup, button, function()
            if not IsVisibleChain(button) then
                Library:_ClosePopup()
                return
            end
            PlacePopup(popup, button, 96, #keybind.Modes * 24 + 8, true)
        end)
    end)

    table.insert(Library.Keybinds, keybind)

    if host then
        host:_Reserve(64)
    end

    keybind:SetMode(keybind.Mode, true)
    keybind:_Paint()
    Library:_RegisterOption(keybind)
    return keybind
end

function Element:AddKeybind(opts)
    assert(self.Addons, "this element does not support add-ons")
    opts = Normalize(opts)
    if opts.Text == "" then
        opts.Text = self.Text
    end
    return Library:_BuildKeybind(self.Section, self.Addons, opts, self, false)
end

----------------------------------------------------------------------------------------------------
-- Color picker builder (used standalone and as a toggle add-on)
----------------------------------------------------------------------------------------------------

function Library:_BuildColorPicker(section, parent, opts, host, standalone)
    local picker = setmetatable({
        Type = "ColorPicker",
        Section = section,
        Listeners = {},
        Callback = opts.Callback,
        Flag = opts.Flag,
        Text = opts.Text or "",
        HasAlpha = opts.Transparency ~= nil,
        Alpha = opts.Transparency or 0,
    }, Element)

    local default = opts.Default or Color3.new(1, 1, 1)
    picker.Hue, picker.Sat, picker.Val = default:ToHSV()
    picker.Value = default

    local swatch = New("TextButton", {
        Parent = parent,
        Size = UDim2.fromOffset(28, 16),
    })
    swatch.BackgroundTransparency = 0
    swatch.BackgroundColor3 = default
    if standalone then
        swatch.AnchorPoint = Vector2.new(1, 0.5)
        swatch.Position = UDim2.new(1, 0, 0.5, 0)
    end
    Corner(swatch, 4)
    Stroke(swatch, "Stroke", 1, 0.1)
    picker.Root = swatch
    if opts.Tooltip then
        Library:_AttachTooltip(swatch, opts.Tooltip)
    end

    function picker:GetValue()
        return self.Value
    end

    function picker:_RefreshPopup()
        local ui = self._ui
        if not ui then
            return
        end
        ui.sv.BackgroundColor3 = Color3.fromHSV(self.Hue, 1, 1)
        ui.svCursor.Position = UDim2.fromScale(self.Sat, 1 - self.Val)
        ui.svCursor.BackgroundColor3 = self.Value
        ui.hueCursor.Position = UDim2.new(self.Hue, 0, 0.5, 0)
        if ui.alphaFill then
            ui.alphaFill.BackgroundColor3 = self.Value
            ui.alphaCursor.Position = UDim2.new(self.Alpha, 0, 0.5, 0)
        end
        if not ui.hex:IsFocused() then
            ui.hex.Text = ToHex(self.Value)
        end
    end

    function picker:_Apply(silent)
        self.Value = Color3.fromHSV(self.Hue, self.Sat, self.Val)
        swatch.BackgroundColor3 = self.Value
        self:_RefreshPopup()
        self:_Sync()
        if not silent then
            self:_Fire(self.Value, self.Alpha)
        end
    end

    function picker:SetValue(color, transparency, silent)
        if typeof(color) ~= "Color3" then
            return
        end
        local hue, saturation, value = color:ToHSV()
        if saturation > 0 and value > 0 then
            self.Hue = hue
        end
        self.Sat = saturation
        self.Val = value
        if self.HasAlpha and transparency ~= nil then
            self.Alpha = math.clamp(transparency, 0, 1)
        end
        self:_Apply(silent)
    end

    function picker:Serialize()
        return { R = self.Value.R, G = self.Value.G, B = self.Value.B, A = self.Alpha }
    end

    function picker:Deserialize(data)
        if type(data) ~= "table" then
            return
        end
        self:SetValue(Color3.new(data.R or 0, data.G or 0, data.B or 0), data.A)
    end

    function picker:_Open()
        local width = 212
        local height = 8 + 120 + 8 + 12 + 8 + (self.HasAlpha and 20 or 0) + 26 + 8
        local popup = New("Frame", { Name = "ColorPopup", Size = UDim2.fromOffset(width, height), ZIndex = 10 })
        Themed(popup, { BackgroundColor3 = "Surface" })
        Corner(popup, 8)
        Stroke(popup, "Stroke", 1, 0)

        local sv = New("TextButton", {
            Parent = popup,
            Position = UDim2.fromOffset(8, 8),
            Size = UDim2.new(1, -16, 0, 120),
        })
        sv.BackgroundTransparency = 0
        Corner(sv, 5)
        local white = New("Frame", { Parent = sv, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) })
        Corner(white, 5)
        New("UIGradient", { Parent = white, Transparency = NumberSequence.new(0, 1) })
        local black = New("Frame", { Parent = sv, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0) })
        Corner(black, 5)
        New("UIGradient", { Parent = black, Rotation = 90, Transparency = NumberSequence.new(1, 0) })
        local svCursor = New("Frame", {
            Parent = sv,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(10, 10),
        })
        Corner(svCursor, 5)
        New("UIStroke", { Parent = svCursor, Color = Color3.new(1, 1, 1), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })

        local hue = New("TextButton", {
            Parent = popup,
            Position = UDim2.fromOffset(8, 136),
            Size = UDim2.new(1, -16, 0, 12),
        })
        hue.BackgroundTransparency = 0
        hue.BackgroundColor3 = Color3.new(1, 1, 1)
        Corner(hue, 4)
        local hueKeypoints = {}
        for step = 0, 6 do
            table.insert(hueKeypoints, ColorSequenceKeypoint.new(step / 6, Color3.fromHSV(step / 6, 1, 1)))
        end
        New("UIGradient", { Parent = hue, Color = ColorSequence.new(hueKeypoints) })
        local hueCursor = New("Frame", {
            Parent = hue,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(4, 16),
            BackgroundColor3 = Color3.new(1, 1, 1),
        })
        Corner(hueCursor, 2)
        New("UIStroke", { Parent = hueCursor, Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.5 })

        local ui = { sv = sv, svCursor = svCursor, hueCursor = hueCursor }

        local hexY = 8 + 120 + 8 + 12 + 8
        if self.HasAlpha then
            local alphaBack = New("TextButton", {
                Parent = popup,
                Position = UDim2.fromOffset(8, 156),
                Size = UDim2.new(1, -16, 0, 12),
            })
            alphaBack.BackgroundTransparency = 0
            Themed(alphaBack, { BackgroundColor3 = "Stroke" })
            Corner(alphaBack, 4)
            local alphaFill = New("Frame", { Parent = alphaBack, Size = UDim2.fromScale(1, 1), BackgroundColor3 = self.Value })
            Corner(alphaFill, 4)
            New("UIGradient", { Parent = alphaFill, Transparency = NumberSequence.new(0, 1) })
            local alphaCursor = New("Frame", {
                Parent = alphaBack,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(4, 16),
                BackgroundColor3 = Color3.new(1, 1, 1),
            })
            Corner(alphaCursor, 2)
            New("UIStroke", { Parent = alphaCursor, Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.5 })
            ui.alphaFill = alphaFill
            ui.alphaCursor = alphaCursor
            BindDrag(alphaBack, function(pointer)
                local ratio = math.clamp((pointer.X - alphaBack.AbsolutePosition.X) / math.max(alphaBack.AbsoluteSize.X, 1), 0, 1)
                self.Alpha = ratio
                self:_Apply()
            end)
            hexY = hexY + 20
        end

        local hex = New("TextBox", {
            Parent = popup,
            Position = UDim2.fromOffset(8, hexY),
            Size = UDim2.new(1, -16, 0, 26),
            PlaceholderText = "RRGGBB",
            ClearTextOnFocus = false,
            TextXAlignment = Enum.TextXAlignment.Left,
        })
        hex.BackgroundTransparency = 0
        Themed(hex, { BackgroundColor3 = "Base", TextColor3 = "Text", PlaceholderColor3 = "TextMuted" })
        Corner(hex, 5)
        Stroke(hex, "Stroke", 1, 0.2)
        Pad(hex, 0, 8, 0, 8)
        ui.hex = hex

        hex.FocusLost:Connect(function()
            local parsed = FromHex(hex.Text)
            if parsed then
                self:SetValue(parsed)
            else
                hex.Text = ToHex(self.Value)
            end
        end)

        BindDrag(sv, function(pointer)
            local origin, size = sv.AbsolutePosition, sv.AbsoluteSize
            self.Sat = math.clamp((pointer.X - origin.X) / math.max(size.X, 1), 0, 1)
            self.Val = 1 - math.clamp((pointer.Y - origin.Y) / math.max(size.Y, 1), 0, 1)
            self:_Apply()
        end)
        BindDrag(hue, function(pointer)
            self.Hue = math.clamp((pointer.X - hue.AbsolutePosition.X) / math.max(hue.AbsoluteSize.X, 1), 0, 1)
            self:_Apply()
        end)

        self._ui = ui
        Library:_OpenPopup(popup, swatch, function()
            if not IsVisibleChain(swatch) then
                Library:_ClosePopup()
                return
            end
            PlacePopup(popup, swatch, width, height, true)
        end, function()
            self._ui = nil
        end)
        self:_RefreshPopup()
    end

    swatch.MouseButton1Click:Connect(function()
        if picker.Disabled then
            return
        end
        if Library:_IsPopupOwner(swatch) then
            Library:_ClosePopup()
        else
            picker:_Open()
        end
    end)

    if host then
        host:_Reserve(34)
    end

    Library:_RegisterOption(picker)
    return picker
end

function Element:AddColorPicker(opts)
    assert(self.Addons, "this element does not support add-ons")
    opts = Normalize(opts)
    if opts.Text == "" then
        opts.Text = self.Text
    end
    return Library:_BuildColorPicker(self.Section, self.Addons, opts, self, false)
end

----------------------------------------------------------------------------------------------------
-- Section class
----------------------------------------------------------------------------------------------------

local Section = {}
Section.__index = Section

function Section:_Refresh()
    local anyVisible = #self.Elements == 0
    for _, element in ipairs(self.Elements) do
        if element.Root and element.Root.Visible then
            anyVisible = true
            break
        end
    end
    self.Frame.Visible = anyVisible and not self._hidden
end

function Section:SetVisible(state)
    self._hidden = not state
    self:_Refresh()
end

function Section:SetTitle(text)
    self.Name = tostring(text)
    self.TitleLabel.Text = self.Name
end

function Section:SetCollapsed(state)
    self.Collapsed = state and true or false
    self.Container.Visible = not self.Collapsed
    self.Divider.Visible = not self.Collapsed
    Tween(self.Chevron, 0.2, { Rotation = self.Collapsed and -90 or 0 })
end

function Section:_NewElement(kind, opts, height, auto)
    local element = setmetatable({
        Type = kind,
        Section = self,
        Tab = self.Tab,
        Listeners = {},
        Callback = opts.Callback,
        Flag = opts.Flag,
        Text = opts.Text or "",
        SearchText = string.lower(opts.Text or ""),
        Disabled = false,
        _hidden = false,
        _filtered = false,
    }, Element)

    local row = New("Frame", {
        Name = kind,
        Parent = self.Container,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, height),
        LayoutOrder = self._order,
    })
    if auto then
        row.AutomaticSize = Enum.AutomaticSize.Y
    end
    self._order = self._order + 1
    element.Root = row
    element.Row = row

    local blocker = New("TextButton", {
        Name = "Blocker",
        Parent = row,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 20,
        Visible = false,
    })
    blocker.BackgroundTransparency = 0.45
    Themed(blocker, { BackgroundColor3 = "Elevated" })
    element.Blocker = blocker

    table.insert(self.Elements, element)
    if opts.Tooltip then
        Library:_AttachTooltip(row, opts.Tooltip)
    end
    if opts.Disabled then
        element:SetDisabled(true)
    end
    if opts.Visible == false then
        element:SetVisible(false)
    end
    return element, row
end

function Section:AddToggle(opts)
    opts = Normalize(opts)
    local toggle, row = self:_NewElement("Toggle", opts, 30)
    toggle.Value = opts.Default == true

    local hit = New("TextButton", { Parent = row, Size = UDim2.fromScale(1, 1) })
    hit.BackgroundColor3 = Color3.new(1, 1, 1)
    Corner(hit, 6)

    toggle.Label = MakeLabel(row, opts.Text, UDim2.new(1, -48, 1, 0), UDim2.fromOffset(6, 0))
    toggle.Reserved = 48

    local switch = New("Frame", {
        Parent = row,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -4, 0.5, 0),
        Size = UDim2.fromOffset(38, 20),
    })
    local knob = New("Frame", {
        Parent = switch,
        Size = UDim2.fromOffset(14, 14),
        Position = UDim2.fromOffset(3, 3),
    })
    Themed(knob, { BackgroundColor3 = "Text" })
    Corner(switch, 10)
    Corner(knob, 10)

    toggle.Addons = New("Frame", {
        Parent = row,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -50, 0.5, 0),
        Size = UDim2.fromOffset(0, 22),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
    })
    do
        local layout = List(toggle.Addons, 6, Enum.FillDirection.Horizontal)
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
        layout.VerticalAlignment = Enum.VerticalAlignment.Center
    end

    local function render(animate)
        local on = toggle.Value
        local color = on and Library.Theme.Accent or Library.Theme.Stroke
        local position = on and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3)
        if animate then
            Tween(switch, 0.18, { BackgroundColor3 = color })
            Tween(knob, 0.18, { Position = position })
        else
            switch.BackgroundColor3 = color
            knob.Position = position
        end
    end
    Library:_Hook(toggle, function()
        render(false)
    end)

    hit.MouseEnter:Connect(function()
        Tween(hit, 0.15, { BackgroundTransparency = 0.94 })
    end)
    hit.MouseLeave:Connect(function()
        Tween(hit, 0.15, { BackgroundTransparency = 1 })
    end)

    function toggle:GetValue()
        return self.Value
    end

    function toggle:SetValue(value, silent)
        value = value and true or false
        if value == self.Value then
            return
        end
        self.Value = value
        render(true)
        self:_Sync()
        if not silent then
            self:_Fire(value)
        end
    end

    function toggle:Serialize()
        return self.Value
    end

    function toggle:Deserialize(data)
        self:SetValue(data == true)
    end

    hit.MouseButton1Click:Connect(function()
        if not toggle.Disabled then
            toggle:SetValue(not toggle.Value)
        end
    end)

    Library:_RegisterOption(toggle)
    return toggle
end

function Section:AddSlider(opts)
    opts = Normalize(opts)
    local slider, row = self:_NewElement("Slider", opts, 46)
    slider.Min = opts.Min or 0
    slider.Max = opts.Max or 100
    if slider.Max <= slider.Min then
        slider.Max = slider.Min + 1
    end
    slider.Rounding = opts.Rounding or 0
    slider.Step = opts.Step
    slider.Suffix = opts.Suffix or ""
    slider.Value = slider.Min

    slider.Label = MakeLabel(row, opts.Text, UDim2.new(1, -70, 0, 20), UDim2.fromOffset(6, 0))
    slider.Reserved = 70

    local valueBox = New("TextBox", {
        Parent = row,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -4, 0, 0),
        Size = UDim2.fromOffset(64, 20),
        TextXAlignment = Enum.TextXAlignment.Right,
        ClearTextOnFocus = false,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
    })
    Themed(valueBox, { TextColor3 = "TextMuted" })

    local track = New("Frame", {
        Parent = row,
        Position = UDim2.new(0, 6, 0, 30),
        Size = UDim2.new(1, -12, 0, 6),
    })
    Themed(track, { BackgroundColor3 = "Stroke" })
    Corner(track, 3)
    local fill = New("Frame", { Parent = track, Size = UDim2.fromScale(0, 1) })
    Themed(fill, { BackgroundColor3 = "Accent" })
    Corner(fill, 3)
    local knob = New("Frame", {
        Parent = fill,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(1, 0.5),
        Size = UDim2.fromOffset(10, 10),
    })
    Themed(knob, { BackgroundColor3 = "Text" })
    Corner(knob, 6)

    local hit = New("TextButton", {
        Parent = row,
        Position = UDim2.new(0, 0, 0, 22),
        Size = UDim2.new(1, 0, 0, 22),
    })

    local function format(value)
        return string.format("%." .. tostring(slider.Rounding) .. "f", value) .. slider.Suffix
    end

    function slider:_Visual(animate)
        local ratio = (self.Value - self.Min) / (self.Max - self.Min)
        local size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
        if animate then
            Tween(fill, 0.08, { Size = size })
        else
            fill.Size = size
        end
        if not valueBox:IsFocused() then
            valueBox.Text = format(self.Value)
        end
    end

    function slider:GetValue()
        return self.Value
    end

    function slider:SetValue(value, silent)
        value = tonumber(value)
        if not value then
            return
        end
        if self.Step and self.Step > 0 then
            value = self.Min + Round((value - self.Min) / self.Step, 0) * self.Step
        end
        value = math.clamp(Round(math.clamp(value, self.Min, self.Max), self.Rounding), self.Min, self.Max)
        local changed = value ~= self.Value
        self.Value = value
        self:_Visual(true)
        if changed then
            self:_Sync()
            if not silent then
                self:_Fire(value)
            end
        end
    end

    function slider:SetRange(minimum, maximum)
        self.Min = minimum
        self.Max = (maximum > minimum) and maximum or (minimum + 1)
        self:SetValue(self.Value, true)
    end

    function slider:Serialize()
        return self.Value
    end

    function slider:Deserialize(data)
        self:SetValue(data)
    end

    BindDrag(hit, function(pointer)
        if slider.Disabled then
            return
        end
        local ratio = math.clamp((pointer.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        slider:SetValue(slider.Min + ratio * (slider.Max - slider.Min))
    end, function()
        Tween(knob, 0.12, { Size = UDim2.fromOffset(14, 14) })
    end, function()
        Tween(knob, 0.12, { Size = UDim2.fromOffset(10, 10) })
    end)

    valueBox.Focused:Connect(function()
        valueBox.Text = tostring(slider.Value)
    end)
    valueBox.FocusLost:Connect(function()
        local number = tonumber(string.match(valueBox.Text, "-?%d+%.?%d*"))
        if number then
            slider:SetValue(number)
        end
        slider:_Visual(false)
    end)

    slider.Value = math.clamp(Round(tonumber(opts.Default) or slider.Min, slider.Rounding), slider.Min, slider.Max)
    slider:_Visual(false)
    Library:_RegisterOption(slider)
    return slider
end

function Section:AddDropdown(opts)
    opts = Normalize(opts)
    local hasLabel = opts.Text ~= ""
    local dropdown, row = self:_NewElement("Dropdown", opts, hasLabel and 54 or 30)
    dropdown.Multi = opts.Multi == true
    dropdown.AllowNull = opts.AllowNull == true
    dropdown.Searchable = opts.Searchable
    dropdown.Placeholder = opts.Placeholder or "None"
    dropdown.Values = {}
    for _, value in ipairs(opts.Values or {}) do
        table.insert(dropdown.Values, tostring(value))
    end
    dropdown.Value = dropdown.Multi and {} or nil

    if hasLabel then
        dropdown.Label = MakeLabel(row, opts.Text, UDim2.new(1, 0, 0, 18), UDim2.fromOffset(6, 0))
        dropdown.Reserved = 0
    end

    local button = New("TextButton", {
        Parent = row,
        Position = UDim2.fromOffset(0, hasLabel and 22 or 0),
        Size = UDim2.new(1, 0, 0, 28),
    })
    button.BackgroundTransparency = 0
    Themed(button, { BackgroundColor3 = "Surface" })
    Corner(button, 6)
    local buttonStroke = Stroke(button, "Stroke", 1, 0.2)

    local valueLabel = New("TextLabel", {
        Parent = button,
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -34, 1, 0),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local chevron = Chevron(button, UDim2.new(1, -16, 0.5, 0))

    button.MouseEnter:Connect(function()
        Tween(buttonStroke, 0.15, { Color = Library.Theme.Accent })
    end)
    button.MouseLeave:Connect(function()
        Tween(buttonStroke, 0.15, { Color = Library.Theme.Stroke })
    end)

    local function display()
        local text, has
        if dropdown.Multi then
            local picked = {}
            for _, value in ipairs(dropdown.Values) do
                if dropdown.Value[value] then
                    table.insert(picked, value)
                end
            end
            has = #picked > 0
            text = has and table.concat(picked, ", ") or dropdown.Placeholder
        else
            has = dropdown.Value ~= nil
            text = dropdown.Value or dropdown.Placeholder
        end
        valueLabel.Text = text
        valueLabel.TextColor3 = has and Library.Theme.Text or Library.Theme.TextMuted
    end
    Library:_Hook(dropdown, display)

    local function contains(value)
        for _, candidate in ipairs(dropdown.Values) do
            if candidate == value then
                return true
            end
        end
        return false
    end

    function dropdown:GetValue()
        if self.Multi then
            local copy = {}
            for key, state in pairs(self.Value) do
                copy[key] = state
            end
            return copy
        end
        return self.Value
    end

    function dropdown:GetActive()
        local list = {}
        if self.Multi then
            for _, value in ipairs(self.Values) do
                if self.Value[value] then
                    table.insert(list, value)
                end
            end
        elseif self.Value then
            table.insert(list, self.Value)
        end
        return list
    end

    function dropdown:SetValue(value, silent)
        if self.Multi then
            local map = {}
            if type(value) == "table" then
                if value[1] ~= nil then
                    for _, entry in ipairs(value) do
                        if contains(tostring(entry)) then
                            map[tostring(entry)] = true
                        end
                    end
                else
                    for key, state in pairs(value) do
                        if state and contains(tostring(key)) then
                            map[tostring(key)] = true
                        end
                    end
                end
            end
            self.Value = map
        else
            if value ~= nil and contains(tostring(value)) then
                self.Value = tostring(value)
            else
                self.Value = nil
            end
        end
        display()
        if self._refreshItems then
            self._refreshItems()
        end
        self:_Sync()
        if not silent then
            self:_Fire(self:GetValue())
        end
    end

    function dropdown:SetValues(values)
        self.Values = {}
        for _, value in ipairs(values) do
            table.insert(self.Values, tostring(value))
        end
        self:SetValue(self.Value, true)
        self:_Sync()
    end

    function dropdown:Serialize()
        if self.Multi then
            return self:GetActive()
        end
        return self.Value or ""
    end

    function dropdown:Deserialize(data)
        if self.Multi then
            self:SetValue(type(data) == "table" and data or {})
        else
            self:SetValue((data ~= "" and data) or nil)
        end
    end

    local function openPopup()
        local width = button.AbsoluteSize.X
        local searchable = dropdown.Searchable
        if searchable == nil then
            searchable = #dropdown.Values > 10
        end
        local searchHeight = searchable and 32 or 0
        local listHeight = math.min(#dropdown.Values * 26 + 8, 208)
        if #dropdown.Values == 0 then
            listHeight = 34
        end
        local height = searchHeight + listHeight

        local popup = New("Frame", { Name = "DropdownPopup", Size = UDim2.fromOffset(width, height), ZIndex = 10 })
        Themed(popup, { BackgroundColor3 = "Surface" })
        Corner(popup, 6)
        Stroke(popup, "Stroke", 1, 0)

        local query = ""
        if searchable then
            local searchBox = New("TextBox", {
                Parent = popup,
                Position = UDim2.fromOffset(6, 6),
                Size = UDim2.new(1, -12, 0, 22),
                PlaceholderText = "Search...",
                ClearTextOnFocus = false,
                TextXAlignment = Enum.TextXAlignment.Left,
            })
            searchBox.BackgroundTransparency = 0
            Themed(searchBox, { BackgroundColor3 = "Base", TextColor3 = "Text", PlaceholderColor3 = "TextMuted" })
            Corner(searchBox, 5)
            Pad(searchBox, 0, 6, 0, 6)
            searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                query = string.lower(searchBox.Text)
                if dropdown._refreshItems then
                    dropdown._refreshItems()
                end
            end)
        end

        local scroller = New("ScrollingFrame", {
            Parent = popup,
            Position = UDim2.fromOffset(0, searchHeight),
            Size = UDim2.new(1, 0, 1, -searchHeight),
            BackgroundTransparency = 1,
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 3,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            MidImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
        })
        Themed(scroller, { ScrollBarImageColor3 = "Accent" })
        Pad(scroller, 4, 4, 4, 4)
        List(scroller, 0)

        dropdown._refreshItems = function()
            for _, child in ipairs(scroller:GetChildren()) do
                if child:IsA("TextButton") or child:IsA("TextLabel") then
                    child:Destroy()
                end
            end
            local shown = 0
            for index, value in ipairs(dropdown.Values) do
                if query == "" or string.find(string.lower(value), query, 1, true) then
                    shown = shown + 1
                    local selected
                    if dropdown.Multi then
                        selected = dropdown.Value[value] == true
                    else
                        selected = dropdown.Value == value
                    end
                    local item = New("TextButton", {
                        Parent = scroller,
                        Size = UDim2.new(1, 0, 0, 26),
                        LayoutOrder = index,
                        Text = value,
                        TextXAlignment = Enum.TextXAlignment.Left,
                    })
                    item.BackgroundTransparency = selected and 0.85 or 1
                    Themed(item, { TextColor3 = selected and "Accent" or "Text", BackgroundColor3 = "Accent" })
                    Corner(item, 5)
                    Pad(item, 0, 6, 0, 10)
                    item.MouseEnter:Connect(function()
                        if not selected then
                            Tween(item, 0.1, { BackgroundTransparency = 0.93 })
                        end
                    end)
                    item.MouseLeave:Connect(function()
                        if not selected then
                            Tween(item, 0.1, { BackgroundTransparency = 1 })
                        end
                    end)
                    item.MouseButton1Click:Connect(function()
                        if dropdown.Multi then
                            local map = {}
                            for key, state in pairs(dropdown.Value) do
                                map[key] = state
                            end
                            map[value] = (not map[value]) or nil
                            dropdown:SetValue(map)
                        else
                            if dropdown.Value == value and dropdown.AllowNull then
                                dropdown:SetValue(nil)
                            else
                                dropdown:SetValue(value)
                            end
                            Library:_ClosePopup()
                        end
                    end)
                end
            end
            if shown == 0 then
                local empty = New("TextLabel", {
                    Parent = scroller,
                    Size = UDim2.new(1, 0, 0, 26),
                    Text = "No results",
                    Font = Enum.Font.Gotham,
                    TextSize = 12,
                })
                Themed(empty, { TextColor3 = "TextMuted" })
            end
        end

        Tween(chevron, 0.2, { Rotation = 180 })
        Library:_OpenPopup(popup, button, function()
            if not IsVisibleChain(button) then
                Library:_ClosePopup()
                return
            end
            local currentWidth = button.AbsoluteSize.X
            popup.Size = UDim2.fromOffset(currentWidth, height)
            PlacePopup(popup, button, currentWidth, height, false)
        end, function()
            dropdown._refreshItems = nil
            if chevron.Parent then
                Tween(chevron, 0.2, { Rotation = 0 })
            end
        end)
        dropdown._refreshItems()
    end

    button.MouseButton1Click:Connect(function()
        if dropdown.Disabled then
            return
        end
        if Library:_IsPopupOwner(button) then
            Library:_ClosePopup()
        else
            openPopup()
        end
    end)

    local default = opts.Default
    if type(default) == "number" then
        default = dropdown.Values[default]
    end
    if dropdown.Multi then
        if type(default) == "table" then
            local map = {}
            for _, entry in ipairs(default) do
                if contains(tostring(entry)) then
                    map[tostring(entry)] = true
                end
            end
            dropdown.Value = map
        end
    elseif default ~= nil and contains(tostring(default)) then
        dropdown.Value = tostring(default)
    end
    display()
    Library:_RegisterOption(dropdown)
    return dropdown
end

function Section:AddButton(opts)
    opts = Normalize(opts)
    local element, row = self:_NewElement("Button", opts, 32)
    local button = New("TextButton", {
        Parent = row,
        Size = UDim2.fromScale(1, 1),
        Text = opts.Text ~= "" and opts.Text or "Button",
    })
    button.BackgroundTransparency = 0
    Themed(button, { BackgroundColor3 = "Surface", TextColor3 = "Text" })
    Corner(button, 6)
    local buttonStroke = Stroke(button, "Stroke", 1, 0.2)
    element.Button = button
    element.Label = nil
    element._armed = false

    local function restoreText()
        element._armed = false
        button.Text = element.Text ~= "" and element.Text or "Button"
        Tween(button, 0.15, { TextColor3 = Library.Theme.Text })
    end

    function element:GetValue()
        return nil
    end

    function element:SetText(text)
        self.Text = tostring(text)
        self.SearchText = string.lower(self.Text)
        button.Text = self.Text
    end

    function element:Click()
        self:_Fire()
    end

    button.MouseEnter:Connect(function()
        Tween(button, 0.15, { BackgroundColor3 = Library.Theme.Elevated })
        Tween(buttonStroke, 0.15, { Color = Library.Theme.Accent })
    end)
    button.MouseLeave:Connect(function()
        Tween(button, 0.15, { BackgroundColor3 = Library.Theme.Surface })
        Tween(buttonStroke, 0.15, { Color = Library.Theme.Stroke })
    end)

    button.MouseButton1Click:Connect(function()
        if element.Disabled then
            return
        end
        if opts.DoubleClick then
            if element._armed then
                restoreText()
                element:_Fire()
            else
                element._armed = true
                button.Text = opts.ConfirmText or "Click again to confirm"
                Tween(button, 0.15, { TextColor3 = Library.Theme.Warning })
                task.delay(2.5, function()
                    if element._armed and button.Parent then
                        restoreText()
                    end
                end)
            end
        else
            button.BackgroundColor3 = Library.Theme.Accent
            Tween(button, 0.3, { BackgroundColor3 = Library.Theme.Elevated })
            element:_Fire()
        end
    end)

    return element
end

function Section:AddLabel(opts)
    opts = Normalize(opts)
    local element, row = self:_NewElement("Label", opts, 0, true)
    Pad(row, 2, 0, 2, 6)
    local label = New("TextLabel", {
        Parent = row,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Text = opts.Text,
        TextWrapped = opts.Wrap ~= false,
        TextXAlignment = opts.Alignment or Enum.TextXAlignment.Left,
        Font = Enum.Font.Gotham,
        TextSize = 13,
    })
    Themed(label, { TextColor3 = opts.Muted and "TextMuted" or "Text" })
    element.Label = label
    function element:GetValue()
        return nil
    end
    return element
end

function Section:AddParagraph(opts)
    opts = Normalize(opts)
    local element, row = self:_NewElement("Paragraph", opts, 0, true)
    row.AutomaticSize = Enum.AutomaticSize.Y
    Pad(row, 2, 0, 4, 6)
    List(row, 2)
    local title = New("TextLabel", {
        Parent = row,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Text = opts.Text,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        LayoutOrder = 1,
    })
    Themed(title, { TextColor3 = "Text" })
    local body = New("TextLabel", {
        Parent = row,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Text = opts.Content or "",
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        LayoutOrder = 2,
    })
    Themed(body, { TextColor3 = "TextMuted" })
    element.Label = title
    element.Body = body
    element.SearchText = string.lower((opts.Text or "") .. " " .. (opts.Content or ""))
    function element:SetContent(text)
        body.Text = tostring(text)
    end
    function element:GetValue()
        return nil
    end
    return element
end

function Section:AddDivider(opts)
    opts = Normalize(opts)
    local element, row = self:_NewElement("Divider", opts, 14)
    local line = New("Frame", {
        Parent = row,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(1, 0, 0, 1),
    })
    Themed(line, { BackgroundColor3 = "Stroke" })
    if opts.Text ~= "" then
        local label = New("TextLabel", {
            Parent = row,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(0, 14),
            AutomaticSize = Enum.AutomaticSize.X,
            Text = opts.Text,
            Font = Enum.Font.GothamBold,
            TextSize = 11,
        })
        label.BackgroundTransparency = 0
        Themed(label, { BackgroundColor3 = "Elevated", TextColor3 = "TextMuted" })
        Pad(label, 0, 8, 0, 8)
        element.Label = label
    end
    function element:GetValue()
        return nil
    end
    return element
end

function Section:AddSpacer(height)
    local element = self:_NewElement("Spacer", { Text = "" }, height or 6)
    function element:GetValue()
        return nil
    end
    return element
end

function Section:AddTextbox(opts)
    opts = Normalize(opts)
    local hasLabel = opts.Text ~= ""
    local textbox, row = self:_NewElement("Textbox", opts, hasLabel and 54 or 30)
    textbox.Numeric = opts.Numeric == true
    textbox.Min = opts.Min
    textbox.Max = opts.Max
    textbox.Value = textbox.Numeric and (tonumber(opts.Default) or 0) or tostring(opts.Default or "")

    if hasLabel then
        textbox.Label = MakeLabel(row, opts.Text, UDim2.new(1, 0, 0, 18), UDim2.fromOffset(6, 0))
        textbox.Reserved = 0
    end

    local box = New("TextBox", {
        Parent = row,
        Position = UDim2.fromOffset(0, hasLabel and 22 or 0),
        Size = UDim2.new(1, 0, 0, 28),
        Text = tostring(textbox.Value),
        PlaceholderText = opts.Placeholder or "",
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    box.BackgroundTransparency = 0
    if opts.MaxLength then
        box.MaxVisibleGraphemes = -1
    end
    Themed(box, { BackgroundColor3 = "Surface", TextColor3 = "Text", PlaceholderColor3 = "TextMuted" })
    Corner(box, 6)
    local boxStroke = Stroke(box, "Stroke", 1, 0.2)
    Pad(box, 0, 10, 0, 10)
    textbox.Box = box

    box.Focused:Connect(function()
        Tween(boxStroke, 0.15, { Color = Library.Theme.Accent })
    end)

    function textbox:GetValue()
        return self.Value
    end

    function textbox:SetValue(value, silent)
        if self.Numeric then
            local number = tonumber(value)
            if not number then
                box.Text = tostring(self.Value)
                return
            end
            if self.Min then
                number = math.max(number, self.Min)
            end
            if self.Max then
                number = math.min(number, self.Max)
            end
            value = number
        else
            value = tostring(value or "")
            if opts.MaxLength and #value > opts.MaxLength then
                value = string.sub(value, 1, opts.MaxLength)
            end
        end
        local changed = value ~= self.Value
        self.Value = value
        box.Text = tostring(value)
        if changed then
            self:_Sync()
            if not silent then
                self:_Fire(value)
            end
        end
    end

    function textbox:Serialize()
        return self.Value
    end

    function textbox:Deserialize(data)
        self:SetValue(data)
    end

    box:GetPropertyChangedSignal("Text"):Connect(function()
        if textbox.Numeric then
            local cleaned = string.gsub(box.Text, "[^%d%.%-]", "")
            if cleaned ~= box.Text then
                box.Text = cleaned
                return
            end
        end
        if opts.MaxLength and #box.Text > opts.MaxLength then
            box.Text = string.sub(box.Text, 1, opts.MaxLength)
            return
        end
        if opts.Live then
            textbox:SetValue(box.Text)
        end
    end)

    box.FocusLost:Connect(function()
        Tween(boxStroke, 0.15, { Color = Library.Theme.Stroke })
        textbox:SetValue(box.Text)
    end)

    Library:_RegisterOption(textbox)
    return textbox
end

function Section:AddKeybind(opts)
    opts = Normalize(opts)
    local host, row = self:_NewElement("Keybind", opts, 30)
    host.Label = MakeLabel(row, opts.Text, UDim2.new(1, -70, 1, 0), UDim2.fromOffset(6, 0))
    host.Reserved = 70
    local keybind = Library:_BuildKeybind(self, row, opts, nil, true)
    -- The row owns visibility, tooltip and text; the keybind object owns value and callbacks.
    keybind.Root = row
    keybind.Label = host.Label
    keybind.Reserved = 70
    keybind.Blocker = host.Blocker
    for index, element in ipairs(self.Elements) do
        if element == host then
            self.Elements[index] = keybind
        end
    end
    keybind.SearchText = string.lower(opts.Text)
    keybind._hidden = host._hidden
    keybind._filtered = false
    keybind.Disabled = host.Disabled
    keybind.Tab = self.Tab
    return keybind
end

function Section:AddColorPicker(opts)
    opts = Normalize(opts)
    local host, row = self:_NewElement("ColorPicker", opts, 30)
    host.Label = MakeLabel(row, opts.Text, UDim2.new(1, -40, 1, 0), UDim2.fromOffset(6, 0))
    local picker = Library:_BuildColorPicker(self, row, opts, nil, true)
    picker.Root = row
    picker.Label = host.Label
    picker.Reserved = 40
    picker.Blocker = host.Blocker
    for index, element in ipairs(self.Elements) do
        if element == host then
            self.Elements[index] = picker
        end
    end
    picker.SearchText = string.lower(opts.Text)
    picker._hidden = host._hidden
    picker._filtered = false
    picker.Disabled = host.Disabled
    picker.Tab = self.Tab
    return picker
end

----------------------------------------------------------------------------------------------------
-- Tab class
----------------------------------------------------------------------------------------------------

local Tab = {}
Tab.__index = Tab

function Tab:_Paint(animate)
    local active = self.Active
    local hover = self.Hover
    local textColor = (active or hover) and Library.Theme.Text or Library.Theme.TextMuted
    local iconColor = active and Library.Theme.Accent or textColor
    local backgroundTransparency = active and 0.86 or (hover and 0.93 or 1)
    local indicatorSize = UDim2.fromOffset(3, active and 16 or 0)
    local dim = self._dim and 0.55 or 0

    if animate then
        Tween(self.Label, 0.18, { TextColor3 = textColor, TextTransparency = dim })
        Tween(self.Background, 0.18, { BackgroundTransparency = backgroundTransparency })
        Tween(self.Indicator, 0.22, { Size = indicatorSize })
        if self.Icon then
            Tween(self.Icon, 0.18, { ImageColor3 = iconColor, ImageTransparency = dim })
        end
    else
        self.Label.TextColor3 = textColor
        self.Label.TextTransparency = dim
        self.Background.BackgroundTransparency = backgroundTransparency
        self.Indicator.Size = indicatorSize
        if self.Icon then
            self.Icon.ImageColor3 = iconColor
            self.Icon.ImageTransparency = dim
        end
    end
end

function Tab:AddSection(opts)
    opts = type(opts) == "string" and { Name = opts } or (opts or {})
    local column
    if self.Columns == 1 then
        column = self.Left
    elseif opts.Side == "Right" then
        column = self.Right
    elseif opts.Side == "Left" then
        column = self.Left
    else
        column = (self._auto % 2 == 0) and self.Left or self.Right
        self._auto = self._auto + 1
    end

    local section = setmetatable({
        Tab = self,
        Name = opts.Name or "Section",
        Elements = {},
        Collapsed = false,
        _order = 1,
        _hidden = false,
    }, Section)

    column.Count = column.Count + 1
    local frame = New("Frame", {
        Name = section.Name,
        Parent = column.Scroll,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = column.Count,
    })
    Themed(frame, { BackgroundColor3 = "Elevated" })
    Corner(frame, 8)
    Stroke(frame, "Stroke", 1, 0.3)
    local frameLayout = List(frame, 0)
    frameLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    section.Frame = frame

    local header = New("TextButton", { Parent = frame, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 1 })
    local mark = New("Frame", {
        Parent = header,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(3, 14),
    })
    Themed(mark, { BackgroundColor3 = "Accent" })
    Corner(mark, 2)
    section.TitleLabel = MakeLabel(header, section.Name, UDim2.new(1, -44, 1, 0), UDim2.fromOffset(14, 0), Enum.Font.GothamBold, 12, "Text")
    section.Chevron = Chevron(header, UDim2.new(1, -20, 0.5, 0))

    section.Divider = New("Frame", {
        Parent = frame,
        Size = UDim2.new(1, -20, 0, 1),
        LayoutOrder = 2,
    })
    Themed(section.Divider, { BackgroundColor3 = "Stroke" })
    section.Container = New("Frame", {
        Parent = frame,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 3,
    })
    List(section.Container, 6)
    Pad(section.Container, 8, 10, 10, 10)

    header.MouseButton1Click:Connect(function()
        section:SetCollapsed(not section.Collapsed)
    end)

    table.insert(self.Sections, section)
    if opts.Collapsed then
        section:SetCollapsed(true)
    end
    return section
end

----------------------------------------------------------------------------------------------------
-- Window class
----------------------------------------------------------------------------------------------------

local Window = {}
Window.__index = Window

function Window:SetTitle(text)
    self.TitleLabel.Text = tostring(text)
end

function Window:SetSubtitle(text)
    self.SubtitleLabel.Text = tostring(text)
end

function Window:SetParticles(state)
    self.ParticlesEnabled = state and true or false
    for _, particle in ipairs(self.Particles) do
        particle.Frame.Visible = self.ParticlesEnabled
    end
end

function Window:SelectTab(target)
    if type(target) == "string" then
        for _, tab in ipairs(self.Tabs) do
            if tab.Name == target then
                target = tab
                break
            end
        end
    end
    if type(target) ~= "table" or target == self.ActiveTab then
        return
    end
    Library:_ClosePopup()
    local previousTab = self.ActiveTab
    self.ActiveTab = target
    if previousTab then
        previousTab.Active = false
        previousTab.Page.Visible = false
        previousTab:_Paint(true)
    end
    target.Active = true
    target.Page.Visible = true
    target.Page.Position = UDim2.fromOffset(0, 10)
    Tween(target.Page, 0.25, { Position = UDim2.fromOffset(0, 0) })
    target:_Paint(true)
end

function Window:AddTab(opts)
    opts = type(opts) == "string" and { Name = opts } or (opts or {})
    local tab = setmetatable({
        Window = self,
        Name = opts.Name or "Tab",
        Columns = opts.Columns == 1 and 1 or 2,
        Sections = {},
        Active = false,
        Hover = false,
        _auto = 0,
        _dim = false,
    }, Tab)

    local button = New("TextButton", {
        Parent = self.TabList,
        Size = UDim2.new(1, 0, 0, 34),
        LayoutOrder = #self.Tabs + 1,
    })
    tab.Button = button
    tab.Background = New("Frame", { Parent = button, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
    Themed(tab.Background, { BackgroundColor3 = "Accent" })
    Corner(tab.Background, 6)
    tab.Indicator = New("Frame", {
        Parent = button,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(3, 0),
    })
    Themed(tab.Indicator, { BackgroundColor3 = "Accent" })
    Corner(tab.Indicator, 2)

    local iconId = opts.Icon
    if type(iconId) == "string" and Library.Icons[iconId] then
        iconId = Library.Icons[iconId]
    elseif type(iconId) == "number" then
        iconId = "rbxassetid://" .. tostring(iconId)
    end
    if iconId then
        tab.Icon = New("ImageLabel", {
            Parent = button,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 12, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
            Image = iconId,
        })
    end
    tab.Label = New("TextLabel", {
        Parent = button,
        Position = UDim2.fromOffset(iconId and 36 or 14, 0),
        Size = UDim2.new(1, iconId and -40 or -18, 1, 0),
        Text = tab.Name,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })

    tab.Page = New("Frame", {
        Name = tab.Name,
        Parent = self.Content,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
    })

    local function makeColumn(position, size, paddingLeft, paddingRight)
        local scroll = New("ScrollingFrame", {
            Parent = tab.Page,
            Position = position,
            Size = size,
            BackgroundTransparency = 1,
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 3,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            MidImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
        })
        Themed(scroll, { ScrollBarImageColor3 = "Accent" })
        Pad(scroll, 12, paddingRight, 12, paddingLeft)
        List(scroll, 10)
        return { Scroll = scroll, Count = 0 }
    end

    if tab.Columns == 1 then
        tab.Left = makeColumn(UDim2.new(), UDim2.fromScale(1, 1), 12, 14)
        tab.Right = tab.Left
    else
        tab.Left = makeColumn(UDim2.new(), UDim2.fromScale(0.5, 1), 12, 6)
        tab.Right = makeColumn(UDim2.fromScale(0.5, 0), UDim2.fromScale(0.5, 1), 6, 14)
    end

    button.MouseEnter:Connect(function()
        tab.Hover = true
        tab:_Paint(true)
    end)
    button.MouseLeave:Connect(function()
        tab.Hover = false
        tab:_Paint(true)
    end)
    button.MouseButton1Click:Connect(function()
        self:SelectTab(tab)
    end)

    Library:_Hook(tab, function()
        tab:_Paint(false)
    end)

    table.insert(self.Tabs, tab)
    if not self.ActiveTab then
        self:SelectTab(tab)
    end
    return tab
end

function Window:_ApplySearch(query)
    query = string.lower(query or "")
    query = string.match(query, "^%s*(.-)%s*$")
    for _, tab in ipairs(self.Tabs) do
        local matches = 0
        for _, section in ipairs(tab.Sections) do
            local titleMatch = query ~= "" and string.find(string.lower(section.Name), query, 1, true) ~= nil
            for _, element in ipairs(section.Elements) do
                local hit = query == "" or titleMatch or (string.find(element.SearchText or "", query, 1, true) ~= nil)
                element._filtered = not hit
                if hit then
                    matches = matches + 1
                end
                if element.Root then
                    element.Root.Visible = (not element._hidden) and (not element._filtered)
                end
            end
            section:_Refresh()
        end
        tab._dim = query ~= "" and matches == 0
        tab:_Paint(true)
    end
end

function Window:SetVisible(state)
    state = state and true or false
    if state == self.Visible then
        return
    end
    self.Visible = state
    self._token = (self._token or 0) + 1
    local token = self._token
    Library:_ClosePopup()
    local frame = self.Frame
    if state then
        local target = self._shownPosition or frame.Position
        frame.Position = UDim2.new(target.X.Scale, target.X.Offset, target.Y.Scale, target.Y.Offset + 14)
        frame.Visible = true
        Tween(frame, 0.22, { Position = target })
    else
        self._shownPosition = frame.Position
        local target = frame.Position
        Tween(frame, 0.15, { Position = UDim2.new(target.X.Scale, target.X.Offset, target.Y.Scale, target.Y.Offset + 14) })
        task.delay(0.16, function()
            if self._token == token and not self.Visible and frame.Parent then
                frame.Visible = false
                frame.Position = self._shownPosition
            end
        end)
    end
end

function Window:SetMinimized(state)
    state = state and true or false
    if state == self.Minimized then
        return
    end
    self.Minimized = state
    Library:_ClosePopup()
    if state then
        self._fullSize = self.Frame.AbsoluteSize
        Tween(self.Frame, 0.25, { Size = UDim2.fromOffset(self._fullSize.X, self.TopBarHeight) })
        task.delay(0.25, function()
            if self.Minimized and self.Body.Parent then
                self.Body.Visible = false
            end
        end)
        if self.Grip then
            self.Grip.Visible = false
        end
    else
        self.Body.Visible = true
        Tween(self.Frame, 0.25, { Size = UDim2.fromOffset(self._fullSize.X, self._fullSize.Y) })
        if self.Grip then
            self.Grip.Visible = true
        end
    end
end

function Window:_Animate(dt, clock)
    if not self.Visible or self.Minimized then
        return
    end
    self.StrokeGradient.Rotation = (clock * -20) % 360
    self.OverlayGradient.Rotation = (clock * 15) % 360
    self.Overlay.Position = UDim2.fromScale(-0.5 + math.sin(clock * 0.2) * 0.1, -0.5 + math.cos(clock * 0.15) * 0.1)
    if not self.ParticlesEnabled then
        return
    end
    for _, particle in ipairs(self.Particles) do
        particle.Y = particle.Y + particle.Speed * dt
        if particle.Y > 1.1 then
            particle.Y = -0.1
            particle.X = math.random()
        end
        local x = particle.X + math.sin(clock * particle.SwaySpeed + particle.Phase) * particle.SwayAmount
        particle.Frame.Position = UDim2.fromScale(x, particle.Y)
    end
end

function Window:Destroy()
    for index, window in ipairs(Library.Windows) do
        if window == self then
            table.remove(Library.Windows, index)
            break
        end
    end
    Library:_ClosePopup()
    self.Frame:Destroy()
    if #Library.Windows == 0 then
        Library:Unload()
    end
end

function Window:BuildSettingsTab()
    local tab = self:AddTab({ Name = "Settings", Icon = "Settings" })
    Library:BuildMenuSection(tab, "Left")
    Library:BuildThemeSection(tab, "Right")
    Library:BuildConfigSection(tab, "Left")
    return tab
end

function Library:CreateWindow(opts)
    opts = opts or {}
    local topBarHeight = 52
    local sidebarWidth = 170

    local window = setmetatable({
        Tabs = {},
        ActiveTab = nil,
        Minimized = false,
        Visible = true,
        Particles = {},
        ParticlesEnabled = opts.Particles ~= false,
        TopBarHeight = topBarHeight,
    }, Window)

    local viewport = Viewport()
    local requested = opts.Size or Vector2.new(700, 460)
    local width = math.min(requested.X, viewport.X - 24)
    local height = math.min(requested.Y, viewport.Y - 24)
    local minimum = opts.MinSize or Vector2.new(520, 340)
    window.MinSize = Vector2.new(math.min(minimum.X, width), math.min(minimum.Y, height))
    window._fullSize = Vector2.new(width, height)

    if opts.ToggleKey then
        self.ToggleKey = opts.ToggleKey
    end
    if opts.Watermark then
        self:SetWatermark(opts.Watermark)
    end

    local frame = New("Frame", {
        Name = "Window",
        Parent = self.Gui,
        Size = UDim2.fromOffset(width, height),
        Position = UDim2.fromOffset(math.floor((viewport.X - width) / 2), math.floor((viewport.Y - height) / 2)),
        ClipsDescendants = true,
    })
    Themed(frame, { BackgroundColor3 = "Base" })
    Corner(frame, 10)
    window.Frame = frame

    local frameStroke = New("UIStroke", {
        Parent = frame,
        Thickness = 1.5,
        Transparency = 0.15,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
    window.StrokeGradient = New("UIGradient", { Parent = frameStroke, Rotation = 45 })
    self:_Hook(window.StrokeGradient, function()
        window.StrokeGradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, self.Theme.AccentDark),
            ColorSequenceKeypoint.new(0.5, self.Theme.Stroke),
            ColorSequenceKeypoint.new(1, self.Theme.Accent),
        })
    end)

    local background = New("Frame", {
        Name = "Background",
        Parent = frame,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
    })
    window.Overlay = New("Frame", {
        Parent = background,
        Size = UDim2.fromScale(2, 2),
        Position = UDim2.fromScale(-0.5, -0.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.92,
    })
    window.OverlayGradient = New("UIGradient", {
        Parent = window.Overlay,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(0.5, 1),
            NumberSequenceKeypoint.new(1, 0),
        }),
    })
    self:_Hook(window.OverlayGradient, function()
        window.OverlayGradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, self.Theme.AccentDark),
            ColorSequenceKeypoint.new(0.5, self.Theme.Base),
            ColorSequenceKeypoint.new(1, self.Theme.Accent),
        })
    end)

    local shine = New("Frame", {
        Parent = background,
        Size = UDim2.fromScale(1, 0.4),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.95,
    })
    New("UIGradient", {
        Parent = shine,
        Rotation = 90,
        Transparency = NumberSequence.new(0.8, 1),
    })

    local particleCount = opts.ParticleCount or 28
    for _ = 1, particleCount do
        local size = math.random(1, 3)
        local particleFrame = New("Frame", {
            Parent = background,
            Size = UDim2.fromOffset(size, size),
            BackgroundTransparency = math.random(40, 80) / 100,
            Visible = window.ParticlesEnabled,
        })
        Corner(particleFrame, 3)
        self:_Hook(particleFrame, function()
            particleFrame.BackgroundColor3 = self.Theme.Accent:Lerp(Color3.new(1, 1, 1), 0.4)
        end)
        table.insert(window.Particles, {
            Frame = particleFrame,
            X = math.random(),
            Y = math.random() * 1.2 - 0.1,
            Speed = math.random(40, 110) / 1000,
            SwaySpeed = math.random(10, 30) / 10,
            SwayAmount = math.random(1, 4) / 100,
            Phase = math.random() * math.pi * 2,
        })
    end

    -- Top bar -------------------------------------------------------------------------------------
    local topBar = New("Frame", {
        Name = "TopBar",
        Parent = frame,
        Size = UDim2.new(1, 0, 0, topBarHeight),
        BackgroundTransparency = 0.5,
    })
    Themed(topBar, { BackgroundColor3 = "Surface" })
    local topLine = New("Frame", {
        Parent = topBar,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 1),
    })
    Themed(topLine, { BackgroundColor3 = "Stroke" })

    local textOffset = 16
    if opts.ShowProfile ~= false then
        textOffset = 62
        local avatar = New("Frame", {
            Parent = topBar,
            Position = UDim2.fromOffset(14, 8),
            Size = UDim2.fromOffset(36, 36),
        })
        Themed(avatar, { BackgroundColor3 = "Base" })
        Corner(avatar, 18)
        Stroke(avatar, "Accent", 1.5, 0)
        local avatarImage = New("ImageLabel", { Parent = avatar, Size = UDim2.fromScale(1, 1) })
        Corner(avatarImage, 18)
        task.spawn(function()
            local ok, thumbnail = pcall(function()
                return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
            end)
            if ok and thumbnail and avatarImage.Parent then
                avatarImage.Image = thumbnail
            end
        end)
        local dot = New("Frame", {
            Parent = avatar,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(1, -4, 1, -4),
            Size = UDim2.fromOffset(10, 10),
        })
        Themed(dot, { BackgroundColor3 = "Success" })
        Corner(dot, 5)
        Stroke(dot, "Surface", 2, 0)
    end

    window.TitleLabel = MakeLabel(topBar, opts.Title or "Obsidian", UDim2.new(1, -textOffset - 90, 0, 18), UDim2.fromOffset(textOffset, 9), Enum.Font.GothamBold, 14, "Text")
    window.SubtitleLabel = MakeLabel(topBar, opts.Subtitle or ("@" .. LocalPlayer.Name), UDim2.new(1, -textOffset - 90, 0, 14), UDim2.fromOffset(textOffset, 28), Enum.Font.GothamMedium, 11, "TextMuted")

    local function makeBarButton(xOffset, hoverKey)
        local barButton = New("TextButton", {
            Parent = topBar,
            Position = UDim2.new(1, xOffset, 0, 12),
            Size = UDim2.fromOffset(28, 28),
        })
        barButton.BackgroundTransparency = 1
        Corner(barButton, 6)
        barButton.MouseEnter:Connect(function()
            barButton.BackgroundColor3 = Library.Theme[hoverKey]
            Tween(barButton, 0.15, { BackgroundTransparency = 0.8 })
        end)
        barButton.MouseLeave:Connect(function()
            Tween(barButton, 0.15, { BackgroundTransparency = 1 })
        end)
        return barButton
    end

    local minimizeButton = makeBarButton(-74, "Accent")
    local minimizeBar = New("Frame", {
        Parent = minimizeButton,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(12, 2),
    })
    Themed(minimizeBar, { BackgroundColor3 = "TextMuted" })
    Corner(minimizeBar, 1)

    local closeButton = makeBarButton(-40, "Danger")
    for _, angle in ipairs({ 45, -45 }) do
        local stick = New("Frame", {
            Parent = closeButton,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(14, 2),
            Rotation = angle,
        })
        Themed(stick, { BackgroundColor3 = "TextMuted" })
        Corner(stick, 1)
    end

    minimizeButton.MouseButton1Click:Connect(function()
        window:SetMinimized(not window.Minimized)
    end)
    closeButton.MouseButton1Click:Connect(function()
        if opts.OnClose then
            Library:_Safe(opts.OnClose)
        end
        if opts.CloseBehavior == "Hide" then
            Library:Toggle()
        else
            window:Destroy()
        end
    end)

    MakeDraggable(frame, topBar)

    -- Body ---------------------------------------------------------------------------------------
    local body = New("Frame", {
        Name = "Body",
        Parent = frame,
        Position = UDim2.fromOffset(0, topBarHeight),
        Size = UDim2.new(1, 0, 1, -topBarHeight),
        BackgroundTransparency = 1,
    })
    window.Body = body

    local sidebar = New("Frame", {
        Name = "Sidebar",
        Parent = body,
        Size = UDim2.new(0, sidebarWidth, 1, 0),
        BackgroundTransparency = 0.4,
    })
    Themed(sidebar, { BackgroundColor3 = "Surface" })
    local sidebarLine = New("Frame", {
        Parent = sidebar,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.new(0, 1, 1, 0),
    })
    Themed(sidebarLine, { BackgroundColor3 = "Stroke" })

    local searchHolder = New("Frame", {
        Parent = sidebar,
        Position = UDim2.fromOffset(10, 10),
        Size = UDim2.new(1, -20, 0, 28),
    })
    Themed(searchHolder, { BackgroundColor3 = "Base" })
    Corner(searchHolder, 6)
    Stroke(searchHolder, "Stroke", 1, 0.3)
    local searchBox = New("TextBox", {
        Parent = searchHolder,
        Size = UDim2.new(1, -16, 1, 0),
        Position = UDim2.fromOffset(8, 0),
        PlaceholderText = "Search...",
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextSize = 12,
    })
    Themed(searchBox, { TextColor3 = "Text", PlaceholderColor3 = "TextMuted" })
    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        window:_ApplySearch(searchBox.Text)
    end)

    window.TabList = New("ScrollingFrame", {
        Parent = sidebar,
        Position = UDim2.fromOffset(0, 48),
        Size = UDim2.new(1, 0, 1, -48 - 38),
        BackgroundTransparency = 1,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 0,
    })
    List(window.TabList, 2)
    Pad(window.TabList, 4, 8, 4, 8)

    local footer = New("TextLabel", {
        Parent = sidebar,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, -6),
        Size = UDim2.new(1, 0, 0, 28),
        Text = opts.Footer or "OBSIDIAN",
        Font = Enum.Font.GothamBlack,
        TextSize = 13,
        TextColor3 = Color3.new(1, 1, 1),
    })
    local footerGradient = New("UIGradient", { Parent = footer, Rotation = 15 })
    self:_Hook(footerGradient, function()
        footerGradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, self.Theme.Accent:Lerp(Color3.new(1, 1, 1), 0.35)),
            ColorSequenceKeypoint.new(0.5, self.Theme.Accent),
            ColorSequenceKeypoint.new(1, self.Theme.Info),
        })
    end)

    window.Content = New("Frame", {
        Name = "Content",
        Parent = body,
        Position = UDim2.fromOffset(sidebarWidth, 0),
        Size = UDim2.new(1, -sidebarWidth, 1, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
    })

    -- Resize grip --------------------------------------------------------------------------------
    if opts.Resizable ~= false then
        local grip = New("TextButton", {
            Name = "Grip",
            Parent = frame,
            AnchorPoint = Vector2.new(1, 1),
            Position = UDim2.new(1, -2, 1, -2),
            Size = UDim2.fromOffset(16, 16),
        })
        for _, offset in ipairs({ { 10, 10 }, { 6, 10 }, { 10, 6 } }) do
            local dot = New("Frame", {
                Parent = grip,
                Position = UDim2.fromOffset(offset[1], offset[2]),
                Size = UDim2.fromOffset(2, 2),
            })
            Themed(dot, { BackgroundColor3 = "TextMuted" })
            Corner(dot, 1)
        end
        window.Grip = grip
        grip.InputBegan:Connect(function(input)
            if not IsPress(input) or window.Minimized then
                return
            end
            local startPointer = PointerPosition(input)
            local startSize = frame.AbsoluteSize
            local moveConnection, endConnection
            moveConnection = UserInputService.InputChanged:Connect(function(change)
                if not IsMove(change) then
                    return
                end
                local delta = PointerPosition(change) - startPointer
                local view = Viewport()
                local origin = frame.AbsolutePosition
                local newWidth = math.clamp(startSize.X + delta.X, window.MinSize.X, math.max(window.MinSize.X, view.X - origin.X))
                local newHeight = math.clamp(startSize.Y + delta.Y, window.MinSize.Y, math.max(window.MinSize.Y, view.Y - origin.Y))
                frame.Size = UDim2.fromOffset(newWidth, newHeight)
                window._fullSize = Vector2.new(newWidth, newHeight)
            end)
            endConnection = UserInputService.InputEnded:Connect(function(finished)
                if IsPress(finished) then
                    moveConnection:Disconnect()
                    endConnection:Disconnect()
                end
            end)
        end)
    end

    table.insert(self.Windows, window)

    if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and opts.MobileButton ~= false then
        self:_BuildMobileButton()
    end

    return window
end

function Library:_BuildMobileButton()
    if self.MobileButton then
        return
    end
    local button = New("TextButton", {
        Name = "MobileToggle",
        Parent = self.Gui,
        Position = UDim2.fromOffset(16, 90),
        Size = UDim2.fromOffset(44, 44),
        Text = "UI",
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        ZIndex = 60,
    })
    button.BackgroundTransparency = 0
    Themed(button, { BackgroundColor3 = "Accent", TextColor3 = "Text" })
    Corner(button, 22)
    local moved = false
    MakeDraggable(button, button, {
        OnMove = function(delta)
            if delta.Magnitude > 6 then
                moved = true
            end
        end,
    })
    button.MouseButton1Click:Connect(function()
        if moved then
            moved = false
            return
        end
        Library:Toggle()
    end)
    self.MobileButton = button
end

function Library:Toggle()
    self.Visible = not self.Visible
    for _, window in ipairs(self.Windows) do
        window:SetVisible(self.Visible)
    end
end

function Library:SetToggleKey(keyCode)
    if typeof(keyCode) == "EnumItem" then
        self.ToggleKey = keyCode
    end
end

----------------------------------------------------------------------------------------------------
-- Configs
----------------------------------------------------------------------------------------------------

local function FilesystemReady()
    return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
        and type(isfolder) == "function" and type(makefolder) == "function"
        and type(listfiles) == "function" and type(delfile) == "function"
end

function Library:SetFolder(name)
    self.ConfigFolder = tostring(name)
end

function Library:SetIgnoredFlags(list)
    self.IgnoredFlags = {}
    for _, flag in ipairs(list) do
        self.IgnoredFlags[flag] = true
    end
end

function Library:_ConfigPath(name)
    return self.ConfigFolder .. "/configs/" .. name .. ".json"
end

function Library:_EnsureFolders()
    if not isfolder(self.ConfigFolder) then
        makefolder(self.ConfigFolder)
    end
    local configs = self.ConfigFolder .. "/configs"
    if not isfolder(configs) then
        makefolder(configs)
    end
end

local function CleanConfigName(name)
    name = tostring(name or "")
    name = string.gsub(name, '[\\/:*?"<>|]', "")
    name = string.match(name, "^%s*(.-)%s*$")
    if name == "" then
        return nil
    end
    return name
end

function Library:SaveConfig(name)
    if not FilesystemReady() then
        return false, "this executor does not expose the filesystem functions"
    end
    name = CleanConfigName(name)
    if not name then
        return false, "invalid config name"
    end
    local flags = {}
    for flag, option in pairs(self.Options) do
        if not self.IgnoredFlags[flag] and option.Serialize then
            flags[flag] = { Type = option.Type, Value = option:Serialize() }
        end
    end
    local ok, encoded = pcall(function()
        return HttpService:JSONEncode({ Version = 1, Flags = flags })
    end)
    if not ok then
        return false, "could not encode config: " .. tostring(encoded)
    end
    local written, err = pcall(function()
        self:_EnsureFolders()
        writefile(self:_ConfigPath(name), encoded)
    end)
    if not written then
        return false, tostring(err)
    end
    return true, name
end

function Library:LoadConfig(name)
    if not FilesystemReady() then
        return false, "this executor does not expose the filesystem functions"
    end
    name = CleanConfigName(name)
    if not name then
        return false, "invalid config name"
    end
    local path = self:_ConfigPath(name)
    if not isfile(path) then
        return false, "config '" .. name .. "' does not exist"
    end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(readfile(path))
    end)
    if not ok or type(data) ~= "table" or type(data.Flags) ~= "table" then
        return false, "config file is corrupted"
    end
    local applied, skipped = 0, 0
    for flag, entry in pairs(data.Flags) do
        local option = self.Options[flag]
        if option and option.Deserialize and type(entry) == "table" and option.Type == entry.Type and not self.IgnoredFlags[flag] then
            local success, err = pcall(option.Deserialize, option, entry.Value)
            if success then
                applied = applied + 1
            else
                skipped = skipped + 1
                warn("[Obsidian] could not apply flag '" .. tostring(flag) .. "': " .. tostring(err))
            end
        else
            skipped = skipped + 1
        end
    end
    return true, string.format("%d applied, %d skipped", applied, skipped)
end

function Library:DeleteConfig(name)
    if not FilesystemReady() then
        return false, "this executor does not expose the filesystem functions"
    end
    name = CleanConfigName(name)
    if not name then
        return false, "invalid config name"
    end
    local path = self:_ConfigPath(name)
    if not isfile(path) then
        return false, "config '" .. name .. "' does not exist"
    end
    local ok, err = pcall(delfile, path)
    if not ok then
        return false, tostring(err)
    end
    return true, name
end

function Library:ListConfigs()
    local result = {}
    if not FilesystemReady() then
        return result
    end
    local ok = pcall(function()
        self:_EnsureFolders()
        for _, path in ipairs(listfiles(self.ConfigFolder .. "/configs")) do
            local name = string.match(path, "([^/\\]+)%.json$")
            if name then
                table.insert(result, name)
            end
        end
    end)
    if not ok then
        return {}
    end
    table.sort(result)
    return result
end

function Library:SetAutoload(name)
    if not FilesystemReady() then
        return false, "this executor does not expose the filesystem functions"
    end
    name = CleanConfigName(name)
    if not name then
        return false, "invalid config name"
    end
    local ok, err = pcall(function()
        self:_EnsureFolders()
        writefile(self.ConfigFolder .. "/autoload.txt", name)
    end)
    if not ok then
        return false, tostring(err)
    end
    return true, name
end

function Library:GetAutoload()
    if not FilesystemReady() then
        return nil
    end
    local path = self.ConfigFolder .. "/autoload.txt"
    local ok, content = pcall(function()
        if isfile(path) then
            return readfile(path)
        end
        return nil
    end)
    if ok and content then
        return CleanConfigName(content)
    end
    return nil
end

function Library:LoadAutoload()
    local name = self:GetAutoload()
    if not name then
        return false, "no autoload config set"
    end
    return self:LoadConfig(name)
end

----------------------------------------------------------------------------------------------------
-- Prebuilt settings sections
----------------------------------------------------------------------------------------------------

function Library:BuildMenuSection(tab, side)
    local section = tab:AddSection({ Name = "Menu", Side = side })

    local menuKey = section:AddKeybind({
        Text = "Menu key",
        Flag = "ObsidianMenuKey",
        Default = self.ToggleKey.Name,
        Mode = "Press",
        Modes = { "Press" },
        ShowInList = false,
        Tooltip = "Key that shows or hides the interface",
    })
    menuKey:OnBindChanged(function(name)
        local bind = ParseBind(name)
        if bind and bind.Key then
            Library.ToggleKey = bind.Key
        else
            Library.ToggleKey = Enum.KeyCode.RightShift
            menuKey:SetBind("RightShift", true)
        end
    end)

    section:AddToggle({
        Text = "Watermark",
        Flag = "ObsidianWatermark",
        Default = false,
        Callback = function(value)
            Library:SetWatermarkVisible(value)
        end,
    })
    section:AddToggle({
        Text = "Keybind list",
        Flag = "ObsidianKeybindList",
        Default = false,
        Callback = function(value)
            Library:SetKeybindListVisible(value)
        end,
    })
    section:AddToggle({
        Text = "Particles",
        Flag = "ObsidianParticles",
        Default = tab.Window.ParticlesEnabled,
        Tooltip = "Disable on low-end devices to save frame time",
        Callback = function(value)
            for _, window in ipairs(Library.Windows) do
                window:SetParticles(value)
            end
        end,
    })
    section:AddButton({
        Text = "Unload interface",
        DoubleClick = true,
        Callback = function()
            Library:Unload()
        end,
    })
    return section
end

function Library:BuildThemeSection(tab, side)
    local section = tab:AddSection({ Name = "Theme", Side = side })
    local names = {}
    for name in pairs(self.Themes) do
        table.insert(names, name)
    end
    table.sort(names)

    local pickers = {}
    local pickerKeys = { "Accent", "AccentDark", "Base", "Surface", "Elevated", "Stroke", "Text", "TextMuted" }

    local themeDropdown = section:AddDropdown({
        Text = "Preset",
        Values = names,
        Default = self.ThemeName,
        Callback = function(value)
            if not value then
                return
            end
            Library:SetTheme(value)
            for _, key in ipairs(pickerKeys) do
                if pickers[key] then
                    pickers[key]:SetValue(Library.Theme[key], nil, true)
                end
            end
        end,
    })

    for _, key in ipairs(pickerKeys) do
        pickers[key] = section:AddColorPicker({
            Text = key,
            Flag = "ObsidianTheme" .. key,
            Default = self.Theme[key],
            Callback = function(color)
                Library.Theme[key] = color
                Library:UpdateTheme()
            end,
        })
    end
    return section, themeDropdown
end

function Library:BuildConfigSection(tab, side)
    local section = tab:AddSection({ Name = "Configs", Side = side })
    if not FilesystemReady() then
        section:AddLabel({ Text = "Config saving is unavailable: this executor does not expose readfile, writefile, listfiles, isfile, isfolder, makefolder and delfile.", Muted = true })
        return section
    end

    local nameBox = section:AddTextbox({ Text = "Config name", Placeholder = "my-config" })
    local listing = section:AddDropdown({ Text = "Configs", Values = self:ListConfigs(), Placeholder = "No config selected", AllowNull = true })
    local autoloadLabel = section:AddLabel({ Text = "Autoload: " .. (self:GetAutoload() or "none"), Muted = true })

    local function refresh()
        listing:SetValues(Library:ListConfigs())
        autoloadLabel:SetText("Autoload: " .. (Library:GetAutoload() or "none"))
    end

    local function report(ok, message, success)
        Library:Notify({
            Title = ok and success or "Config error",
            Content = tostring(message),
            Type = ok and "Success" or "Error",
        })
    end

    section:AddButton({
        Text = "Create config",
        Callback = function()
            local ok, message = Library:SaveConfig(nameBox:GetValue())
            report(ok, message, "Config saved")
            if ok then
                refresh()
                listing:SetValue(message, true)
            end
        end,
    })
    section:AddButton({
        Text = "Load selected",
        Callback = function()
            local selected = listing:GetValue()
            if not selected then
                report(false, "select a config first")
                return
            end
            local ok, message = Library:LoadConfig(selected)
            report(ok, message, "Config loaded")
        end,
    })
    section:AddButton({
        Text = "Overwrite selected",
        DoubleClick = true,
        Callback = function()
            local selected = listing:GetValue()
            if not selected then
                report(false, "select a config first")
                return
            end
            local ok, message = Library:SaveConfig(selected)
            report(ok, message, "Config overwritten")
        end,
    })
    section:AddButton({
        Text = "Delete selected",
        DoubleClick = true,
        Callback = function()
            local selected = listing:GetValue()
            if not selected then
                report(false, "select a config first")
                return
            end
            local ok, message = Library:DeleteConfig(selected)
            report(ok, message, "Config deleted")
            if ok then
                refresh()
            end
        end,
    })
    section:AddButton({
        Text = "Set as autoload",
        Callback = function()
            local selected = listing:GetValue()
            if not selected then
                report(false, "select a config first")
                return
            end
            local ok, message = Library:SetAutoload(selected)
            report(ok, message, "Autoload set")
            if ok then
                refresh()
            end
        end,
    })
    section:AddButton({
        Text = "Refresh list",
        Callback = refresh,
    })
    return section
end

----------------------------------------------------------------------------------------------------
-- Global input and render loop
----------------------------------------------------------------------------------------------------

function Library:_ProcessBinds(input, began)
    for _, keybind in ipairs(self.Keybinds) do
        if keybind.Bind and not keybind.Disabled and BindMatches(keybind.Bind, input) then
            if began then
                if keybind.Mode == "Toggle" then
                    keybind:SetState(not keybind.State)
                elseif keybind.Mode == "Hold" then
                    keybind:SetState(true)
                elseif keybind.Mode == "Press" then
                    keybind:_Fire(true)
                end
            elseif keybind.Mode == "Hold" then
                keybind:SetState(false)
            end
        end
    end
end

Library:_Connect(UserInputService.InputBegan, function(input, gameProcessed)
    if Library.Unloaded then
        return
    end

    if Library.Capturing then
        local keybind = Library.Capturing
        local bind = BindFromInput(input)
        if bind and (input.UserInputType == Enum.UserInputType.Keyboard or input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3) then
            Library.Capturing = nil
            if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
                keybind:SetBind(nil)
            else
                keybind:SetBind(bind.Name)
            end
            keybind:_StopListening()
        end
        return
    end

    if Library.ActivePopup and IsPress(input) then
        local pointer = PointerPosition(input)
        local popup = Library.ActivePopup
        if not IsInside(popup.Frame, pointer) and not IsInside(popup.Owner, pointer) then
            Library:_ClosePopup()
        end
    end

    if UserInputService:GetFocusedTextBox() then
        return
    end

    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Library.ToggleKey then
        Library:Toggle()
        return
    end

    if gameProcessed and input.UserInputType ~= Enum.UserInputType.Keyboard then
        return
    end
    Library:_ProcessBinds(input, true)
end)

Library:_Connect(UserInputService.InputEnded, function(input)
    if Library.Unloaded or Library.Capturing then
        return
    end
    Library:_ProcessBinds(input, false)
end)

Library:_Connect(RunService.RenderStepped, function(dt)
    if Library.Unloaded then
        return
    end
    local clock = os.clock()
    for _, window in ipairs(Library.Windows) do
        window:_Animate(dt, clock)
    end
    local popup = Library.ActivePopup
    if popup and popup.Update then
        popup.Update()
    end
    Library:_UpdateTooltip()
    Library:_UpdateWatermark(dt)
end)

----------------------------------------------------------------------------------------------------
-- Unload
----------------------------------------------------------------------------------------------------

function Library:Unload()
    if self.Unloaded then
        return
    end
    self.Unloaded = true
    for _, callback in ipairs(self.UnloadCallbacks) do
        self:_Safe(callback)
    end
    self:_ClosePopup()
    for _, connection in ipairs(self.Connections) do
        pcall(function()
            connection:Disconnect()
        end)
    end
    table.clear(self.Connections)
    table.clear(self.Keybinds)
    table.clear(self.Windows)
    table.clear(self.Notifications)
    if self.Gui then
        self.Gui:Destroy()
    end
    if Env.ObsidianLibrary == self then
        Env.ObsidianLibrary = nil
    end
end

Env.ObsidianLibrary = Library

return Library
