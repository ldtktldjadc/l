-- Starlight_Empty_Test.lua
-- Minimal official Starlight Interface Suite window only (no toggles, no sliders, no buttons)

local Starlight = loadstring(game:HttpGet("https://raw.githubusercontent.com/Nebula-Softworks/Starlight-Interface-Suite/master/Source.lua"))()

local Window = Starlight:CreateWindow({
    Name = "Starlight Empty",
    Subtitle = "Test",
    LoadingEnabled = false,
    BuildWarnings = false,
    InterfaceAdvertisingPrompts = false,
})

local TabSection = Window:CreateTabSection("TEST", true)
TabSection:CreateTab({ Name = "Main", Columns = 1 }, "MainTab")
