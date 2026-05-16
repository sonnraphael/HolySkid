local cloneref = (cloneref or clonereference or function(instance) return instance end)
local ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"))
local HttpService = cloneref(game:GetService("HttpService"))
local LocalPlayer = game:GetService("Players").LocalPlayer

-- [ 1. Rayfield UI Initialization ]
local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Window = Rayfield:CreateWindow({
   Name = "Wizard Alchemist",
   LoadingTitle = "Loading Script...",
   LoadingSubtitle = "by Gondal Gandul",
   ConfigurationSaving = {
      Enabled = true,
      FolderName = "WzrdAlch",
      FileName = "Config"
   }
})

-- [ 2. Configuration States ]
local Config = {
    AutoAttack = false,
    AutoPickup = false,
    AutoPerfect = false,
    MaxDistance = 100,
    MinHealthToStart = 100, 
    AttackCooldown = 0.2
}

-- [ 3. Remotes ]
local SkillEvent = ReplicatedStorage:WaitForChild("Msg"):WaitForChild("RemoteEvent"):WaitForChild("ReleaseGroupSkill")
local PickupEvent = ReplicatedStorage:WaitForChild("Msg"):WaitForChild("RemoteEvent"):WaitForChild("RemoteEvent")
local PotionRemote = ReplicatedStorage:WaitForChild("Msg"):WaitForChild("RemoteFunction"):WaitForChild("RemoteFunction")

-- [ 4. Logic: Auto Perfect Potion ]
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local method = getnamecallmethod()
    local args = {...}
    if Config.AutoPerfect and self == PotionRemote and method == "InvokeServer" then
        if args[1] == "炼药" or args[1] == "\xE7\x82\xBC\xE8\x8D\xAF" then
            if type(args[2]) == "table" then
                args[2].gameScore = 100
                return oldNamecall(self, args[1], args[2])
            end
        end
    end
    return oldNamecall(self, ...)
end)

-- [ 5. Logic: Auto Attack ]
local currentTarget = nil

local function isTargetStillValid(target)
    if target and target.Parent and target:FindFirstChild("Humanoid") and target:FindFirstChild("HumanoidRootPart") then
        local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if myRoot and target.Humanoid.Health > 0 then
            local dist = (myRoot.Position - target.HumanoidRootPart.Position).Magnitude
            return dist <= (Config.MaxDistance + 20)
        end
    end
    return false
end

local function findNewTarget()
    local monsterFolder = workspace:FindFirstChild("Monster")
    if not monsterFolder then return nil end
    
    local closest, shortestDist = nil, Config.MaxDistance
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end

    for _, monster in pairs(monsterFolder:GetChildren()) do
        local hum = monster:FindFirstChild("Humanoid")
        local root = monster:FindFirstChild("HumanoidRootPart")
        
        if hum and root and hum.Health >= Config.MinHealthToStart then
            local dist = (myRoot.Position - root.Position).Magnitude
            if dist <= shortestDist then
                shortestDist = dist
                closest = monster
            end
        end
    end
    return closest
end

task.spawn(function()
    while true do
        if Config.AutoAttack then
            if not isTargetStillValid(currentTarget) then
                currentTarget = findNewTarget()
            end

            if currentTarget then
                pcall(function()
                    local targetRoot = currentTarget.HumanoidRootPart
                    SkillEvent:FireServer(4, {
                        ["targetCF"] = targetRoot.CFrame,
                        ["releaseCF"] = targetRoot.CFrame,
                        ["moveDirectionStr"] = "Forward",
                        ["clientPredictCastId"] = HttpService:GenerateGUID(false),
                        ["characterType"] = "Player",
                        ["characterId"] = LocalPlayer.UserId,
                        ["trackTargetId"] = tostring(currentTarget.Name)
                    })
                end)
            end
        end
        task.wait(Config.AttackCooldown)
    end
end)

-- [ 6. Logic: Auto Pickup ]
task.spawn(function()
    while true do
        if Config.AutoPickup then
            local drops = workspace:FindFirstChild("Drops")
            if drops then
                for _, item in pairs(drops:GetDescendants()) do
                    if item:IsA("Vector3Value") then
                        pcall(function() PickupEvent:FireServer("pick", tostring(item.Name)) end)
                    end
                end
            end
        end
        task.wait(1)
    end
end)

-- [ 7. UI Elements ]
local MainTab = Window:CreateTab("Main Features", 4483362458)

MainTab:CreateSection("Automations")

MainTab:CreateToggle({
   Name = "Hit Aura",
   CurrentValue = false,
   Flag = "ToggleAttack",
   Callback = function(Value) Config.AutoAttack = Value end,
})

MainTab:CreateToggle({
   Name = "Auto Pickup",
   CurrentValue = false,
   Flag = "TogglePickup",
   Callback = function(Value) Config.AutoPickup = Value end,
})

MainTab:CreateToggle({
   Name = "Auto Perfect Potion",
   CurrentValue = false,
   Flag = "TogglePerfect",
   Callback = function(Value) Config.AutoPerfect = Value end,
})

MainTab:CreateSection("Combat Settings")

MainTab:CreateSlider({
   Name = "Attack Range",
   Range = {10, 200},
   Increment = 5,
   Suffix = "Studs",
   CurrentValue = 100,
   Flag = "SliderRange",
   Callback = function(Value) Config.MaxDistance = Value end,
})

MainTab:CreateInput({
   Name = "Target Start HP (Minimum)",
   PlaceholderText = "Masukkan Angka (Contoh: 1000)",
   RemoveTextAfterFocusLost = false,
   Callback = function(Text)
      local num = tonumber(Text)
      if num then
         Config.MinHealthToStart = num
         Rayfield:Notify({
            Title = "HP Set",
            Content = "Target HP Minimal diatur ke: " .. num,
            Duration = 2
         })
      else
         Rayfield:Notify({
            Title = "Invalid Input",
            Content = "Harap masukkan angka saja!",
            Duration = 2
         })
      end
   end,
})

MainTab:CreateSlider({
   Name = "Attack Speed (Cooldown)",
   Range = {0.05, 1},
   Increment = 0.05,
   Suffix = "Sec",
   CurrentValue = 0.2,
   Flag = "SliderSpeed",
   Callback = function(Value) Config.AttackCooldown = Value end,
})

Rayfield:LoadConfiguration()