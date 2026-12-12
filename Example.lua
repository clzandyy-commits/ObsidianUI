--[[
    Obsidian UI Library, usage example.
    Place ObsidianUI.lua in your executor workspace folder, or replace the loader line
    with your own hosted raw URL.
]]

local Library = loadstring(readfile("ObsidianUI.lua"))()

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local Window = Library:CreateWindow({
    Title = "Obsidian",
    Subtitle = "Example build",
    Footer = "OBSIDIAN TEAM",
    Size = Vector2.new(700, 460),
    ToggleKey = Enum.KeyCode.RightShift,
    Watermark = "Obsidian",
})

Library:SetFolder("ObsidianExample")

----------------------------------------------------------------------------------------------------
-- Combat tab: toggles with add-ons, sliders, dropdowns
----------------------------------------------------------------------------------------------------

local Combat = Window:AddTab({ Name = "Combat", Icon = "Combat" })

local Assist = Combat:AddSection({ Name = "Assist" })

local assistToggle = Assist:AddToggle({
    Text = "Enabled",
    Flag = "AssistEnabled",
    Default = false,
    Tooltip = "Master switch for this section",
    Callback = function(value)
        print("Assist enabled:", value)
    end,
})
assistToggle:AddKeybind({
    Flag = "AssistKey",
    Default = "MB2",
    Mode = "Hold",
    Callback = function(state)
        print("Assist key state:", state)
    end,
})
assistToggle:AddColorPicker({
    Flag = "AssistColor",
    Default = Color3.fromRGB(138, 43, 226),
    Callback = function(color)
        print("Assist color:", color)
    end,
})

Assist:AddSlider({
    Text = "Field of view",
    Flag = "AssistFov",
    Min = 10,
    Max = 360,
    Default = 90,
    Suffix = " deg",
    Callback = function(value)
        print("FOV:", value)
    end,
})
Assist:AddSlider({
    Text = "Smoothing",
    Flag = "AssistSmoothing",
    Min = 0,
    Max = 1,
    Default = 0.35,
    Rounding = 2,
})
Assist:AddDropdown({
    Text = "Target part",
    Flag = "AssistPart",
    Values = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" },
    Default = "Head",
})
Assist:AddDropdown({
    Text = "Ignore list",
    Flag = "AssistIgnore",
    Values = { "Friends", "Team", "Dead", "Invisible" },
    Multi = true,
    Default = { "Friends", "Team" },
})

local Extra = Combat:AddSection({ Name = "Extra", Side = "Right" })
Extra:AddLabel({ Text = "Labels wrap automatically and can be muted.", Muted = true })
Extra:AddParagraph({ Text = "Paragraph", Content = "A title with a longer description underneath. Useful for explaining an option in a few lines." })
Extra:AddDivider({ Text = "ACTIONS" })
Extra:AddButton({
    Text = "Normal button",
    Callback = function()
        Library:Notify({ Title = "Button", Content = "The button was pressed.", Type = "Success" })
    end,
})
Extra:AddButton({
    Text = "Dangerous button (confirm)",
    DoubleClick = true,
    Callback = function()
        Library:Notify({ Title = "Confirmed", Content = "Second click received.", Type = "Warning", Duration = 5 })
    end,
})
Extra:AddTextbox({
    Text = "Label text",
    Flag = "ExtraText",
    Default = "hello",
    Placeholder = "type here",
    Callback = function(value)
        print("Text:", value)
    end,
})
Extra:AddTextbox({
    Text = "Number (0 to 100)",
    Flag = "ExtraNumber",
    Numeric = true,
    Min = 0,
    Max = 100,
    Default = 25,
})

----------------------------------------------------------------------------------------------------
-- Player tab: single column page with a real effect on the local character
----------------------------------------------------------------------------------------------------

local Player = Window:AddTab({ Name = "Player", Icon = "Player", Columns = 1 })
local Movement = Player:AddSection({ Name = "Movement" })

local function humanoid()
    local character = LocalPlayer.Character
    return character and character:FindFirstChildOfClass("Humanoid")
end

Movement:AddSlider({
    Text = "Walk speed",
    Flag = "WalkSpeed",
    Min = 16,
    Max = 100,
    Default = 16,
    Callback = function(value)
        local target = humanoid()
        if target then
            target.WalkSpeed = value
        end
    end,
})
Movement:AddSlider({
    Text = "Jump power",
    Flag = "JumpPower",
    Min = 50,
    Max = 200,
    Default = 50,
    Callback = function(value)
        local target = humanoid()
        if target then
            target.UseJumpPower = true
            target.JumpPower = value
        end
    end,
})
Movement:AddButton({
    Text = "Reset to defaults",
    Callback = function()
        Library.Options.WalkSpeed:SetValue(16)
        Library.Options.JumpPower:SetValue(50)
    end,
})

----------------------------------------------------------------------------------------------------
-- Settings tab: menu, theme and config sections are prebuilt
----------------------------------------------------------------------------------------------------

Window:BuildSettingsTab()

Library:OnUnload(function()
    print("Obsidian example unloaded")
end)

Library:Notify({
    Title = "Obsidian " .. Library.Version,
    Content = "Press RightShift to hide or show the menu.",
    Type = "Info",
})

-- Loads the config marked as autoload, if there is one. Call this after every element exists.
Library:LoadAutoload()
