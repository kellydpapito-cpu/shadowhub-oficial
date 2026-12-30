-- ============================================================
-- Shadow Egg Hub v13
-- Completo + Sistema de Key
-- ============================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TeleportService = game:GetService("TeleportService")
local VirtualUser = game:GetService("VirtualUser")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local LP = Players.LocalPlayer

local CFG = {
    enabled        = true,
    autoSteal      = true,
    autoFarm       = true,
    hyperSteal     = true,
    autoHatch      = true,
    autoSell       = true,
    autoFuse       = true,
    autoUpgrade    = true,
    autoTreadmill  = true,
    autoCollect    = true,
    antiAFK        = true,
    hasteMode      = true,
    skyJump        = true,
    noclip         = true,
    fly            = true,
    eggRadar       = true,
    eggNameESP     = true,
    eggBoxESP      = true,
    eggTracerESP   = true,
    playerESP      = true,
    baseESP        = true,
    petMapESP      = true,
    petMapName     = true,
    petMapHighlight= true,
    petFinder      = true,
    petFinderTP    = true,
    farmSpeed      = 0.6,
    hyperSpeed     = 0.1,
    teleportOff    = Vector3.new(0, 3, 0),
    maxDistance    = 500,
    minValue       = 0,
    rarities       = { Eternal = true, Secret = true, Cosmic = true, Legendary = true },
}

-- ============================================================
-- DISCOVERY
-- ============================================================
local function findRemote(patterns)
    for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
        if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
            local n = d.Name:lower()
            for _, pat in ipairs(patterns) do
                if n:find(pat, 1, true) then return d end
            end
        end
    end
    return nil
end

local function findFolder(patterns)
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("Folder") or d:IsA("Model") then
            local n = d.Name:lower()
            for _, pat in ipairs(patterns) do
                if n == pat or n:find(pat, 1, true) then return d end
            end
        end
    end
    return nil
end

local EggsFolder  = findFolder({ "eggs", "ovos" })
local PetsFolder  = findFolder({ "pets", "mappets", "worldpets", "spawnedpets", "petspawns" })
local BasesFolder = findFolder({ "bases", "basefolder" })

local R = {
    steal     = findRemote({ "stealegg", "requeststeal", "eggsteal", "steal" }),
    hatch     = findRemote({ "hatchegg", "hatch", "openegg" }),
    sell      = findRemote({ "sellpet", "sell", "requestsell" }),
    fuse      = findRemote({ "fusepet", "fuse", "merge" }),
    upgrade   = findRemote({ "upgradebase", "upgrade", "requestupgrade" }),
    treadmill = findRemote({ "treadmill", "run" }),
    collect   = findRemote({ "collectincome", "collect", "claimincome", "requestcollect" }),
}

-- ============================================================
-- HELPERS
-- ============================================================
local function getHRP()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getPos(obj)
    if not obj then return nil end
    if obj:IsA("Model") then
        local ok, p = pcall(function() return obj:GetPivot().Position end)
        return ok and p or nil
    elseif obj:IsA("BasePart") then
        return obj.Position
    end
end

local RARITY_NAMES = { "Rarity", "RarityValue", "RarityTier", "Tier", "RarityLevel" }
local VALUE_NAMES  = { "Value", "Income", "Price", "Worth", "CoinValue" }

local function getRarity(obj)
    for _, n in ipairs(RARITY_NAMES) do
        local c = obj:FindFirstChild(n)
        if c and c:IsA("ValueBase") then return tostring(c.Value) end
    end
    return "Common"
end

local function getValue(obj)
    for _, n in ipairs(VALUE_NAMES) do
        local c = obj:FindFirstChild(n)
        if c and c:IsA("ValueBase") then return tonumber(c.Value) or 0 end
    end
    return 0
end

-- ============================================================
-- EGG REGISTRY
-- ============================================================
local EggRegistry = { eggs = {}, order = {} }

function EggRegistry.scan()
    EggRegistry.eggs = {}
    EggRegistry.order = {}
    if not EggsFolder then return end
    for _, egg in ipairs(EggsFolder:GetChildren()) do
        if egg:IsA("Model") or egg:IsA("BasePart") then
            EggRegistry.eggs[egg.Name] = {
                model = egg,
                rarity = getRarity(egg),
                value = getValue(egg),
                pos = getPos(egg),
            }
            table.insert(EggRegistry.order, egg.Name)
        end
    end
    table.sort(EggRegistry.order, function(a, b)
        return (EggRegistry.eggs[a].value or 0) > (EggRegistry.eggs[b].value or 0)
    end)
end

function EggRegistry.getBest()
    for _, name in ipairs(EggRegistry.order) do
        local e = EggRegistry.eggs[name]
        if e and e.pos then return e end
    end
    return nil
end

-- ============================================================
-- PET MAP REGISTRY
-- ============================================================
local PetMapRegistry = { pets = {}, espObjects = {} }

function PetMapRegistry.scan()
    PetMapRegistry.pets = {}
    if not PetsFolder then return end
    for _, pet in ipairs(PetsFolder:GetChildren()) do
        if pet:IsA("Model") or pet:IsA("BasePart") then
            PetMapRegistry.pets[pet] = {
                name = pet.Name,
                rarity = getRarity(pet),
                value = getValue(pet),
                model = pet,
            }
        end
    end
end

function PetMapRegistry.clearESP()
    for _, obj in ipairs(PetMapRegistry.espObjects) do
        pcall(function() obj:Destroy() end)
    end
    PetMapRegistry.espObjects = {}
end

function PetMapRegistry.applyESP()
    PetMapRegistry.clearESP()
    if not CFG.petMapESP then return end
    for pet, info in pairs(PetMapRegistry.pets) do
        if pet and pet.Parent then
            if CFG.petMapHighlight then
                local hl = Instance.new("Highlight")
                hl.FillColor = Color3.fromRGB(180, 100, 255)
                hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                hl.FillTransparency = 0.55
                hl.Parent = pet
                table.insert(PetMapRegistry.espObjects, hl)
            end
            if CFG.petMapName then
                local bill = Instance.new("BillboardGui")
                bill.Size = UDim2.new(0, 140, 0, 40)
                bill.AlwaysOnTop = true
                bill.Adornee = pet
                local label = Instance.new("TextLabel")
                label.Size = UDim2.new(1, 0, 1, 0)
                label.BackgroundTransparency = 1
                label.TextColor3 = Color3.fromRGB(255, 255, 255)
                label.TextStrokeTransparency = 0
                label.Font = Enum.Font.GothamBold
                label.TextSize = 13
                label.Text = string.format("%s\n[%s] %d", info.name, info.rarity, info.value)
                label.Parent = bill
                bill.Parent = pet
                table.insert(PetMapRegistry.espObjects, bill)
            end
        end
    end
end

-- ============================================================
-- PET FINDER / PANEL
-- ============================================================
local PetFinder = { list = {}, frame = nil, listFrame = nil, countLabel = nil }
local PetPanel  = { frame = nil, listFrame = nil, countLabel = nil }

local RARITY_COLORS = {
    Common    = Color3.fromRGB(180, 180, 180),
    Uncommon  = Color3.fromRGB(120, 255, 120),
    Rare      = Color3.fromRGB(100, 180, 255),
    Epic      = Color3.fromRGB(200, 120, 255),
    Legendary = Color3.fromRGB(255, 200, 80),
    Mythical  = Color3.fromRGB(255, 100, 100),
    Secret    = Color3.fromRGB(255, 80, 200),
    Eternal   = Color3.fromRGB(255, 255, 255),
    Cosmic    = Color3.fromRGB(120, 220, 255),
}
local function rarityColor(r) return RARITY_COLORS[r] or Color3.fromRGB(200, 200, 200) end

function PetFinder.getPetsWithDistance()
    local hrp = getHRP()
    local origin = hrp and hrp.Position or Vector3.zero
    local out = {}
    for pet, info in pairs(PetMapRegistry.pets) do
        if pet and pet.Parent then
            local pos = getPos(pet)
            if pos then
                table.insert(out, {
                    name = info.name, rarity = info.rarity, value = info.value,
                    dist = (pos - origin).Magnitude, model = pet,
                })
            end
        end
    end
    table.sort(out, function(a, b) return a.dist < b.dist end)
    return out
end

function PetFinder.teleportTo(model)
    local hrp = getHRP()
    if not hrp or not model or not model.Parent then return end
    local pos = getPos(model)
    if pos then hrp.CFrame = CFrame.new(pos + CFG.teleportOff) end
end

function PetFinder.refreshUI()
    if not PetFinder.listFrame then return end
    for _, c in ipairs(PetFinder.listFrame:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    PetFinder.list = PetFinder.getPetsWithDistance()
    PetFinder.countLabel.Text = #PetFinder.list .. " pets"
    for i, p in ipairs(PetFinder.list) do
        local row = Instance.new("TextButton")
        row.Size = UDim2.new(1, -10, 0, 24)
        row.BackgroundColor3 = Color3.fromRGB(35, 35, 50)
        row.BorderSizePixel = 0
        row.TextColor3 = Color3.fromRGB(220, 220, 255)
        row.Font = Enum.Font.Gotham
        row.TextSize = 11
        row.TextXAlignment = Enum.TextXAlignment.Left
        row.Text = string.format("  %s [%s] %d | %.0fm", p.name, p.rarity, p.value, p.dist)
        row.LayoutOrder = i
        row.Parent = PetFinder.listFrame
        row.MouseButton1Click:Connect(function()
            if CFG.petFinderTP then PetFinder.teleportTo(p.model) end
        end)
    end
    PetFinder.listFrame.CanvasSize = UDim2.new(0, 0, 0, #PetFinder.list * 26)
end

function PetFinder.buildUI(parent)
    local frame = Instance.new("Frame")
    frame.Name = "PetFinder"
    frame.Size = UDim2.new(0, 240, 0, 320)
    frame.Position = UDim2.new(0, 20, 0, 640)
    frame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
    frame.BorderSizePixel = 0
    frame.Parent = parent
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 26)
    title.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    title.BorderSizePixel = 0
    title.Text = "Pet Finder"
    title.TextColor3 = Color3.fromRGB(220, 220, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.Parent = frame

    local count = Instance.new("TextLabel")
    count.Size = UDim2.new(1, 0, 0, 18)
    count.Position = UDim2.new(0, 0, 1, -18)
    count.BackgroundTransparency = 1
    count.TextColor3 = Color3.fromRGB(180, 180, 200)
    count.Font = Enum.Font.Gotham
    count.TextSize = 11
    count.Text = "0 pets"
    count.Parent = frame

    local list = Instance.new("ScrollingFrame")
    list.Size = UDim2.new(1, -10, 1, -48)
    list.Position = UDim2.new(0, 5, 0, 28)
    list.BackgroundTransparency = 1
    list.BorderSizePixel = 0
    list.ScrollBarThickness = 4
    list.CanvasSize = UDim2.new(0, 0, 0, 0)
    list.Parent = frame

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 2)
    layout.Parent = list

    PetFinder.frame = frame
    PetFinder.listFrame = list
    PetFinder.countLabel = count
end

function PetPanel.build(parent)
    local frame = Instance.new("Frame")
    frame.Name = "PetPanel"
    frame.Size = UDim2.new(0, 280, 0, 420)
    frame.Position = UDim2.new(1, -300, 0, 20)
    frame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
    frame.BorderSizePixel = 0
    frame.Parent = parent
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

    local stroke = Instance.new("UIStroke", frame)
    stroke.Color = Color3.fromRGB(124, 92, 255)
    stroke.Thickness = 1.5

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 34)
    title.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
    title.BorderSizePixel = 0
    title.Text = "PETS ON MAP"
    title.TextColor3 = Color3.fromRGB(220, 220, 255)
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 14
    title.Parent = frame

    local refresh = Instance.new("TextButton")
    refresh.Size = UDim2.new(0, 70, 0, 22)
    refresh.Position = UDim2.new(1, -78, 0, 6)
    refresh.BackgroundColor3 = Color3.fromRGB(60, 50, 90)
    refresh.BorderSizePixel = 0
    refresh.Text = "Refresh"
    refresh.TextColor3 = Color3.fromRGB(220, 220, 255)
    refresh.Font = Enum.Font.GothamBold
    refresh.TextSize = 11
    refresh.Parent = title

    local count = Instance.new("TextLabel")
    count.Size = UDim2.new(1, -16, 0, 20)
    count.Position = UDim2.new(0, 8, 0, 40)
    count.BackgroundTransparency = 1
    count.TextColor3 = Color3.fromRGB(180, 180, 200)
    count.Font = Enum.Font.Gotham
    count.TextSize = 11
    count.TextXAlignment = Enum.TextXAlignment.Left
    count.Text = "0 pets encontrados"
    count.Parent = frame

    local list = Instance.new("ScrollingFrame")
    list.Size = UDim2.new(1, -16, 1, -72)
    list.Position = UDim2.new(0, 8, 0, 64)
    list.BackgroundTransparency = 1
    list.BorderSizePixel = 0
    list.ScrollBarThickness = 4
    list.ScrollBarImageColor3 = Color3.fromRGB(124, 92, 255)
    list.CanvasSize = UDim2.new(0, 0, 0, 0)
    list.Parent = frame

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 3)
    layout.Parent = list

    PetPanel.frame = frame
    PetPanel.listFrame = list
    PetPanel.countLabel = count

    refresh.MouseButton1Click:Connect(function()
        PetMapRegistry.scan()
        PetPanel.refresh()
    end)
end

function PetPanel.refresh()
    if not PetPanel.listFrame then return end
    for _, c in ipairs(PetPanel.listFrame:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    local hrp = getHRP()
    local origin = hrp and hrp.Position or Vector3.zero
    local list = {}
    for pet, info in pairs(PetMapRegistry.pets) do
        if pet and pet.Parent then
            local pos = getPos(pet)
            if pos then
                table.insert(list, {
                    name = info.name, rarity = info.rarity, value = info.value,
                    dist = (pos - origin).Magnitude, model = pet,
                })
            end
        end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    PetPanel.countLabel.Text = #list .. " pets encontrados"

    for i, p in ipairs(list) do
        local row = Instance.new("TextButton")
        row.Size = UDim2.new(1, -8, 0, 30)
        row.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
        row.BorderSizePixel = 0
        row.AutoButtonColor = false
        row.Text = ""
        row.LayoutOrder = i
        row.Parent = PetPanel.listFrame
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)

        local accent = Instance.new("Frame")
        accent.Size = UDim2.new(0, 4, 1, -8)
        accent.Position = UDim2.new(0, 4, 0, 4)
        accent.BackgroundColor3 = rarityColor(p.rarity)
        accent.BorderSizePixel = 0
        accent.Parent = row

        local nameLbl = Instance.new("TextLabel")
        nameLbl.Size = UDim2.new(0.55, -16, 1, 0)
        nameLbl.Position = UDim2.new(0, 14, 0, 0)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text = p.name
        nameLbl.TextColor3 = Color3.fromRGB(230, 230, 245)
        nameLbl.Font = Enum.Font.GothamBold
        nameLbl.TextSize = 12
        nameLbl.TextXAlignment = Enum.TextXAlignment.Left
        nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
        nameLbl.Parent = row

        local rarityLbl = Instance.new("TextLabel")
        rarityLbl.Size = UDim2.new(0.25, 0, 1, 0)
        rarityLbl.Position = UDim2.new(0.55, 0, 0, 0)
        rarityLbl.BackgroundTransparency = 1
        rarityLbl.Text = p.rarity
        rarityLbl.TextColor3 = rarityColor(p.rarity)
        rarityLbl.Font = Enum.Font.GothamBold
        rarityLbl.TextSize = 11
        rarityLbl.TextXAlignment = Enum.TextXAlignment.Center
        rarityLbl.Parent = row

        local distLbl = Instance.new("TextLabel")
        distLbl.Size = UDim2.new(0.2, -8, 1, 0)
        distLbl.Position = UDim2.new(0.8, 0, 0, 0)
        distLbl.BackgroundTransparency = 1
        distLbl.Text = string.format("%.0fm", p.dist)
        distLbl.TextColor3 = Color3.fromRGB(160, 160, 180)
        distLbl.Font = Enum.Font.Gotham
        distLbl.TextSize = 11
        distLbl.TextXAlignment = Enum.TextXAlignment.Right
        distLbl.Parent = row

        row.MouseEnter:Connect(function()
            row.BackgroundColor3 = Color3.fromRGB(38, 38, 52)
        end)
        row.MouseLeave:Connect(function()
            row.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
        end)
        row.MouseButton1Click:Connect(function()
            if p.model and p.model.Parent then
                PetFinder.teleportTo(p.model)
            end
        end)
    end

    PetPanel.listFrame.CanvasSize = UDim2.new(0, 0, 0, #list * 33)
end

-- ============================================================
-- ESP MANAGER
-- ============================================================
local espObjects = {}

local function clearESP()
    for _, obj in ipairs(espObjects) do
        pcall(function() obj:Destroy() end)
    end
    espObjects = {}
end

local function applyHighlight(egg)
    if not (egg:IsA("Model") or egg:IsA("BasePart")) then return end
    local hl = Instance.new("Highlight")
    hl.FillColor = Color3.fromRGB(255, 180, 0)
    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
    hl.FillTransparency = 0.5
    hl.Parent = egg
    table.insert(espObjects, hl)
end

local function applyNameESP(egg)
    local bill = Instance.new("BillboardGui")
    bill.Size = UDim2.new(0, 120, 0, 40)
    bill.AlwaysOnTop = true
    bill.Adornee = egg
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextStrokeTransparency = 0
    label.Font = Enum.Font.GothamBold
    label.TextSize = 14
    label.Text = egg.Name .. "\n[" .. getRarity(egg) .. "]"
    label.Parent = bill
    bill.Parent = egg
    table.insert(espObjects, bill)
end

local function applyBoxESP(egg)
    if not (egg:IsA("Model") or egg:IsA("BasePart")) then return end
    local box = Instance.new("SelectionBox")
    box.Adornee = egg
    box.Color3 = Color3.fromRGB(255, 200, 0)
    box.LineThickness = 0.05
    box.Parent = egg
    table.insert(espObjects, box)
end

local function applyTracerESP(egg)
    local pos = getPos(egg)
    if not pos then return end
    local line = Instance.new("LineHandleAdornment")
    line.Adornee = Workspace.CurrentCamera
    line.Color3 = Color3.fromRGB(255, 100, 100)
    line.Thickness = 2
    line.Transparency = 0.3
    line.Parent = Workspace.CurrentCamera
    table.insert(espObjects, line)
    local conn
    conn = RunService.RenderStepped:Connect(function()
        if not line.Parent then conn:Disconnect() return end
        local camera = Workspace.CurrentCamera
        local screenPos = camera:WorldToViewportPoint(pos)
        local origin = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y)
        line.Length = (Vector2.new(screenPos.X, screenPos.Y) - origin).Magnitude
    end)
    table.insert(espObjects, { Destroy = function() conn:Disconnect(); line:Destroy() end })
end

local function applyPlayerESP()
    for
