-- 耗 Pro v2.0 · deta · 收费版全功能
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local CALLIGRAPHY_ID = "rbxassetid://0" -- [待确认] 草书“耗”贴图ID
local LICENSE_KEY = "HAONB"

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "HaoPanel"; gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = true; gui.DisplayOrder = 999
gui.Parent = player:WaitForChild("PlayerGui")

local function makeCard(parent, size, pos, radius)
    local f = Instance.new("Frame")
    f.Size = size; f.Position = pos
    f.BackgroundColor3 = Color3.fromRGB(28,28,30); f.BackgroundTransparency = 0.22
    f.BorderSizePixel = 0; f.Parent = parent
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, radius); c.Parent = f
    local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(255,255,255); s.Transparency = 0.68; s.Thickness = 1; s.Parent = f
    local g = Instance.new("UIGradient"); g.Rotation = 90
    g.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255,255,255)),
        ColorSequenceKeypoint.new(0.35, Color3.fromRGB(200,215,255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255,255,255)),
    })
    g.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.58),
        NumberSequenceKeypoint.new(0.5, 0.96),
        NumberSequenceKeypoint.new(1, 1),
    })
    g.Parent = f
    return f
end

local function clamp(v, lo, hi)
    if v < lo then return lo elseif v > hi then return hi else return v end
end

local function getChar()
    local c = player.Character
    if not c then return nil end
    return c, c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
end

local state = {
    start = os.clock(), ops = 0, authed = false, ready = false,
    autoClick = false, god = false, speed = 1, jump = 1,
    fly = false, noclip = false, esp = false, night = false,
    autoCollect = false, infJump = false, spin = false,
    flySpeed = 50, flyBV = nil, flyBG = nil,
    espFolder = nil, origAmbient = Lighting.Ambient, origOutdoor = Lighting.OutdoorAmbient,
    spinConn = nil, infJumpConn = nil,
}

local AntiBan = {
    enabled = true, warns = 0, mode = "normal",
    baseSpeed = 16, baseJumpPower = 50, baseJumpHeight = 7.2,
    speedCap = 48, jumpCap = 125, hpCap = 100000,
    positionMinY = -200, positionMaxY = 50000,
    suspiciousNames = {"AntiCheat","AC","Kick","Ban","Detector","Guard","Shield","Sentinel"},
}

local HighRisk = {
    detected = false, reason = "",
    placeId = game.PlaceId,
    gameName = (function()
        local ok, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId).Name end)
        return ok and info or ""
    end)(),
    blacklistNames = {
        "Blox Fruits","Adopt Me","Pet Simulator","Murder Mystery","Doors",
        "Arsenal","Jailbreak","Da Hood","Rate My Avatar","PLS DONATE",
    },
    blacklistIds = {}, -- [待确认] 填高危 PlaceId
    riskyKeywords = {"Anti","Detect","Guard","Shield","Sentinel","Ban","Kick"},
    enterDelay = 1.0,
}

-- 公告条
local notice = makeCard(gui, UDim2.new(0, 250, 0, 52), UDim2.new(0, 40, 0, 62), 18)
local calligraphy = Instance.new("ImageLabel")
calligraphy.Size = UDim2.new(0, 44, 0, 44); calligraphy.Position = UDim2.new(0, 8, 0.5, -22)
calligraphy.BackgroundTransparency = 1; calligraphy.Image = CALLIGRAPHY_ID
calligraphy.ScaleType = Enum.ScaleType.Fit; calligraphy.Parent = notice

local noticeText = Instance.new("TextLabel")
noticeText.Text = "耗 · 未授权"; noticeText.Font = Enum.Font.SFProText; noticeText.TextSize = 14
noticeText.TextColor3 = Color3.fromRGB(255,255,255); noticeText.TextXAlignment = Enum.TextXAlignment.Left
noticeText.Size = UDim2.new(1, -62, 1, 0); noticeText.Position = UDim2.new(0, 56, 0, 0)
noticeText.BackgroundTransparency = 1; noticeText.Parent = notice

-- 卡密卡片
local authCard = makeCard(gui, UDim2.new(0, 250, 0, 150), UDim2.new(0, 40, 0, 128), 22)
local authTitle = Instance.new("TextLabel")
authTitle.Text = "卡密验证"; authTitle.Font = Enum.Font.SFProText; authTitle.TextSize = 17
authTitle.TextColor3 = Color3.fromRGB(255,255,255); authTitle.TextXAlignment = Enum.TextXAlignment.Left
authTitle.Size = UDim2.new(1, -24, 0, 24); authTitle.Position = UDim2.new(0, 12, 0, 10)
authTitle.BackgroundTransparency = 1; authTitle.Parent = authCard

local authInput = Instance.new("TextBox")
authInput.PlaceholderText = "输入卡密"; authInput.Font = Enum.Font.SFProText; authInput.TextSize = 14
authInput.TextColor3 = Color3.fromRGB(255,255,255); authInput.PlaceholderColor3 = Color3.fromRGB(160,160,170)
authInput.BackgroundColor3 = Color3.fromRGB(44,44,48); authInput.BackgroundTransparency = 0.15
authInput.BorderSizePixel = 0; authInput.ClearTextOnFocus = false
authInput.Size = UDim2.new(1, -24, 0, 36); authInput.Position = UDim2.new(0, 12, 0, 42); authInput.Parent = authCard
local ic = Instance.new("UICorner"); ic.CornerRadius = UDim.new(0, 12); ic.Parent = authInput

local authBtn = Instance.new("TextButton")
authBtn.Text = "验证"; authBtn.Font = Enum.Font.SFProText; authBtn.TextSize = 14
authBtn.TextColor3 = Color3.fromRGB(255,255,255); authBtn.BackgroundColor3 = Color3.fromRGB(0,122,255)
authBtn.BackgroundTransparency = 0.12; authBtn.BorderSizePixel = 0; authBtn.AutoButtonColor = false
authBtn.Size = UDim2.new(0, 100, 0, 32); authBtn.Position = UDim2.new(0, 12, 0, 100); authBtn.Parent = authCard
local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 14); bc.Parent = authBtn

local authMsg = Instance.new("TextLabel")
authMsg.Text = ""; authMsg.Font = Enum.Font.SFProText; authMsg.TextSize = 13
authMsg.TextColor3 = Color3.fromRGB(255,69,58); authMsg.TextXAlignment = Enum.TextXAlignment.Left
authMsg.Size = UDim2.new(1, -130, 0, 32); authMsg.Position = UDim2.new(0, 122, 0, 100)
authMsg.BackgroundTransparency = 1; authMsg.Parent = authCard

-- 主卡片
local card = makeCard(gui, UDim2.new(0, 280, 0, 560), UDim2.new(0, 40, 0, 128), 22)
card.Active = true; card.Draggable = true; card.Visible = false

local inner = Instance.new("Frame")
inner.Size = UDim2.new(1, -24, 1, -20); inner.Position = UDim2.new(0, 12, 0, 10)
inner.BackgroundTransparency = 1; inner.Parent = card

local title = Instance.new("TextLabel")
title.Text = "耗 Pro"; title.Font = Enum.Font.SFProText; title.TextSize = 17
title.TextColor3 = Color3.fromRGB(255,255,255); title.TextXAlignment = Enum.TextXAlignment.Left
title.Size = UDim2.new(1, 0, 0, 24); title.BackgroundTransparency = 1; title.Parent = inner

local body = Instance.new("TextLabel")
body.Font = Enum.Font.SFProText; body.TextSize = 12; body.TextColor3 = Color3.fromRGB(235,235,245)
body.TextXAlignment = Enum.TextXAlignment.Left; body.TextYAlignment = Enum.TextYAlignment.Top
body.Size = UDim2.new(1, 0, 0, 54); body.Position = UDim2.new(0, 0, 0, 26)
body.BackgroundTransparency = 1; body.Parent = inner

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, 0, 1, -86); scroll.Position = UDim2.new(0, 0, 0, 86)
scroll.BackgroundTransparency = 1; scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4; scroll.ScrollBarImageColor3 = Color3.fromRGB(255,255,255)
scroll.CanvasSize = UDim2.new(0, 0, 0, 0); scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = inner
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8); layout.SortOrder = Enum.SortOrder.LayoutOrder; layout.Parent = scroll

local function uptime()
    local s = math.floor(os.clock() - state.start)
    return string.format("%02d:%02d:%02d", math.floor(s/3600), math.floor((s%3600)/60), s%60)
end

local function refresh()
    body.Text = string.format("运行 %s · 操作 %d · 内存 %d KB\n防封 %s(%s) · 警告 %d%s",
        uptime(), state.ops, math.floor(collectgarbage("count")),
        AntiBan.enabled and "运行中" or "已关闭", AntiBan.mode, AntiBan.warns,
        HighRisk.detected and ("\n高危: " .. HighRisk.reason) or "")
end

local function makeToggle(text, order, getter, setter)
    local b = Instance.new("TextButton")
    b.Text = text; b.Font = Enum.Font.SFProText; b.TextSize = 14
    b.TextColor3 = Color3.fromRGB(255,255,255)
    b.BackgroundColor3 = Color3.fromRGB(58,58,62); b.BackgroundTransparency = 0.15
    b.BorderSizePixel = 0; b.AutoButtonColor = false
    b.Size = UDim2.new(1, 0, 0, 34); b.LayoutOrder = order; b.Parent = scroll
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = b
    local function paint()
        b.BackgroundColor3 = getter() and Color3.fromRGB(0,122,255) or Color3.fromRGB(58,58,62)
    end
    b.MouseButton1Click:Connect(function() setter(not getter()); paint() end)
    paint()
    return b, paint
end

local function makeButton(text, order, onClick)
    local b = Instance.new("TextButton")
    b.Text = text; b.Font = Enum.Font.SFProText; b.TextSize = 14
    b.TextColor3 = Color3.fromRGB(255,255,255); b.BackgroundColor3 = Color3.fromRGB(58,58,62)
    b.BackgroundTransparency = 0.15; b.BorderSizePixel = 0; b.AutoButtonColor = false
    b.Size = UDim2.new(1, 0, 0, 34); b.LayoutOrder = order; b.Parent = scroll
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = b
    b.MouseButton1Click:Connect(onClick)
    return b
end

local function makeInput(placeholder, order, onDone)
    local t = Instance.new("TextBox")
    t.PlaceholderText = placeholder; t.Text = ""
    t.Font = Enum.Font.SFProText; t.TextSize = 14
    t.TextColor3 = Color3.fromRGB(255,255,255); t.PlaceholderColor3 = Color3.fromRGB(160,160,170)
    t.BackgroundColor3 = Color3.fromRGB(44,44,48); t.BackgroundTransparency = 0.15
    t.BorderSizePixel = 0; t.ClearTextOnFocus = false
    t.Size = UDim2.new(1, 0, 0, 34); t.LayoutOrder = order; t.Parent = scroll
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 12); c.Parent = t
    t.FocusLost:Connect(function(enter)
        if enter then
            local n = tonumber((t.Text or ""):match("[%d%.]+"))
            if n then onDone(n) end
            t.Text = ""
        end
    end)
    return t
end

-- ===== 功能实现 =====
local function startFly()
    local char, hum, hrp = getChar()
    if not char or not hum or not hrp then return end
    hum.PlatformStand = true
    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(1e5, 1e5, 1e5); bv.Velocity = Vector3.zero
    bv.Parent = hrp
    local bg = Instance.new("BodyGyro")
    bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5); bg.P = 1e4; bg.D = 100
    bg.CFrame = hrp.CFrame; bg.Parent = hrp
    state.flyBV = bv; state.flyBG = bg
end

local function stopFly()
    local _, hum, hrp = getChar()
    if hum then hum.PlatformStand = false end
    if state.flyBV then state.flyBV:Destroy(); state.flyBV = nil end
    if state.flyBG then state.flyBG:Destroy(); state.flyBG = nil end
end

local function toggleNoclip()
    local char, hum, hrp = getChar()
    if not char or not hrp then return end
    if state.noclip then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = true end
        end
    else
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end
end

local function toggleESP()
    if state.esp then
        if state.espFolder then state.espFolder:Destroy(); state.espFolder = nil end
        return
    end
    local folder = Instance.new("Folder"); folder.Name = "HaoESP"; folder.Parent = gui
    state.espFolder = folder
    local function add(p)
        if not p:IsA("Player") or p == player then return end
        local char = p.Character
        local head = char and char:FindFirstChild("Head")
        if not head then return end
        local bb = Instance.new("BillboardGui")
        bb.Size = UDim2.new(0, 120, 0, 40); bb.StudsOffset = Vector3.new(0, 3, 0)
        bb.AlwaysOnTop = true; bb.Parent = head
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 1, 0); lbl.BackgroundTransparency = 1
        lbl.TextColor3 = Color3.fromRGB(255, 80, 80); lbl.TextSize = 14
        lbl.Font = Enum.Font.SFProText; lbl.Text = p.Name; lbl.Parent = bb
        folder:AddChild(bb)
    end
    for _, p in ipairs(Players:GetPlayers()) do add(p) end
    Players.PlayerAdded:Connect(add)
end

local function toggleNight()
    state.night = not state.night
    if state.night then
        Lighting.Ambient = Color3.fromRGB(180,180,180)
        Lighting.OutdoorAmbient = Color3.fromRGB(180,180,180)
        Lighting.Brightness = 3
    else
        Lighting.Ambient = state.origAmbient
        Lighting.OutdoorAmbient = state.origOutdoor
        Lighting.Brightness = 2
    end
end

local function teleportRandom()
    local _, _, hrp = getChar()
    if not hrp then return end
    local x = math.random(-500, 500); local z = math.random(-500, 500)
    hrp.CFrame = CFrame.new(x, 50, z)
end

local function teleportAllToMe()
    local _, _, hrp = getChar()
    if not hrp then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            local h = p.Character:FindFirstChild("HumanoidRootPart")
            if h then h.CFrame = hrp.CFrame + Vector3.new(math.random(-3,3), 0, math.random(-3,3)) end
        end
    end
end

local function autoCollectLoop()
    task.spawn(function()
        while state.autoCollect and state.authed do
            task.wait(0.3)
            pcall(function()
                local _, _, hrp = getChar()
                if not hrp then return end
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("BasePart") and obj:FindFirstChild("TouchInterest") then
                        hrp.CFrame = obj.CFrame
                    end
                end
            end)
        end
    end)
end

-- ===== 控件 =====
makeToggle("自动点击", 1, function() return state.autoClick end, function(v) state.autoClick = v end)
makeToggle("无敌模式", 2, function() return state.god end, function(v)
    state.god = v
    local _, hum = getChar()
    if hum then hum.MaxHealth = v and 100000 or 100; hum.Health = hum.MaxHealth end
end)
makeToggle("顶尖防封", 3, function() return AntiBan.enabled end, function(v)
    AntiBan.enabled = v
    if not v then AntiBan.warns = 0; AntiBan.mode = "normal" end
end)
makeToggle("飞行模式", 4, function() return state.fly end, function(v)
    state.fly = v
    if v then startFly() else stopFly() end
end)
makeToggle("无碰撞穿墙", 5, function() return state.noclip end, function(v)
    state.noclip = v
    toggleNoclip()
end)
makeToggle("ESP 透视", 6, function() return state.esp end, function(v)
    state.esp = v
    toggleESP()
end)
makeToggle("夜视", 7, function() return state.night end, function(v) toggleNight() end)
makeToggle("自动收集", 8, function() return state.autoCollect end, function(v)
    state.autoCollect = v
    if v then autoCollectLoop() end
end)
makeToggle("无限跳跃", 9, function() return state.infJump end, function(v)
    state.infJump = v
    if v then
        state.infJumpConn = UIS.JumpRequest:Connect(function()
            local _, hum = getChar()
            if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
        end)
    else
        if state.infJumpConn then state.infJumpConn:Disconnect(); state.infJumpConn = nil end
    end
end)
makeToggle("角色旋转", 10, function() return state.spin end, function(v)
    state.spin = v
    if v then
        state.spinConn = RunService.RenderStepped:Connect(function()
            local _, _, hrp = getChar()
            if hrp then hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(10), 0) end
        end)
    else
        if state.spinConn then state.spinConn:Disconnect(); state.spinConn = nil end
    end
end)

makeInput("飞行速度（默认50）", 11, function(n) state.flySpeed = clamp(n, 10, 500) end)
makeInput("速度倍率（默认1）", 12, function(n) state.speed = clamp(n, 0.5, 3) end)
makeInput("跳跃倍率（默认1）", 13, function(n) state.jump = clamp(n, 0.5, 2.5) end)

makeButton("传送回出生点", 14, function()
    local _, _, hrp = getChar()
    local sp = workspace:FindFirstChildOfClass("SpawnLocation")
    if hrp and sp then hrp.CFrame = sp.CFrame + Vector3.new(0, 4, 0) end
end)
makeButton("随机传送", 15, teleportRandom)
makeButton("所有玩家拉到我身边", 16, teleportAllToMe)
makeButton("重置统计", 17, function()
    state.start = os.clock(); state.ops = 0; refresh()
end)

-- ===== 防封模块 =====
local function markWarn(reason)
    AntiBan.warns = AntiBan.warns + 1
    if AntiBan.warns >= 5 and AntiBan.mode == "normal" then AntiBan.mode = "cautious"
    elseif AntiBan.warns >= 12 and AntiBan.mode == "cautious" then AntiBan.mode = "lockdown" end
end

local function degrade()
    local _, hum = getChar()
    if not hum then return end
    state.autoClick = false; state.god = false; state.speed = 1; state.jump = 1
    hum.WalkSpeed = AntiBan.baseSpeed
    if hum.UseJumpPower then hum.JumpPower = AntiBan.baseJumpPower else hum.JumpHeight = AntiBan.baseJumpHeight end
    hum.MaxHealth = 100; hum.Health = 100
end

local function checkHealth(hum)
    local cap = AntiBan.mode == "lockdown" and 1000 or AntiBan.hpCap
    if hum.MaxHealth > cap or hum.MaxHealth <= 0 then hum.MaxHealth = cap; hum.Health = cap; markWarn("hp") end
    if hum.Health <= 0 then hum.Health = hum.MaxHealth; markWarn("dead") end
end

local function checkMovement(hum)
    local sCap = AntiBan.mode == "lockdown" and 24 or (AntiBan.mode == "cautious" and 32 or AntiBan.speedCap)
    local jCap = AntiBan.mode == "lockdown" and 75 or (AntiBan.mode == "cautious" and 100 or AntiBan.jumpCap)
    if hum.WalkSpeed > sCap then hum.WalkSpeed = sCap; markWarn("speed") end
    if hum.UseJumpPower and hum.JumpPower > jCap then hum.JumpPower = jCap; markWarn("jump") end
end

local function checkPosition(hrp)
    if not hrp then return end
    local p = hrp.Position
    if p.Y < AntiBan.positionMinY or p.Y > AntiBan.positionMaxY or p.X ~= p.X or p.Z ~= p.Z then
        local sp = workspace:FindFirstChildOfClass("SpawnLocation")
        if sp then hrp.CFrame = sp.CFrame + Vector3.new(0, 4, 0) end
        markWarn("pos")
    end
end

local function checkSuspicious()
    local function scan(root)
        for _, obj in ipairs(root:GetChildren()) do
            local n = obj.Name
            for _, key in ipairs(AntiBan.suspiciousNames) do
                if string.find(n, key, 1, true) then return true end
            end
            if obj:IsA("Script") or obj:IsA("LocalScript") then
                if string.find(n, "Anti", 1, true) or string.find(n, "Detect", 1, true) then return true end
            end
        end
        return false
    end
    if scan(workspace) or scan(game) then
        markWarn("ac")
        if AntiBan.mode ~= "lockdown" then AntiBan.mode = "lockdown" end
        degrade()
        return true
    end
    return false
end

local remoteBudget = {}
local function throttleRemotes()
    local t = os.clock()
    for _, obj in ipairs(game:GetDescendants()) do
        if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
            local key = obj:GetFullName()
            remoteBudget[key] = remoteBudget[key] or { count = 0, ts = t }
            if t - remoteBudget[key].ts > 1 then remoteBudget[key].count = 0; remoteBudget[key].ts = t end
            remoteBudget[key].count = remoteBudget[key].count + 1
            if remoteBudget[key].count > 60 then markWarn("remote"); degrade() end
        end
    end
end

local function antiBanTick()
    if not AntiBan.enabled or not state.authed then return end
    local _, hum, hrp = getChar()
    if not hum then return end
    pcall(checkHealth, hum)
    pcall(checkMovement, hum)
    pcall(checkPosition, hrp)
    pcall(checkSuspicious)
    pcall(throttleRemotes)
    if hrp and math.random() < 0.15 then
        hrp.CFrame = hrp.CFrame * CFrame.new(math.random(-1,1)*0.01, 0, math.random(-1,1)*0.01)
    end
end

task.spawn(function()
    while true do
        task.wait(0.15 + math.random() * 0.2)
        pcall(antiBanTick)
    end
end)

-- ===== 高危检测 =====
local function isHighRisk()
    for _, n in ipairs(HighRisk.blacklistNames) do
        if string.find(HighRisk.gameName, n, 1, true) then HighRisk.reason = "name:" .. n; return true end
    end
    for _, id in ipairs(HighRisk.blacklistIds) do
        if HighRisk.placeId == id then HighRisk.reason = "placeId:" .. tostring(id); return true end
    end
    local function scan(root)
        for _, obj in ipairs(root:GetChildren()) do
            local nm = obj.Name
            for _, kw in ipairs(HighRisk.riskyKeywords) do
                if string.find(nm, kw, 1, true) then return true, nm end
            end
        end
        return false
    end
    local hit, nm = scan(workspace)
    if not hit then hit, nm = scan(game) end
    if hit then HighRisk.reason = "obj:" .. tostring(nm); return true end
    local remoteCount = 0
    for _, obj in ipairs(game:GetDescendants()) do
        if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
            remoteCount = remoteCount + 1
            if remoteCount > 200 then HighRisk.reason = "remoteCount>200"; return true end
        end
    end
    return false
end

local function activateHighRiskProtection()
    if isHighRisk() then
        HighRisk.detected = true
        AntiBan.enabled = true
        AntiBan.mode = "cautious"
        state.autoClick = false; state.god = false; state.speed = 1; state.jump = 1
        noticeText.Text = "耗 · 高危·防封自动开启"
        return true
    end
    return false
end

-- ===== 验证 =====
local function tryAuth()
    local input = (authInput.Text or ""):gsub("%s+", ""):upper()
    if input == LICENSE_KEY then
        state.authed = true
        authCard.Visible = false
        card.Visible = true
        noticeText.Text = "耗 · 已授权"
        activateHighRiskProtection()
        task.delay(HighRisk.enterDelay, function()
            state.ready = true
            refresh()
        end)
    else
        authMsg.Text = "卡密错误"
        authInput.Text = ""
    end
end
authBtn.MouseButton1Click:Connect(tryAuth)
authInput.FocusLost:Connect(function(enter) if enter then tryAuth() end end)

-- ===== 主循环 =====
RunService.RenderStepped:Connect(function(dt)
    if not state.authed or not state.ready then return end
    refresh()
    local _, hum, hrp = getChar()
    if not hum then return end

    if state.god then
        local cap = AntiBan.enabled and (AntiBan.mode == "lockdown" and 1000 or AntiBan.hpCap) or math.huge
        hum.MaxHealth = cap; hum.Health = cap
    end

    if state.fly and state.flyBV and state.flyBG and hrp then
        local dir = Vector3.zero
        local cam = workspace.CurrentCamera
        if cam then
            local move = hum.MoveDirection
            dir = (cam.CFrame.LookVector * move.Z + cam.CFrame.RightVector * move.X)
            if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
            if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir = dir - Vector3.new(0, 1, 0) end
        end
        state.flyBV.Velocity = dir * state.flySpeed
    else
        hum.WalkSpeed = AntiBan.baseSpeed * state.speed
        if hum.UseJumpPower then hum.JumpPower = AntiBan.baseJumpPower * state.jump
        else hum.JumpHeight = AntiBan.baseJumpHeight * state.jump end
    end

    if state.noclip then
        local c = player.Character
        if c then
            for _, part in ipairs(c:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = false end
            end
        end
    end

    if state.autoClick then state.ops = state.ops + 1 end
end)

_G.耗 = {
    bump = function(n) state.ops = state.ops + (n or 1) end,
    reset = function() state.start = os.clock(); state.ops = 0 end,
    toggle = function()
        notice.Visible = not notice.Visible
        if state.authed then card.Visible = not card.Visible else authCard.Visible = not authCard.Visible end
    end,
}
