llocal Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Drawing = Drawing

local ESP = { Players = {}, Items = {} }
local ESP_Active = false

-- Цветовая схема
local COLOR_GREEN_HP = Color3.fromRGB(0, 255, 100)
local COLOR_MURDER = Color3.fromRGB(255, 0, 0)
local COLOR_HIDER = Color3.fromRGB(0, 100, 255)

-- Список предметов в Ink Game
local TARGET_ITEMS = {
    ["landmine"] = {Name = "💥 [MINE]", Color = COLOR_MURDER},
    ["beartrap"] = {Name = "🪤 [BEAR TRAP]", Color = Color3.fromRGB(255, 100, 0)},
    ["banana"] = {Name = "🍌 [BANANA PEEL]", Color = Color3.fromRGB(255, 255, 0)},
    ["bandage"] = {Name = "❤️ [MEDKIT]", Color = COLOR_GREEN_HP},
    ["gundrop"] = {Name = "⭐ [GUN DROP]", Color = Color3.fromRGB(255, 215, 0)},
    ["normalgun"] = {Name = "🔫 [WEAPON]", Color = Color3.fromRGB(255, 215, 0)},
    ["jumppad"] = {Name = "🚀 [JUMP PAD]", Color = Color3.fromRGB(200, 0, 255)}
}

-- Стабильное определение роли
local function getPlayerRole(player)
    local char = player.Character
    if not char then return "Hider" end
    local backpack = player:FindFirstChild("Backpack")
    
    local function scan(container)
        if not container then return false end
        for _, item in ipairs(container:GetChildren()) do
            if item:IsA("Tool") then
                local name = item.Name:lower()
                if name:find("knife") or name:find("blade") or name:find("fork") or name:find("bottle") or name:find("fists") then 
                    return true
                end
            end
        end
        return false
    end

    if scan(char) or scan(backpack) then return "Murderer" end
    return "Hider"
end

-- Инициализация графики игроков (Только полоска здоровья и Chams-подсветка)
local function createPlayerESP(player)
    if player == LocalPlayer or ESP.Players[player] then return end
    
    -- Компактная вертикальная полоска здоровья
    local healthBar = Drawing.new("Square")
    healthBar.Thickness = 1.5
    healthBar.Filled = true
    healthBar.Visible = false
    
    ESP.Players[player] = {HealthBar = healthBar}
end

local function removePlayerESP(player)
    if ESP.Players[player] then
        local obj = ESP.Players[player]
        pcall(function() obj.HealthBar:Remove() end)
        
        -- Удаляем объект подсветки из персонажа
        if player.Character and player.Character:FindFirstChild("XenoChams") then
            player.Character.XenoChams:Destroy()
        end
        
        ESP.Players[player] = nil
    end
end

-- Инициализация графики предметов
local function setupItemESP(item, config)
    if ESP.Items[item] then return end
    
    local text = Drawing.new("Text")
    text.Size = 13
    text.Center = true
    text.Outline = true
    text.Color = config.Color
    text.Visible = false
    
    local box = Drawing.new("Square")
    box.Thickness = 1.5
    box.Filled = false
    box.Color = config.Color
    box.Visible = false
    
    ESP.Items[item] = {Text = text, Box = box, Name = config.Name}
end

local function checkDescendant(descendant)
    local lowerName = descendant.Name:lower()
    for key, config in pairs(TARGET_ITEMS) do
        if lowerName:find(key) and (descendant:IsA("Model") or descendant:IsA("BasePart")) then
            setupItemESP(descendant, config)
            break
        end
    end
end

workspace.DescendantAdded:Connect(checkDescendant)
for _, desc in ipairs(workspace:GetDescendants()) do checkDescendant(desc) end

-- Включение/выключение на кнопку G
UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.G then
        ESP_Active = not ESP_Active
    end
end)

-- Главный цикл обновлений
RunService.Heartbeat:Connect(function()
    -- 1. Рендеринг Игроков
    for player, obj in pairs(ESP.Players) do
        local char = player.Character
        
        if ESP_Active and char and char:FindFirstChild("HumanoidRootPart") and char:FindFirstChild("Humanoid") and char.Humanoid.Health > 0 then
            local hrp = char.HumanoidRootPart
            local humanoid = char.Humanoid
            
            -- Логика роли и цвета для Chams
            local role = getPlayerRole(player)
            local targetColor = (role == "Murderer") and COLOR_MURDER or COLOR_HIDER
            
            -- Создание/обновление полупрозрачной подсветки (Chams) движком Roblox
            local highlight = char:FindFirstChild("XenoChams")
            if not highlight then
                highlight = Instance.new("Highlight")
                highlight.Name = "XenoChams"
                highlight.FillTransparency = 0.55 -- Полупрозрачность заливки тела
                highlight.OutlineTransparency = 0.2 -- Четкость обводки краев тела
                highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop -- Видно сквозь стены
                highlight.Parent = char
            end
            
            highlight.Enabled = true
            highlight.FillColor = targetColor
            highlight.OutlineColor = targetColor
            
            -- Отрисовка полоски здоровья рядом с персонажем
            local _, size = char:GetBoundingBox()
            local centerScreen, onScreen = Camera:WorldToViewportPoint(hrp.Position)
            
            if onScreen then
                local topScreen = Camera:WorldToViewportPoint((char:GetBoundingBox() * CFrame.new(0, size.Y / 2, 0)).Position)
                local bottomScreen = Camera:WorldToViewportPoint((char:GetBoundingBox() * CFrame.new(0, -size.Y / 2, 0)).Position)
                
                local boxHeight = math.abs(topScreen.Y - bottomScreen.Y)
                local boxWidth = boxHeight * 0.6
                local barX = centerScreen.X - (boxWidth * 0.5) - 6
                local barY = centerScreen.Y - (boxHeight * 0.5)
                
                local pct = humanoid.Health / humanoid.MaxHealth
                local barHeight = boxHeight * pct
                
                obj.HealthBar.Size = Vector2.new(3, barHeight)
                obj.HealthBar.Position = Vector2.new(barX, barY + (boxHeight - barHeight))
                obj.HealthBar.Color = Color3.fromRGB(255 - (255 * pct), 255 * pct, 0)
                obj.HealthBar.Visible = true
            else
                obj.HealthBar.Visible = false
            end
        else
            -- Если ESP выключен или игрок умер — тушим полоску здоровья и Chams
            obj.HealthBar.Visible = false
            if char and char:FindFirstChild("XenoChams") then
                char.XenoChams.Enabled = false
            end
        end
    end
    
    -- 2. Рендеринг Предметов
    for item, data in pairs(ESP.Items) do
        if ESP_Active and item and item:IsDescendantOf(workspace) then
            local part = item:IsA("BasePart") and item or item.PrimaryPart or item:FindFirstChildOfClass("Part")
            if part then
                local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen then
                    local size = math.clamp(1200 / (Camera.CFrame.Position - part.Position).Magnitude, 10, 30)
                    data.Box.Size = Vector2.new(size, size)
                    data.Box.Position = Vector2.new(screenPos.X - size * 0.5, screenPos.Y - size * 0.5)
                    data.Box.Visible = true
                    
                    data.Text.Text = data.Name
                    data.Text.Position = Vector2.new(screenPos.X, screenPos.Y - (size * 0.5) - 15)
                    data.Text.Visible = true
                else
                    data.Box.Visible = false; data.Text.Visible = false
                end
            else
                data.Box.Visible = false; data.Text.Visible = false
            end
        else
            if not item or not item:IsDescendantOf(workspace) then
                pcall(function() data.Text:Remove() end)
                pcall(function() data.Box:Remove() end)
                ESP.Items[item] = nil
            else
                data.Box.Visible = false; data.Text.Visible = false
            end
        end
    end
end)

Players.PlayerAdded:Connect(createPlayerESP)
Players.PlayerRemoving:Connect(removePlayerESP)
for _, p in ipairs(Players:GetPlayers()) do createPlayerESP(p) end
