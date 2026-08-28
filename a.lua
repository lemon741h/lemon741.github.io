local StarterGui = game:GetService("StarterGui")
local function Notify(title, text, duration)
    StarterGui:SetCore("SendNotification", {
        Title = title,
        Text = text,
        Duration = duration
    })
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer

local flying = false
local speedEnabled = false
local espEnabled = false
local killAuraEnabled = false
local flySpeed = 120
local walkSpeed = 100
local normalSpeed = 16
local killRange = 15
local bodyVelocity = nil
local bodyGyro = nil
local flyConnection = nil
local espFolder = nil
local espConnection = nil
local killConnection = nil

local function getHRP()
    local char = player.Character
    if char then
        return char:FindFirstChild("HumanoidRootPart")
    end
    return nil
end

local function getHumanoid()
    local char = player.Character
    if char then
        return char:FindFirstChildOfClass("Humanoid")
    end
    return nil
end

local function stopFly()
    flying = false
    if flyConnection then
        flyConnection:Disconnect()
        flyConnection = nil
    end
    if bodyVelocity then
        bodyVelocity:Destroy()
        bodyVelocity = nil
    end
    if bodyGyro then
        bodyGyro:Destroy()
        bodyGyro = nil
    end
    local hum = getHumanoid()
    if hum then
        hum.PlatformStand = false
    end
end

local function startFly()
    local hrp = getHRP()
    local hum = getHumanoid()
    if not hrp or not hum then return end

    stopFly()
    flying = true
    hum.PlatformStand = true

    bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bodyVelocity.Velocity = Vector3.zero
    bodyVelocity.Parent = hrp

    bodyGyro = Instance.new("BodyGyro")
    bodyGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
    bodyGyro.P = 9e4
    bodyGyro.Parent = hrp

    flyConnection = RunService.Heartbeat:Connect(function()
        if not flying or not hrp or not hrp.Parent then
            stopFly()
            return
        end
        local cam = workspace.CurrentCamera
        local moveDir = hum.MoveDirection
        local look = cam.CFrame.LookVector
        local right = cam.CFrame.RightVector
        local velocity = Vector3.zero

        if moveDir.Magnitude > 0 then
            velocity = (look * moveDir.Z * -1 + right * moveDir.X) * flySpeed
        end

        bodyVelocity.Velocity = velocity + Vector3.new(0, moveDir.Y * flySpeed * 0.8, 0)
        bodyGyro.CFrame = cam.CFrame
    end)
end

local function setSpeed(enabled)
    local hum = getHumanoid()
    if not hum then return end
    if enabled then
        hum.WalkSpeed = walkSpeed
    else
        hum.WalkSpeed = normalSpeed
    end
end

-- ESP関連
local function clearESP()
    if espFolder then
        espFolder:Destroy()
        espFolder = nil
    end
end

local function createESP(plr)
    if plr == player then return end
    if not espFolder then return end

    local char = plr.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = plr.Name .. "_Highlight"
    highlight.Adornee = char
    highlight.FillColor = Color3.fromRGB(255, 50, 50)
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.5
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = espFolder

    local billboard = Instance.new("BillboardGui")
    billboard.Name = plr.Name .. "_Tag"
    billboard.Adornee = hrp
    billboard.Size = UDim2.new(0, 200, 0, 50)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = espFolder

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = plr.Name
    nameLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
    nameLabel.TextStrokeTransparency = 0.3
    nameLabel.TextSize = 16
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.Parent = billboard

    local distLabel = Instance.new("TextLabel")
    distLabel.Size = UDim2.new(1, 0, 0.5, 0)
    distLabel.Position = UDim2.new(0, 0, 0.5, 0)
    distLabel.BackgroundTransparency = 1
    distLabel.Text = "0m"
    distLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    distLabel.TextStrokeTransparency = 0.3
    distLabel.TextSize = 14
    distLabel.Font = Enum.Font.Gotham
    distLabel.Parent = billboard

    local conn
    conn = RunService.Heartbeat:Connect(function()
        if not espEnabled or not hrp or not hrp.Parent or not player.Character then
            if conn then conn:Disconnect() end
            return
        end
        local myHRP = player.Character:FindFirstChild("HumanoidRootPart")
        if myHRP then
            local dist = (myHRP.Position - hrp.Position).Magnitude
            distLabel.Text = string.format("%.0fm", dist)
        end
    end)
end

local function refreshESP()
    clearESP()
    if not espEnabled then return end

    espFolder = Instance.new("Folder")
    espFolder.Name = "MusouESP"
    espFolder.Parent = game:GetService("CoreGui")

    for _, plr in ipairs(Players:GetPlayers()) do
        createESP(plr)
    end
end

local function startESP()
    espEnabled = true
    refreshESP()

    if espConnection then
        espConnection:Disconnect()
    end
    espConnection = Players.PlayerAdded:Connect(function(plr)
        plr.CharacterAdded:Connect(function()
            task.wait(0.5)
            if espEnabled then
                createESP(plr)
            end
        end)
    end)

    for _, plr in ipairs(Players:GetPlayers()) do
        plr.CharacterAdded:Connect(function()
            task.wait(0.5)
            if espEnabled then
                createESP(plr)
            end
        end)
    end
end

local function stopESP()
    espEnabled = false
    clearESP()
    if espConnection then
        espConnection:Disconnect()
        espConnection = nil
    end
end

-- 敵に瞬間移動
local function tpToNearestEnemy()
    local myHRP = getHRP()
    if not myHRP then
        Notify("瞬間移動", "キャラクターが見つかりません", 2)
        return
    end

    local closestHRP = nil
    local closestDist = math.huge

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr \~= player and plr.Character then
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local dist = (myHRP.Position - hrp.Position).Magnitude
                if dist < closestDist then
                    closestDist = dist
                    closestHRP = hrp
                end
            end
        end
    end

    if closestHRP then
        myHRP.CFrame = closestHRP.CFrame * CFrame.new(0, 0, 3)
        Notify("瞬間移動", "一番近い敵の近くにTPしました", 2)
    else
        Notify("瞬間移動", "敵が見つかりません", 2)
    end
end

-- 即死オーラ
local function startKillAura()
    killAuraEnabled = true
    if killConnection then
        killConnection:Disconnect()
    end
    killConnection = RunService.Heartbeat:Connect(function()
        if not killAuraEnabled then return end
        local myHRP = getHRP()
        if not myHRP then return end

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr \~= player and plr.Character then
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                if hrp and hum and hum.Health > 0 then
                    local dist = (myHRP.Position - hrp.Position).Magnitude
                    if dist <= killRange then
                        hum.Health = 0
                    end
                end
            end
        end
    end)
end

local function stopKillAura()
    killAuraEnabled = false
    if killConnection then
        killConnection:Disconnect()
        killConnection = nil
    end
end

-- 既存GUI削除（再実行対策）
local oldGui = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("MusouMobileGUI")
if oldGui then
    oldGui:Destroy()
end

-- GUI作成
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MusouMobileGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = player:WaitForChild("PlayerGui")

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 220, 0, 340)
MainFrame.Position = UDim2.new(0.5, -110, 0.5, -170)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
MainFrame.BackgroundTransparency = 0.15
MainFrame.BorderSizePixel = 0
MainFrame.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 14)
UICorner.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 36)
Title.BackgroundTransparency = 1
Title.Text = "無双スクリプト"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 20
Title.Font = Enum.Font.GothamBold
Title.Parent = MainFrame

local FlyBtn = Instance.new("TextButton")
FlyBtn.Size = UDim2.new(0.85, 0, 0, 42)
FlyBtn.Position = UDim2.new(0.075, 0, 0, 48)
FlyBtn.BackgroundColor3 = Color3.fromRGB(40, 120, 220)
FlyBtn.Text = "空飛ぶ : OFF"
FlyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
FlyBtn.TextSize = 18
FlyBtn.Font = Enum.Font.GothamBold
FlyBtn.Parent = MainFrame

local FlyCorner = Instance.new("UICorner")
FlyCorner.CornerRadius = UDim.new(0, 10)
FlyCorner.Parent = FlyBtn

local SpeedBtn = Instance.new("TextButton")
SpeedBtn.Size = UDim2.new(0.85, 0, 0, 42)
SpeedBtn.Position = UDim2.new(0.075, 0, 0, 100)
SpeedBtn.BackgroundColor3 = Color3.fromRGB(40, 180, 90)
SpeedBtn.Text = "速度速い : OFF"
SpeedBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SpeedBtn.TextSize = 18
SpeedBtn.Font = Enum.Font.GothamBold
SpeedBtn.Parent = MainFrame

local SpeedCorner = Instance.new("UICorner")
SpeedCorner.CornerRadius = UDim.new(0, 10)
SpeedCorner.Parent = SpeedBtn

local ESPBtn = Instance.new("TextButton")
ESPBtn.Size = UDim2.new(0.85, 0, 0, 42)
ESPBtn.Position = UDim2.new(0.075, 0, 0, 152)
ESPBtn.BackgroundColor3 = Color3.fromRGB(180, 80, 220)
ESPBtn.Text = "ESP : OFF"
ESPBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ESPBtn.TextSize = 18
ESPBtn.Font = Enum.Font.GothamBold
ESPBtn.Parent = MainFrame

local ESPCorner = Instance.new("UICorner")
ESPCorner.CornerRadius = UDim.new(0, 10)
ESPCorner.Parent = ESPBtn

local TPBtn = Instance.new("TextButton")
TPBtn.Size = UDim2.new(0.85, 0, 0, 42)
TPBtn.Position = UDim2.new(0.075, 0, 0, 204)
TPBtn.BackgroundColor3 = Color3.fromRGB(220, 140, 40)
TPBtn.Text = "敵に瞬間移動"
TPBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
TPBtn.TextSize = 18
TPBtn.Font = Enum.Font.GothamBold
TPBtn.Parent = MainFrame

local TPCorner = Instance.new("UICorner")
TPCorner.CornerRadius = UDim.new(0, 10)
TPCorner.Parent = TPBtn

local KillBtn = Instance.new("TextButton")
KillBtn.Size = UDim2.new(0.85, 0, 0, 42)
KillBtn.Position = UDim2.new(0.075, 0, 0, 256)
KillBtn.BackgroundColor3 = Color3.fromRGB(200, 40, 40)
KillBtn.Text = "即死オーラ : OFF"
KillBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
KillBtn.TextSize = 18
KillBtn.Font = Enum.Font.GothamBold
KillBtn.Parent = MainFrame

local KillCorner = Instance.new("UICorner")
KillCorner.CornerRadius = UDim.new(0, 10)
KillCorner.Parent = KillBtn

FlyBtn.MouseButton1Click:Connect(function()
    if flying then
        stopFly()
        FlyBtn.Text = "空飛ぶ : OFF"
        FlyBtn.BackgroundColor3 = Color3.fromRGB(40, 120, 220)
        Notify("空飛ぶ", "OFFにしました", 2)
    else
        startFly()
        FlyBtn.Text = "空飛ぶ : ON"
        FlyBtn.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
        Notify("空飛ぶ", "ONにしました", 2)
    end
end)

SpeedBtn.MouseButton1Click:Connect(function()
    speedEnabled = not speedEnabled
    setSpeed(speedEnabled)
    if speedEnabled then
        SpeedBtn.Text = "速度速い : ON"
        SpeedBtn.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
        Notify("速度", "高速モード ON", 2)
    else
        SpeedBtn.Text = "速度速い : OFF"
        SpeedBtn.BackgroundColor3 = Color3.fromRGB(40, 180, 90)
        Notify("速度", "通常速度に戻しました", 2)
    end
end)

ESPBtn.MouseButton1Click:Connect(function()
    if espEnabled then
        stopESP()
        ESPBtn.Text = "ESP : OFF"
        ESPBtn.BackgroundColor3 = Color3.fromRGB(180, 80, 220)
        Notify("ESP", "OFFにしました", 2)
    else
        startESP()
        ESPBtn.Text = "ESP : ON"
        ESPBtn.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
        Notify("ESP", "ONにしました", 2)
    end
end)

TPBtn.MouseButton1Click:Connect(function()
    tpToNearestEnemy()
end)

KillBtn.MouseButton1Click:Connect(function()
    if killAuraEnabled then
        stopKillAura()
        KillBtn.Text = "即死オーラ : OFF"
        KillBtn.BackgroundColor3 = Color3.fromRGB(200, 40, 40)
        Notify("即死オーラ", "OFFにしました", 2)
    else
        startKillAura()
        KillBtn.Text = "即死オーラ : ON"
        KillBtn.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
        Notify("即死オーラ", "ONにしました（近づくだけで倒せる）", 2)
    end
end)

-- リスポーン対応
player.CharacterAdded:Connect(function()
    task.wait(1)
    if speedEnabled then
        setSpeed(true)
    end
    if flying then
        startFly()
    end
    if espEnabled then
        refreshESP()
    end
    if killAuraEnabled then
        startKillAura()
    end
end)

Notify("無双スクリプト", "メニュー表示完了", 3)
