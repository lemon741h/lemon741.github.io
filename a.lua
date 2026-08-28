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

-- GUI親を安全に取得
local function getGuiParent()
    local success, hui = pcall(function()
        return gethui()
    end)
    if success and hui then
        return hui
    end
    local pg = player:FindFirstChild("PlayerGui")
    if pg then
        return pg
    end
    return game:GetService("CoreGui")
end

-- 既存GUIを全削除
local function destroyOldGui()
    local parents = {
        player:FindFirstChild("PlayerGui"),
        game:GetService("CoreGui")
    }
    local success, hui = pcall(function() return gethui() end)
    if success and hui then
        table.insert(parents, hui)
    end
    for _, parent in ipairs(parents) do
        if parent then
            local old = parent:FindFirstChild("MusouMobileGUI")
            if old then
                old:Destroy()
            end
        end
    end
end

destroyOldGui()

-- GUI作成
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MusouMobileGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999999
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Enabled = true
ScreenGui.Parent = getGuiParent()

local MainFrame = Instance.new("Frame")
MainFrame.Name = "Main"
MainFrame.Size = UDim2.new(0, 240, 0, 360)
MainFrame.Position = UDim2.new(0.5, -120, 1, -380) -- 画面下部中央（モバイルで押しやすい）
MainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
MainFrame.BackgroundTransparency = 0.1
MainFrame.BorderSizePixel = 0
MainFrame.Visible = true
MainFrame.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 16)
UICorner.Parent = MainFrame

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 40)
Title.BackgroundTransparency = 1
Title.Text = "無双スクリプト"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 22
Title.Font = Enum.Font.GothamBold
Title.Parent = MainFrame

local function createButton(text, posY, color)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.88, 0, 0, 48)
    btn.Position = UDim2.new(0.06, 0, 0, posY)
    btn.BackgroundColor3 = color
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 18
    btn.Font = Enum.Font.GothamBold
    btn.Parent = MainFrame

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = btn

    return btn
end

local FlyBtn = createButton("空飛ぶ : OFF", 50, Color3.fromRGB(40, 120, 220))
local SpeedBtn = createButton("速度速い : OFF", 108, Color3.fromRGB(40, 180, 90))
local ESPBtn = createButton("ESP : OFF", 166, Color3.fromRGB(180, 80, 220))
local TPBtn = createButton("敵に瞬間移動", 224, Color3.fromRGB(220, 140, 40))
local KillBtn = createButton("即死オーラ : OFF", 282, Color3.fromRGB(200, 40, 40))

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

Notify("無双スクリプト", "メニューは画面の下にあります", 5)
