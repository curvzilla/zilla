-- // =====================================================
-- //         Simple Roblox Camera Aimbot (Camlock) - Source
-- //              Activated by Keybind 'E'
-- //         Works in most FPS games like Da Hood
-- // =====================================================

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

-- Locals
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local Mouse = LocalPlayer:GetMouse()

-- Settings (edit these to change behavior globally—updates apply next time users load)
local Settings = {
    Enabled = true,              -- Master toggle for the entire script
    Keybind = Enum.KeyCode.E,    -- Press this to toggle (change to Q, etc.)
    HitPart = "Head",            -- "Head", "HumanoidRootPart", "Torso", or "Random" for varied hits
    Smoothness = 0.1,            -- 0 = instant snap, 1 = no movement (higher = slower lerp)
    FOV = 200,                   -- Pixel radius for targeting (lower = stricter aim)
    Prediction = 0.13,           -- Velocity multiplier for moving targets (adjust for ping/games)
    CheckVisible = true,         -- Skip walls? (false = aim through walls)
    CheckTeam = true,            -- Ignore teammates? (false = aim at everyone)
    CheckKnocked = true,         -- Ignore downed players? (false = aim at corpses)
    AutoToggleOff = false,       -- Auto-disable after X seconds? Set to time in seconds or false
    RandomHitOffset = Vector3.new(0, 0, 0)  -- Add random offset to hit position (e.g., Vector3.new(0.5, 0, 0.5) for slight randomization)
}

-- Variables
local IsToggled = false
local Target = nil
local ToggleTimer = 0

-- Utility Functions
local function IsValidTarget(player)
    if player == LocalPlayer then return false end
    local char = player.Character
    if not char or not char:FindFirstChild("Humanoid") or not char:FindFirstChild("HumanoidRootPart") then return false end
    if Settings.CheckKnocked and char.Humanoid.Health <= 0 then return false end
    if Settings.CheckTeam and player.Team == LocalPlayer.Team then return false end
    return true
end

local function IsVisible(part)
    if not Settings.CheckVisible then return true end
    local params = RaycastParams.new()
    params.FilterDescendantsInstances = {LocalPlayer.Character}
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ray = Workspace:Raycast(Camera.CFrame.Position, (part.Position - Camera.CFrame.Position).Unit * 5000, params)
    return ray and ray.Instance and ray.Instance:IsDescendantOf(part.Parent)
end

local function GetHitPart(char)
    if Settings.HitPart == "Random" then
        local parts = {"Head", "HumanoidRootPart", "UpperTorso", "LowerTorso"}
        return char:FindFirstChild(parts[math.random(1, #parts)]) or char.HumanoidRootPart
    end
    return char:FindFirstChild(Settings.HitPart) or char.HumanoidRootPart
end

local function GetClosestPlayer()
    local closestDist = Settings.FOV
    local closestPlayer = nil
    local closestPart = nil

    for _, player in ipairs(Players:GetPlayers()) do
        if not IsValidTarget(player) then continue end
        local char = player.Character
        local part = GetHitPart(char)
        local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
        if not onScreen then continue end

        local dist = (Vector2.new(screenPos.X, screenPos.Y) - Vector2.new(Mouse.X, Mouse.Y)).Magnitude
        if dist < closestDist then
            if IsVisible(part) then
                closestDist = dist
                closestPlayer = player
                closestPart = part
            end
        end
    end

    return closestPlayer, closestPart
end

-- Toggle Logic
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Settings.Keybind then
        IsToggled = not IsToggled
        if IsToggled and Settings.AutoToggleOff then
            ToggleTimer = tick() + Settings.AutoToggleOff
        end
        print(IsToggled and "Camlock Enabled" or "Camlock Disabled")
    end
end)

-- Main Loop
RunService.RenderStepped:Connect(function(delta)
    if not Settings.Enabled or not IsToggled then
        Target = nil
        return
    end

    if Settings.AutoToggleOff and tick() > ToggleTimer then
        IsToggled = false
        print("Camlock Auto-Disabled")
        return
    end

    local player, part = GetClosestPlayer()
    if player and part then
        Target = part
        local velocity = part.Velocity * Settings.Prediction
        local offset = Settings.RandomHitOffset  -- Apply randomization if set
        local targetPos = part.Position + velocity + offset
        local currentCFrame = Camera.CFrame
        local goalCFrame = CFrame.lookAt(currentCFrame.Position, targetPos)
        Camera.CFrame = currentCFrame:Lerp(goalCFrame, Settings.Smoothness)
    else
        Target = nil
    end
end)

print("Camlock source loaded successfully.")
