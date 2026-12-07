-- Throw For Animals V3.1 | by D33RZN
if not game:IsLoaded() then game.Loaded:Wait() end

pcall(function() loadstring(game:HttpGet("https://scriptblox.com/ingest/clientv2.lua"))("proj_2f73ac6dfe4a", "3.1.0", false) end)

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local lp = Players.LocalPlayer
local R = RS:WaitForChild("Remotes", 5)
if not (R and R:WaitForChild("Throw_Start", 5)) then
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "TFA V3.1",
            Text = "This script only works in Throw Food For Animals.",
            Duration = 8,
        })
    end)
    return
end

-- ===== SETTING =====
local SCRIPT_BASE = "https://raw.githubusercontent.com/Dr6seven/throwforanimals/refs/heads/main/"
local SCRIPT_FILES = { "script.lua", "throw-2.lua", "throw.lua" } -- dicoba berurutan sampai ada yang berhasil diunduh
local ICON_URL = "https://raw.githubusercontent.com/Dr6seven/throwforanimals/refs/heads/main/icon/icon.png"
local ICON_FILE = "tfa_icon.png"
local CONFIG_FILE = "ThrowForAnimals_configs.json"
local LASTSTATE_FILE = "ThrowForAnimals_laststate.json"

-- penghitung Total User (layanan gratis dari luar; ganti NS dan SALT)
local COUNTER_BASE = "https://abacus.jasoncameron.dev"
local COUNTER_NS = "throwforanimals-d33rzn"
local COUNTER_KEY = "users"
local SALT = "ganti-teks-acak-ini"

local RETRY = 3            -- jeda kalau Start latihan ditolak
local SILENT_LIMIT = 20    -- detik tanpa bonus = cek ulang latihan
local TAP_DELAY = 0.3      -- jeda sebelum menekan tombol popup (detik, jangan lebih dari 0.5)
local TP_HEIGHT = 3.5      -- tinggi teleport di atas lingkaran latihan
local LINE_HEIGHT = 3      -- tinggi teleport di atas garis lempar
local EQUIP_EVERY = 30     -- detik, jeda Auto Equip Best (pet)
local SELL_EVERY = 60      -- detik, jeda Auto Sell (jangan di bawah 5)
local UPGRADE_EVERY = 10   -- detik, jeda Auto Upgrade (bar dan plot)
local FOOD_EVERY = 15      -- detik, jeda Auto Buy dan Equip Food
local FOOD_MAX = 120       -- batas atas indeks makanan
local TAMPILKAN_STATUS = false -- true = tampilkan baris status (untuk debug)
local DEBUG_RESOLVE = false    -- true = salin 6 hasil lemparan terakhir ke clipboard (cari nama field)
local THROW_ACCURACY = 1   -- 1 = bar lempar paling atas
local THROW_EXTRA = 0.3    -- tambahan setelah waktu terbang

-- switch yang ikut disimpan di config dan status terakhir
local CONFIG_KEYS = { "AutoTrain", "AutoThrow", "AutoIndex", "AutoBuyFood", "AutoEquipFood", "AutoBar",
    "AutoSell", "AutoEquip", "AutoFence", "Invisible", "AutoExec", "AutoReconnect", "AntiAfk", "ESPPlayer",
    "AutoClaimIndex", "FpsBooster",
    "AutoAdvent", "AutoFuse", "AutoCPRewards", "AutoCPTasks", "AutoOpenPresent", "AutoEventShop" }

-- ===== BERSIHKAN VERSI LAMA =====
if getgenv().TFAVisual then pcall(getgenv().TFAVisual.stop) end
getgenv().THROW_POS = nil
if getgenv().__TapConn then pcall(function() getgenv().__TapConn:Disconnect() end) end
if getgenv().__ThrowConns then
    for _, c in ipairs(getgenv().__ThrowConns) do pcall(function() c:Disconnect() end) end
end
getgenv().__ThrowConns = {}
local conns = getgenv().__ThrowConns
local function track(c) conns[#conns + 1] = c; return c end
if getgenv().ThrowUI then pcall(function() getgenv().ThrowUI:Destroy() end) end
local myToken = (getgenv().__ThrowToken or 0) + 1
getgenv().__ThrowToken = myToken
task.wait(0.3)

local C_BG   = Color3.fromRGB(18, 18, 22)
local C_BAR  = Color3.fromRGB(26, 26, 32)
local C_ROW  = Color3.fromRGB(34, 34, 42)
local C_OFF  = Color3.fromRGB(70, 70, 82)
local C_ON   = Color3.fromRGB(60, 190, 100)
local C_RED  = Color3.fromRGB(150, 55, 55)
local C_GRAY = Color3.fromRGB(150, 150, 160)
local C_WARN = Color3.fromRGB(240, 170, 60)
local C_GOOD = Color3.fromRGB(90, 200, 120)

local State = { AutoTrain = false, AutoThrow = false, AutoIndex = false, AutoReconnect = false, AutoBuyFood = false, AutoEquipFood = false,
    AutoBar = false, AutoSell = false, AutoEquip = false, AutoFence = false,
    Invisible = false, AutoExec = false, AntiAfk = true, ESPPlayer = false,
    AutoClaimIndex = false, FpsBooster = true,
    AutoAdvent = false, AutoFuse = false, AutoCPRewards = false, AutoCPTasks = false,
    AutoOpenPresent = false, AutoEventShop = false }

local taps, extra, lastId = 0, 0, 0
local running = false
local throwing = false
local throwPause = false
local throws = 0
local lastEvent = os.clock()

local function corner(inst, r) Instance.new("UICorner", inst).CornerRadius = UDim.new(0, r) end
local order = 0
local function nextOrder() order += 1; return order end

-- ===== FILE CONFIG =====
local function fsOk() return writefile and readfile and isfile end

local cfgData = { configs = {}, autoload = nil }
local function readCfgFile()
    if not (fsOk() and isfile(CONFIG_FILE)) then return end
    local okR, data = pcall(function() return HttpService:JSONDecode(readfile(CONFIG_FILE)) end)
    if okR and typeof(data) == "table" and typeof(data.configs) == "table" then
        cfgData.configs = data.configs
        cfgData.autoload = (typeof(data.autoload) == "string" and data.autoload ~= "") and data.autoload or nil
    end
end
local function writeCfgFile()
    if not fsOk() then return false end
    return pcall(function()
        writefile(CONFIG_FILE, HttpService:JSONEncode({ configs = cfgData.configs, autoload = cfgData.autoload or "" }))
    end)
end
readCfgFile()

-- ===== TOTAL USER (penghitung akun unik) =====
local function userKey()
    local h1, h2 = 5381, 52711
    for c in (SALT .. tostring(lp.UserId)):gmatch(".") do
        h1 = (h1 * 33 + c:byte()) % 4294967296
        h2 = (h2 * 31 + c:byte()) % 4294967296
    end
    return string.format("u%08x%08x", h1, h2)
end

local function counterCall(path)
    local okH, body = pcall(function() return game:HttpGet(COUNTER_BASE .. path) end)
    if not okH then return nil end
    local okJ, data = pcall(function() return HttpService:JSONDecode(body) end)
    if okJ and typeof(data) == "table" then
        local v = tonumber(data.value) or tonumber(data.count) or tonumber(data.Count)
        if v then return v end
    end
    return tonumber(body)
end

-- akun baru (pertama kali) menambah total sekali; selalu mengembalikan total terbaru
-- penanda disimpan per akun (bukan per perangkat) supaya akun kedua ikut terhitung
local function fetchTotalUsers(onValue)
    local url = "/get/" .. COUNTER_NS .. "/" .. COUNTER_KEY
    local total = counterCall(url)
    if total and onValue then onValue(total) end

    local regFile = "tfa_reg_" .. userKey() .. ".txt"
    local state = (isfile and isfile(regFile)) and readfile(regFile) or ""
    if state ~= "1" then
        if state ~= "pending" then
            local v = counterCall("/hit/" .. COUNTER_NS .. "/" .. userKey())
            if v == 1 then state = "pending"
            elseif v then state = "1" end
        end
        if state == "pending" then
            if writefile then pcall(writefile, regFile, "pending") end
            for _ = 1, 3 do
                if counterCall("/hit/" .. COUNTER_NS .. "/" .. COUNTER_KEY) then
                    state = "1"
                    break
                end
                task.wait(2)
            end
        end
        if state == "1" then
            if writefile then pcall(writefile, regFile, "1") end
            total = counterCall(url) or total
            if total and onValue then onValue(total) end
        end
    end
    return total
end

-- ===== ROOT =====
local gui = Instance.new("ScreenGui")
gui.Name = "ThrowUI"
gui.ResetOnSpawn = false
local ok = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not ok or not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end
getgenv().ThrowUI = gui

local WIN_W, WIN_H = 470, 300
local main = Instance.new("Frame")
main.Size = UDim2.new(0, WIN_W, 0, WIN_H)
main.Position = UDim2.new(0.5, -WIN_W / 2, 0.5, -WIN_H / 2)
main.BackgroundColor3 = C_BG
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.Parent = gui
corner(main, 12)
Instance.new("UIStroke", main).Color = Color3.fromRGB(60, 60, 72)

-- ===== TITLE BAR =====
local bar = Instance.new("Frame")
bar.Size = UDim2.new(1, 0, 0, 32)
bar.BackgroundColor3 = C_BAR
bar.BorderSizePixel = 0
bar.Parent = main

local titleBox = Instance.new("Frame")
titleBox.Size = UDim2.new(1, -220, 1, 0)
titleBox.Position = UDim2.new(0, 12, 0, 0)
titleBox.BackgroundTransparency = 1
titleBox.Parent = bar
local tbl = Instance.new("UIListLayout", titleBox)
tbl.FillDirection = Enum.FillDirection.Horizontal
tbl.VerticalAlignment = Enum.VerticalAlignment.Center
tbl.SortOrder = Enum.SortOrder.LayoutOrder
tbl.Padding = UDim.new(0, 5)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 0, 0, 16)
title.AutomaticSize = Enum.AutomaticSize.X
title.BackgroundTransparency = 1
title.Text = "Throw For Animals V3.1"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 12
title.LayoutOrder = 1
title.Parent = titleBox

local credit = Instance.new("TextLabel")
credit.Size = UDim2.new(0, 0, 0, 10)
credit.AutomaticSize = Enum.AutomaticSize.X
credit.BackgroundTransparency = 1
credit.Text = "by D33RZN"
credit.TextColor3 = C_GRAY
credit.Font = Enum.Font.Gotham
credit.TextSize = 7
credit.LayoutOrder = 2
credit.Parent = titleBox

-- daftar akun owner (UserId -> teks tag), dipakai di Akun Info
local OWNER_IDS = {
    [8925135775] = "Owner",
}

local search = Instance.new("TextBox")
search.Size = UDim2.new(0, 120, 0, 22)
search.Position = UDim2.new(1, -196, 0, 5)
search.BackgroundColor3 = C_BG
search.PlaceholderText = "Search"
search.PlaceholderColor3 = C_GRAY
search.Text = ""
search.TextColor3 = Color3.new(1, 1, 1)
search.Font = Enum.Font.Gotham
search.TextSize = 11
search.ClearTextOnFocus = false
search.Parent = bar
corner(search, 6)

local function barBtn(text, xOff, color)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 28, 0, 22)
    b.Position = UDim2.new(1, xOff, 0, 5)
    b.BackgroundColor3 = color
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.Parent = bar
    corner(b, 6)
    return b
end
local minBtn = barBtn("-", -64, C_OFF)
local closeBtn = barBtn("X", -32, Color3.fromRGB(200, 50, 50))

-- ===== DIALOG TUTUP =====
local dlg = Instance.new("Frame")
dlg.Size = UDim2.new(1, 0, 1, 0)
dlg.BackgroundColor3 = Color3.new(0, 0, 0)
dlg.BackgroundTransparency = 0.45
dlg.BorderSizePixel = 0
dlg.Active = true
dlg.Visible = false
dlg.ZIndex = 50
dlg.Parent = main

local dbox = Instance.new("Frame")
dbox.Size = UDim2.new(0, 270, 0, 110)
dbox.AnchorPoint = Vector2.new(0.5, 0.5)
dbox.Position = UDim2.new(0.5, 0, 0.5, 0)
dbox.BackgroundColor3 = C_ROW
dbox.BorderSizePixel = 0
dbox.ZIndex = 51
dbox.Parent = dlg
corner(dbox, 10)
Instance.new("UIStroke", dbox).Color = Color3.fromRGB(70, 70, 85)

local dtxt = Instance.new("TextLabel")
dtxt.Size = UDim2.new(1, -20, 0, 50)
dtxt.Position = UDim2.new(0, 10, 0, 10)
dtxt.BackgroundTransparency = 1
dtxt.Text = "Do you want to close this window"
dtxt.TextColor3 = Color3.new(1, 1, 1)
dtxt.Font = Enum.Font.GothamBold
dtxt.TextSize = 13
dtxt.TextWrapped = true
dtxt.ZIndex = 52
dtxt.Parent = dbox

local function dlgBtn(text, xScale, xOff, color)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 105, 0, 30)
    b.Position = UDim2.new(xScale, xOff, 1, -42)
    b.BackgroundColor3 = color
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.ZIndex = 52
    b.Parent = dbox
    corner(b, 8)
    return b
end
local noBtn = dlgBtn("No", 0, 20, Color3.fromRGB(70, 70, 82))
local yesBtn = dlgBtn("Yes", 1, -125, Color3.fromRGB(200, 50, 50))

-- ===== DRAG =====
do
    local dragging, startPos, startPoint, dragInput
    bar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
            or i.UserInputType == Enum.UserInputType.Touch then
            dragging, dragInput = true, i
            startPoint, startPos = i.Position, main.Position
        end
    end)
    track(UIS.InputChanged:Connect(function(i)
        if dragging and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseMovement) then
            local d = i.Position - startPoint
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end))
    track(UIS.InputEnded:Connect(function(i)
        if i == dragInput then dragging = false end
    end))
end

-- ===== IKON MINIMIZE (icon.png, cadangan huruf "T") =====
local mini = Instance.new("ImageButton")
mini.Size = UDim2.new(0, 46, 0, 46)
mini.BackgroundColor3 = C_BAR
mini.AutoButtonColor = false
mini.Image = ""
mini.ScaleType = Enum.ScaleType.Crop
mini.Position = UDim2.new(0, 16, 0.5, -23)
mini.Visible = false
mini.Parent = gui
corner(mini, 12)
Instance.new("UIStroke", mini).Color = Color3.fromRGB(220, 130, 30)

local miniLetter = Instance.new("TextLabel")
miniLetter.Size = UDim2.new(1, 0, 1, 0)
miniLetter.BackgroundTransparency = 1
miniLetter.Text = "T"
miniLetter.TextColor3 = Color3.new(1, 1, 1)
miniLetter.Font = Enum.Font.GothamBold
miniLetter.TextSize = 22
miniLetter.Parent = mini

task.spawn(function()
    local okIcon, asset = pcall(function()
        local getAsset = getcustomasset or getsynasset
        if not (writefile and getAsset) then error("executor tidak mendukung writefile/getcustomasset") end
        local data = game:HttpGet(ICON_URL)
        writefile(ICON_FILE, data)
        return getAsset(ICON_FILE)
    end)
    if okIcon and asset and mini.Parent then
        mini.Image = asset
        miniLetter.Visible = false
    end
end)

local iconPlaced = false
minBtn.MouseButton1Click:Connect(function()
    if not iconPlaced then mini.Position = main.Position; iconPlaced = true end
    main.Visible = false
    mini.Visible = true
end)

do
    local dragging, moved, startPoint, startPos, dragInput
    mini.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
            or i.UserInputType == Enum.UserInputType.Touch then
            dragging, moved, dragInput = true, false, i
            startPoint, startPos = i.Position, mini.Position
        end
    end)
    track(UIS.InputChanged:Connect(function(i)
        if dragging and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseMovement) then
            local d = i.Position - startPoint
            if d.Magnitude > 8 then moved = true end
            if moved then
                mini.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end))
    track(UIS.InputEnded:Connect(function(i)
        if dragging and i == dragInput then
            dragging = false
            if not moved then mini.Visible = false; main.Visible = true end
        end
    end))
end

-- ===== BODY: SIDEBAR + HALAMAN =====
local body = Instance.new("Frame")
body.Size = UDim2.new(1, 0, 1, -32)
body.Position = UDim2.new(0, 0, 0, 32)
body.BackgroundTransparency = 1
body.Parent = main

local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 96, 1, 0)
sidebar.BackgroundColor3 = C_BAR
sidebar.BorderSizePixel = 0
sidebar.Parent = body

local tabList = Instance.new("Frame")
tabList.Size = UDim2.new(1, 0, 1, -30)
tabList.BackgroundTransparency = 1
tabList.Parent = sidebar
local tl = Instance.new("UIListLayout", tabList)
tl.Padding = UDim.new(0, 2)
tl.SortOrder = Enum.SortOrder.LayoutOrder
local tp = Instance.new("UIPadding", tabList)
tp.PaddingTop = UDim.new(0, 8)
tp.PaddingLeft = UDim.new(0, 6)
tp.PaddingRight = UDim.new(0, 6)

local fpsLbl = Instance.new("TextLabel")
fpsLbl.Size = UDim2.new(1, -12, 0, 16)
fpsLbl.Position = UDim2.new(0, 6, 1, -22)
fpsLbl.BackgroundTransparency = 1
fpsLbl.Text = "-- FPS"
fpsLbl.TextColor3 = C_GRAY
fpsLbl.Font = Enum.Font.Gotham
fpsLbl.TextSize = 10
fpsLbl.TextXAlignment = Enum.TextXAlignment.Left
fpsLbl.Parent = sidebar
do
    local frames, t0 = 0, os.clock()
    track(RunService.Heartbeat:Connect(function()
        if not gui.Parent then return end
        frames += 1
        local now = os.clock()
        if now - t0 >= 0.5 then
            fpsLbl.Text = math.floor(frames / (now - t0)) .. " FPS"
            frames, t0 = 0, now
        end
    end))
end

local pages, tabs = {}, {}
local function newPage(name)
    local p = Instance.new("ScrollingFrame")
    p.Size = UDim2.new(1, -96, 1, 0)
    p.Position = UDim2.new(0, 96, 0, 0)
    p.BackgroundTransparency = 1
    p.BorderSizePixel = 0
    p.ScrollBarThickness = 4
    p.AutomaticCanvasSize = Enum.AutomaticSize.Y
    p.CanvasSize = UDim2.new(0, 0, 0, 0)
    p.Visible = false
    p.Parent = body
    local l = Instance.new("UIListLayout", p)
    l.Padding = UDim.new(0, 6)
    l.SortOrder = Enum.SortOrder.LayoutOrder
    local pad = Instance.new("UIPadding", p)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)
    pad.PaddingTop = UDim.new(0, 8)
    pad.PaddingBottom = UDim.new(0, 8)
    pages[name] = p
    return p
end

local function setTab(name)
    for n, p in pairs(pages) do p.Visible = (n == name) end
    for n, b in pairs(tabs) do
        b.BackgroundColor3 = (n == name) and C_ROW or C_BAR
        b.TextColor3 = (n == name) and Color3.new(1, 1, 1) or C_GRAY
        local ic = b:FindFirstChildOfClass("ImageLabel")
        if ic then ic.ImageTransparency = (n == name) and 0 or 0.45 end
    end
end

-- unduh ikon sekali, simpan di folder lokal executor
local ICON_BASE = "https://raw.githubusercontent.com/Dr6seven/throwforanimals/refs/heads/main/icon/"
local function iconAsset(file)
    local ICON_VER = "2" -- naikkan angka ini setiap kali ganti icon di repo
    local path = "tfa_icons/v" .. ICON_VER .. "_" .. file
    if isfolder and makefolder and not isfolder("tfa_icons") then pcall(makefolder, "tfa_icons") end
    if isfile and writefile and not isfile(path) then
        local ok, data = pcall(function()
            return game:HttpGet(ICON_BASE .. file .. "?v=" .. ICON_VER)
        end)
        -- simpan hanya kalau benar-benar file PNG (bukan halaman error)
        if ok and type(data) == "string" and #data > 8 and data:sub(2, 4) == "PNG" then
            pcall(writefile, path, data)
        end
    end
    if getcustomasset and isfile and isfile(path) then
        local ok, a = pcall(getcustomasset, path)
        if ok and a then return a end
    end
    return ""
end

local function newTab(name, ord, icon, label)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 25)
    b.Text = label or name
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.LayoutOrder = ord
    b.Parent = tabList
    corner(b, 8)
    Instance.new("UIPadding", b).PaddingLeft = UDim.new(0, 28)
    local ic = Instance.new("ImageLabel")
    ic.Size = UDim2.new(0, 18, 0, 18)
    ic.Position = UDim2.new(0, -24, 0.5, -9)
    ic.BackgroundTransparency = 1
    ic.Image = ""
    ic.Parent = b
    task.spawn(function()
        local a = iconAsset(icon)
        if a ~= "" and ic.Parent then ic.Image = a end
    end)
    tabs[name] = b
    b.MouseButton1Click:Connect(function() setTab(name) end)
end

local tabDefs = { { "Main", "home.png" }, { "Throw", "target.png", "Farm" }, { "Training", "dumbbell.png" },
    { "Sell", "coin.png" }, { "Pet", "paw.png" }, { "Event", "event.png" }, { "Chat", "chat.png" }, { "Misc", "gear.png" } }
for i, t in ipairs(tabDefs) do
    newPage(t[1])
    newTab(t[1], i, t[2], t[3])
end

-- ===== KOMPONEN =====
local sections = {}
local function section(page, keyword)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 0, 0)
    f.AutomaticSize = Enum.AutomaticSize.Y
    f.BackgroundTransparency = 1
    f.LayoutOrder = nextOrder()
    f.Parent = page
    local l = Instance.new("UIListLayout", f)
    l.Padding = UDim.new(0, 4)
    l.SortOrder = Enum.SortOrder.LayoutOrder
    sections[#sections + 1] = { f, keyword:lower() }
    return f
end

search:GetPropertyChangedSignal("Text"):Connect(function()
    local q = search.Text:lower()
    for _, s in ipairs(sections) do
        s[1].Visible = (q == "") or (s[2]:find(q, 1, true) ~= nil)
    end
end)

local function groupTitle(page, text)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, 0, 0, 16)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = Color3.new(1, 1, 1)
    l.Font = Enum.Font.GothamBold
    l.TextSize = 12
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.LayoutOrder = nextOrder()
    l.Parent = page
    return l
end

local function textBlock(parent, titleText, desc, widthOffset)
    local txt = Instance.new("Frame")
    txt.Size = UDim2.new(1, widthOffset, 0, 0)
    txt.AutomaticSize = Enum.AutomaticSize.Y
    txt.BackgroundTransparency = 1
    txt.Position = UDim2.new(0, 10, 0, 0)
    txt.Parent = parent
    local l = Instance.new("UIListLayout", txt)
    l.Padding = UDim.new(0, 2)
    l.SortOrder = Enum.SortOrder.LayoutOrder
    local pad = Instance.new("UIPadding", txt)
    pad.PaddingTop = UDim.new(0, 7)
    pad.PaddingBottom = UDim.new(0, 7)

    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(1, 0, 0, 16)
    t.BackgroundTransparency = 1
    t.Text = titleText
    t.TextColor3 = Color3.new(1, 1, 1)
    t.Font = Enum.Font.GothamBold
    t.TextSize = 12
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.LayoutOrder = 1
    t.Parent = txt

    if desc then
        local d = Instance.new("TextLabel")
        d.Size = UDim2.new(1, 0, 0, 0)
        d.AutomaticSize = Enum.AutomaticSize.Y
        d.BackgroundTransparency = 1
        d.Text = desc
        d.TextColor3 = C_GRAY
        d.Font = Enum.Font.Gotham
        d.TextSize = 10
        d.TextWrapped = true
        d.TextXAlignment = Enum.TextXAlignment.Left
        d.TextYAlignment = Enum.TextYAlignment.Top
        d.LayoutOrder = 2
        d.Parent = txt
    end
end

local statusLbl, statsLbl, usersLbl, onlineLbl, cfgStatusLbl
local toastLbl, toastTok = nil, 0
local function setStatus(t, color)
    if not TAMPILKAN_STATUS then return end
    if statusLbl and statusLbl.Parent then
        statusLbl.Text = t
        statusLbl.TextColor3 = color or C_GRAY
        return
    end
    -- tanpa baris status di Main: tampilkan sebagai pesan kecil sementara di pojok bawah
    if not (toastLbl and toastLbl.Parent) then
        toastLbl = Instance.new("TextLabel")
        toastLbl.Size = UDim2.new(0, 236, 0, 18)
        toastLbl.Position = UDim2.new(1, -244, 1, -24)
        toastLbl.BackgroundColor3 = C_BG
        toastLbl.BackgroundTransparency = 0.15
        toastLbl.BorderSizePixel = 0
        toastLbl.Font = Enum.Font.Gotham
        toastLbl.TextSize = 9
        toastLbl.TextXAlignment = Enum.TextXAlignment.Left
        toastLbl.TextTruncate = Enum.TextTruncate.AtEnd
        toastLbl.ZIndex = 30
        toastLbl.Parent = body
        corner(toastLbl, 6)
        local pad = Instance.new("UIPadding", toastLbl)
        pad.PaddingLeft = UDim.new(0, 6)
        pad.PaddingRight = UDim.new(0, 6)
    end
    toastTok = toastTok + 1
    local tok = toastTok
    toastLbl.Text = t
    toastLbl.TextColor3 = color or C_GRAY
    toastLbl.Visible = true
    task.delay(4, function()
        if toastTok == tok and toastLbl then toastLbl.Visible = false end
    end)
end
local function updateStats()
    if statsLbl and statsLbl.Parent then
        statsLbl.Text = "Tap: " .. taps .. "  |  Extra Reps: " .. extra .. "  |  ID: " .. lastId
    end
end

local switchRefresh = {}
local switchHandlers = {}

local function switchRow(parent, text, desc, key, onChange)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 0)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.BackgroundColor3 = C_ROW
    row.Text = ""
    row.AutoButtonColor = false
    row.LayoutOrder = nextOrder()
    row.Parent = parent
    corner(row, 8)
    Instance.new("UISizeConstraint", row).MinSize = Vector2.new(0, 38)
    textBlock(row, text, desc, -64)

    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(0, 40, 0, 20)
    pill.Position = UDim2.new(1, -50, 0.5, -10)
    pill.Parent = row
    corner(pill, 10)
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.Parent = pill
    corner(knob, 8)

    local function refresh(animate)
        local on = State[key]
        local col = on and C_ON or C_OFF
        local pos = on and UDim2.new(1, -18, 0, 2) or UDim2.new(0, 2, 0, 2)
        if animate then
            local info = TweenInfo.new(0.15)
            TS:Create(pill, info, { BackgroundColor3 = col }):Play()
            TS:Create(knob, info, { Position = pos }):Play()
        else
            pill.BackgroundColor3 = col
            knob.Position = pos
        end
    end
    switchRefresh[key] = refresh
    switchHandlers[key] = onChange
    row.MouseButton1Click:Connect(function()
        State[key] = not State[key]
        refresh(true)
        if onChange then onChange(State[key]) end
    end)
    refresh(false)
end

local function infoRow(parent, initial)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 0)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.BackgroundColor3 = C_ROW
    row.BorderSizePixel = 0
    row.LayoutOrder = nextOrder()
    row.Parent = parent
    corner(row, 8)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -20, 0, 0)
    lbl.AutomaticSize = Enum.AutomaticSize.Y
    lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = initial
    lbl.TextColor3 = C_GRAY
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 11
    lbl.TextWrapped = true
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextYAlignment = Enum.TextYAlignment.Top
    lbl.Parent = row
    Instance.new("UIPadding", lbl).PaddingTop = UDim.new(0, 8)
    Instance.new("UIPadding", row).PaddingBottom = UDim.new(0, 8)
    return lbl
end

local function plainText(parent, initial, center)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 0, 0)
    lbl.AutomaticSize = Enum.AutomaticSize.Y
    lbl.BackgroundTransparency = 1
    lbl.Text = initial
    lbl.TextColor3 = C_GRAY
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 11
    lbl.TextWrapped = true
    lbl.TextXAlignment = center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
    lbl.LayoutOrder = nextOrder()
    lbl.Parent = parent
    local pad = Instance.new("UIPadding", lbl)
    pad.PaddingTop = UDim.new(0, 4)
    pad.PaddingBottom = UDim.new(0, 4)
    pad.PaddingLeft = UDim.new(0, 4)
    return lbl
end

local function textBoxRow(parent, titleText, placeholder)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 54)
    row.BackgroundColor3 = C_ROW
    row.BorderSizePixel = 0
    row.LayoutOrder = nextOrder()
    row.Parent = parent
    corner(row, 8)

    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(1, -20, 0, 16)
    t.Position = UDim2.new(0, 10, 0, 6)
    t.BackgroundTransparency = 1
    t.Text = titleText
    t.TextColor3 = Color3.new(1, 1, 1)
    t.Font = Enum.Font.GothamBold
    t.TextSize = 12
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.Parent = row

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -20, 0, 24)
    box.Position = UDim2.new(0, 10, 0, 25)
    box.BackgroundColor3 = C_BG
    box.PlaceholderText = placeholder
    box.PlaceholderColor3 = C_GRAY
    box.Text = ""
    box.TextColor3 = Color3.new(1, 1, 1)
    box.Font = Enum.Font.Gotham
    box.TextSize = 11
    box.ClearTextOnFocus = false
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.ClipsDescendants = true
    box.TextTruncate = Enum.TextTruncate.AtEnd
    box.Parent = row
    corner(box, 6)
    Instance.new("UIPadding", box).PaddingLeft = UDim.new(0, 8)
    return box
end

-- deretan tombol sejajar (khusus blok config): defs = { {teks, fungsi, warna?}, ... }
local function buttonsRow(parent, defs)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 30)
    row.BackgroundTransparency = 1
    row.LayoutOrder = nextOrder()
    row.Parent = parent
    local l = Instance.new("UIListLayout", row)
    l.FillDirection = Enum.FillDirection.Horizontal
    l.Padding = UDim.new(0, 6)
    l.SortOrder = Enum.SortOrder.LayoutOrder
    local n = #defs
    local gap = (n - 1) * 6 / n
    for i, d in ipairs(defs) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1 / n, -gap, 1, 0)
        b.BackgroundColor3 = d[3] or C_ROW
        b.Text = d[1]
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Font = Enum.Font.GothamBold
        b.TextSize = 11
        b.LayoutOrder = i
        b.Parent = row
        corner(b, 8)
        b.MouseButton1Click:Connect(d[2])
    end
end

-- dropdown pilih satu; getItems() dipanggil tiap dibuka
local function makeDropdown(parent, titleText, getItems, onPick)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 0)
    holder.AutomaticSize = Enum.AutomaticSize.Y
    holder.BackgroundTransparency = 1
    holder.LayoutOrder = nextOrder()
    holder.Parent = parent
    local hl = Instance.new("UIListLayout", holder)
    hl.Padding = UDim.new(0, 4)
    hl.SortOrder = Enum.SortOrder.LayoutOrder

    local head = Instance.new("TextButton")
    head.Size = UDim2.new(1, 0, 0, 38)
    head.BackgroundColor3 = C_ROW
    head.Text = ""
    head.AutoButtonColor = false
    head.LayoutOrder = 1
    head.Parent = holder
    corner(head, 8)

    local tLbl = Instance.new("TextLabel")
    tLbl.Size = UDim2.new(1, -40, 0, 16)
    tLbl.Position = UDim2.new(0, 10, 0, 11)
    tLbl.BackgroundTransparency = 1
    tLbl.Text = titleText
    tLbl.TextColor3 = Color3.new(1, 1, 1)
    tLbl.Font = Enum.Font.GothamBold
    tLbl.TextSize = 12
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.Parent = head

    local valueLbl = Instance.new("TextLabel")
    valueLbl.Size = UDim2.new(1, -40, 0, 14)
    valueLbl.Position = UDim2.new(0, 10, 0, 21)
    valueLbl.BackgroundTransparency = 1
    valueLbl.Text = ""
    valueLbl.Visible = false
    valueLbl.TextColor3 = C_GRAY
    valueLbl.Font = Enum.Font.Gotham
    valueLbl.TextSize = 10
    valueLbl.TextXAlignment = Enum.TextXAlignment.Left
    valueLbl.Parent = head

    local arrow = Instance.new("TextLabel")
    arrow.Size = UDim2.new(0, 24, 0, 20)
    arrow.Position = UDim2.new(1, -30, 0.5, -10)
    arrow.BackgroundTransparency = 1
    arrow.Text = "v"
    arrow.TextColor3 = Color3.new(1, 1, 1)
    arrow.Font = Enum.Font.GothamBold
    arrow.TextSize = 13
    arrow.Parent = head

    local list = Instance.new("ScrollingFrame")
    list.Size = UDim2.new(1, 0, 0, 30)
    list.BackgroundColor3 = C_ROW
    list.BorderSizePixel = 0
    list.ScrollBarThickness = 3
    list.AutomaticCanvasSize = Enum.AutomaticSize.Y
    list.CanvasSize = UDim2.new(0, 0, 0, 0)
    list.Visible = false
    list.LayoutOrder = 2
    list.Parent = holder
    corner(list, 8)
    local ll = Instance.new("UIListLayout", list)
    ll.Padding = UDim.new(0, 2)
    ll.SortOrder = Enum.SortOrder.LayoutOrder
    local lpad = Instance.new("UIPadding", list)
    lpad.PaddingTop = UDim.new(0, 3)
    lpad.PaddingLeft = UDim.new(0, 4)
    lpad.PaddingRight = UDim.new(0, 4)

    local api = {}
    local current
    function api.setValue(text)
        current = (text and text ~= "") and text or nil
        if text and text ~= "" then
            valueLbl.Text = text
            valueLbl.Visible = true
            tLbl.Position = UDim2.new(0, 10, 0, 5)
        else
            valueLbl.Text = ""
            valueLbl.Visible = false
            tLbl.Position = UDim2.new(0, 10, 0, 11)
        end
    end

    local function close()
        list.Visible = false
        arrow.Text = "v"
    end

    head.MouseButton1Click:Connect(function()
        if list.Visible then close() return end
        for _, c in ipairs(list:GetChildren()) do
            if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
        end
        local items = getItems()
        if #items == 0 then
            local e = Instance.new("TextLabel")
            e.Size = UDim2.new(1, 0, 0, 24)
            e.BackgroundTransparency = 1
            e.Text = "(no configs yet)"
            e.TextColor3 = C_GRAY
            e.Font = Enum.Font.Gotham
            e.TextSize = 11
            e.Parent = list
        end
        for i, name in ipairs(items) do
            local b = Instance.new("TextButton")
            b.Size = UDim2.new(1, 0, 0, 24)
            b.BackgroundColor3 = C_BG
            b.Text = name
            b.TextColor3 = Color3.new(1, 1, 1)
            b.Font = Enum.Font.Gotham
            b.TextSize = 11
            b.LayoutOrder = i
            b.Parent = list
            corner(b, 6)
            if name == current then
                local bar = Instance.new("Frame")
                bar.Size = UDim2.new(0, 3, 0, 16)
                bar.Position = UDim2.new(0, 8, 0.5, -8)
                bar.BackgroundColor3 = Color3.new(1, 1, 1)
                bar.BorderSizePixel = 0
                bar.Parent = b
                corner(bar, 2)
            end
            b.MouseButton1Click:Connect(function()
                api.setValue(name)
                close()
                onPick(name)
            end)
        end
        list.Size = UDim2.new(1, 0, 0, math.clamp(#items * 26 + 8, 30, 112))
        list.Visible = true
        arrow.Text = "^"
    end)
    return api
end

-- Baris gabungan: judul + dropdown pilih (single/multi) + switch terpisah
-- options = { {key=, label=, right=?} }; onPick(key) dipanggil saat pilihan berubah (nil = dikosongkan)
local function selectSwitchRow(parent, title, desc, options, multi, stateKey, defaultLabel, onToggle, placeholder, onPick, initialKey)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 0)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.BackgroundColor3 = C_ROW
    row.LayoutOrder = nextOrder()
    row.Parent = parent
    corner(row, 8)
    local rl = Instance.new("UIListLayout", row)
    rl.SortOrder = Enum.SortOrder.LayoutOrder

    -- baris atas: teks (boleh turun baris) di kiri, tombol pilih + switch di kanan
    local top = Instance.new("Frame")
    top.Size = UDim2.new(1, 0, 0, 0)
    top.AutomaticSize = Enum.AutomaticSize.Y
    top.BackgroundTransparency = 1
    top.LayoutOrder = 1
    top.Parent = row
    Instance.new("UISizeConstraint", top).MinSize = Vector2.new(0, 44)
    textBlock(top, title, desc, -160)

    local selectBtn = Instance.new("TextButton")
    selectBtn.Size = UDim2.new(0, 84, 0, 24)
    selectBtn.Position = UDim2.new(1, -142, 0.5, -12)
    selectBtn.BackgroundColor3 = C_BG
    selectBtn.Text = placeholder and (defaultLabel .. "...") or defaultLabel
    selectBtn.TextColor3 = placeholder and C_GRAY or Color3.new(1, 1, 1)
    selectBtn.Font = Enum.Font.Gotham
    selectBtn.TextSize = 10
    selectBtn.AutoButtonColor = false
    selectBtn.ClipsDescendants = true
    selectBtn.TextTruncate = Enum.TextTruncate.AtEnd
    selectBtn.BorderSizePixel = 0
    selectBtn.Parent = top
    corner(selectBtn, 6)

    -- switch: ukuran dan posisi sama persis dengan switchRow biasa
    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(0, 40, 0, 20)
    pill.Position = UDim2.new(1, -50, 0.5, -10)
    pill.BorderSizePixel = 0
    pill.Parent = top
    corner(pill, 10)
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.BorderSizePixel = 0
    knob.Parent = pill
    corner(knob, 8)

    local function refresh(animate)
        local on = State[stateKey]
        local col = on and C_ON or C_OFF
        local pos = on and UDim2.new(1, -18, 0, 2) or UDim2.new(0, 2, 0, 2)
        if animate then
            local info = TweenInfo.new(0.15)
            TS:Create(pill, info, { BackgroundColor3 = col }):Play()
            TS:Create(knob, info, { Position = pos }):Play()
        else
            pill.BackgroundColor3 = col
            knob.Position = pos
        end
    end
    switchRefresh[stateKey] = refresh
    switchHandlers[stateKey] = onToggle

    local pillBtn = Instance.new("TextButton")
    pillBtn.Size = UDim2.new(1, 0, 1, 0)
    pillBtn.BackgroundTransparency = 1
    pillBtn.Text = ""
    pillBtn.Parent = pill
    pillBtn.MouseButton1Click:Connect(function()
        State[stateKey] = not State[stateKey]
        refresh(true)
        if onToggle then onToggle(State[stateKey]) end
    end)
    refresh(false)

    local list = Instance.new("Frame")
    list.Size = UDim2.new(1, -16, 0, 0)
    list.Position = UDim2.new(0, 8, 0, 0)
    list.AutomaticSize = Enum.AutomaticSize.Y
    list.BackgroundTransparency = 1
    list.Visible = false
    list.LayoutOrder = 2
    list.Parent = row
    local ll = Instance.new("UIListLayout", list)
    ll.Padding = UDim.new(0, 3)
    ll.SortOrder = Enum.SortOrder.LayoutOrder
    local lpad = Instance.new("UIPadding", list)
    lpad.PaddingBottom = UDim.new(0, 8)

    local selected = {}
    local marks = {}

    -- garis indikator putih di kiri, hanya muncul di opsi yang dipilih
    local function paint(opt)
        if marks[opt.key] then marks[opt.key].Visible = selected[opt.key] == true end
    end

    local function updateSelectLabel()
        local names = {}
        for _, opt in ipairs(options) do
            if selected[opt.key] then names[#names + 1] = opt.label end
        end
        if #names > 0 then
            selectBtn.Text = table.concat(names, ", ")
            selectBtn.TextColor3 = Color3.new(1, 1, 1)
        else
            selectBtn.Text = placeholder and (defaultLabel .. "...") or defaultLabel
            selectBtn.TextColor3 = placeholder and C_GRAY or Color3.new(1, 1, 1)
        end
    end

    for i, opt in ipairs(options) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 26)
        b.BackgroundColor3 = C_BG
        b.Text = ""
        b.AutoButtonColor = false
        b.BorderSizePixel = 0
        b.LayoutOrder = i
        b.Parent = list
        corner(b, 6)

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(0, 3, 0, 18)
        bar.Position = UDim2.new(0, 6, 0.5, -9)
        bar.BackgroundColor3 = Color3.new(1, 1, 1)
        bar.BorderSizePixel = 0
        bar.Visible = false
        bar.Parent = b
        corner(bar, 2)
        marks[opt.key] = bar

        local nm = Instance.new("TextLabel")
        nm.Size = UDim2.new(1, -78, 1, 0)
        nm.Position = UDim2.new(0, 18, 0, 0)
        nm.BackgroundTransparency = 1
        nm.Text = opt.label
        nm.TextColor3 = Color3.new(1, 1, 1)
        nm.Font = Enum.Font.Gotham
        nm.TextSize = 11
        nm.TextXAlignment = Enum.TextXAlignment.Left
        nm.TextTruncate = Enum.TextTruncate.AtEnd
        nm.Parent = b

        if opt.right then
            local rt = Instance.new("TextLabel")
            rt.Size = UDim2.new(0, 56, 1, 0)
            rt.Position = UDim2.new(1, -62, 0, 0)
            rt.BackgroundTransparency = 1
            rt.Text = opt.right
            rt.TextColor3 = C_GRAY
            rt.Font = Enum.Font.Gotham
            rt.TextSize = 11
            rt.TextXAlignment = Enum.TextXAlignment.Right
            rt.Parent = b
        end

        b.MouseButton1Click:Connect(function()
            if multi then
                selected[opt.key] = not selected[opt.key]
                paint(opt)
                updateSelectLabel()
                if onPick then onPick(opt.key, selected[opt.key]) end
            else
                local was = selected[opt.key]
                for _, o in ipairs(options) do
                    selected[o.key] = false
                    paint(o)
                end
                if was and placeholder then
                    -- ketuk lagi pilihan yang sama = kosongkan (kembali ke teks abu-abu)
                    updateSelectLabel()
                    if onPick then onPick(nil) end
                else
                    selected[opt.key] = true
                    paint(opt)
                    updateSelectLabel()
                    if onPick then onPick(opt.key) end
                end
                list.Visible = false
            end
        end)
    end

    -- pilihan tunggal: initialKey terpilih dari awal; tanpa placeholder, opsi pertama otomatis terpilih
    if not multi then
        if initialKey ~= nil and marks[initialKey] then
            selected[initialKey] = true
        elseif not placeholder and options[1] then
            selected[options[1].key] = true
        end
    end
    for _, opt in ipairs(options) do paint(opt) end
    updateSelectLabel()

    selectBtn.MouseButton1Click:Connect(function()
        list.Visible = not list.Visible
    end)

    return selected
end

-- ===== LOGIKA UMUM =====
local function getHRP()
    return lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
end

-- matikan switch dari kode (switch ikut geser ke OFF)
local function forceOff(key)
    State[key] = false
    if switchRefresh[key] then switchRefresh[key](true) end
end

-- ubah satu switch dari kode (visual ikut berubah, handler dipanggil)
local function applyState(key, value)
    if State[key] == nil or State[key] == value then return end
    State[key] = value
    if switchRefresh[key] then switchRefresh[key](false) end
    if switchHandlers[key] then switchHandlers[key](value) end
end

local function restoreLook()
    pcall(function() R.Throw_Cancel:InvokeServer() end)
    local char = lp.Character
    if char then
        for _, v in ipairs(char:GetDescendants()) do
            if v:IsA("BasePart") then
                if v.Name ~= "HumanoidRootPart" then v.Transparency = 0 end
                v.LocalTransparencyModifier = 0
            elseif v:IsA("Decal") then
                v.Transparency = 0
            end
        end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then workspace.CurrentCamera.CameraSubject = hum end
    end
    workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end

-- ===== TRAINING (+ TAP BONUS) =====
-- lingkaran latihan ada di plot milik sendiri (posisinya beda tiap server)
local function getTrainSpot()
    local props = workspace:FindFirstChild("LocalPlotProps")
    local area = props and props:FindFirstChild("TrainingArea")
    return area and area:FindFirstChild("TrainingSpot")
end

local function tpToTraining()
    local spot = getTrainSpot()
    local h = getHRP()
    if not (spot and h) then return false end
    h.CFrame = CFrame.new(spot.Position + Vector3.new(0, TP_HEIGHT, 0))
    return true
end

local function alive()
    return State.AutoTrain and getgenv().__ThrowToken == myToken
end

-- tap bonus: menekan tombol popup asli (PlayerGui.TrainingSequence.TapBonusLayer.TapBonus)
-- dicek berhasil kalau tulisan "2x" muncul di layar
local tapSeq = 0 -- ID bonus terakhir, di-reset tiap latihan baru dimulai

do
    local function tekanTombol(btn)
        local okC, conns = pcall(getconnections, btn.Activated)
        if okC and type(conns) == "table" and conns[1] then
            local ok = pcall(function() conns[1]:Fire() end)
            if ok then return true end
        end
        return (pcall(firesignal, btn.Activated))
    end

    local function ada2x()
        local pg = lp:FindFirstChild("PlayerGui")
        if not pg then return false end
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("TextLabel") and d.Visible and d.Text ~= "" then
                local t = (d.Text:gsub("%s", ""))
                if t:match("^2[xX]") or t:match("^2\195\151") or t:match("^[xX]2") or t:match("^\195\1512") then
                    return true
                end
            end
        end
        return false
    end

    getgenv().__TapConn = R.Training_Bonus.OnClientEvent:Connect(function(...)
        lastEvent = os.clock()
        if not State.AutoTrain then return end

        local id = tonumber((...)) or (tapSeq + 1)
        task.spawn(function()
            local pg = lp:FindFirstChild("PlayerGui")
            local seq = pg and pg:FindFirstChild("TrainingSequence")
            local layer = seq and seq:FindFirstChild("TapBonusLayer")
            local btn = layer and layer:WaitForChild("TapBonus", 1)
            if not btn then
                setStatus("Tombol tap bonus tidak ditemukan", C_WARN)
                return
            end
            task.wait(TAP_DELAY)
            if not (btn.Parent and tekanTombol(btn)) then
                setStatus("Gagal menekan tombol tap bonus (ID " .. tostring(id) .. ")", C_WARN)
                return
            end

            local counted = false
            for _ = 1, 8 do
                task.wait(0.15)
                if ada2x() then counted = true; break end
            end
            if counted then
                tapSeq = id
                taps += 1
                lastId = id
                updateStats()
            else
                setStatus("Ditekan, tapi tulisan 2x tidak muncul (ID " .. tostring(id) .. ")", C_WARN)
            end
        end)
    end)
end

local function trainLoop()
    running = true
    local started = false
    while alive() do
        if started and os.clock() - lastEvent > SILENT_LIMIT then
            started = false
            setStatus("Bonus berhenti, cek ulang latihan...", C_WARN)
        end

        if not started then
            local okS, res = pcall(function() return R.Training_Start:InvokeServer() end)
            local reason = (okS and typeof(res) == "table" and res.Ok == false) and tostring(res.Reason) or nil

            if not okS then
                setStatus("Start error", C_WARN)
                task.wait(RETRY)
            elseif reason == "Busy" then
                started = true
                lastEvent = os.clock()
                setStatus("Latihan sudah aktif (Busy)", C_GOOD)
            elseif reason == "TooFar" then
                if tpToTraining() then
                    setStatus("Teleport ke lingkaran latihan...", C_GRAY)
                    task.wait(0.6)
                else
                    setStatus("Lingkaran latihan tidak ditemukan", C_WARN)
                    task.wait(RETRY)
                end
            elseif reason then
                setStatus("Start ditolak: " .. reason, C_WARN)
                task.wait(RETRY)
            else
                started = true
                tapSeq = 0
                lastEvent = os.clock()
                setStatus("Latihan berjalan", C_GOOD)
            end
        end
        task.wait(1)
    end
    running = false
end

local function stopTraining()
    pcall(function() R.Training_Stop:InvokeServer() end)
end

local function setTrain(on)
    if on then
        if State.AutoThrow or State.AutoIndex then
            forceOff("AutoTrain")
            setStatus("Auto Throw lagi nyala, Auto Training dibatalkan", C_WARN)
            return
        end
        if running then return end
        task.spawn(trainLoop)
    else
        setStatus("Menghentikan latihan...", C_GRAY)
        task.spawn(function()
            local t0 = os.clock()
            while running and os.clock() - t0 < 5 do task.wait(0.1) end
            stopTraining()
            setStatus("Latihan berhenti", C_GRAY)
        end)
    end
end

-- ===== LOOP UMUM (Equip Best, Sell, Upgrade) =====
local loops = {}

local function summarize(res)
    if typeof(res) ~= "table" then return tostring(res) end
    local p = {}
    for k, v in pairs(res) do p[#p + 1] = tostring(k) .. "=" .. tostring(v) end
    local s = table.concat(p, ", ")
    return #s > 90 and s:sub(1, 90) .. "..." or s
end

local function callOnce(remoteName, label)
    local okC, res = pcall(function() return R[remoteName]:InvokeServer() end)
    if not okC then
        setStatus(label .. ": error", C_WARN)
    elseif typeof(res) == "table" and res.Ok == false then
        setStatus(label .. ": " .. tostring(res.Reason), C_WARN)
    else
        setStatus(label .. ": " .. summarize(res), C_GOOD)
    end
end

local function startFnLoop(key, interval, fn)
    if loops[key] then return end
    loops[key] = true
    task.spawn(function()
        while State[key] and getgenv().__ThrowToken == myToken do
            local okF, err = pcall(fn)
            if not okF then setStatus("Error: " .. tostring(err), C_WARN) end
            local t0 = os.clock()
            while State[key] and getgenv().__ThrowToken == myToken and os.clock() - t0 < interval do
                task.wait(0.5)
            end
        end
        loops[key] = false
    end)
end

local function startLoop(key, remoteName, interval, label)
    startFnLoop(key, interval, function() callOnce(remoteName, label) end)
end

-- upgrade bar stand (kalau TooFar, teleport ke lingkaran latihan, kecuali Auto Throw nyala)
local function upgradeBar()
    local okC, res = pcall(function() return R.Stand_Upgrade:InvokeServer() end)
    if okC and typeof(res) == "table" and res.Ok == false and tostring(res.Reason) == "TooFar" then
        if not State.AutoThrow and not State.AutoIndex and tpToTraining() then
            task.wait(0.6)
            okC, res = pcall(function() return R.Stand_Upgrade:InvokeServer() end)
        end
    end
    if not okC then
        setStatus("Upgrade Bar: error", C_WARN)
    elseif typeof(res) == "table" and res.Ok == false then
        setStatus("Upgrade Bar: " .. tostring(res.Reason), C_WARN)
    else
        setStatus("Upgrade Bar: " .. summarize(res), C_GOOD)
    end
end

-- ===== MAKANAN (indeks lebih tinggi dianggap lebih baik) =====
local foodNext = 1       -- indeks berikutnya yang dicoba dibeli
local foodBest = 0       -- indeks makanan terbaik yang sudah dimiliki
local foodEquipped = 0

local function buyFood()
    for _ = 1, 80 do
        if not State.AutoBuyFood then return end
        if foodNext > FOOD_MAX then
            setStatus("Buy Food: sudah mencapai batas indeks", C_GRAY)
            return
        end
        local okB, res = pcall(function() return R.Shop_Buy:InvokeServer(foodNext) end)
        if not okB then
            setStatus("Buy Food: error", C_WARN)
            return
        end
        local reason = (typeof(res) == "table" and res.Ok == false) and tostring(res.Reason):lower() or nil
        if not reason then
            foodBest = math.max(foodBest, foodNext)
            setStatus("Beli makanan #" .. foodNext .. " berhasil", C_GOOD)
            foodNext += 1
            task.wait(0.3)
        elseif reason:find("owned") or reason:find("already") or reason:find("bought") then
            foodBest = math.max(foodBest, foodNext)
            foodNext += 1
            task.wait(0.15)
        else
            setStatus("Buy Food #" .. foodNext .. ": " .. reason, C_WARN)
            return
        end
    end
end

local function equipBestFood()
    if State.AutoIndex then return end -- rotasi makanan Auto Index yang mengatur
    -- belum tahu makanan terbaik: coba dari atas, yang pertama berhasil di-equip = terbaik yang dimiliki
    if foodBest <= 0 then
        for i = FOOD_MAX, 1, -1 do
            if not State.AutoEquipFood then return end
            local okE, res = pcall(function() return R.Shop_Equip:InvokeServer(i) end)
            local reason = (okE and typeof(res) == "table" and res.Ok == false) and tostring(res.Reason):lower() or nil
            if okE and (not reason or reason:find("already")) then
                foodBest = i
                foodEquipped = i
                setStatus("Makanan terbaik #" .. i .. " dipakai", C_GOOD)
                return
            end
            task.wait(0.08)
        end
        setStatus("Equip Food: tidak ada makanan yang bisa di-equip", C_WARN)
        return
    end

    if foodBest == foodEquipped then return end
    local okE, res = pcall(function() return R.Shop_Equip:InvokeServer(foodBest) end)
    if okE and not (typeof(res) == "table" and res.Ok == false) then
        foodEquipped = foodBest
        setStatus("Equip makanan #" .. foodBest, C_GOOD)
    else
        setStatus("Equip Food #" .. foodBest .. ": " .. summarize(res), C_WARN)
    end
end

-- ===== AUTO THROW =====
-- garis lempar global: Workspace.StarterArea.CrossLine
local function getThrowLine()
    local area = workspace:FindFirstChild("StarterArea")
    return area and area:FindFirstChild("CrossLine")
end

local function tpToThrow(useSaved)
    local h = getHRP()
    if not h then return false end
    local saved = getgenv().THROW_POS

    if useSaved and saved then
        h.CFrame = CFrame.new(saved + Vector3.new(0, 0.5, 0))
        return true
    end

    local line = getThrowLine()
    if line and line:IsA("BasePart") then
        local p = line.Position
        h.CFrame = CFrame.new(p.X, p.Y + LINE_HEIGHT, p.Z)
        return true
    end

    if saved then
        h.CFrame = CFrame.new(saved + Vector3.new(0, 0.5, 0))
        return true
    end
    return false
end

-- ===== POP UP HEWAN =====
local popupHolder = Instance.new("Frame")
popupHolder.Name = "PopupHewan"
popupHolder.BackgroundTransparency = 1
popupHolder.Size = UDim2.new(0, 210, 0, 240)
popupHolder.Position = UDim2.new(0.5, -105, 0, -30)
popupHolder.ZIndex = 50
popupHolder.Parent = gui
local popupList = Instance.new("UIListLayout", popupHolder)
popupList.Padding = UDim.new(0, 5)
popupList.HorizontalAlignment = Enum.HorizontalAlignment.Center
popupList.SortOrder = Enum.SortOrder.LayoutOrder

local POP_RARITY = {
    common = Color3.fromRGB(170, 170, 180),
    uncommon = Color3.fromRGB(90, 200, 120),
    rare = Color3.fromRGB(80, 150, 240),
    epic = Color3.fromRGB(170, 100, 240),
    legendary = Color3.fromRGB(250, 190, 60),
    mythic = Color3.fromRGB(240, 80, 110),
    divine = Color3.fromRGB(255, 235, 140),
    sovereign = Color3.fromRGB(255, 80, 80),
}
local POP_VARIANT = {
    gold = Color3.fromRGB(245, 197, 66),
    diamond = Color3.fromRGB(111, 216, 255),
    emerald = Color3.fromRGB(80, 220, 140),
    rainbow = Color3.fromRGB(255, 150, 255),
    ruby = Color3.fromRGB(235, 60, 80),
}
local POP_SIZE = {
    titanic = Color3.fromRGB(255, 95, 162),
    giant = Color3.fromRGB(255, 154, 60),
}
local popupN = 0

local POP_SFX = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc",
    "Ud", "Dd", "Td", "Qad", "Qid", "Sxd", "Spd", "Ocd", "Nod", "Vg" }

local function popFmt(n)
    n = tonumber(n)
    if not n or n ~= n then return nil end
    local i = 1
    while n >= 1000 and i < #POP_SFX do
        n = n / 1000
        i += 1
    end
    local s
    if n >= 100 then
        s = ("%.0f"):format(n)
    elseif n >= 10 then
        s = ("%.1f"):format(n)
    else
        s = ("%.2f"):format(n)
    end
    if s:find("%.") then
        s = (s:gsub("0+$", ""))
        s = (s:gsub("%.$", ""))
    end
    return s .. POP_SFX[i]
end

local function popNorm(s) return (tostring(s):lower():gsub("[%s_%-]", "")) end

local function popHitung(m)
    local n = 0
    for _, d in ipairs(m:GetDescendants()) do
        if d:IsA("BasePart") then n += 1 end
    end
    return n
end

local function popCariIn(folder, key)
    if not folder then return nil end
    for _, c in ipairs(folder:GetChildren()) do
        if c:IsA("Model") and popNorm(c.Name) == key then return c end
    end
    return nil
end

local popCache = {}
local POP_MUT = { "diamond", "emerald", "gold", "rainbow", "ruby" }

local function popCari(nama)
    local key = popNorm(nama)
    local keys = { key }
    for _, mu in ipairs(POP_MUT) do
        if key:sub(1, #mu) == mu then keys[#keys + 1] = key:sub(#mu + 1) end
        if key:sub(-#mu) == mu then keys[#keys + 1] = key:sub(1, #key - #mu) end
    end
    for _, k in ipairs(keys) do
        local c = popCache[k]
        if c and c.Parent then return c end
    end
    local lokasi = { lp.PlayerGui:FindFirstChild("StudioAnimals") }
    local plots = workspace:FindFirstChild("Plots")
    if plots then
        for _, plot in ipairs(plots:GetChildren()) do
            lokasi[#lokasi + 1] = plot:FindFirstChild("Animals")
        end
    end
    for _, k in ipairs(keys) do
        for _, f in ipairs(lokasi) do
            local m = popCariIn(f, k)
            if m and popHitung(m) >= 5 then
                popCache[k] = m
                return m
            end
        end
    end
    return nil
end

local function popGambar(parent, src, z)
    local vp
    local ok = pcall(function()
        local m = src:Clone()
        if not m then error("clone gagal") end
        for _, d in ipairs(m:GetDescendants()) do
            if d:IsA("BaseScript") or d:IsA("BillboardGui") or d:IsA("SurfaceGui") then
                d:Destroy()
            end
        end
        vp = Instance.new("ViewportFrame")
        vp.Size = UDim2.new(1, 0, 1, 0)
        vp.BackgroundTransparency = 1
        vp.Ambient = Color3.fromRGB(190, 190, 190)
        vp.ZIndex = z
        vp.Parent = parent
        local cam = Instance.new("Camera")
        cam.FieldOfView = 40
        vp.CurrentCamera = cam
        cam.Parent = vp
        m.Parent = vp
        local piv = m:GetPivot()
        local cf, sz = m:GetBoundingBox()
        local dist = math.max(sz.X, sz.Y, sz.Z) * 1.7 + 1
        local arah = (piv.LookVector + piv.UpVector * 0.35 + piv.RightVector * 0.4).Unit
        cam.CFrame = CFrame.lookAt(cf.Position + arah * dist, cf.Position)
    end)
    if not ok and vp then vp:Destroy() end
    return ok
end

local POP_MUTNAMES = { diamond = true, emerald = true, gold = true, rainbow = true, ruby = true }
local POP_KOSONG = { [""] = true, none = true, ["false"] = true }

-- baca varian (mutasi) dan ukuran dari hasil lemparan; nama field dicari otomatis
local function popBaca(r)
    local varian, ukuran
    for k, v in pairs(r) do
        if type(v) == "string" and k ~= "DisplayName" and k ~= "Rarity" then
            local kl, vl = tostring(k):lower(), v:lower()
            if not POP_KOSONG[vl] then
                if not varian and vl ~= "normal" and (POP_MUTNAMES[vl] or kl:find("mut") or kl:find("variant")) then
                    varian = v
                elseif not ukuran and kl:find("size") then
                    ukuran = v
                end
            end
        end
    end
    return varian, ukuran
end

local function popupHewan(r)
    if typeof(r) ~= "table" then return end
    popupN += 1

    local list = {}
    for _, c in ipairs(popupHolder:GetChildren()) do
        if c:IsA("Frame") then list[#list + 1] = c end
    end
    table.sort(list, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
    while #list >= 3 do table.remove(list, 1):Destroy() end

    local nama = tostring(r.DisplayName or "?")
    local rarity = tostring(r.Rarity or "")
    local varian, ukuran = popBaca(r)
    local income = popFmt(r.Income or r.IncomePerSecond)

    local warnaRar = POP_RARITY[rarity:lower()] or C_GRAY
    local teks1 = varian and varian:upper() or rarity:upper()
    local warna1 = varian and (POP_VARIANT[varian:lower()] or Color3.fromRGB(240, 240, 245)) or warnaRar

    local w = Instance.new("Frame")
    w.LayoutOrder = popupN
    w.Size = UDim2.new(1, 0, 0, 76)
    w.BackgroundTransparency = 1
    w.ZIndex = 50
    w.Parent = popupHolder

    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 1, 0)
    f.Position = UDim2.new(0, 0, 0, -130)
    f.BackgroundColor3 = C_BG
    f.BorderSizePixel = 0
    f.ZIndex = 50
    f.Parent = w
    corner(f, 8)
    local st = Instance.new("UIStroke", f)
    st.Color = Color3.fromRGB(120, 120, 130)
    st.Thickness = 2

    local img = Instance.new("Frame")
    img.Size = UDim2.new(0, 76, 1, 0)
    img.BackgroundColor3 = warnaRar:Lerp(Color3.new(0, 0, 0), 0.55)
    img.BorderSizePixel = 0
    img.ZIndex = 51
    img.Parent = f

    local garis = Instance.new("Frame")
    garis.Size = UDim2.new(0, 1, 1, 0)
    garis.Position = UDim2.new(0, 76, 0, 0)
    garis.BackgroundColor3 = Color3.fromRGB(120, 120, 130)
    garis.BorderSizePixel = 0
    garis.ZIndex = 53
    garis.Parent = f

    local sudah = false
    local ikon = r.Image or r.Icon
    if type(ikon) == "string" and ikon:find("rbx") then
        local il = Instance.new("ImageLabel")
        il.Size = UDim2.new(1, 0, 1, 0)
        il.BackgroundTransparency = 1
        il.Image = ikon
        il.ScaleType = Enum.ScaleType.Fit
        il.ZIndex = 52
        il.Parent = img
        sudah = true
    end
    if not sudah then
        local hl = Instance.new("TextLabel")
        hl.Size = UDim2.new(1, 0, 1, 0)
        hl.BackgroundTransparency = 1
        hl.Text = nama:sub(1, 1):upper()
        hl.TextColor3 = warnaRar
        hl.Font = Enum.Font.GothamBold
        hl.TextSize = 30
        hl.ZIndex = 52
        hl.Parent = img
        task.spawn(function()
            for _ = 1, 8 do
                if not f.Parent then return end
                local src = popCari(nama)
                if src then
                    if popGambar(img, src, 52) then hl:Destroy() end
                    return
                end
                task.wait(0.4)
            end
        end)
    end

    local box = Instance.new("Frame")
    box.Size = UDim2.new(1, -88, 1, -2)
    box.Position = UDim2.new(0, 82, 0, 0)
    box.BackgroundTransparency = 1
    box.ZIndex = 51
    box.Parent = f
    local bl = Instance.new("UIListLayout", box)
    bl.VerticalAlignment = Enum.VerticalAlignment.Center
    bl.SortOrder = Enum.SortOrder.LayoutOrder

    local function baris(order, teks, size, warna)
        local t = Instance.new("TextLabel")
        t.LayoutOrder = order
        t.Size = UDim2.new(1, -24, 0, size + 4)
        t.BackgroundTransparency = 1
        t.Text = teks
        t.TextColor3 = warna
        t.Font = Enum.Font.GothamBold
        t.TextSize = size
        t.TextXAlignment = Enum.TextXAlignment.Left
        t.TextTruncate = Enum.TextTruncate.AtEnd
        t.ZIndex = 52
        t.Parent = box
    end
    if teks1 ~= "" then baris(1, teks1, 10, warna1) end
    baris(2, nama, 13, Color3.new(1, 1, 1))
    if ukuran then
        baris(3, ukuran:upper(), 10, POP_SIZE[ukuran:lower()] or C_GRAY)
    end
    if income then
        baris(4, "$" .. income .. "/s", 11, C_GOOD)
    end

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, 0, 0, 2)
    bar.Position = UDim2.new(0, 0, 1, -2)
    bar.BackgroundColor3 = warna1
    bar.BorderSizePixel = 0
    bar.ZIndex = 53
    bar.Parent = f

    local tertutup = false
    local function tutup()
        if tertutup or not f.Parent then return end
        tertutup = true
        TS:Create(f, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0, 0, 0, -130) }):Play()
        task.wait(0.32)
        w:Destroy()
    end

    local x = Instance.new("TextButton")
    x.Size = UDim2.new(0, 26, 0, 26)
    x.Position = UDim2.new(1, -28, 0, 2)
    x.BackgroundTransparency = 1
    x.Text = "×"
    x.TextColor3 = Color3.fromRGB(200, 200, 205)
    x.Font = Enum.Font.GothamBold
    x.TextSize = 18
    x.AutoButtonColor = false
    x.ZIndex = 54
    x.Parent = f
    x.Activated:Connect(tutup)

    TS:Create(f, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(0, 0, 0, 0) }):Play()
    TS:Create(bar, TweenInfo.new(3.2, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) }):Play()
    task.delay(3.2, tutup)
end

local tooFarStreak = 0

local function doThrow()
    local s = R.Throw_Start:InvokeServer()
    if typeof(s) ~= "table" then
        setStatus("Start: balasan tidak dikenal", C_WARN)
        task.wait(2)
        return
    end

    if not s.Ok then
        local why = tostring(s.Reason)
        if why == "TooFar" then
            tooFarStreak += 1
            if tooFarStreak >= 6 then
                setStatus("TooFar terus: cek garis lempar", C_WARN)
                tooFarStreak = 0
                task.wait(5)
            elseif tpToThrow(tooFarStreak >= 3) then
                setStatus("TooFar, balik ke posisi lempar...", C_GRAY)
                task.wait(0.6)
            else
                setStatus("TooFar: posisi lempar tidak ditemukan", C_WARN)
                task.wait(2)
            end
        elseif why == "Busy" then
            setStatus("Busy, reset sesi lempar", C_WARN)
            pcall(function() R.Throw_Complete:InvokeServer() end)
            task.wait(0.5)
            pcall(function() R.Throw_Cancel:InvokeServer() end)
            task.wait(1)
        elseif why == "Cooldown" then
            task.wait(0.5)
        else
            setStatus("Start ditolak: " .. why, C_WARN)
            task.wait(2)
        end
        return
    end
    tooFarStreak = 0

    -- Start berhasil = posisi ini valid, simpan sebagai cadangan
    if not getgenv().THROW_POS then
        local h = getHRP()
        if h then getgenv().THROW_POS = h.Position end
    end


    local r = R.Throw_Resolve:InvokeServer(THROW_ACCURACY)
    if typeof(r) ~= "table" or not r.Ok then
        setStatus("Resolve gagal", C_WARN)
        pcall(function() R.Throw_Cancel:InvokeServer() end)
        task.wait(2)
        return
    end

    throws += 1
    setStatus(("Lempar #%d: %s (%s)"):format(throws, tostring(r.DisplayName), tostring(r.Rarity)), C_GOOD)
    pcall(popupHewan, r)
    if getgenv().__TFAWebhook then pcall(getgenv().__TFAWebhook, r) end
    if DEBUG_RESOLVE then
        pcall(function()
            local f = {}
            for k, v in pairs(r) do f[#f + 1] = tostring(k) .. "=" .. tostring(v) end
            table.sort(f)
            local log = getgenv().__ResolveLog or {}
            table.insert(log, table.concat(f, ", "))
            while #log > 6 do table.remove(log, 1) end
            getgenv().__ResolveLog = log
            if setclipboard then setclipboard(table.concat(log, "\n")) end
        end)
    end

    task.wait((tonumber(r.FlightTime) or 6) + THROW_EXTRA)

    local done = false
    task.spawn(function()
        pcall(function() R.Throw_Complete:InvokeServer() end)
        done = true
    end)
    local t0 = os.clock()
    while not done and os.clock() - t0 < 3 do task.wait(0.1) end

    task.wait(0.5)
    tpToThrow()   -- karakter dipindah game ke kandang, balik ke garis lempar
end

local function throwLoop()
    throwing = true
    if tpToThrow() then
        setStatus("Teleport ke garis lempar...", C_GRAY)
        task.wait(0.5)
    end
    while (State.AutoThrow or State.AutoIndex) and not throwPause and getgenv().__ThrowToken == myToken do
        local okT, err = pcall(doThrow)
        if not okT then
            setStatus("Error: " .. tostring(err), C_WARN)
            task.wait(2)
        end
        task.wait(0.2)
    end
    throwing = false
end

local function setThrow(on)
    if on then
        if State.AutoTrain then
            forceOff("AutoThrow")
            setStatus("Auto Training lagi nyala, Auto Throw dibatalkan", C_WARN)
            return
        end
        if State.AutoIndex then
            forceOff("AutoThrow")
            setStatus("Auto Index lagi nyala, Auto Throw dibatalkan", C_WARN)
            return
        end
        if throwing then return end
        task.spawn(throwLoop)
    else
        setStatus("Menghentikan lempar...", C_GRAY)
        task.spawn(function()
            local t0 = os.clock()
            while throwing and os.clock() - t0 < 12 do task.wait(0.2) end
            restoreLook()
            setStatus("Lempar berhenti", C_GRAY)
        end)
    end
end

-- ===== VISUAL: INVISIBLE (hanya di layarmu) =====
local setInvisible
do
    local origVal = setmetatable({}, { __mode = "k" })
    local invisRunning = false

    local function hideObject(o, hidden)
        if o:IsA("BasePart") or o:IsA("Decal") or o:IsA("Texture") then
            if hidden then
                if origVal[o] == nil then origVal[o] = o.Transparency end
                o.Transparency = 1
            elseif origVal[o] ~= nil then
                o.Transparency = origVal[o]
                origVal[o] = nil
            end
        elseif o:IsA("BillboardGui") or o:IsA("SurfaceGui") or o:IsA("ParticleEmitter")
            or o:IsA("Beam") or o:IsA("Trail") or o:IsA("Highlight") or o:IsA("Light") then
            if hidden then
                if origVal[o] == nil then origVal[o] = o.Enabled end
                o.Enabled = false
            elseif origVal[o] ~= nil then
                o.Enabled = origVal[o]
                origVal[o] = nil
            end
        end
    end

    local function invisTick(on)
        local char = lp.Character
        if not char then return end
        for _, d in ipairs(char:GetDescendants()) do hideObject(d, on) end
    end

    local function startInvisLoop()
        if invisRunning then return end
        if not State.Invisible then
            pcall(invisTick, false)
            return
        end
        invisRunning = true
        task.spawn(function()
            while getgenv().__ThrowToken == myToken and State.Invisible do
                pcall(invisTick, true)
                task.wait(0.5)
            end
            pcall(invisTick, false)
            invisRunning = false
        end)
    end

    function setInvisible()
        startInvisLoop()
    end
end

-- ===== ESP PLAYER =====
local setESP
do
    local folder = Instance.new("Folder")
    folder.Name = "ESPPlayer"
    folder.Parent = gui
    local entries = {}
    local conns = {}
    local running = false
    local ESP_COLOR = Color3.fromRGB(255, 80, 80)

    local function hapus(plr)
        local e = entries[plr]
        if e then
            pcall(function() e.hl:Destroy() end)
            pcall(function() e.bb:Destroy() end)
            entries[plr] = nil
        end
    end

    local function pasang(plr)
        if plr == lp then return end
        hapus(plr)
        local char = plr.Character
        local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"))
        if not root then return end

        local hl = Instance.new("Highlight")
        hl.Adornee = char
        hl.FillColor = ESP_COLOR
        hl.FillTransparency = 0.75
        hl.OutlineColor = Color3.new(1, 1, 1)
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Parent = folder

        local bb = Instance.new("BillboardGui")
        bb.Adornee = root
        bb.Size = UDim2.new(0, 150, 0, 18)
        bb.StudsOffset = Vector3.new(0, 3.2, 0)
        bb.AlwaysOnTop = true
        bb.Parent = folder

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = plr.DisplayName
        lbl.TextColor3 = Color3.new(1, 1, 1)
        lbl.TextStrokeTransparency = 0.3
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 13
        lbl.Parent = bb

        entries[plr] = { hl = hl, bb = bb, lbl = lbl, root = root, nama = plr.DisplayName }
    end

    local function pantau(plr)
        if plr == lp then return end
        conns[#conns + 1] = plr.CharacterAdded:Connect(function()
            task.wait(0.5)
            if State.ESPPlayer then pasang(plr) end
        end)
        pasang(plr)
    end

    local function berhenti()
        for _, c in ipairs(conns) do c:Disconnect() end
        conns = {}
        for plr in pairs(entries) do hapus(plr) end
    end

    function setESP(on)
        berhenti()
        if not on then return end
        for _, plr in ipairs(Players:GetPlayers()) do pantau(plr) end
        conns[#conns + 1] = Players.PlayerAdded:Connect(pantau)
        conns[#conns + 1] = Players.PlayerRemoving:Connect(hapus)
        if running then return end
        running = true
        task.spawn(function()
            while getgenv().__ThrowToken == myToken and State.ESPPlayer do
                local char = lp.Character
                local mine = char and char:FindFirstChild("HumanoidRootPart")
                if mine then
                    for _, e in pairs(entries) do
                        if e.root and e.root.Parent then
                            local d = math.floor((e.root.Position - mine.Position).Magnitude)
                            e.lbl.Text = e.nama .. "  [" .. d .. "m]"
                        end
                    end
                end
                task.wait(0.25)
            end
            berhenti()
            running = false
        end)
    end
end

-- ===== ANTI AFK, AUTO EXECUTE =====
local function setAntiAfk(on)
    if getgenv().__AfkConn then
        pcall(function() getgenv().__AfkConn:Disconnect() end)
        getgenv().__AfkConn = nil
    end
    if on then
        getgenv().__AfkConn = lp.Idled:Connect(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end

local queuedThisRun = false

local function saveLastState()
    if not writefile then return end
    local data = {}
    for _, k in ipairs(CONFIG_KEYS) do data[k] = State[k] == true end
    pcall(function() writefile(LASTSTATE_FILE, HttpService:JSONEncode(data)) end)
end

local execLbl
local function execInfo(t, color)
    if execLbl and execLbl.Parent then
        execLbl.Text = t
        execLbl.TextColor3 = color or C_GRAY
    end
    setStatus(t, color)
end

local AUTOEXEC_FLAG = "ThrowForAnimals_autoexec.txt"
local function tulisFlag(v)
    if writefile then pcall(writefile, AUTOEXEC_FLAG, v and "1" or "0") end
end

-- kode yang dijalankan executor setelah pindah server
local function buildQueued()
    local files = {}
    for _, f in ipairs(SCRIPT_FILES) do files[#files + 1] = string.format("%q", SCRIPT_BASE .. f) end
    return table.concat({
        'if not (isfile and isfile("' .. AUTOEXEC_FLAG .. '") and readfile("' .. AUTOEXEC_FLAG .. '") == "1") then return end',
        'getgenv().ThrowAutoStart = true',
        'if not game:IsLoaded() then game.Loaded:Wait() end',
        'task.wait(3)',
        'local urls = {' .. table.concat(files, ", ") .. '}',
        'for _, u in ipairs(urls) do',
        '    local ok, src = pcall(function() return game:HttpGet(u) end)',
        '    if ok and type(src) == "string" and #src > 2000 then',
        '        local fn = loadstring(src)',
        '        if fn then',
        '            fn()',
        '            return',
        '        end',
        '    end',
        'end',
        'warn("[Throw] Auto Execute gagal mengunduh script")',
    }, "\n")
end

local function setAutoExec(on, awal)
    getgenv().__ExecLoop = (getgenv().__ExecLoop or 0) + 1
    if not on then
        if not awal then
            tulisFlag(false)
            execInfo("Auto Execute mati", C_GRAY)
        end
        return
    end

    local qot = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if not qot then
        forceOff("AutoExec")
        execInfo("Executor tidak mendukung queue_on_teleport", C_WARN)
        return
    end

    tulisFlag(true)
    if not queuedThisRun then
        local okQ, errQ = pcall(qot, buildQueued())
        if not okQ then
            forceOff("AutoExec")
            execInfo("Gagal mendaftarkan Auto Execute: " .. tostring(errQ), C_WARN)
            return
        end
        queuedThisRun = true
    end

    local myLoop = getgenv().__ExecLoop
    task.spawn(function()
        while State.AutoExec and getgenv().__ExecLoop == myLoop and getgenv().__ThrowToken == myToken do
            saveLastState()
            task.wait(5)
        end
    end)
    execInfo("Auto Execute aktif (jalan lagi setelah pindah server)", C_GOOD)
end

-- ===== ISI HALAMAN =====
-- MAIN
do
    local p = pages.Main

    groupTitle(p, "Welcome")

    -- AKUN INFO
    do
        local Stats = game:GetService("Stats")

        -- sensor username: 2 huruf pertama, sisanya bintang
        local function sensor(nama)
            if #nama <= 2 then return nama end
            return nama:sub(1, 2) .. string.rep("*", #nama - 2)
        end

        local sAcc = section(p, "akun info profil")
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 76)
        row.BackgroundColor3 = C_ROW
        row.BorderSizePixel = 0
        row.LayoutOrder = nextOrder()
        row.Parent = sAcc
        corner(row, 8)

        local avatar = Instance.new("ImageLabel")
        avatar.Size = UDim2.new(0, 60, 0, 60)
        avatar.Position = UDim2.new(0, 8, 0, 8)
        avatar.BackgroundColor3 = C_BG
        avatar.BorderSizePixel = 0
        avatar.Image = ""
        avatar.Parent = row
        corner(avatar, 30)
        task.spawn(function()
            local ok, img = pcall(function()
                return Players:GetUserThumbnailAsync(lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
            end)
            if ok and img and avatar.Parent then avatar.Image = img end
        end)

        local nameRow = Instance.new("Frame")
        nameRow.Size = UDim2.new(1, -156, 0, 20)
        nameRow.Position = UDim2.new(0, 76, 0, 14)
        nameRow.BackgroundTransparency = 1
        nameRow.Parent = row
        local nl = Instance.new("UIListLayout", nameRow)
        nl.FillDirection = Enum.FillDirection.Horizontal
        nl.VerticalAlignment = Enum.VerticalAlignment.Center
        nl.Padding = UDim.new(0, 6)
        nl.SortOrder = Enum.SortOrder.LayoutOrder

        local disp = Instance.new("TextLabel")
        disp.Size = UDim2.new(0, 0, 0, 20)
        disp.AutomaticSize = Enum.AutomaticSize.X
        disp.BackgroundTransparency = 1
        disp.Text = lp.DisplayName
        disp.TextColor3 = Color3.new(1, 1, 1)
        disp.Font = Enum.Font.GothamBold
        disp.TextSize = 15
        disp.LayoutOrder = 1
        disp.Parent = nameRow

        local ownerLabel = OWNER_IDS[lp.UserId]
        if ownerLabel then
            local tagLbl = Instance.new("TextLabel")
            tagLbl.Size = UDim2.new(0, 0, 0, 16)
            tagLbl.AutomaticSize = Enum.AutomaticSize.X
            tagLbl.BackgroundColor3 = Color3.fromRGB(210, 50, 50)
            tagLbl.Text = " " .. ownerLabel .. " "
            tagLbl.TextColor3 = Color3.new(1, 1, 1)
            tagLbl.Font = Enum.Font.GothamBold
            tagLbl.TextSize = 10
            tagLbl.LayoutOrder = 2
            tagLbl.Parent = nameRow
            corner(tagLbl, 4)
        end

        local sub = Instance.new("TextLabel")
        sub.Size = UDim2.new(1, -156, 0, 14)
        sub.Position = UDim2.new(0, 76, 0, 40)
        sub.BackgroundTransparency = 1
        sub.Text = "@" .. sensor(lp.Name)
        sub.TextColor3 = C_GRAY
        sub.Font = Enum.Font.Gotham
        sub.TextSize = 10
        sub.TextXAlignment = Enum.TextXAlignment.Left
        sub.Parent = row

        -- FPS (atas) dan ms (bawah) di sisi kanan kartu
        local function pill(y, text)
            local f = Instance.new("Frame")
            f.Size = UDim2.new(0, 62, 0, 26)
            f.Position = UDim2.new(1, -70, 0, y)
            f.BackgroundColor3 = C_BG
            f.BorderSizePixel = 0
            f.Parent = row
            corner(f, 13)
            local l = Instance.new("TextLabel")
            l.Size = UDim2.new(1, 0, 1, 0)
            l.BackgroundTransparency = 1
            l.Text = text
            l.TextColor3 = Color3.new(1, 1, 1)
            l.Font = Enum.Font.GothamBold
            l.TextSize = 11
            l.Parent = f
            return l
        end
        local fpsLbl = pill(9, "- FPS")
        local msLbl = pill(41, "- ms")

        local frames, last = 0, os.clock()
        local hb = RunService.Heartbeat:Connect(function() frames = frames + 1 end)
        task.spawn(function()
            while gui.Parent and getgenv().__ThrowToken == myToken do
                task.wait(1)
                local now = os.clock()
                local fps = math.floor(frames / (now - last) + 0.5)
                frames, last = 0, now
                local ms
                pcall(function() ms = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
                ms = ms or (lp:GetNetworkPing() * 1000)
                fpsLbl.Text = fps .. " FPS"
                msLbl.Text = math.floor(ms + 0.5) .. " ms"
            end
            hb:Disconnect()
        end)
    end

    local s2 = section(p, "user online pengguna script")
    local statRow = Instance.new("Frame")
    statRow.Size = UDim2.new(1, 0, 0, 30)
    statRow.BackgroundTransparency = 1
    statRow.LayoutOrder = nextOrder()
    statRow.Parent = s2

    local function statCell(pos, size, iconFile, text)
        local cell = Instance.new("Frame")
        cell.Size = size
        cell.Position = pos
        cell.BackgroundColor3 = C_ROW
        cell.BorderSizePixel = 0
        cell.Parent = statRow
        corner(cell, 8)
        local ic = Instance.new("ImageLabel")
        ic.Size = UDim2.new(0, 16, 0, 16)
        ic.Position = UDim2.new(0, 8, 0.5, -8)
        ic.BackgroundTransparency = 1
        ic.Parent = cell
        task.spawn(function()
            local a = iconAsset(iconFile)
            if a ~= "" and ic.Parent then ic.Image = a end
        end)
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -32, 1, 0)
        lbl.Position = UDim2.new(0, 30, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = text
        lbl.TextColor3 = Color3.new(1, 1, 1)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 11
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = cell
        return lbl
    end
    usersLbl = statCell(UDim2.new(0, 0, 0, 0), UDim2.new(0.5, -3, 1, 0), "user.png", "User : -")
    onlineLbl = statCell(UDim2.new(0.5, 3, 0, 0), UDim2.new(0.5, -3, 1, 0), "online.png", "Online : -")

    -- group Discord
    do
        -- matikan sisa musik dari eksekusi sebelumnya
        if getgenv().__TFASound then pcall(function() getgenv().__TFASound:Destroy() end) end

        local DISCORD_LINK = "https://discord.gg/bVv8juvjj"

        groupTitle(p, "Discord")
        local sD = section(p, "discord group komunitas")

        local row = Instance.new("TextButton")
        row.Size = UDim2.new(1, 0, 0, 40)
        row.BackgroundColor3 = C_ROW
        row.BorderSizePixel = 0
        row.Text = ""
        row.LayoutOrder = nextOrder()
        row.Parent = sD
        corner(row, 8)

        local ic = Instance.new("ImageLabel")
        ic.Size = UDim2.new(0, 26, 0, 26)
        ic.Position = UDim2.new(0, 10, 0.5, -13)
        ic.BackgroundTransparency = 1
        ic.Parent = row
        task.spawn(function()
            local a = iconAsset("discord.png")
            if a ~= "" and ic.Parent then ic.Image = a end
        end)

        local title = Instance.new("TextLabel")
        title.Size = UDim2.new(1, -52, 0, 16)
        title.Position = UDim2.new(0, 44, 0, 5)
        title.BackgroundTransparency = 1
        title.Text = "Discord Group"
        title.TextColor3 = Color3.new(1, 1, 1)
        title.Font = Enum.Font.GothamBold
        title.TextSize = 12
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.Parent = row

        local sub = Instance.new("TextLabel")
        sub.Size = UDim2.new(1, -52, 0, 12)
        sub.Position = UDim2.new(0, 44, 0, 21)
        sub.BackgroundTransparency = 1
        sub.Text = "Tap to copy & open the link"
        sub.TextColor3 = C_GRAY
        sub.Font = Enum.Font.Gotham
        sub.TextSize = 9
        sub.TextXAlignment = Enum.TextXAlignment.Left
        sub.Parent = row

        row.MouseButton1Click:Connect(function()
            local copied = false
            local cb = setclipboard or toclipboard or (syn and syn.write_clipboard)
            if cb then copied = pcall(cb, DISCORD_LINK) end
            pcall(function() game:GetService("GuiService"):OpenBrowserWindow(DISCORD_LINK) end)
            sub.Text = copied and "Link copied!" or DISCORD_LINK
            sub.TextColor3 = C_GOOD
            task.delay(2.5, function()
                if sub.Parent then
                    sub.Text = "Tap to copy & open the link"
                    sub.TextColor3 = C_GRAY
                end
            end)
        end)
    end

    local s3 = section(p, "statistik tap")
    statsLbl = infoRow(s3, "Tap: 0  |  Extra Reps: 0  |  ID: 0")

end

-- THROW
do
    local p = pages.Throw

    -- power maksimal sebenarnya (angka setelah "/" di slider Throw Power);
    -- field ThrowPower di data pemain bisa terbaca 0, jadi diambil yang terbesar dari beberapa sumber
    local function bacaMax(data)
        local terbaik
        local function coba(n)
            n = tonumber(n)
            if n and n >= 26 and (not terbaik or n > terbaik) then terbaik = n end
        end
        local hud = lp.PlayerGui:FindFirstChild("HUD")
        local ps = hud and hud:FindFirstChild("PowerSlider")
        local body = ps and ps:FindFirstChild("Body")
        local lbl = body and body:FindFirstChild("Value")
        if lbl then
            local t = lbl.Text:gsub("<[^>]+>", "")
            local m = t:match("/%s*([%d%.,]+)")
            if m then coba((m:gsub(",", ""))) end
        end
        local ls = lp:FindFirstChild("leaderstats")
        local tp = ls and ls:FindFirstChild("Throw Power")
        if tp then coba(tp.Value) end
        if data then coba(data.ThrowPower) end
        return terbaik
    end

    groupTitle(p, "Throw")
    local s1 = section(p, "auto throw lempar makanan")
    switchRow(s1, "Auto Throw", "Throws food automatically", "AutoThrow", setThrow)

    -- Throw Power per area (power paling ujung tiap area)
    do
        local AREAS = {}
        local idx = 1
        local MARGIN = 20 -- power dikurangi supaya aman dari area berikutnya
        local okAC, ACfg = pcall(function() return game:GetService("ReplicatedStorage").Config.AreasConfig end)
        if okAC then okAC, ACfg = pcall(require, ACfg) end

        -- daftar area dibaca dari game, jadi area baru ikut muncul otomatis
        do
            local daftar = {}
            if okAC and type(ACfg) == "table" and type(ACfg.List) == "table" then
                for _, a in ipairs(ACfg.List) do
                    daftar[#daftar + 1] = { a.Name, a.StartDistance + a.Length - 1 }
                end
                daftar[#daftar + 1] = { "MAX", "MAX" }
            end
            if #daftar == 0 then -- cadangan kalau data game tidak terbaca
                daftar = {
                    { "Forest", 172 }, { "Savanna", 340 }, { "Desert", 508 }, { "Jungle", 676 },
                    { "Ocean", 844 }, { "Mountains", 1036 }, { "Taiga", 1252 }, { "Winter", 1492 },
                    { "Prehistoric Forest", 1756 }, { "Deep Waters", 2044 }, { "Hell", 2380 },
                    { "Ancient Ruins", 2764 }, { "Mythical Paradise", 3244 }, { "Shadow Realm", 4084 },
                    { "Harvest Fields", 5164 }, { "Phantom Harbor", 6244 }, { "Nuclear Wasteland", 7972 },
                    { "Cursed Carnival", 9700 }, { "Eclipse Kingdom", 11428 }, { "MAX", "MAX" },
                }
            end
            AREAS = daftar
        end

        -- nama area dari power (hitungan sendiri, tidak bergantung tulisan di slider)
        local function areaDari(pwr)
            if not okAC then return nil end
            local ok, prog = pcall(function() return ACfg.ProgressForDistance(pwr) end)
            if not ok or type(prog) ~= "number" then return nil end
            local i = math.clamp(math.floor(prog) + 1, 1, #ACfg.List)
            return ACfg.List[i].Name:upper()
        end

        local function sliderBody()
            local hud = lp.PlayerGui:FindFirstChild("HUD")
            local ps = hud and hud:FindFirstChild("PowerSlider")
            return ps and ps:FindFirstChild("Body")
        end
        local function readMax() return bacaMax() end
        local function areaText()
            local body = sliderBody()
            local lbl = body and body:FindFirstChild("Area")
            if not lbl then return nil end
            local t = lbl.Text:gsub("<[^>]+>", "")
            t = t:gsub("^%s*Lands in:%s*", "")
            return t
        end

        local sP = section(p, "throw power kekuatan lempar area forest")

        local prow = Instance.new("Frame")
        prow.Size = UDim2.new(1, 0, 0, 40)
        prow.BackgroundColor3 = C_ROW
        prow.BorderSizePixel = 0
        prow.LayoutOrder = nextOrder()
        prow.Parent = sP
        corner(prow, 8)

        local ptitle = Instance.new("TextLabel")
        ptitle.Size = UDim2.new(1, -20, 0, 16)
        ptitle.Position = UDim2.new(0, 10, 0, 5)
        ptitle.BackgroundTransparency = 1
        ptitle.Text = "Throw Power"
        ptitle.TextColor3 = Color3.new(1, 1, 1)
        ptitle.Font = Enum.Font.GothamBold
        ptitle.TextSize = 12
        ptitle.TextXAlignment = Enum.TextXAlignment.Left
        ptitle.Parent = prow

        local pinfo = Instance.new("TextLabel")
        pinfo.Size = UDim2.new(1, -20, 0, 14)
        pinfo.Position = UDim2.new(0, 10, 0, 22)
        pinfo.BackgroundTransparency = 1
        pinfo.Text = "Pick a target, then press Set"
        pinfo.TextColor3 = C_GRAY
        pinfo.Font = Enum.Font.Gotham
        pinfo.TextSize = 9
        pinfo.TextXAlignment = Enum.TextXAlignment.Left
        pinfo.TextTruncate = Enum.TextTruncate.AtEnd
        pinfo.Parent = prow

        local crow = Instance.new("Frame")
        crow.Size = UDim2.new(1, 0, 0, 32)
        crow.BackgroundColor3 = C_ROW
        crow.BorderSizePixel = 0
        crow.LayoutOrder = nextOrder()
        crow.Parent = sP
        corner(crow, 8)

        local function mk(cls, pos, size, text, color)
            local b = Instance.new(cls)
            b.Position = pos
            b.Size = size
            b.BackgroundColor3 = color
            b.Text = text
            b.TextColor3 = Color3.new(1, 1, 1)
            b.Font = Enum.Font.GothamBold
            b.TextSize = 11
            b.Parent = crow
            corner(b, 6)
            return b
        end
        local prevBtn = mk("TextButton", UDim2.new(0, 8, 0.5, -12), UDim2.new(0, 28, 0, 24), "<", C_BG)
        local areaLbl = mk("TextLabel", UDim2.new(0, 40, 0.5, -12), UDim2.new(1, -134, 0, 24), "", C_BG)
        local nextBtn = mk("TextButton", UDim2.new(1, -90, 0.5, -12), UDim2.new(0, 28, 0, 24), ">", C_BG)
        local setBtn = mk("TextButton", UDim2.new(1, -58, 0.5, -12), UDim2.new(0, 46, 0, 24), "Set", Color3.fromRGB(60, 130, 220))

        local function refresh()
            local a = AREAS[idx]
            if a[2] == "MAX" then
                areaLbl.Text = "MAX"
            else
                areaLbl.Text = a[1] .. "  (" .. tostring(a[2] - MARGIN) .. ")"
            end
        end
        refresh()

        prevBtn.MouseButton1Click:Connect(function()
            idx = (idx - 2) % #AREAS + 1
            refresh()
        end)
        nextBtn.MouseButton1Click:Connect(function()
            idx = idx % #AREAS + 1
            refresh()
        end)

        local busy = false
        setBtn.MouseButton1Click:Connect(function()
            if busy then return end
            busy = true
            local nama, val = AREAS[idx][1], AREAS[idx][2]
            pinfo.Text = "Sending..."
            pinfo.TextColor3 = C_GRAY
            task.spawn(function()
                local mx = readMax()
                if val == "MAX" then
                    if not mx then
                        pinfo.Text = "Can't read max power, open the Throw Power slider"
                        pinfo.TextColor3 = C_WARN
                        busy = false
                        return
                    end
                    val = mx
                else
                    val = val - MARGIN
                    if mx and val >= mx then val = mx - MARGIN end
                end

                local pw, gagal
                for step = 0, 3 do
                    local ok, res = pcall(function()
                        return R.Player_SetThrowPower:InvokeServer(val - step)
                    end)
                    if not ok then
                        gagal = "remote call failed"
                        break
                    end
                    if typeof(res) == "table" and res.Ok == false then
                        gagal = "rejected: " .. tostring(res.Reason)
                        break
                    end
                    local got = typeof(res) == "table" and tonumber(res.Power) or nil
                    if got and got > 0 then
                        pw = got
                        break
                    end
                end

                if pw then
                    local a = areaDari(pw)
                    pinfo.Text = "Power " .. tostring(pw) .. (a and ("  |  Lands in: " .. a) or "")
                    pinfo.TextColor3 = C_GOOD
                else
                    pinfo.Text = "Failed: " .. (gagal or "server replied power 0")
                    pinfo.TextColor3 = C_WARN
                end
                busy = false
            end)
        end)
    end

    -- Auto Index
    groupTitle(p, "Index")
    do
        local RS = game:GetService("ReplicatedStorage")

        -- modul game dimuat saat dibutuhkan (bukan saat script dimuat), supaya tidak error
        -- kalau game belum selesai memuat, misalnya setelah pindah server
        local DC, AC, eco
        local MARGIN = 20         -- jarak aman dari ujung area
        local THROWS_PER_TRY = 20 -- lemparan per power sebelum coba power lain
        local STUCK_THROWS = 300  -- lemparan tanpa hewan baru sebelum area dilewati

        -- rotasi makanan per Tier: tiap tier dipakai makanan paling ujungnya (Index tertinggi yang dimiliki)
        local ULANG_PER_TIER = 1 -- 2 = tiap tier dipakai 2 batch berturut-turut (1,1,2,2,...)
        local LEMPAR_PER_MAKANAN = 15
        local polaIdx, lastFoodTh, failFood = 0, nil, 0
        local foodSekarang, foodAwal = nil, nil
        local FC

        local function muatFoods()
            if FC then return true end
            local ok, m = pcall(require, RS.Config.FoodsConfig)
            if ok and type(m) == "table" and type(m.List) == "table" then
                FC = m
                return true
            end
            return false
        end

        local function tierMax()
            if not muatFoods() then return nil end
            local mx = 0
            for _, f in pairs(FC.List) do
                if type(f) == "table" and (tonumber(f.Tier) or 0) > mx then mx = tonumber(f.Tier) end
            end
            return mx > 0 and mx or nil
        end

        local function makananTier(t, owned)
            local best
            for _, f in pairs(FC.List) do
                if type(f) == "table" and f.Tier == t and f.Index then
                    local punya = (not owned) or owned[f.Index] or owned[tostring(f.Index)]
                    if punya and (not best or f.Index > best) then best = f.Index end
                end
            end
            return best
        end

        local function pakaiMakanan(n)
            if foodSekarang == n then return true end
            local ok, res = pcall(function() return R.Shop_Equip:InvokeServer(n) end)
            if not ok then return false end
            if typeof(res) == "table" and res.Ok == false then
                if not tostring(res.Reason):lower():find("already") then return false end
            end
            foodSekarang = n
            foodEquipped = n
            return true
        end

        local function putarMakanan(th, owned)
            if lastFoodTh and th - lastFoodTh < LEMPAR_PER_MAKANAN then return end
            local maxT = tierMax()
            if not maxT then return end
            local total = maxT * ULANG_PER_TIER
            local t = math.floor((polaIdx % total) / ULANG_PER_TIER) + 1
            local n = makananTier(t, owned)
            if n and pakaiMakanan(n) then
                polaIdx = polaIdx % total + 1
                lastFoodTh = th
                failFood = 0
                setStatus("Auto Index: tier " .. t .. " (#" .. n .. ")", C_GRAY)
            else
                failFood += 1
                if not n or failFood >= 3 then -- tier itu belum dimiliki / ditolak: lewati
                    polaIdx = polaIdx % total + 1
                    failFood = 0
                end
            end
        end

        local setIndex
        local indexRun, mulaiThrow = 0, false
        local function aktif(token)
            return State.AutoIndex and indexRun == token and getgenv().__ThrowToken == myToken
        end

        local sI = section(p, "auto index hewan koleksi")
        switchRow(sI, "Auto Index", "Hunts animals missing from your Index", "AutoIndex", function(on) setIndex(on) end)
    switchRow(sI, "Auto Claim Index Rewards", "Periodically claims all unlocked Index/Collection rewards", "AutoClaimIndex", function(on)
        State.AutoClaimIndex = on
    end)

    task.spawn(function()
        local RSIdx = game:GetService("ReplicatedStorage")
        while gui.Parent do
            if State.AutoClaimIndex then
                local ok, mod = pcall(require, RSIdx.Config.IndexRewardsConfig)
                if ok then
                    local claimRemote = RSIdx.Remotes.IndexRewards_Claim
                    for _, col in pairs(mod.Collections) do
                        if col.Key then
                            pcall(function() claimRemote:InvokeServer(col.Key) end)
                            task.wait(0.3)
                        end
                    end
                end
                task.wait(60)
            else
                task.wait(2)
            end
        end
    end)


        local irow = Instance.new("Frame")
        irow.Size = UDim2.new(1, 0, 0, 26)
        irow.BackgroundColor3 = C_ROW
        irow.BorderSizePixel = 0
        irow.LayoutOrder = nextOrder()
        irow.Parent = sI
        irow.Visible = TAMPILKAN_STATUS
        if not TAMPILKAN_STATUS then irow.Size = UDim2.new(1, 0, 0, 0) end
        corner(irow, 8)
        local ilbl = Instance.new("TextLabel")
        ilbl.Size = UDim2.new(1, -20, 1, 0)
        ilbl.Position = UDim2.new(0, 10, 0, 0)
        ilbl.BackgroundTransparency = 1
        ilbl.Text = "Auto Index belum dijalankan"
        ilbl.TextColor3 = C_GRAY
        ilbl.Font = Enum.Font.Gotham
        ilbl.TextSize = 9
        ilbl.TextXAlignment = Enum.TextXAlignment.Left
        ilbl.TextTruncate = Enum.TextTruncate.AtEnd
        ilbl.Parent = irow

        local function info(t, color)
            ilbl.Text = t
            ilbl.TextColor3 = color or C_GRAY
        end

        local function muat()
            if DC and AC and eco then return true end

            local function ambil(label, getter)
                info("Memuat " .. label .. "...", C_GRAY)
                local obj
                local t0 = os.clock()
                while os.clock() - t0 < 20 do
                    local ok, o = pcall(getter)
                    if ok and o then obj = o break end
                    task.wait(0.5)
                end
                if not obj then
                    info(label .. " tidak ditemukan", C_WARN)
                    return nil
                end
                local hasil, selesai = nil, false
                task.spawn(function()
                    local ok, m = pcall(require, obj)
                    if ok then hasil = m end
                    selesai = true
                end)
                local t1 = os.clock()
                while not selesai and os.clock() - t1 < 15 do task.wait(0.2) end
                if not hasil then info(label .. " gagal dimuat", C_WARN) end
                return hasil
            end

            DC = DC or ambil("DataController", function()
                return lp.PlayerScripts.Client.Controllers.DataController
            end)
            if not DC then return false end
            AC = AC or ambil("AreasConfig", function() return RS.Config.AreasConfig end)
            if not AC then return false end
            eco = eco or ambil("AnimalEconomy", function() return RS.Config.AnimalEconomy end)
            return (DC and AC and eco) and true or false
        end

        local function ambilData()
            if not DC then return nil end
            local ok, data = pcall(function() return DC.GetPlayerData() end)
            if ok and typeof(data) == "table" then return data end
            return nil
        end

        local function hewanArea(a)
            local nama = {}
            local k1, k2 = popNorm(a.Key), popNorm(a.Name)
            for n, d in pairs(eco.List) do
                if type(d) == "table" and d.Area ~= nil then
                    local ar = popNorm(d.Area)
                    if ar == k1 or ar == k2 then nama[#nama + 1] = n end
                end
            end
            return nama
        end

        local function kurang(a, idxT)
            local miss = {}
            local semua = hewanArea(a)
            for _, n in ipairs(semua) do
                if not idxT[n] then miss[#miss + 1] = n end
            end
            return miss, #semua
        end

        -- daftar power yang dicoba, dimulai dari tebakan rank hewan yang kurang
        local function kandidat(a, miss)
            local segLen = a.Length / a.Segments
            local lo = math.max(a.StartDistance, 26)
            local hi = a.StartDistance + a.Length - 1 - MARGIN
            local list, seen = {}, {}
            local function tambah(p)
                p = math.clamp(math.floor(p), lo, hi)
                if not seen[p] then
                    seen[p] = true
                    list[#list + 1] = p
                end
            end
            for _, nama in ipairs(miss) do
                local d = eco.List[nama]
                local r = d and d.Rank or 1
                local s = math.clamp(math.ceil(r * a.Segments / 8), 1, a.Segments)
                tambah(a.StartDistance + (s - 0.5) * segLen)
            end
            tambah(hi)
            for s = a.Segments, 1, -1 do tambah(a.StartDistance + (s - 0.5) * segLen) end
            return list
        end

        -- kirim power ke server; kembalian: true + power dari server, atau false + alasan
        local function setPower(v)
            local okc, res = pcall(function() return R.Player_SetThrowPower:InvokeServer(v) end)
            if not okc then return false, "remote error" end
            if typeof(res) ~= "table" then return false, "balasan " .. tostring(res) end
            if res.Ok == false then return false, tostring(res.Reason) end
            local pw = tonumber(res.Power) or 0
            if pw <= 0 then return false, "power 0" end
            return true, pw
        end

        -- server bisa menolak saat sesi lempar berjalan: coba berulang, lalu jeda lempar sebentar
        local pausing = false
        local function pasangPower(v, token)
            local alasan
            for _ = 1, 8 do
                local ok, hasil = setPower(v)
                if ok then return true, hasil end
                alasan = hasil
                task.wait(0.3)
            end
            pausing = true
            throwPause = true
            local t0 = os.clock()
            while throwing and os.clock() - t0 < 20 and aktif(token) do task.wait(0.2) end
            pcall(restoreLook)
            local ok, hasil = setPower(v)
            task.wait(0.6)
            throwPause = false
            if aktif(token) and not throwing then task.spawn(throwLoop) end
            pausing = false
            if ok then return true, hasil end
            setPower(26) -- jangan biarkan power tertinggal 0
            return false, hasil or alasan
        end

        -- true = area penuh, false = macet, nil = dihentikan
        local function farmArea(a, miss, maxP, token)
            local cands = kandidat(a, miss)
            local stuckBatas = math.clamp(#cands * THROWS_PER_TRY, STUCK_THROWS, 800)
            local sisa = #miss
            local d0 = ambilData()
            local lastGain = d0 and tonumber(d0.Throws) or 0 -- hitungan lemparan saat terakhir dapat hewan baru
            local ci, gagal = 0, 0
            while aktif(token) do
                ci = ci % #cands + 1
                local pwr = cands[ci]
                local okP, hasilP = false, "melebihi power maksimal"
                if pwr < maxP then okP, hasilP = pasangPower(pwr, token) end
                if not aktif(token) then return nil end
                if okP then
                    gagal = 0
                    info(a.Name .. ": power " .. tostring(hasilP) .. " | kurang " .. sisa, C_GRAY)
                    local d1 = ambilData()
                    local mulai = d1 and tonumber(d1.Throws) or lastGain
                    local lastTh, gerak, tCand = mulai, os.clock(), os.clock()
                    while aktif(token) do
                        task.wait(1)
                        if State.AutoTrain then
                            applyState("AutoIndex", false)
                            info("Auto Training menyala, Auto Index dihentikan", C_WARN)
                            return nil
                        end
                        if not throwing and not pausing then task.spawn(throwLoop) end
                        local d = ambilData()
                        if d then
                            local th = tonumber(d.Throws) or lastTh
                            putarMakanan(th, d.OwnedFoods)
                            local m2 = kurang(a, d.Index or {})
                            if #m2 < sisa then
                                sisa = #m2
                                lastGain = th
                                mulai = th
                                tCand = os.clock()
                                info(a.Name .. ": hewan baru, kurang " .. sisa, C_GOOD)
                                if sisa == 0 then return true end
                            end
                            if th > lastTh then
                                lastTh = th
                                gerak = os.clock()
                            end
                            if th - lastGain >= stuckBatas then return false end
                            if th - mulai >= THROWS_PER_TRY then break end
                        end
                        if os.clock() - gerak > 120 then
                            info(a.Name .. ": lemparan tidak jalan, cek makanan/uang", C_WARN)
                            gerak = os.clock()
                        end
                        if os.clock() - tCand > 180 then break end
                    end
                else
                    gagal = gagal + 1
                    info(a.Name .. ": gagal set power (" .. tostring(hasilP) .. ")", C_WARN)
                    if gagal >= #cands then return false end
                    task.wait(1)
                end
            end
            return nil
        end

        local function loopIndex(token)
            info("Memuat data game...", C_GRAY)
            if not muat() then
                if State.AutoIndex then applyState("AutoIndex", false) end
                info("Data game tidak terbaca (game belum selesai dimuat?)", C_WARN)
                return
            end
            info("Data game siap", C_GRAY)
            local lewat = {}
            local jalan = false
            while aktif(token) do
                jalan = true
                info("Membaca data pemain...", C_GRAY)
                local data = ambilData()
                if not data then
                    info("Data pemain belum siap...", C_GRAY)
                    task.wait(3)
                else
                    local idxT = data.Index or {}
                    local maxP = bacaMax(data)
                    if not maxP then
                        applyState("AutoIndex", false)
                        info("Power maksimal tidak terbaca", C_WARN)
                        return
                    end
                    local target, miss
                    local punya, semua = 0, 0
                    info("Menghitung Index...", C_GRAY)
                    for _, a in ipairs(AC.List) do
                        local m, tot = kurang(a, idxT)
                        semua = semua + tot
                        punya = punya + (tot - #m)
                        if not target and #m > 0 and not lewat[a.Key] and a.StartDistance < maxP then
                            target, miss = a, m
                        end
                    end
                    if not target then
                        local n = 0
                        for _ in pairs(lewat) do n = n + 1 end
                        applyState("AutoIndex", false)
                        info("Selesai: Index " .. punya .. "/" .. semua
                            .. (n > 0 and (" | " .. n .. " area dilewati") or ""), C_GOOD)
                        return
                    end
                    info("Index " .. punya .. "/" .. semua .. " | target " .. target.Name, C_GRAY)
                    local hasil = farmArea(target, miss, maxP, token)
                    if hasil == false then lewat[target.Key] = true end
                end
            end
            if not jalan then info("Auto Index berhenti sebelum jalan", C_WARN) end
        end

        setIndex = function(on)
            indexRun = indexRun + 1
            if on then
                if State.AutoTrain then
                    forceOff("AutoIndex")
                    info("Matikan Auto Training dulu", C_WARN)
                    return
                end
                if State.AutoThrow then forceOff("AutoThrow") end
                local d0 = ambilData()
                foodAwal = d0 and tonumber(d0.EquippedFood) or nil
                foodSekarang, polaIdx, lastFoodTh, failFood = nil, 0, nil, 0
                info("Memulai Auto Index...", C_GRAY)
                task.spawn(function(token)
                    local ok, err = pcall(loopIndex, token)
                    if not ok then
                        if State.AutoIndex then applyState("AutoIndex", false) end
                        info("Error: " .. tostring(err), C_WARN)
                        warn("[AutoIndex] " .. tostring(err))
                    end
                end, indexRun)
            else
                info("Auto Index berhenti", C_GRAY)
                task.spawn(function()
                    local t0 = os.clock()
                    while throwing and os.clock() - t0 < 12 do task.wait(0.2) end
                    if foodAwal then
                        pcall(function() R.Shop_Equip:InvokeServer(foodAwal) end)
                        foodEquipped = foodAwal
                        foodSekarang = nil
                    end
                    if not State.AutoThrow then restoreLook() end
                end)
            end
        end
    end

    groupTitle(p, "Food")
    local s2 = section(p, "auto buy food makanan beli")
    switchRow(s2, "Auto Buy Food", "Buys the next food when you can afford it", "AutoBuyFood", function(on)
        if on then startFnLoop("AutoBuyFood", FOOD_EVERY, buyFood) end
    end)

    local s3 = section(p, "auto equip best food makanan")
    switchRow(s3, "Auto Equip Best Food", "Equips the best food you own", "AutoEquipFood", function(on)
        if on then startFnLoop("AutoEquipFood", FOOD_EVERY, equipBestFood) end
    end)
end

-- TRAINING
do
    local p = pages.Training
    groupTitle(p, "Training")
    local s1 = section(p, "auto training latihan tap bonus")
    switchRow(s1, "Auto Training", "Trains and taps the bonus automatically", "AutoTrain", setTrain)
    plainText(s1, "Note: Auto Tap Bonus is already included in Auto Training", true)

    groupTitle(p, "Upgrade")
    local s2 = section(p, "auto upgrade bar stand")
    switchRow(s2, "Auto Upgrade Bar", "Upgrades the training bar every 10s", "AutoBar", function(on)
        if on then startFnLoop("AutoBar", UPGRADE_EVERY, upgradeBar) end
    end)
end

-- ===== PRIORITAS EQUIP BEST =====
local petBusy = false
local function petCall(remoteName, label)
    while petBusy do task.wait(0.2) end
    petBusy = true
    pcall(callOnce, remoteName, label)
    petBusy = false
end

-- SELL
do
    local p = pages.Sell
    groupTitle(p, "Sell")
    local s1 = section(p, "auto sell jual")
    switchRow(s1, "Auto Sell", "Sells small animals every 60s (pen is safe)", "AutoSell", function(on)
        if on then
            startFnLoop("AutoSell", SELL_EVERY, function()
                if State.AutoEquip then
                    petCall("Plot_EquipBest", "Equip Best")
                    task.wait(1)
                end
                petCall("Plot_SellAll", "Sell All")
            end)
        end
    end)
end

-- PET
do
    local p = pages.Pet
    groupTitle(p, "Pet")
    local s1 = section(p, "auto equip best hewan pet")
    switchRow(s1, "Auto Equip Best", "Equips your best animals every 30s", "AutoEquip", function(on)
        if on then
            startFnLoop("AutoEquip", EQUIP_EVERY, function()
                petCall("Plot_EquipBest", "Equip Best")
            end)
        end
    end)

    groupTitle(p, "Plot")
    local s2 = section(p, "auto upgrade plot kandang fence")
    switchRow(s2, "Auto Upgrade Plot", "Upgrades pen capacity every 10s", "AutoFence", function(on)
        if on then startLoop("AutoFence", "Plot_UpgradeFence", UPGRADE_EVERY, "Upgrade Plot") end
    end)
end

-- EVENT: Snow Globe (Auto Fuse, Auto Claim Advent) + Christmas Pass (Rewards, Tasks, Open Present, Event Shop)
;(function()
    local p = pages.Event
    local RSD = game:GetService("ReplicatedStorage")
    local EV_FILE = "tfa_event.json"
    local FUSE_TARGET = 200

    -- ===== data tersimpan (jumlah fusion, item shop, jumlah present, hari Advent) =====
    local ev = { total = 0, shop = {}, count = 1, adv = {} }
    pcall(function()
        if fsOk() and isfile(EV_FILE) then
            local d = HttpService:JSONDecode(readfile(EV_FILE))
            if type(d) == "table" then
                ev.total = tonumber(d.total) or 0
                ev.count = tonumber(d.count) or 1
                if type(d.shop) == "table" then ev.shop = d.shop end
                if type(d.adv) == "table" then ev.adv = d.adv end
            end
        end
    end)
    if ev.count ~= 1 and ev.count ~= 3 and ev.count ~= 10 then ev.count = 1 end
    local function saveEv()
        pcall(function()
            if fsOk() then writefile(EV_FILE, HttpService:JSONEncode(ev)) end
        end)
    end

    local function notif(t)
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", { Title = "Event", Text = t, Duration = 6 })
        end)
    end

    local sgStatus, shopStatus, presStatus = "-", "-", "-"

    -- ===== data pemain =====
    local DCm
    task.spawn(function()
        local ok, m = pcall(function()
            return require(lp.PlayerScripts.Client.Controllers.DataController)
        end)
        if ok then DCm = m end
    end)
    local function cpData()
        if not DCm then return nil end
        local ok, d = pcall(function() return DCm.GetPlayerData() end)
        if ok and type(d) == "table" and type(d.ChristmasPass) == "table" then return d.ChristmasPass end
        return nil
    end

    -- ===== pemanggil remote =====
    local function invoke(remote, ...)
        local args = table.pack(...)
        local ok, res = pcall(function()
            return remote:InvokeServer(table.unpack(args, 1, args.n))
        end)
        if not ok then return false, "error", res end
        if type(res) == "table" and res.Ok == false then
            return false, tostring(res.Reason or res.Error or "?"), res
        end
        if res == false then return false, "false", res end
        return true, "ok", res
    end
    local function invokeRetry(tries, gap, key, remote, ...)
        local ok, why, res
        for _ = 1, tries do
            ok, why, res = invoke(remote, ...)
            if ok or (why ~= "TooFast" and why ~= "NotReady") then break end
            if key and not State[key] then break end
            task.wait(gap)
        end
        return ok, why, res
    end
    local function cpRemote() return R:FindFirstChild("ChristmasPass_Action") end
    local function waitSeconds(n, key)
        for _ = 1, n do
            if not gui.Parent or (key and not State[key]) then return end
            task.wait(1)
        end
    end

    -- ===== AUTO FUSE (Snow Globe): AutoFill, Fuse, tunggu, Reveal =====
    local function fuseCycle(first)
        local sg = R:FindFirstChild("SnowGlobe_Action")
        if not sg then return false, "SnowGlobe_Action not found" end
        if first then
            -- sisa fuse dari sesi sebelumnya (kalau ada) diambil dulu
            sgStatus = "Reveal"
            local okR, _, resR = invokeRetry(30, 2, "AutoFuse", sg, "Reveal")
            if okR then
                ev.total += 1
                saveEv()
                local rw0 = type(resR) == "table" and resR.Reward or nil
                if type(rw0) == "table" and rw0.Kong then notif("KONG obtained!") end
            end
            if not State.AutoFuse then return true end
        end
        sgStatus = "AutoFill"
        local ok, why, res = invokeRetry(20, 1, "AutoFuse", sg, "AutoFill", "Wanted")
        if not State.AutoFuse then return true end
        if not ok then return false, "AutoFill: " .. why end
        task.wait(0.5)
        sgStatus = "Fuse"
        ok, why, res = invokeRetry(10, 1, "AutoFuse", sg, "Fuse", "Wanted")
        if not State.AutoFuse then return true end
        if not ok then return false, "Fuse: " .. why end
        local endsAt = type(res) == "table" and res.EndsAt or nil
        local left = endsAt and (endsAt - workspace:GetServerTimeNow()) or 50
        local deadline = os.clock() + math.clamp(left, 0, 120)
        while State.AutoFuse and gui.Parent and os.clock() < deadline do
            sgStatus = "wait " .. math.ceil(deadline - os.clock()) .. "s"
            task.wait(1)
        end
        if not State.AutoFuse then return true end
        sgStatus = "Reveal"
        ok, why, res = invokeRetry(30, 2, "AutoFuse", sg, "Reveal")
        if not State.AutoFuse then return true end
        if not ok then return false, "Reveal: " .. why end
        ev.total += 1
        saveEv()
        local rw = type(res) == "table" and res.Reward or nil
        if type(rw) == "table" and rw.Kong then notif("KONG obtained!") end
        task.wait(1)
        return true
    end

    task.spawn(function()
        local first = true
        while gui.Parent do
            if State.AutoFuse then
                local ok, msg = fuseCycle(first)
                first = false
                if not ok then
                    sgStatus = "-"
                    notif("Auto Fuse stopped: " .. tostring(msg))
                    applyState("AutoFuse", false)
                end
            else
                first = true
                sgStatus = "-"
                task.wait(1)
            end
        end
    end)

    -- ===== AUTO CLAIM ADVENT =====
    local okA, ADV = pcall(function() return require(RSD.Shared.Advent) end)
    if not (okA and type(ADV) == "table") then okA = false end

    local function shown(o)
        while o and o:IsA("GuiObject") do
            if not o.Visible then return false end
            o = o.Parent
        end
        return true
    end
    local function press(btn)
        if not firesignal then return false end
        if pcall(firesignal, btn.Activated) then return true end
        return (pcall(firesignal, btn.MouseButton1Click))
    end
    -- cadangan: tekan tombol Claim di kalender
    local function claimAdventGui()
        local ag = lp.PlayerGui:FindFirstChild("AdventCalendar")
        if not ag then return 0 end
        local was = ag.Enabled
        ag.Enabled = true
        task.wait(0.3)
        local buttons = {}
        pcall(function()
            local body = ag.Main.Panel.Body
            for d = 1, 25 do
                local card = body.Row.Scroll:FindFirstChild("Day" .. d)
                local b = card and card.Card.Foot.Claim:FindFirstChild("Button")
                if b then buttons[#buttons + 1] = b end
            end
            local fb = body.Top.Final.Foot.Claim:FindFirstChild("Button")
            if fb then buttons[#buttons + 1] = fb end
        end)
        local n = 0
        for _, b in ipairs(buttons) do
            if shown(b) and press(b) then
                n += 1
                task.wait(0.6)
            end
        end
        ag.Enabled = was
        return n
    end
    local function adventDay()
        if okA then
            local ok, t = pcall(ADV.Today)
            if ok and type(t) == "number" and t >= 1 then return t end
        end
        local d = os.date("*t")
        if d.month == 12 then return d.day end
        return nil
    end

    task.spawn(function()
        while gui.Parent do
            if State.AutoAdvent then
                local day = adventDay()
                if day and day <= 25 and not ev.adv[tostring(day)] then
                    local done = false
                    local adv = R:FindFirstChild("Advent_Action")
                    if adv then
                        local ok, why = invoke(adv, "Claim", day)
                        if ok then
                            done = true
                            notif("Advent day " .. day .. " claimed")
                        elseif tostring(why):lower():find("claimed") then
                            done = true
                        end
                    end
                    if not done then
                        local can = true
                        if okA then
                            local okK, c = pcall(ADV.CanClaim)
                            if okK and c == false then can = false end
                        end
                        if can then
                            local n = claimAdventGui()
                            if n > 0 then
                                done = true
                                notif("Claimed " .. n .. " Advent reward(s)")
                            end
                        end
                    end
                    if done then
                        ev.adv[tostring(day)] = true
                        saveEv()
                    end
                end
                waitSeconds(60, "AutoAdvent")
            else
                task.wait(5)
            end
        end
    end)

    -- ===== CHRISTMAS PASS: Auto Claim Rewards =====
    task.spawn(function()
        while gui.Parent do
            if State.AutoCPRewards then
                local cr = cpRemote()
                if cr then invoke(cr, "ClaimAllPlaytime") end
                waitSeconds(60, "AutoCPRewards")
            else
                task.wait(2)
            end
        end
    end)

    -- ===== CHRISTMAS PASS: Auto Claim Tasks (Daily, Tasks, Weekly) =====
    local DAILY = { "Throw", "PullUps", "Fuse" }
    local TASKS = { "Throw", "Mutated", "PullUps", "Fuse", "Perfect" }
    task.spawn(function()
        while gui.Parent do
            if State.AutoCPTasks then
                local cr = cpRemote()
                local cp = cpData()
                if cr then
                    for _, id in ipairs(DAILY) do
                        if not State.AutoCPTasks then break end
                        local d = cp and cp.Daily and cp.Daily[id]
                        if not (d and d.Claimed) then
                            invoke(cr, "ClaimDaily", id)
                            task.wait(0.6)
                        end
                    end
                    if State.AutoCPTasks and not (cp and cp.DailyAll) then
                        invoke(cr, "ClaimDaily", "All")
                        task.wait(0.6)
                    end
                    for _, id in ipairs(TASKS) do
                        if not State.AutoCPTasks then break end
                        invoke(cr, "ClaimTask", id)
                        task.wait(0.6)
                    end
                    local wk = cp and cp.Weekly
                    if State.AutoCPTasks and not (wk and wk.Claimed) then
                        invoke(cr, "ClaimWeekly")
                    end
                end
                waitSeconds(30, "AutoCPTasks")
            else
                task.wait(2)
            end
        end
    end)

    -- ===== CHRISTMAS PASS: daftar item shop dari config =====
    local shopItems, shopByKey, presentCost = nil, {}, 100
    local function loadShop()
        if shopItems then return end
        shopItems = {}
        local ok, cfg = pcall(function() return require(RSD.Config.ChristmasPassConfig) end)
        if not (ok and type(cfg) == "table") then return end
        if type(cfg.PresentCost) == "number" then presentCost = cfg.PresentCost end
        if type(cfg.Shop) ~= "table" then return end
        local weeks = {}
        for w, arr in pairs(cfg.Shop) do weeks[#weeks + 1] = { n = tostring(w), a = arr } end
        table.sort(weeks, function(x, y) return x.n < y.n end)
        local function add(it)
            if type(it) == "table" and it.Key and not shopByKey[it.Key] then
                local rec = { key = it.Key, name = tostring(it.Name or it.Key),
                    cost = tonumber(it.Cost) or 0, limit = tonumber(it.Limit) or 1 }
                shopByKey[it.Key] = rec
                shopItems[#shopItems + 1] = rec
            end
        end
        for _, e in ipairs(weeks) do
            if type(e.a) == "table" then
                if #e.a > 0 then
                    for i = 1, #e.a do add(e.a[i]) end
                else
                    for _, it in pairs(e.a) do add(it) end
                end
            end
        end
    end
    task.spawn(loadShop)

    -- item prioritas pertama yang belum mentok dan tidak sedang ditolak server
    local blocked = {}
    local function savingTarget(cp)
        local bought = cp.Bought or {}
        for _, key in ipairs(ev.shop) do
            local it = shopByKey[key]
            if it and not (blocked[key] and os.clock() < blocked[key]) and (bought[key] or 0) < it.limit then
                return it
            end
        end
        return nil
    end

    -- ===== AUTO EVENT SHOP: beli hanya lewat remote Buy kalau Snowflakes cukup, kalau belum cukup menabung =====
    task.spawn(function()
        while gui.Parent do
            if State.AutoEventShop then
                loadShop()
                local cr = cpRemote()
                local cp = cpData()
                if cr and cp and not cp.Ended then
                    local it = savingTarget(cp)
                    local flakes = cp.Snowflakes or 0
                    if not it then
                        shopStatus = (#ev.shop == 0) and "nothing selected" or "all done"
                    elseif flakes >= it.cost then
                        shopStatus = "buying " .. it.name
                        local ok, why = invoke(cr, "Buy", it.key)
                        if ok then
                            notif("Bought: " .. it.name)
                            task.wait(2)
                        else
                            blocked[it.key] = os.clock() + 60
                            shopStatus = "failed " .. it.name .. ": " .. why
                        end
                    else
                        shopStatus = "saving " .. it.name .. " " .. flakes .. "/" .. it.cost
                    end
                end
                waitSeconds(5, "AutoEventShop")
            else
                shopStatus = "-"
                task.wait(2)
            end
        end
    end)

    -- ===== AUTO OPEN PRESENT: stok gratis dulu, lalu Snowflakes (sisa di atas target tabungan shop) =====
    local presOpened = 0
    task.spawn(function()
        while gui.Parent do
            local gap = 3
            if State.AutoOpenPresent then
                loadShop()
                local cr = cpRemote()
                local cp = cpData()
                if cr and cp and not cp.Ended then
                    local flakes = cp.Snowflakes or 0
                    local stock = cp.Presents or 0
                    local n = ev.count
                    local useStock = stock > 0
                    if useStock and stock < n then n = 1 end
                    local reserve = 0
                    if State.AutoEventShop then
                        local t = savingTarget(cp)
                        if t then reserve = t.cost end
                    end
                    local need = presentCost * n + reserve
                    if useStock or flakes >= need then
                        local ok, why
                        if n > 1 then
                            ok, why = invoke(cr, "OpenPresent", useStock, n)
                        else
                            ok, why = invoke(cr, "OpenPresent", useStock)
                        end
                        if ok then
                            presOpened += n
                            presStatus = "opened " .. presOpened
                            gap = 2
                        else
                            presStatus = "failed: " .. why
                            gap = 30
                        end
                    else
                        presStatus = "waiting " .. flakes .. "/" .. need
                    end
                end
                waitSeconds(gap, "AutoOpenPresent")
            else
                presStatus = "-"
                task.wait(2)
            end
        end
    end)

    -- ===== UI =====
    groupTitle(p, "Snow Globe")
    local sg1 = section(p, "snow globe fuse advent calendar kong")
    switchRow(sg1, "Auto Fuse", "AutoFill, fuse and reveal in a loop. Uses your animals", "AutoFuse")
    switchRow(sg1, "Auto Claim Advent", "Claims today's reward", "AutoAdvent")
    local fuseLbl = plainText(sg1, "Fusion : " .. ev.total .. "/" .. FUSE_TARGET)

    groupTitle(p, "Christmas Pass")
    local cp1 = section(p, "christmas pass rewards tasks present shop event snowflakes")
    switchRow(cp1, "Auto Claim Rewards", "Claims Playtime Rewards", "AutoCPRewards")
    switchRow(cp1, "Auto Claim Tasks", "Claims daily, weekly and task rewards", "AutoCPTasks")

    loadShop()
    selectSwitchRow(cp1, "Auto Open Present", "Free stock first, then Snowflakes",
        { { key = 1, label = "1×" }, { key = 3, label = "3×" }, { key = 10, label = "10×" } },
        false, "AutoOpenPresent", ev.count .. "×", nil, false,
        function(k)
            if k then ev.count = k saveEv() end
        end, ev.count)

    local shopOpts = {}
    for _, it in ipairs(shopItems or {}) do
        shopOpts[#shopOpts + 1] = { key = it.key, label = it.name, right = tostring(it.cost) }
    end
    selectSwitchRow(cp1, "Auto Event Shop", "Buys when Snowflakes are enough, else saves up",
        shopOpts, false, "AutoEventShop", "Select", nil, true,
        function(k)
            ev.shop = k and { k } or {}
            saveEv()
        end, ev.shop[1])

    local snowLbl = plainText(cp1, "Snowflakes : -")

    task.spawn(function()
        while gui.Parent do
            pcall(function()
                fuseLbl.Text = "Fusion : " .. ev.total .. "/" .. FUSE_TARGET
                local cp = cpData()
                snowLbl.Text = "Snowflakes : " .. tostring(cp and cp.Snowflakes or "-")
            end)
            task.wait(1)
        end
    end)
end)()

-- CHAT: Live Chat global lintas server (Firebase Realtime Database)
do
    local p = pages.Chat
    local CHAT_URL = "https://tfa-chat-default-rtdb.asia-southeast1.firebasedatabase.app/chat"
    local CHAT_MAX = 150      -- panjang maksimal pesan
    local CHAT_COOLDOWN = 2   -- detik antar pesan
    local CHAT_POLL = 3       -- detik, jeda ambil pesan baru (hanya saat tab Chat dibuka)
    local CHAT_KEEP = 60      -- jumlah pesan yang ditampilkan
    local req = request or http_request or (syn and syn.request) or (http and http.request)

    groupTitle(p, "Live Chat")
    local sc = section(p, "chat live message global")

    local box = Instance.new("Frame")
    box.Size = UDim2.new(1, 0, 0, 170)
    box.BackgroundColor3 = C_ROW
    box.BorderSizePixel = 0
    box.LayoutOrder = nextOrder()
    box.Parent = sc
    corner(box, 8)

    local feed = Instance.new("ScrollingFrame")
    feed.Size = UDim2.new(1, -8, 1, -8)
    feed.Position = UDim2.new(0, 4, 0, 4)
    feed.BackgroundTransparency = 1
    feed.BorderSizePixel = 0
    feed.ScrollBarThickness = 3
    feed.AutomaticCanvasSize = Enum.AutomaticSize.Y
    feed.CanvasSize = UDim2.new(0, 0, 0, 0)
    feed.Parent = box
    local fl = Instance.new("UIListLayout", feed)
    fl.Padding = UDim.new(0, 3)
    fl.SortOrder = Enum.SortOrder.LayoutOrder
    local fp = Instance.new("UIPadding", feed)
    fp.PaddingLeft = UDim.new(0, 4)
    fp.PaddingRight = UDim.new(0, 6)
    fp.PaddingTop = UDim.new(0, 2)

    local inputRow = Instance.new("Frame")
    inputRow.Size = UDim2.new(1, 0, 0, 30)
    inputRow.BackgroundTransparency = 1
    inputRow.LayoutOrder = nextOrder()
    inputRow.Parent = sc

    local input = Instance.new("TextBox")
    input.Size = UDim2.new(1, -64, 1, 0)
    input.BackgroundColor3 = C_ROW
    input.BorderSizePixel = 0
    input.PlaceholderText = "Type a message..."
    input.PlaceholderColor3 = C_GRAY
    input.Text = ""
    input.TextColor3 = Color3.new(1, 1, 1)
    input.Font = Enum.Font.Gotham
    input.TextSize = 11
    input.ClearTextOnFocus = false
    input.TextXAlignment = Enum.TextXAlignment.Left
    input.ClipsDescendants = true
    input.TextTruncate = Enum.TextTruncate.AtEnd
    input.Parent = inputRow
    corner(input, 8)
    Instance.new("UIPadding", input).PaddingLeft = UDim.new(0, 10)

    local sendBtn = Instance.new("TextButton")
    sendBtn.Size = UDim2.new(0, 56, 1, 0)
    sendBtn.Position = UDim2.new(1, -56, 0, 0)
    sendBtn.BackgroundColor3 = C_ON
    sendBtn.Text = "Send"
    sendBtn.TextColor3 = Color3.new(1, 1, 1)
    sendBtn.Font = Enum.Font.GothamBold
    sendBtn.TextSize = 11
    sendBtn.AutoButtonColor = false
    sendBtn.BorderSizePixel = 0
    sendBtn.Parent = inputRow
    corner(sendBtn, 8)

    local feedOrder = 0
    local function esc(s)
        return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"):gsub("'", "&apos;"))
    end

    local censor -- semua pembantu sensor ada di dalam blok ini (hemat variabel local)
    do
        local BAD_SUB = { "fuck", "shit", "bitch", "cunt", "nigg", "niqq", "nigga", "nigger", "nigher", "fagg",
            "whore", "slut", "pussy", "asshole", "asswipe", "asshat", "dickhead", "dipshit",
            "shithead", "cocksucker", "cumshot", "blowjob", "handjob", "jizz", "dildo", "tranny",
            "sperma", "sperm", "orgasm", "masturbat", "hentai", "pornhub", "titties",
            "bangsat", "bajingan", "kontol", "memek", "ngentot", "ngewe", "jancok", "jancuk",
            "pepek", "jembut", "pantek", "pukimak", "lonte", "sundal", "kimak", "colmek", "bokep",
            "pornography", "porno", "xhamster", "xnxx", "xvideos", "xvideo", "redtube", "youporn",
            "brazzers", "spankbang", "fack", "fxck", "niggers", "niggas", "pussies" }
        local BAD_WORD = { "dick", "twat", "fag", "porn", "rape", "rapes", "raped", "rapist", "rapists", "coon",
            "kike", "spic", "gook", "paki", "beaner", "wetback", "retard", "retarded", "retards",
            "diq", "fuk", "fuc", "fck", "fcuk", "fvck", "fuq", "phuck", "shyt", "shiet", "sht",
            "btch", "biatch", "biotch", "niga", "nigas", "nigah", "niqa", "kys", "kntl", "bgst",
            "anjg", "ajg", "jnck", "pntk", "ngntd", "ngaceng", "peju", "puki", "cuki", "xxx",
            "adultcontent", "penis", "penises", "vagina", "vaginas", "fick", "fucc", "fukk",
            "fukin", "fuking", "fkin", "fking", "bytch", "kunt", "cvnt", "pusy", "nggr", "nggers",
            "nigr", "sex", "sexy", "sexual", "sexes", "sexting", "seks", "seksi",
            "pron", "seggs", "secks", "sexo", "fuxk", "fvk" }
        -- kata ambigu: disensor tapi tidak dihitung pelanggaran (soft); changedOnly: hanya kalau disamarkan
        local EX = {
            softSub = { "anjing", "pelacur" },
            softWord = { "asu", "cock", "cum", "mf", "mofo", "chink", "coli" },
            changedOnly = { "dik" },
            safe = { scunthorpe = true, niggle = true, niggles = true, niggled = true, niggling = true,
                snigger = true, sniggers = true, sniggered = true, shiitake = true },
        }
        local LEET = { ["@"] = "a", ["0"] = "o", ["1"] = "i", ["3"] = "e", ["4"] = "a",
            ["5"] = "s", ["$"] = "s", ["!"] = "i", ["7"] = "t" }
        local SEPS = "[%s%.%-_,/\\|+~'`^:;\"%(%)%[%]{}<>=?]"
        -- kata terburuk: dicari lagi setelah semua karakter bukan huruf/angka dibuang (jarak berapa pun)
        local STRONG = { "nigga", "nigger", "fuck", "cunt", "kontol", "memek", "ngentot", "bangsat",
            "jancok", "jancuk", "bajingan", "pussy" }

        -- ===== DETEKSI UNICODE =====
        -- huruf Latin beraksen -> huruf dasar (urutan = kode U+00C0..U+024F dan U+1E00..U+1EFF, "?" = tidak ada)
        local LATIN_A = "aaaaaaaceeeeiiiidnooooo?ouuuuypsaaaaaaaceeeeiiiidnooooo?ouuuuypyaaaaaaccccccccddddeeeeeeeeeegggggggghhhhiiiiiiiiiiiijjkkkllllllllllnnnnnn?nnoooooooorrrrrrssssssssttttttuuuuuuuuuuuuwwyyyzzzzzzsbb?????cc?d???e??ff?????kk?????ooo??pp??????tt?uu?vyyzz?????????????dddlllnnnaaiioouuuuuuuuuueaaaa????ggkkoooo??jdddgg??nnaa????aaaaeeeeiiiioooorrrruuuusstt??hh??????aaeeooooooooyy???????cc???????u?eejjqqrryy"
        local LATIN_B = "aabbbbbbccddddddddddeeeeeeeeeeffgghhhhhhhhhhiiiikkkkkkllllllllmmmmmmnnnnnnnnoooooooopppprrrrrrrrssssssssssttttttttuuuuuuuuuuvvvvwwwwwwwwwwxxxxyyzzzzzzhtwyas????aaaaaaaaaaaaaaaaaaaaaaaaeeeeeeeeeeeeeeeeiiiioooooooooooooooooooooooouuuuuuuuuuuuuuyyyyyyyy??????"
        -- huruf kapital kecil, Kiril/Yunani yang mirip, superskrip, huruf matematika khusus, dll
        local UMAP = {
            [0x131]="i", [0x251]="a", [0x261]="g", [0x262]="g", [0x269]="i", [0x26A]="i", [0x274]="n",
            [0x280]="r", [0x28F]="y", [0x299]="b", [0x29C]="h", [0x29F]="l", [0x391]="a", [0x392]="b",
            [0x395]="e", [0x396]="z", [0x397]="h", [0x399]="i", [0x39A]="k", [0x39C]="m", [0x39D]="n",
            [0x39F]="o", [0x3A1]="p", [0x3A4]="t", [0x3A5]="y", [0x3A7]="x", [0x3B1]="a", [0x3B2]="b",
            [0x3B5]="e", [0x3B7]="n", [0x3B9]="i", [0x3BA]="k", [0x3BD]="v", [0x3BF]="o", [0x3C1]="p",
            [0x3C4]="t", [0x3C5]="u", [0x3C7]="x", [0x3C9]="w", [0x3F2]="c", [0x3F3]="j", [0x405]="s",
            [0x406]="i", [0x408]="j", [0x410]="a", [0x412]="b", [0x415]="e", [0x417]="3", [0x41A]="k",
            [0x41C]="m", [0x41D]="h", [0x41E]="o", [0x420]="p", [0x421]="c", [0x422]="t", [0x423]="y",
            [0x425]="x", [0x430]="a", [0x432]="b", [0x433]="r", [0x435]="e", [0x437]="3", [0x43A]="k",
            [0x43C]="m", [0x43D]="h", [0x43E]="o", [0x440]="p", [0x441]="c", [0x442]="t", [0x443]="y",
            [0x445]="x", [0x455]="s", [0x456]="i", [0x458]="j", [0x475]="v", [0x4BB]="h", [0x4CF]="i",
            [0x501]="d", [0x51B]="q", [0x51D]="w", [0x1D00]="a", [0x1D04]="c", [0x1D05]="d", [0x1D07]="e",
            [0x1D0A]="j", [0x1D0B]="k", [0x1D0D]="m", [0x1D0F]="o", [0x1D18]="p", [0x1D1B]="t",
            [0x1D1C]="u", [0x1D20]="v", [0x1D21]="w", [0x1D22]="z", [0x1D2C]="a", [0x1D2E]="b",
            [0x1D30]="d", [0x1D31]="e", [0x1D33]="g", [0x1D34]="h", [0x1D35]="i", [0x1D36]="j",
            [0x1D37]="k", [0x1D38]="l", [0x1D39]="m", [0x1D3A]="n", [0x1D3C]="o", [0x1D3E]="p",
            [0x1D3F]="r", [0x1D40]="t", [0x1D41]="u", [0x1D42]="w", [0x1D43]="a", [0x1D47]="b",
            [0x1D48]="d", [0x1D49]="e", [0x1D4D]="g", [0x1D4F]="k", [0x1D50]="m", [0x1D52]="o",
            [0x1D56]="p", [0x1D57]="t", [0x1D58]="u", [0x1D5B]="v", [0x1D62]="i", [0x1D63]="r",
            [0x1D64]="u", [0x1D65]="v", [0x2070]="0", [0x2071]="i", [0x2074]="4", [0x2075]="5",
            [0x2076]="6", [0x2077]="7", [0x2078]="8", [0x2079]="9", [0x207F]="n", [0x2080]="0",
            [0x2081]="1", [0x2082]="2", [0x2083]="3", [0x2084]="4", [0x2085]="5", [0x2086]="6",
            [0x2087]="7", [0x2088]="8", [0x2089]="9", [0x2090]="a", [0x2091]="e", [0x2092]="o",
            [0x2093]="x", [0x2095]="h", [0x2096]="k", [0x2097]="l", [0x2098]="m", [0x2099]="n",
            [0x209A]="p", [0x209B]="s", [0x209C]="t", [0x2102]="c", [0x210A]="g", [0x210B]="h",
            [0x210C]="h", [0x210D]="h", [0x210E]="h", [0x2110]="i", [0x2111]="i", [0x2112]="l",
            [0x2113]="l", [0x2115]="n", [0x2119]="p", [0x211A]="q", [0x211B]="r", [0x211C]="r",
            [0x211D]="r", [0x2124]="z", [0x2128]="z", [0x212A]="k", [0x212C]="b", [0x212D]="c",
            [0x212F]="e", [0x2130]="e", [0x2131]="f", [0x2133]="m", [0x2134]="o", [0x2139]="i",
            [0x2145]="d", [0x2146]="d", [0x2147]="e", [0x2148]="i", [0x2149]="j", [0x2160]="i",
            [0x2164]="v", [0x2169]="x", [0x216C]="l", [0x216D]="c", [0x216E]="d", [0x216F]="m",
            [0x2170]="i", [0x2174]="v", [0x2179]="x", [0x217C]="l", [0x217D]="c", [0x217E]="d",
            [0x217F]="m", [0xA730]="f", [0xA731]="s", [0xA7AF]="q",
        }

        local function foldCp(cp)
            -- tidak terlihat / tanda gabung (zero-width, diakritik, coretan)
            if (cp >= 0x300 and cp <= 0x36F) or (cp >= 0x200B and cp <= 0x200F) or (cp >= 0x202A and cp <= 0x202E)
                or (cp >= 0x2060 and cp <= 0x206F) or cp == 0xFEFF or cp == 0xAD or cp == 0x34F or cp == 0x180E
                or cp == 0x115F or cp == 0x1160 or cp == 0x3164 or cp == 0xFFA0 or cp == 0x17B4 or cp == 0x17B5 or cp == 0x2800
                or (cp >= 0xFE00 and cp <= 0xFE0F) or (cp >= 0xE0000 and cp <= 0xE007F)
                or (cp >= 0x1AB0 and cp <= 0x1AFF) or (cp >= 0x1DC0 and cp <= 0x1DFF)
                or (cp >= 0x20D0 and cp <= 0x20FF) or (cp >= 0xFE20 and cp <= 0xFE2F) then
                return ""
            end
            if cp >= 0xFF01 and cp <= 0xFF5E then return string.char(cp - 0xFEE0) end -- huruf lebar penuh
            if cp >= 0x1D400 and cp <= 0x1D6A3 then -- huruf matematika (tebal, miring, fraktur, dll)
                local i = (cp - 0x1D400) % 52
                return string.char((i < 26 and 97 or 71) + i)
            end
            if cp >= 0x1D7CE and cp <= 0x1D7FF then return tostring((cp - 0x1D7CE) % 10) end
            -- huruf berlingkar / berkotak / indikator wilayah
            if cp >= 0x24B6 and cp <= 0x24CF then return string.char(97 + cp - 0x24B6) end
            if cp >= 0x24D0 and cp <= 0x24E9 then return string.char(97 + cp - 0x24D0) end
            if cp >= 0x1F110 and cp <= 0x1F129 then return string.char(97 + cp - 0x1F110) end
            if cp >= 0x1F130 and cp <= 0x1F149 then return string.char(97 + cp - 0x1F130) end
            if cp >= 0x1F150 and cp <= 0x1F169 then return string.char(97 + cp - 0x1F150) end
            if cp >= 0x1F170 and cp <= 0x1F189 then return string.char(97 + cp - 0x1F170) end
            if cp >= 0x1F1E6 and cp <= 0x1F1FF then return string.char(97 + cp - 0x1F1E6) end
            if cp >= 0xC0 and cp <= 0x24F then
                local ch = LATIN_A:sub(cp - 0xC0 + 1, cp - 0xC0 + 1)
                if ch ~= "?" then return ch end
                return nil
            end
            if cp >= 0x1E00 and cp <= 0x1EFF then
                local ch = LATIN_B:sub(cp - 0x1E00 + 1, cp - 0x1E00 + 1)
                if ch ~= "?" then return ch end
                return nil
            end
            return UMAP[cp]
        end

        -- cocokkan kata `w` mulai dari posisi i, boleh ada pemisah, huruf diulang, atau * / # sebagai huruf
        local function matchWord(norm, lk, i, w)
            local WILD = "[%*#@%$%%&!%^%+]"
            local n = #w
            local j = i
            local obf = false
            local sp = false
            for k = 1, n do
                local c = w:sub(k, k)
                local ch = norm:sub(j, j)
                if ch == c then
                    j += 1
                elseif k > 1 and n >= 3 and lk:sub(j, j):match(WILD) then
                    j += 1
                    obf = true
                else
                    return nil, false, false
                end
                if w:sub(k + 1, k + 1) ~= c then
                    while norm:sub(j, j) == c do j += 1; obf = true end
                end
                if k < n then
                    local s = 0
                    while s < 6 and norm:sub(j, j):match(SEPS) do
                        if norm:sub(j, j):match("%s") then sp = true end
                        j += 1; s += 1; obf = true
                    end
                end
            end
            return j - 1, obf, sp
        end

        -- ===== FILTER LINK =====
        local LINK_TLDS = { "com", "net", "org", "gg", "io", "me", "xyz", "info", "co", "id", "tv", "ly", "link",
            "site", "online", "top", "club", "vip", "app", "dev", "ru", "cn", "tk", "ml", "cc", "ws", "biz",
            "fun", "live", "shop", "store", "tech", "pro", "lol", "xxx", "porn", "sex", "adult", "gq", "cf", "ga" }
        local LINK_SEP = { ".", "(.)", "[.]", " dot ", "(dot)", "[dot]", " (dot) ", " [dot] " }
        local LINK_HOSTS = { "t.me", "wa.me", "bit.ly", "dsc.gg", "goo.gl", "youtu.be" }

        local function isPath(c)
            return c ~= "" and c:match("[%w%-%./_%?=&%%#:+@]") ~= nil
        end

        -- awal nama domain (boleh subdomain), mulai dari posisi p = karakter terakhir sebelum pemisah
        local function labelStart(lk, p)
            local s = p + 1
            while true do
                local t = s
                while t > 1 and lk:sub(t - 1, t - 1):match("[%w%-]") do t -= 1 end
                if t == s then break end
                s = t
                if s > 2 and lk:sub(s - 1, s - 1) == "." and lk:sub(s - 2, s - 2):match("[%w%-]") then
                    s -= 1
                else
                    return s
                end
            end
            return nil
        end

        local function scanLinks(lk, mask)
            if not lk:find(".", 1, true) and not lk:find("dot", 1, true) and not lk:find("://", 1, true) then return end
            -- 1) awalan jelas: http://, https://, ftp://, www.
            for _, pre in ipairs({ "http://", "https://", "ftp://", "www." }) do
                local init = 1
                while true do
                    local a, b = lk:find(pre, init, true)
                    if not a then break end
                    local e = b
                    while isPath(lk:sub(e + 1, e + 1)) do e += 1 end
                    mask(a, e)
                    init = e + 1
                end
            end
            -- 2) alamat tanpa awalan: nama.com, discord.gg/abc, nama (dot) com
            for _, tld in ipairs(LINK_TLDS) do
                for _, sep in ipairs(LINK_SEP) do
                    local pat = sep .. tld
                    local init = 1
                    while true do
                        local a, b = lk:find(pat, init, true)
                        if not a then break end
                        init = a + 1
                        if not lk:sub(b + 1, b + 1):match("%a") then
                            local st = labelStart(lk, a - 1)
                            if st then
                                local host = lk:sub(st, b)
                                local q = a - 1
                                while q >= 1 and lk:sub(q, q):match("[%w%-]") do q -= 1 end
                                local okL = (a - 1 - q) >= 3
                                if not okL then
                                    for _, h in ipairs(LINK_HOSTS) do
                                        if host == h or host:sub(-#h - 1) == "." .. h then
                                            okL = true
                                            break
                                        end
                                    end
                                end
                                if okL then
                                    local e = b
                                    local nx = lk:sub(e + 1, e + 1)
                                    if nx == "/" or nx == ":" or nx == "?" or nx == "#" then
                                        while isPath(lk:sub(e + 1, e + 1)) do e += 1 end
                                    end
                                    mask(st, e)
                                end
                            end
                        end
                    end
                end
            end
        end

        function censor(s)
            s = tostring(s)
            local chars, cps = {}, {}
            local okU = pcall(function()
                for _, cp in utf8.codes(s) do
                    chars[#chars + 1] = utf8.char(cp)
                    cps[#cps + 1] = cp
                end
            end)
            if not okU then
                chars, cps = {}, {}
                for i = 1, #s do chars[i] = s:sub(i, i); cps[i] = s:byte(i) end
            end
            local nt, ni, wd, lt = {}, {}, {}, {}
            for i, cp in ipairs(cps) do
                local c, l, isWord
                if cp < 128 then
                    local raw = chars[i]:lower()
                    isWord = raw:match("%w") ~= nil
                    c = LEET[raw] or raw
                    l = raw
                else
                    local f = foldCp(cp)
                    if f == "" then
                        c = nil
                    elseif f then
                        f = f:lower()
                        isWord = f:match("%w") ~= nil
                        c = LEET[f] or f
                        l = f
                    else
                        c = "~"
                        l = "~"
                        isWord = false
                    end
                end
                if c then
                    nt[#nt + 1] = c
                    ni[#nt] = i
                    wd[#nt] = isWord
                    lt[#nt] = l
                end
            end
            local norm = table.concat(nt)
            local lk = table.concat(lt)
            local masked = {}
            local hit = false
            local function wch(pos)
                return wd[pos] == true
            end
            local function mask(a, b)
                local from, to = ni[a], ni[b]
                while cps[to + 1] and cps[to + 1] >= 128 and foldCp(cps[to + 1]) == "" do to += 1 end
                for k = from, to do masked[k] = true end
            end
            -- tutup seluruh kata (termasuk "es", "s", "er"); soft = disensor tapi bukan pelanggaran
            local function maskWord(a, b, soft, whole)
                if not whole then
                    while a > 1 and wch(a - 1) do a -= 1 end
                    while wch(b + 1) do b += 1 end
                    if EX.safe[lk:sub(a, b)] then return end
                end
                if not soft then hit = true end
                mask(a, b)
            end
            local function scan(list, whole, soft, changedOnly)
                for _, w in ipairs(list) do
                    local init = 1
                    while true do
                        local a, b = norm:find(w, init, true)
                        if not a then break end
                        local okB = true
                        if whole then okB = not wch(a - 1) and not wch(b + 1) end
                        if changedOnly and lk:sub(a, b) == w then okB = false end
                        if okB then maskWord(a, b, soft, whole) end
                        init = b + 1
                    end
                    local f = w:sub(1, 1)
                    init = 1
                    while true do
                        local a = norm:find(f, init, true)
                        if not a then break end
                        init = a + 1
                        local b, obf, sp = matchWord(norm, lk, a, w)
                        if b and obf and (not wch(a - 1) or (not whole and not sp)) then
                            if not whole or not wch(b + 1) then maskWord(a, b, soft, whole) end
                        end
                    end
                end
            end
            scan(BAD_SUB, false, false)
            scan(BAD_WORD, true, false)
            scan(EX.changedOnly, true, false, true)
            scan(EX.softSub, false, true)
            scan(EX.softWord, true, true)
            do
                local pos, joined = {}, {}
                for i = 1, #norm do
                    local ch = norm:sub(i, i)
                    if ch:match("%w") then
                        joined[#joined + 1] = ch
                        pos[#joined] = i
                    end
                end
                local js = table.concat(joined)
                for _, w in ipairs(STRONG) do
                    local init = 1
                    while true do
                        local a, b = js:find(w, init, true)
                        if not a then break end
                        init = b + 1
                        local wa, wb = pos[a], pos[b]
                        while wa > 1 and wch(wa - 1) do wa -= 1 end
                        while wch(wb + 1) do wb += 1 end
                        if not EX.safe[lk:sub(wa, wb)] then
                            hit = true
                            mask(pos[a], pos[b])
                        end
                    end
                end
            end
            scanLinks(lk, mask)
            local out = {}
            for i = 1, #chars do
                if masked[i] then
                    if not (cps[i] >= 128 and foldCp(cps[i]) == "") then out[#out + 1] = "*" end
                else
                    out[#out + 1] = chars[i]
                end
            end
            return table.concat(out), hit
        end
    end

    local OWNER_IDS = { [8925135775] = true }

    local lastGroup = nil -- pengirim sama berturut-turut digabung di bawah satu header

    -- ===== MODERASI, ONLINE, TAG =====
    local MOD = {
        DB = (CHAT_URL:gsub("/chat$", "")),
        RETRACT_ON_SEND = true,          -- kena filter saat kirim: pesan tidak dikirim sama sekali
        RETRACT_BYPASS = true,           -- pesan lolos dari filter pengirim tapi kena filter penerima: dihapus dari server
        MUTE = 5,                        -- pelanggaran ke-5: mute
        MUTE_MS = 30 * 60 * 1000,        -- mute pertama 30 menit
        MUTE_LONG = 12 * 60 * 60 * 1000, -- mute berikutnya 12 jam
        RED = Color3.fromRGB(230, 90, 90),
        WARN = {
            "Inappropriate language detected.",
            "Repeated inappropriate language.",
            "Chat rules violated.",
            "Last warning before mute.",
        },
        muted = {},   -- [userId] = akhir mute (ms, waktu server)
        lastFetch = 0,
        online = {},  -- [userId] = true (pemain yang sedang menjalankan script)
        byName = {},  -- [username huruf kecil] = userId
        now = nil,
        unread = {},  -- label pesan yang menyebut kamu dan belum terlihat
    }

    function MOD.req(method, url, body)
        local ok, res = pcall(req, {
            Url = url,
            Method = method,
            Headers = body and { ["Content-Type"] = "application/json" } or nil,
            Body = body,
        })
        if not ok or type(res) ~= "table" or not res.Body then return nil end
        local okJ, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
        if okJ then return data end
        return nil
    end

    function MOD.refresh()
        local d = MOD.req("GET", MOD.DB .. "/mutes.json")
        if type(d) ~= "table" then return end
        local nm = {}
        for k, v in pairs(d) do
            local id = tonumber(k)
            if id and type(v) == "number" then nm[id] = v end
        end
        MOD.muted = nm
    end

    function MOD.notice(text, color, iconFile)
        feedOrder += 1
        lastGroup = nil
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 0)
        row.AutomaticSize = Enum.AutomaticSize.Y
        row.BackgroundTransparency = 1
        row.LayoutOrder = feedOrder
        row.Parent = feed
        Instance.new("UISizeConstraint", row).MinSize = Vector2.new(0, 12)

        local ic = Instance.new("ImageLabel")
        ic.Size = UDim2.new(0, 12, 0, 12)
        ic.Position = UDim2.new(0, 0, 0, 0)
        ic.BackgroundTransparency = 1
        ic.Parent = row
        if iconFile then
            task.spawn(function()
                local a = iconAsset(iconFile)
                if a ~= "" and ic.Parent then ic.Image = a end
            end)
        end

        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, -16, 0, 0)
        l.Position = UDim2.new(0, 16, 0, 0)
        l.AutomaticSize = Enum.AutomaticSize.Y
        l.BackgroundTransparency = 1
        l.Text = text
        l.TextColor3 = color
        l.Font = Enum.Font.Gotham
        l.TextSize = 9
        l.TextWrapped = true
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextYAlignment = Enum.TextYAlignment.Top
        l.Parent = row
        task.defer(function()
            feed.CanvasPosition = Vector2.new(0, math.max(0, feed.AbsoluteCanvasSize.Y))
        end)
    end

    function MOD.fmt(ms)
        local total = math.max(0, math.ceil(ms / 60000))
        if total >= 60 then
            return math.floor(total / 60) .. "h " .. (total % 60) .. "m"
        end
        return total .. "m"
    end

    function MOD.updateInput()
        if not MOD.ic then
            local ic = Instance.new("ImageLabel")
            ic.Size = UDim2.new(0, 14, 0, 14)
            ic.AnchorPoint = Vector2.new(0, 0.5)
            ic.Position = UDim2.new(0, 8, 0.5, 0)
            ic.BackgroundTransparency = 1
            ic.Visible = false
            ic.Parent = input
            task.spawn(function()
                local a = iconAsset("prohibited.png")
                if a ~= "" and ic.Parent then ic.Image = a end
            end)
            MOD.ic = ic
        end
        local pad = input:FindFirstChildOfClass("UIPadding")
        local endMs = MOD.muted[lp.UserId]
        local nowMs = DateTime.now().UnixTimestampMillis
        if endMs and nowMs < endMs then
            input.TextEditable = false
            input.Text = ""
            input.PlaceholderText = "Muted for " .. MOD.fmt(endMs - nowMs)
            input.PlaceholderColor3 = MOD.RED
            sendBtn.BackgroundColor3 = C_OFF
            MOD.ic.Visible = true
            if pad then pad.PaddingLeft = UDim.new(0, 28) end
        else
            input.TextEditable = true
            input.PlaceholderText = "Type a message..."
            input.PlaceholderColor3 = C_GRAY
            sendBtn.BackgroundColor3 = C_ON
            MOD.ic.Visible = false
            if pad then pad.PaddingLeft = UDim.new(0, 10) end
        end
    end

    function MOD.cleanupMutes(ref)
        local d = MOD.req("GET", MOD.DB .. "/mutes.json")
        if type(d) ~= "table" then return end
        for k, v in pairs(d) do
            if type(v) == "number" and v < ref then
                MOD.req("DELETE", MOD.DB .. "/mutes/" .. k .. ".json")
            end
        end
    end

    function MOD.heartbeat()
        local me = lp.UserId
        MOD.req("PUT", MOD.DB .. "/presence/" .. me .. ".json",
            HttpService:JSONEncode({ n = lp.DisplayName, un = lp.Name, t = { [".sv"] = "timestamp" } }))
        local all = MOD.req("GET", MOD.DB .. "/presence.json")
        if type(all) ~= "table" then return end
        local mine = all[tostring(me)]
        local now = type(mine) == "table" and mine.t or nil
        if type(now) ~= "number" then return end
        local on, byName = {}, {}
        for k, v in pairs(all) do
            if type(v) == "table" and type(v.t) == "number" and now - v.t <= 150000 then
                local id = tonumber(k)
                if id then
                    on[id] = true
                    if type(v.un) == "string" then byName[v.un:lower()] = id end
                end
            end
        end
        MOD.online, MOD.byName, MOD.now = on, byName, now
    end

    function MOD.cleanupPresence()
        if not MOD.now then return end
        local all = MOD.req("GET", MOD.DB .. "/presence.json")
        if type(all) ~= "table" then return end
        for k, v in pairs(all) do
            if type(v) == "table" and type(v.t) == "number" and v.t < MOD.now - 10 * 60 * 1000 then
                MOD.req("DELETE", MOD.DB .. "/presence/" .. k .. ".json")
            end
        end
    end

    function MOD.tag(uid, un, name)
        if not input.TextEditable then return end
        if not uid or type(un) ~= "string" or un == "" then
            MOD.notice("Can't tag this user", C_GRAY)
            return
        end
        if not MOD.online[uid] then
            MOD.notice((censor(name)) .. " is offline", C_GRAY)
            return
        end
        local cur = input.Text
        if cur ~= "" and cur:sub(-1) ~= " " then cur = cur .. " " end
        input.Text = cur .. "@" .. un .. " "
        input:CaptureFocus()
    end

    function MOD.mentions(s, isOwner)
        return (s:gsub("@([%w_]+)", function(nm)
            local low = nm:lower()
            if low == "everyone" then
                if isOwner then
                    return '<font color="#6cb4ff">@' .. nm .. "</font>"
                end
                return nil
            end
            if MOD.byName[low] then
                return '<font color="#6cb4ff">@' .. nm .. "</font>"
            end
        end))
    end

    -- sensor yang melindungi tag pemain online (username bisa mengandung kata kasar)
    function MOD.safeCensor(text)
        local keep = {}
        local masked = text:gsub("@([%w_]+)", function(nm)
            if MOD.byName[nm:lower()] then
                keep[#keep + 1] = "@" .. nm
                return "\1"
            end
        end)
        local clean, bad = censor(masked)
        local i = 0
        clean = clean:gsub("\1", function()
            i += 1
            return keep[i]
        end)
        return clean, bad
    end

    function MOD.mentionsMe(text, uid)
        local me = lp.Name:lower()
        for nm in text:lower():gmatch("@([%w_]+)") do
            if nm == me then return true end
            if nm == "everyone" and uid and OWNER_IDS[uid] then return true end
        end
        return false
    end

    function MOD.initBadges()
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 28, 0, 28)
        btn.Position = UDim2.new(1, -38, 1, -38)
        btn.BackgroundColor3 = Color3.fromRGB(52, 52, 60)
        btn.Text = "@"
        btn.TextColor3 = Color3.new(1, 1, 1)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 15
        btn.AutoButtonColor = false
        btn.BorderSizePixel = 0
        btn.ZIndex = 5
        btn.Visible = false
        btn.Parent = box
        corner(btn, 14)

        local bd = Instance.new("TextLabel")
        bd.Size = UDim2.new(0, 16, 0, 16)
        bd.Position = UDim2.new(0, -6, 0, -6)
        bd.BackgroundColor3 = C_ON
        bd.BorderSizePixel = 0
        bd.Text = "1"
        bd.TextColor3 = Color3.new(1, 1, 1)
        bd.Font = Enum.Font.GothamBold
        bd.TextSize = 10
        bd.ZIndex = 6
        bd.Parent = btn
        corner(bd, 8)

        local tbd = bd:Clone()
        tbd.AnchorPoint = Vector2.new(1, 0.5)
        tbd.Position = UDim2.new(1, -4, 0.5, 0)
        tbd.Visible = false
        tbd.Parent = tabs.Chat

        MOD.btn, MOD.bd, MOD.tbd = btn, bd, tbd
        btn.MouseButton1Click:Connect(MOD.jump)
    end

    function MOD.refreshBadges()
        if not MOD.btn then return end
        local n = #MOD.unread
        local txt = n > 9 and "9+" or tostring(n)
        MOD.btn.Visible = n > 0
        MOD.bd.Text = txt
        MOD.tbd.Text = txt
        MOD.tbd.Visible = n > 0 and not p.Visible
    end

    function MOD.addUnread(lbl)
        MOD.unread[#MOD.unread + 1] = lbl
        MOD.refreshBadges()
        task.delay(0.4, MOD.checkUnread)
    end

    function MOD.checkUnread()
        if #MOD.unread > 0 then
            local top = feed.AbsolutePosition.Y
            local bottom = top + feed.AbsoluteWindowSize.Y
            local keep = {}
            for _, lbl in ipairs(MOD.unread) do
                if lbl.Parent then
                    local y = lbl.AbsolutePosition.Y
                    local seen = p.Visible and y >= top and y + lbl.AbsoluteSize.Y <= bottom
                    if not seen then keep[#keep + 1] = lbl end
                end
            end
            MOD.unread = keep
        end
        MOD.refreshBadges()
    end

    function MOD.jump()
        local lbl = table.remove(MOD.unread, 1)
        while lbl and not lbl.Parent do lbl = table.remove(MOD.unread, 1) end
        if lbl then
            feed.CanvasPosition = Vector2.new(0, math.max(0,
                feed.CanvasPosition.Y + lbl.AbsolutePosition.Y - feed.AbsolutePosition.Y - 8))
        end
        MOD.refreshBadges()
    end

    MOD.initBadges()

    -- jam setempat mengikuti jam perangkat, format 12 jam (contoh: 2:05 AM)
    local function fmtTime(ms)
        if not ms then return "" end
        local ok, s = pcall(function()
            return DateTime.fromUnixTimestampMillis(ms):FormatLocalTime("h:mm A", "en-us")
        end)
        return ok and s or ""
    end

    local function addMsgLabel(col, text, order, uid)
        local msg = Instance.new("TextLabel")
        msg.Size = UDim2.new(1, 0, 0, 0)
        msg.AutomaticSize = Enum.AutomaticSize.Y
        msg.BackgroundTransparency = 1
        msg.RichText = true
        msg.Text = MOD.mentions(esc((MOD.safeCensor(text))), uid and OWNER_IDS[uid])
        msg.TextColor3 = Color3.new(1, 1, 1)
        msg.Font = Enum.Font.Gotham
        msg.TextSize = 11
        msg.TextWrapped = true
        msg.TextXAlignment = Enum.TextXAlignment.Left
        msg.TextYAlignment = Enum.TextYAlignment.Top
        msg.LayoutOrder = order
        msg.Parent = col
        return msg
    end

    local function addLine(name, text, uid, ms, un)
        feedOrder += 1
        local mine = (uid == lp.UserId)

        -- pengirim sama berturut-turut (maks. 5 menit): tambah baris di bawah header yang sama
        local g = lastGroup
        if g and g.col.Parent and g.uid == uid and g.name == name
            and ms and g.ms and ms - g.ms <= 5 * 60 * 1000 then
            g.n += 1
            g.ms = ms
            return addMsgLabel(g.col, text, g.n, uid)
        end

        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 0)
        row.AutomaticSize = Enum.AutomaticSize.Y
        row.BackgroundTransparency = 1
        row.LayoutOrder = feedOrder
        row.Parent = feed
        Instance.new("UISizeConstraint", row).MinSize = Vector2.new(0, 32)

        local av = Instance.new("ImageLabel")
        av.Size = UDim2.new(0, 30, 0, 30)
        av.BackgroundColor3 = C_BG
        av.BorderSizePixel = 0
        av.Image = uid and ("rbxthumb://type=AvatarHeadShot&id=" .. uid .. "&w=60&h=60") or ""
        av.Parent = row
        corner(av, 15)

        local col = Instance.new("Frame")
        col.Size = UDim2.new(1, -38, 0, 0)
        col.Position = UDim2.new(0, 38, 0, 0)
        col.AutomaticSize = Enum.AutomaticSize.Y
        col.BackgroundTransparency = 1
        col.Parent = row
        local cl = Instance.new("UIListLayout", col)
        cl.Padding = UDim.new(0, 1)
        cl.SortOrder = Enum.SortOrder.LayoutOrder

        local head = Instance.new("Frame")
        head.Size = UDim2.new(1, 0, 0, 16)
        head.BackgroundTransparency = 1
        head.LayoutOrder = 1
        head.Parent = col
        local hl = Instance.new("UIListLayout", head)
        hl.FillDirection = Enum.FillDirection.Horizontal
        hl.VerticalAlignment = Enum.VerticalAlignment.Center
        hl.Padding = UDim.new(0, 5)
        hl.SortOrder = Enum.SortOrder.LayoutOrder

        local nm = Instance.new("TextButton")
        nm.AutoButtonColor = false
        nm.Size = UDim2.new(0, 0, 0, 16)
        nm.AutomaticSize = Enum.AutomaticSize.X
        nm.BackgroundTransparency = 1
        nm.Text = censor(name)
        nm.TextColor3 = mine and C_GOOD or Color3.fromRGB(108, 180, 255)
        nm.Font = Enum.Font.GothamBold
        nm.TextSize = 11
        nm.LayoutOrder = 1
        nm.Parent = head
        nm.MouseButton1Click:Connect(function()
            if uid ~= lp.UserId then MOD.tag(uid, un, name) end
        end)

        if uid and OWNER_IDS[uid] then
            local tag = Instance.new("TextLabel")
            tag.Size = UDim2.new(0, 0, 0, 14)
            tag.AutomaticSize = Enum.AutomaticSize.X
            tag.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
            tag.BorderSizePixel = 0
            tag.Text = "OWNER"
            tag.TextColor3 = Color3.new(1, 1, 1)
            tag.Font = Enum.Font.GothamBold
            tag.TextSize = 10
            tag.LayoutOrder = 2
            tag.Parent = head
            corner(tag, 4)
            local tp = Instance.new("UIPadding", tag)
            tp.PaddingLeft = UDim.new(0, 5)
            tp.PaddingRight = UDim.new(0, 5)
        end

        local tm = Instance.new("TextLabel")
        tm.Size = UDim2.new(0, 0, 0, 16)
        tm.AutomaticSize = Enum.AutomaticSize.X
        tm.BackgroundTransparency = 1
        tm.Text = fmtTime(ms)
        tm.TextColor3 = C_GRAY
        tm.Font = Enum.Font.Gotham
        tm.TextSize = 10
        tm.LayoutOrder = 3
        tm.Parent = head

        local lbl = addMsgLabel(col, text, 2, uid)
        lastGroup = { col = col, uid = uid, name = name, ms = ms, n = 2 }

        -- batasi jumlah pesan
        local kids = {}
        for _, c in ipairs(feed:GetChildren()) do
            if c:IsA("Frame") then kids[#kids + 1] = c end
        end
        if #kids > CHAT_KEEP then
            table.sort(kids, function(x, y) return x.LayoutOrder < y.LayoutOrder end)
            for i = 1, #kids - CHAT_KEEP do kids[i]:Destroy() end
        end

        return lbl
    end

    local function info(text)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, 0, 0, 14)
        l.BackgroundTransparency = 1
        l.Text = text
        l.TextColor3 = C_GRAY
        l.Font = Enum.Font.Gotham
        l.TextSize = 10
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.LayoutOrder = 0
        l.Parent = feed
    end

    if not req then
        info("Your executor does not support HTTP requests")
        input.TextEditable = false
        sendBtn.BackgroundColor3 = C_OFF
    else
        local seen = {}
        local first = true
        local busy = false
        local lastKey = nil

        local PUSH = "-0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ_abcdefghijklmnopqrstuvwxyz"

        local function pushTime(key)
            local t = 0
            for i = 1, 8 do
                local idx = PUSH:find(key:sub(i, i), 1, true)
                if not idx then return nil end
                t = t * 64 + (idx - 1)
            end
            return t
        end

        local function poll()
            if busy then return end
            if os.clock() - MOD.lastFetch > 10 then
                MOD.lastFetch = os.clock()
                MOD.refresh()
            end
            busy = true
            local q = lastKey
                and ('.json?orderBy=%22%24key%22&startAt=%22' .. lastKey .. '%22')
                or ('.json?orderBy=%22%24key%22&limitToLast=' .. CHAT_KEEP)
            local ok, res = pcall(req, { Url = CHAT_URL .. q, Method = "GET" })
            busy = false
            if not ok or type(res) ~= "table" or not res.Body then return end
            local okJ, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
            if not okJ or type(data) ~= "table" then return end
            local keys = {}
            for k, v in pairs(data) do
                if type(v) == "table" and not seen[k] then keys[#keys + 1] = k end
            end
            if #keys == 0 then return end
            table.sort(keys)
            local nearEnd = feed.CanvasPosition.Y + feed.AbsoluteWindowSize.Y >= feed.AbsoluteCanvasSize.Y - 24
            for _, k in ipairs(keys) do
                seen[k] = true
                lastKey = k
                local m = data[k]
                local n, t = tostring(m.n or "?"), tostring(m.t or "")
                local uid = tonumber(m.u)
                local mt = pushTime(k)
                local hidden = uid and MOD.muted[uid] and mt and mt < MOD.muted[uid]
                if t ~= "" and MOD.RETRACT_BYPASS then
                    local _, hit = MOD.safeCensor(t:sub(1, CHAT_MAX))
                    if hit then
                        local delKey = k
                        task.spawn(function()
                            pcall(req, { Url = CHAT_URL .. "/" .. delKey .. ".json", Method = "DELETE" })
                        end)
                        t = ""
                        if not first then MOD.notice("A message was retracted", C_GRAY) end
                    end
                end
                if t ~= "" and not hidden then
                    local lbl = addLine(n:sub(1, 32), t:sub(1, CHAT_MAX), uid, mt, m.un)
                    if lbl and not first and uid ~= lp.UserId and MOD.mentionsMe(t, uid) then
                        MOD.addUnread(lbl)
                    end
                end
            end
            if first or nearEnd then
                task.defer(function()
                    feed.CanvasPosition = Vector2.new(0, math.max(0, feed.AbsoluteCanvasSize.Y))
                end)
            end
            first = false
        end

        local lastSend = 0
        local function send()
            local text = input.Text:gsub("[\r\n]+", " "):gsub("^%s+", ""):gsub("%s+$", "")
            if text == "" then return end
            if os.clock() - lastSend < CHAT_COOLDOWN then return end
            lastSend = os.clock()
            text = text:sub(1, CHAT_MAX)
            if not OWNER_IDS[lp.UserId] and text:lower():find("@everyone", 1, true) then
                text = text:gsub("@[Ee][Vv][Ee][Rr][Yy][Oo][Nn][Ee]", "everyone")
                MOD.notice("@everyone is owner only", C_GRAY)
            end
            local clean, bad = MOD.safeCensor(text)
            input.Text = ""
            task.spawn(function()
                local me = lp.UserId
                local endMs = MOD.muted[me]
                local nowMs = DateTime.now().UnixTimestampMillis
                if endMs and nowMs < endMs then
                    MOD.updateInput()
                    return
                end
                if bad then
                    local base = MOD.DB .. "/mod/" .. me .. "/v"
                    local rec = MOD.req("POST", base .. ".json", "true")
                    local list = MOD.req("GET", base .. ".json?shallow=true")
                    local n = 0
                    if type(list) == "table" then
                        for _ in pairs(list) do n += 1 end
                    end
                    if n < 1 then n = 1 end
                    if n >= MOD.MUTE then
                        local key = type(rec) == "table" and rec.name or nil
                        local t0 = (key and pushTime(key)) or nowMs
                        local mbase = MOD.DB .. "/mod/" .. me .. "/m"
                        MOD.req("POST", mbase .. ".json", "true")
                        local ml = MOD.req("GET", mbase .. ".json?shallow=true")
                        local mc = 0
                        if type(ml) == "table" then
                            for _ in pairs(ml) do mc += 1 end
                        end
                        local untilMs = t0 + ((mc >= 2) and MOD.MUTE_LONG or MOD.MUTE_MS)
                        MOD.req("PUT", MOD.DB .. "/mutes/" .. me .. ".json", string.format("%.0f", untilMs))
                        MOD.req("DELETE", base .. ".json")
                        MOD.muted[me] = untilMs
                        MOD.updateInput()
                        return
                    end
                    MOD.notice("Warning " .. n .. "/" .. MOD.MUTE .. " \u{2022} " .. MOD.WARN[n], C_WARN, "warning.png")
                    if MOD.RETRACT_ON_SEND then
                        MOD.notice("Message not sent", C_GRAY)
                        return
                    end
                end
                local ok = pcall(req, {
                    Url = CHAT_URL .. ".json",
                    Method = "POST",
                    Headers = { ["Content-Type"] = "application/json" },
                    Body = HttpService:JSONEncode({ n = lp.DisplayName, t = clean, u = me, un = lp.Name }),
                })
                if not ok then info("Message failed to send") end
                poll()
            end)
        end
        sendBtn.MouseButton1Click:Connect(send)
        input.FocusLost:Connect(function(enter)
            if enter then send() end
        end)

        local DAY_MS = 24 * 60 * 60 * 1000

        local function pushPrefix(ms)
            local s = {}
            ms = math.floor(ms)
            for i = 8, 1, -1 do
                local r = ms % 64
                s[i] = PUSH:sub(r + 1, r + 1)
                ms = (ms - r) / 64
            end
            return table.concat(s)
        end

        local function getJson(url)
            local ok, res = pcall(req, { Url = url, Method = "GET" })
            if not ok or type(res) ~= "table" or not res.Body then return nil end
            local okJ, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
            return (okJ and type(data) == "table") and data or nil
        end

        local function cleanupOld()
            -- acuan waktu = pesan terbaru di server (bukan jam perangkat)
            local newest = getJson(CHAT_URL .. '.json?orderBy=%22%24key%22&limitToLast=1')
            if not newest then return end
            local nk
            for k, v in pairs(newest) do
                if type(v) == "table" then nk = k end
            end
            local ref = nk and pushTime(nk)
            if not ref then return end
            if ref > DateTime.now().UnixTimestampMillis + 6 * 3600 * 1000 then return end
            local cut = pushPrefix(ref - DAY_MS)
            pcall(MOD.cleanupMutes, ref)
            pcall(MOD.cleanupPresence)
            for _ = 1, 5 do
                local old = getJson(CHAT_URL .. '.json?orderBy=%22%24key%22&endAt=%22' .. cut .. '%22&limitToFirst=100')
                if not old then return end
                local parts = {}
                for k, v in pairs(old) do
                    if type(v) == "table" then parts[#parts + 1] = '"' .. k .. '":null' end
                end
                if #parts == 0 then return end
                pcall(req, {
                    Url = CHAT_URL .. ".json",
                    Method = "PATCH",
                    Headers = { ["Content-Type"] = "application/json" },
                    Body = "{" .. table.concat(parts, ",") .. "}",
                })
                if #parts < 100 then return end
            end
        end

        task.spawn(function()
            task.wait(20)
            while gui.Parent do
                pcall(cleanupOld)
                for _ = 1, 1800 do
                    if not gui.Parent then return end
                    task.wait(1)
                end
            end
        end)

        task.spawn(function()
            task.wait(4)
            while gui.Parent do
                pcall(MOD.heartbeat)
                task.wait(45)
            end
        end)

        task.spawn(function()
            while gui.Parent do
                if p.Visible then
                    pcall(poll)
                    MOD.updateInput()
                    MOD.checkUnread()
                    task.wait(CHAT_POLL)
                else
                    MOD.refreshBadges()
                    task.wait(1)
                end
            end
        end)
    end
end

-- ===== PERFORMANCE BOOST (FPS BOOSTER) =====
local setFpsBooster
do
    local fpsOrig = setmetatable({}, { __mode = "k" }) -- nilai asli, supaya bisa dikembalikan
    local fpsConn, fpsQuality
    local Lighting = game:GetService("Lighting")

    local function fpsSet(inst, prop, value)
        local ok, old = pcall(function() return inst[prop] end)
        if not ok or old == value then return end
        local rec = fpsOrig[inst]
        if not rec then rec = {}; fpsOrig[inst] = rec end
        if rec[prop] == nil then rec[prop] = old end
        pcall(function() inst[prop] = value end)
    end

    local function fpsApply(inst)
        if inst:IsA("BasePart") then
            if inst:IsA("Terrain") then return end
            local m = inst:FindFirstAncestorWhichIsA("Model")
            if m and m:FindFirstChildOfClass("Humanoid") then return end -- biarkan karakter
            fpsSet(inst, "Material", Enum.Material.SmoothPlastic)
            fpsSet(inst, "Reflectance", 0)
            fpsSet(inst, "CastShadow", false)
            fpsSet(inst, "TopSurface", Enum.SurfaceType.Smooth)
            fpsSet(inst, "BottomSurface", Enum.SurfaceType.Smooth)
        elseif inst:IsA("Decal") then -- termasuk Texture
            fpsSet(inst, "Transparency", 1)
        elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Smoke")
            or inst:IsA("Fire") or inst:IsA("Sparkles") or inst:IsA("Beam") then
            fpsSet(inst, "Enabled", false)
        end
    end

    function setFpsBooster(on)
        if on then
            task.spawn(function()
                fpsSet(Lighting, "GlobalShadows", false)
                for _, e in ipairs(Lighting:GetChildren()) do
                    if e:IsA("PostEffect") then fpsSet(e, "Enabled", false) end
                end
                pcall(function()
                    if not fpsQuality then fpsQuality = settings().Rendering.QualityLevel end
                    settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
                end)
                if fpsConn then fpsConn:Disconnect() end
                fpsConn = workspace.DescendantAdded:Connect(function(d)
                    if State.FpsBooster then task.defer(fpsApply, d) end
                end)
                local n = 0
                for _, d in ipairs(workspace:GetDescendants()) do
                    if not State.FpsBooster then return end
                    fpsApply(d)
                    n += 1
                    if n % 400 == 0 then task.wait() end
                end
            end)
        else
            if fpsConn then fpsConn:Disconnect(); fpsConn = nil end
            task.spawn(function()
                local n = 0
                for inst, props in pairs(fpsOrig) do
                    for prop, old in pairs(props) do
                        pcall(function() inst[prop] = old end)
                    end
                    fpsOrig[inst] = nil
                    n += 1
                    if n % 400 == 0 then task.wait() end
                end
                if fpsQuality then
                    pcall(function() settings().Rendering.QualityLevel = fpsQuality end)
                    fpsQuality = nil
                end
            end)
        end
    end
end

-- MISC: Config, Auto Load Config, Visual, Other
do
    local p = pages.Misc
    local selected
    local selDD, autoTitle

    -- WEBHOOK (kirim hewan ke Discord)
    do
        local StarterGui = game:GetService("StarterGui")
        local WH_FILE = "ThrowForAnimals_webhook.json"
        local req = request or http_request or (syn and syn.request) or (http and http.request)
        local SFX = {}
        for i = 2, #POP_SFX do SFX[POP_SFX[i]:upper()] = 10 ^ (3 * (i - 1)) end

        local cfg = { url = "", min = "", on = false }
        if isfile and readfile and isfile(WH_FILE) then
            local ok, d = pcall(function() return HttpService:JSONDecode(readfile(WH_FILE)) end)
            if ok and type(d) == "table" then
                cfg.url = tostring(d.url or "")
                cfg.min = tostring(d.min or "")
                cfg.on = d.on == true
            end
        end
        local function simpan()
            if writefile then pcall(writefile, WH_FILE, HttpService:JSONEncode(cfg)) end
        end
        local function notif(t, x)
            pcall(function()
                StarterGui:SetCore("SendNotification", { Title = t, Text = x, Duration = 4 })
            end)
        end
        local lastWarn = 0
        local function gagal(x)
            if os.clock() - lastWarn > 30 then
                lastWarn = os.clock()
                notif("Webhook", x)
            end
        end
        local function urlValid(u)
            return u:match("^https://[%w%.]*discord%.com/api/webhooks/%d+/[%w%-_]+") ~= nil
                or u:match("^https://[%w%.]*discordapp%.com/api/webhooks/%d+/[%w%-_]+") ~= nil
        end
        local function parseNilai(s)
            s = tostring(s or ""):gsub("[%s,]", ""):upper()
            local n = tonumber(s)
            if n then return n end
            local num, suf = s:match("^([%d%.]+)(%a+)$")
            num = tonumber(num)
            local m = SFX[suf or ""]
            if num and m then return num * m end
            return nil
        end

        State.Webhook = cfg.on and req ~= nil and urlValid(cfg.url)
        local minNilai = parseNilai(cfg.min) or 0

        groupTitle(p, "Webhook")
        local sw = section(p, "webhook discord hewan notif")
        switchRow(sw, "Webhook", "Sends animals at or above Min. Value to Discord", "Webhook", function(on)
            if on and not req then
                State.Webhook = false
                if switchRefresh.Webhook then switchRefresh.Webhook(true) end
                notif("Webhook", "Your executor does not support HTTP requests")
                return
            end
            if on and not urlValid(cfg.url) then
                State.Webhook = false
                if switchRefresh.Webhook then switchRefresh.Webhook(true) end
                notif("Webhook", "Set a valid webhook URL first")
                return
            end
            cfg.on = on
            simpan()
        end)

        -- URL Webhook dan Min. Value sebaris; kotak isi penuh sampai ujung barisnya
        local sebaris = Instance.new("Frame")
        sebaris.Size = UDim2.new(1, 0, 0, 54)
        sebaris.BackgroundTransparency = 1
        sebaris.LayoutOrder = nextOrder()
        sebaris.Parent = sw
        local sl = Instance.new("UIListLayout", sebaris)
        sl.FillDirection = Enum.FillDirection.Horizontal
        sl.Padding = UDim.new(0, 6)
        sl.SortOrder = Enum.SortOrder.LayoutOrder

        local urlBox = textBoxRow(sebaris, "URL Webhook", "Paste webhook URL")
        urlBox.Parent.Size = UDim2.new(0.62, -3, 0, 54)
        urlBox.Text = cfg.url
        urlBox.FocusLost:Connect(function()
            local u = urlBox.Text:gsub("%s", "")
            if u == cfg.url then
                urlBox.Text = u
                return
            end
            if u ~= "" and not urlValid(u) then
                notif("Webhook", "Invalid webhook URL")
                urlBox.Text = cfg.url
                return
            end
            urlBox.Text = u
            cfg.url = u
            if u == "" and State.Webhook then
                State.Webhook = false
                cfg.on = false
                if switchRefresh.Webhook then switchRefresh.Webhook(true) end
            end
            simpan()
        end)

        local minBox = textBoxRow(sebaris, "Min. Value", "500K, 1.5M, 2B")
        minBox.Parent.Size = UDim2.new(0.38, -3, 0, 54)
        minBox.Text = cfg.min
        minBox.FocusLost:Connect(function()
            local t = minBox.Text:gsub("%s", "")
            if t == "" then
                cfg.min = ""
                minNilai = 0
                simpan()
                return
            end
            local n = parseNilai(t)
            if not n then
                notif("Webhook", "Invalid Min. Value, example: 500K or 1.5M")
                minBox.Text = cfg.min
                return
            end
            cfg.min = t
            minNilai = n
            simpan()
        end)

        -- cari angka income di hasil lemparan; nama field dicoba satu per satu
        local INCOME_KEYS = { "income", "value", "worth" }
        local function bacaIncome(r)
            local n = tonumber(r.Income or r.IncomePerSecond)
            if n then return n end
            for _, key in ipairs(INCOME_KEYS) do
                for k, v in pairs(r) do
                    if tostring(k):lower():find(key, 1, true) and tonumber(v) then return tonumber(v) end
                end
            end
            return nil
        end

        -- dipanggil dari doThrow tiap ada hasil lemparan
        do
            local WH = {}
            WH.DISCORD_NAME = "https://discord.gg/bVv8juvjj"
            WH.EMOJI = {
                size = "<:tfa_size:1574713077717270650>",
                mutation = "<:tfa_mutation:1574713172445626449>",
                money = "<:tfa_money:1574712744014389390>",
                ingredients = "<:tfa_ingredients:1574712886733963314>",
            }
            WH.TIERS = {
                { "Normal", 1 }, { "Big", 1.5 }, { "Large", 2.25 }, { "Huge", 3.38 },
                { "Colossal", 5.06 }, { "Gigantic", 7.59 }, { "Titanic", 11.39 },
                { "Monstrous", 17.09 }, { "Cosmic", 25.63 }, { "Infinite", 38.44 },
            }

            function WH.sizeLabel(m)
                if type(m) ~= "number" or m <= 0 then return nil end
                local pick = WH.TIERS[1]
                for _, t in ipairs(WH.TIERS) do
                    if m >= t[2] * 0.99 then pick = t end
                end
                return pick[1]
            end

            function WH.norm(x) return (tostring(x):lower():gsub("[^%w]", "")) end

            -- plot milik sendiri dikenali dari attribute OwnerUserId
            function WH.myPlot()
                local plots = workspace:FindFirstChild("Plots")
                if not plots then return nil end
                for _, plot in ipairs(plots:GetChildren()) do
                    if plot:GetAttribute("OwnerUserId") == lp.UserId then return plot end
                end
                return nil
            end

            -- catat setiap hewan baru yang muncul di plot sendiri
            WH.petLog = {}
            WH.folder = nil
            function WH.pasang()
                local plot = WH.myPlot()
                local f = plot and plot:FindFirstChild("Animals")
                if f and f ~= WH.folder then
                    WH.folder = f
                    f.ChildAdded:Connect(function(m)
                        WH.petLog[#WH.petLog + 1] = { m = m, t = os.clock(), k = WH.norm(m.Name) }
                        if #WH.petLog > 30 then table.remove(WH.petLog, 1) end
                    end)
                end
            end
            task.spawn(function()
                while not WH.folder do
                    pcall(WH.pasang)
                    task.wait(2)
                end
            end)

            function WH.cariHewan(nama)
                pcall(WH.pasang)
                local key, t0 = WH.norm(nama), os.clock()
                repeat
                    for i = #WH.petLog, 1, -1 do
                        local e = WH.petLog[i]
                        if e.m.Parent and os.clock() - e.t < 10
                            and (e.k == key or key:find(e.k, 1, true) or e.k:find(key, 1, true)) then
                            return e.m
                        end
                    end
                    task.wait(0.2)
                until os.clock() - t0 > 4
                return nil
            end

            -- ukuran (SizeMult): hasil lemparan, hewan di plot, tool hotbar, lalu inventory data pemain
            function WH.cariSize(r, nama, hewan)
                for k, v in pairs(r) do
                    local kl = tostring(k):lower()
                    if (kl:find("size", 1, true) or kl:find("scale", 1, true)) and tonumber(v) then
                        return tonumber(v)
                    end
                end
                if hewan then
                    local m = tonumber(hewan:GetAttribute("SizeMult"))
                    if m then return m end
                end
                local key = WH.norm(nama)
                local best, bestId = nil, -1
                local function scan(parent)
                    if not parent then return end
                    for _, t in ipairs(parent:GetChildren()) do
                        local an = t:GetAttribute("AnimalName")
                        local m = tonumber(t:GetAttribute("SizeMult"))
                        if an and m and WH.norm(an) == key then
                            local id = tonumber(tostring(t:GetAttribute("AnimalId")):match("%d+")) or 0
                            if id > bestId then best, bestId = m, id end
                        end
                    end
                end
                scan(lp:FindFirstChild("Backpack"))
                scan(lp.Character)
                if best then return best end
                local okD, DC = pcall(function()
                    return require(lp.PlayerScripts.Client.Controllers.DataController)
                end)
                if okD then
                    local okP, d = pcall(function() return DC.GetPlayerData() end)
                    local an = okP and type(d) == "table" and d.Animals
                    if type(an) == "table" then
                        for k, v in pairs(an) do
                            if type(v) == "table" then
                                local nm = v.AnimalName or v.Name or v.Animal
                                local m = tonumber(v.SizeMult or v.Size)
                                if nm and m and WH.norm(nm) == key then
                                    local id = tonumber(tostring(k):match("%d+")) or 0
                                    if id > bestId then best, bestId = m, id end
                                end
                            end
                        end
                    end
                end
                return best
            end

            -- jumlah bahan sandwich dibaca dari HUD game
            function WH.bahan()
                local pg = lp:FindFirstChild("PlayerGui")
                if not pg then return nil end
                for _, v in ipairs(pg:GetDescendants()) do
                    if v:IsA("ImageLabel") and v.Name == "Emoji" and v.Parent and v.Parent.Name == "IngredientsDisplay" then
                        for _, t in ipairs(v.Parent:GetDescendants()) do
                            if t:IsA("TextLabel") and t.Text:match("%d") then return t.Text end
                        end
                    end
                end
                return nil
            end

            WH.avatarCache = nil
            function WH.avatar()
                if WH.avatarCache then return WH.avatarCache end
                local ok, res = pcall(function()
                    return HttpService:JSONDecode(game:HttpGet(
                        "https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds="
                        .. lp.UserId .. "&size=150x150&format=Png&isCircular=true"))
                end)
                if ok and res and res.data and res.data[1] and res.data[1].imageUrl then
                    WH.avatarCache = res.data[1].imageUrl
                end
                return WH.avatarCache or ICON_URL
            end

            getgenv().__TFAWebhook = function(r)
                if not State.Webhook or typeof(r) ~= "table" or not req then return end
                if not urlValid(cfg.url) then return end
                local income = bacaIncome(r)
                if income and income < minNilai then return end -- income tidak terbaca: tetap dikirim

                task.spawn(function() -- menunggu hewan muncul di plot, jadi tidak menahan lemparan
                    local varian, ukuran = popBaca(r)
                    local rarity = tostring(r.Rarity or "?")
                    local nama = tostring(r.DisplayName or "?")
                    local c = POP_RARITY[rarity:lower()]
                    local warna = c and (math.floor(c.R * 255) * 65536 + math.floor(c.G * 255) * 256 + math.floor(c.B * 255)) or 5793266

                    local sizeTxt, mut = ukuran, varian
                    local hewan = WH.cariHewan(nama)
                    if hewan then
                        local t0 = os.clock()
                        while hewan:GetAttribute("SizeMult") == nil and os.clock() - t0 < 1 do task.wait(0.1) end
                        local m = hewan:GetAttribute("Mutation")
                        mut = (type(m) == "string" and m ~= "" and m:lower() ~= "none") and m or nil
                    end
                    sizeTxt = WH.sizeLabel(WH.cariSize(r, nama, hewan)) or sizeTxt

                    local E = WH.EMOJI
                    local body = HttpService:JSONEncode({
                        username = "Throw For Animals",
                        avatar_url = ICON_URL,
                        content = "A **" .. rarity .. "** Pet Obtained!",
                        embeds = { {
                            author = { name = lp.Name, icon_url = WH.avatar() },
                            description = nama .. " \226\128\162 **" .. rarity .. "**",
                            color = warna,
                            fields = {
                                { name = E.money .. " Income", value = income and (popFmt(income) .. "/s") or "?", inline = false },
                                { name = E.size .. " Size", value = sizeTxt or "-", inline = false },
                                { name = E.mutation .. " Mutation", value = mut or "None", inline = false },
                            },
                            footer = { text = WH.DISCORD_NAME, icon_url = ICON_URL },
                            timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
                        } },
                    })

                    local ok, res = pcall(req, { Url = cfg.url, Method = "POST",
                        Headers = { ["Content-Type"] = "application/json" }, Body = body })
                    if not ok then
                        gagal("Failed to send to Discord")
                    elseif type(res) == "table" and tonumber(res.StatusCode)
                        and (res.StatusCode < 200 or res.StatusCode >= 300) then
                        gagal("Discord replied " .. tostring(res.StatusCode))
                    end
                end)
            end
        end
    end

    local function names()
        local list = {}
        for k in pairs(cfgData.configs) do list[#list + 1] = k end
        table.sort(list)
        return list
    end

    local function autoName()
        local n = cfgData.autoload
        if n and cfgData.configs[n] then return n end
        return nil
    end

    -- baris status config hanya menampilkan status Auto Load
    local function tampilAuto()
        if not cfgStatusLbl then return end
        local n = autoName()
        cfgStatusLbl.Text = n and ("Active : " .. n) or "Inactive"
        cfgStatusLbl.TextColor3 = n and C_GOOD or C_GRAY
    end

    local function cfgStatus() tampilAuto() end -- pesan lain tidak ditampilkan

    local function refreshAuto()
        autoTitle.Text = "Auto Load Config"
        autoTitle.TextColor3 = Color3.new(1, 1, 1)
        tampilAuto()
    end

    local function snapshot()
        local data = {}
        for _, k in ipairs(CONFIG_KEYS) do data[k] = State[k] == true end
        return data
    end

    local function applyConfig(data)
        for _, k in ipairs(CONFIG_KEYS) do
            if data[k] == false then applyState(k, false) end
        end
        for _, k in ipairs(CONFIG_KEYS) do
            if data[k] == true then applyState(k, true) end
        end
    end

    groupTitle(p, "Config")
    local c1 = section(p, "config name nama")
    local nameBox = textBoxRow(c1, "Config Name", "Write config name here")

    local c2 = section(p, "select config pilih")
    selDD = makeDropdown(c2, "Select Config", names, function(n)
        selected = n
        nameBox.Text = n
    end)

    local c3 = section(p, "save load delete config")
    buttonsRow(c3, {
        { "Save Config", function()
            if not fsOk() then
                cfgStatus("Executor tidak mendukung penyimpanan file", C_WARN)
                return
            end
            local n = (nameBox.Text or ""):match("^%s*(.-)%s*$")
            if n == "" then n = selected end
            if not n or n == "" then
                cfgStatus("Isi nama config dulu", C_WARN)
                return
            end
            cfgData.configs[n] = snapshot()
            local okW = writeCfgFile()
            selected = n
            selDD.setValue(n)
            nameBox.Text = n
            if okW then
                cfgStatus("Config '" .. n .. "' disimpan", C_GOOD)
            else
                cfgStatus("Gagal menulis file config", C_WARN)
            end
            refreshAuto()
        end },
        { "Load Config", function()
            if not selected or not cfgData.configs[selected] then
                cfgStatus("Pilih config dulu", C_WARN)
                return
            end
            applyConfig(cfgData.configs[selected])
            cfgStatus("Config '" .. selected .. "' dimuat", C_GOOD)
        end },
        { "Delete Config", function()
            if not selected or not cfgData.configs[selected] then
                cfgStatus("Pilih config dulu", C_WARN)
                return
            end
            local gone = selected
            cfgData.configs[gone] = nil
            if cfgData.autoload == gone then cfgData.autoload = nil end
            writeCfgFile()
            selected = nil
            selDD.setValue(nil)
            nameBox.Text = ""
            refreshAuto()
            cfgStatus("Config '" .. gone .. "' dihapus", C_GRAY)
        end, C_RED },
    })

    autoTitle = groupTitle(p, "Auto Load Config")
    local c5 = section(p, "status config")
    cfgStatusLbl = infoRow(c5, "Inactive")
    local c4 = section(p, "auto load config set delete")
    buttonsRow(c4, {
        { "Set", function()
            if not selected or not cfgData.configs[selected] then return end
            cfgData.autoload = selected
            writeCfgFile()
            refreshAuto()
        end },
        { "Delete", function()
            cfgData.autoload = nil
            writeCfgFile()
            refreshAuto()
        end, C_RED },
    })
    refreshAuto()

    groupTitle(p, "Visual")
    local v0 = section(p, "performance boost fps booster")
    switchRow(v0, "Performance Boost", "Removes textures and effects for higher FPS", "FpsBooster", setFpsBooster)

    local v1 = section(p, "esp player pemain lain")
    switchRow(v1, "ESP Player", "Shows player names and distance", "ESPPlayer", setESP)

    local v3 = section(p, "invisible karakter")
    switchRow(v3, "Invisible", "Hides your character (client side)", "Invisible", setInvisible)

    groupTitle(p, "Other")
    local o1 = section(p, "auto execute")
    switchRow(o1, "Auto Execute", "Re-runs the script after a rejoin or teleport", "AutoExec", setAutoExec)
    local erow = Instance.new("Frame")
    erow.Size = UDim2.new(1, 0, 0, 26)
    erow.BackgroundColor3 = C_ROW
    erow.BorderSizePixel = 0
    erow.LayoutOrder = nextOrder()
    erow.Parent = o1
    erow.Visible = TAMPILKAN_STATUS
    if not TAMPILKAN_STATUS then erow.Size = UDim2.new(1, 0, 0, 0) end
    corner(erow, 8)
    execLbl = Instance.new("TextLabel")
    execLbl.Size = UDim2.new(1, -20, 1, 0)
    execLbl.Position = UDim2.new(0, 10, 0, 0)
    execLbl.BackgroundTransparency = 1
    execLbl.Text = State.AutoExec and "Auto Execute aktif" or "Auto Execute mati"
    execLbl.TextColor3 = C_GRAY
    execLbl.Font = Enum.Font.Gotham
    execLbl.TextSize = 9
    execLbl.TextXAlignment = Enum.TextXAlignment.Left
    execLbl.TextTruncate = Enum.TextTruncate.AtEnd
    execLbl.Parent = erow

    local o2 = section(p, "anti afk")
    switchRow(o2, "Anti AFK", "Prevents idle kicks", "AntiAfk", setAntiAfk)

    -- Auto Reconnect
    do
        local GuiService = game:GetService("GuiService")
        local TeleportService = game:GetService("TeleportService")
        local setAR
        local conns, percobaan, sedang = {}, {}, false

        local o3 = section(p, "auto reconnect masuk lagi terputus kick disconnect")
        switchRow(o3, "Auto Reconnect", "Rejoins if you disconnect or get kicked", "AutoReconnect", function(on) setAR(on) end)

        local rrow = Instance.new("Frame")
        rrow.Size = UDim2.new(1, 0, 0, 26)
        rrow.BackgroundColor3 = C_ROW
        rrow.BorderSizePixel = 0
        rrow.LayoutOrder = nextOrder()
        rrow.Parent = o3
        rrow.Visible = TAMPILKAN_STATUS
        if not TAMPILKAN_STATUS then rrow.Size = UDim2.new(1, 0, 0, 0) end
        corner(rrow, 8)
        local arLbl = Instance.new("TextLabel")
        arLbl.Size = UDim2.new(1, -20, 1, 0)
        arLbl.Position = UDim2.new(0, 10, 0, 0)
        arLbl.BackgroundTransparency = 1
        arLbl.Text = "Auto Reconnect mati"
        arLbl.TextColor3 = C_GRAY
        arLbl.Font = Enum.Font.Gotham
        arLbl.TextSize = 9
        arLbl.TextXAlignment = Enum.TextXAlignment.Left
        arLbl.TextTruncate = Enum.TextTruncate.AtEnd
        arLbl.Parent = rrow

        local function info(t, color)
            arLbl.Text = t
            arLbl.TextColor3 = color or C_GRAY
        end

        local function reconnect(alasan)
            if sedang or not State.AutoReconnect then return end
            if getgenv().__ThrowToken ~= myToken then return end
            sedang = true

            -- maksimal 5 percobaan dalam 5 menit, supaya tidak berputar terus
            local now = os.clock()
            local baru = {}
            for _, t in ipairs(percobaan) do
                if now - t < 300 then baru[#baru + 1] = t end
            end
            percobaan = baru
            if #percobaan >= 5 then
                sedang = false
                applyState("AutoReconnect", false)
                info("Gagal masuk lagi 5 kali, Auto Reconnect dihentikan", C_WARN)
                return
            end
            percobaan[#percobaan + 1] = now
            info("Terputus: " .. tostring(alasan):sub(1, 40) .. " | masuk lagi...", C_WARN)

            -- simpan status dan daftarkan script supaya jalan lagi setelah masuk
            pcall(saveLastState)
            local qot = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
            if qot and not queuedThisRun then
                tulisFlag(true)
                if pcall(qot, buildQueued()) then queuedThisRun = true end
            end

            task.wait(3 + #percobaan * 2)
            if State.AutoReconnect then
                pcall(function() TeleportService:Teleport(game.PlaceId, lp) end)
            end
            task.wait(45)
            sedang = false -- kalau masih di sini, boleh coba lagi
        end

        local function putus()
            for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
            conns = {}
        end

        setAR = function(on)
            putus()
            if not on then
                info("Auto Reconnect mati", C_GRAY)
                return
            end
            conns[#conns + 1] = GuiService.ErrorMessageChanged:Connect(function()
                local msg = GuiService:GetErrorMessage()
                if msg ~= "" then task.spawn(reconnect, msg) end
            end)
            local ok, overlay = pcall(function()
                return game:GetService("CoreGui").RobloxPromptGui.promptOverlay
            end)
            if ok and overlay then
                conns[#conns + 1] = overlay.ChildAdded:Connect(function(c)
                    if c.Name == "ErrorPrompt" then task.spawn(reconnect, "error prompt") end
                end)
            end
            info("Auto Reconnect aktif", C_GOOD)
            local sekarang = GuiService:GetErrorMessage()
            if sekarang ~= "" then task.spawn(reconnect, sekarang) end
        end
    end

    -- Auto Load Config dipanggil nanti di bagian MULAI lewat fungsi ini
    getgenv().__TFAAutoLoad = function()
        local n = autoName()
        if n then
            applyConfig(cfgData.configs[n])
            cfgStatus("Auto Load: config '" .. n .. "' dimuat", C_GOOD)
        end
    end
end

-- ===== TUTUP =====
closeBtn.MouseButton1Click:Connect(function() dlg.Visible = true end)
noBtn.MouseButton1Click:Connect(function() dlg.Visible = false end)
yesBtn.MouseButton1Click:Connect(function()
    local wasTrain = State.AutoTrain
    local wasThrow = State.AutoThrow or State.AutoIndex
    local wasBoost = State.FpsBooster
    for k in pairs(State) do State[k] = false end
    if wasBoost then setFpsBooster(false) end
    getgenv().__ThrowToken = (getgenv().__ThrowToken or 0) + 1
    if getgenv().__TapConn then pcall(function() getgenv().__TapConn:Disconnect() end) end
    if getgenv().__AfkConn then pcall(function() getgenv().__AfkConn:Disconnect() end) end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    if wasTrain then task.spawn(function() task.wait(1.2); stopTraining() end) end
    if wasThrow then task.spawn(function() task.wait(1.5); restoreLook() end) end
    gui:Destroy()
end)

-- ===== MULAI =====
setAntiAfk(State.AntiAfk)
if State.FpsBooster then setFpsBooster(true) end
setAutoExec(State.AutoExec, true)
setTab("Main")

do
    -- angka terakhir disimpan supaya langsung tampil saat dijalankan
    local STAT_FILE = "tfa_stats.json"
    local statCache = {}
    if isfile and readfile and isfile(STAT_FILE) then
        local okC, d = pcall(function() return HttpService:JSONDecode(readfile(STAT_FILE)) end)
        if okC and type(d) == "table" then statCache = d end
    end
    local function saveStat(k, v)
        if statCache[k] == v then return end
        statCache[k] = v
        if writefile then
            pcall(function() writefile(STAT_FILE, HttpService:JSONEncode(statCache)) end)
        end
    end
    if usersLbl and statCache.users then usersLbl.Text = "User : " .. statCache.users end
    if onlineLbl and statCache.online then onlineLbl.Text = "Online : ~" .. statCache.online end

    -- User (total akun)
    task.spawn(function()
        while gui.Parent do
            local n = fetchTotalUsers(function(v)
                if usersLbl and usersLbl.Parent then usersLbl.Text = "User : " .. v end
                saveStat("users", v)
            end)
            if not n and usersLbl and usersLbl.Parent and not statCache.users then
                usersLbl.Text = "User : -"
            end
            task.wait(n and 60 or 10)
        end
    end)

    -- Online (yang sedang menjalankan script)
    task.spawn(function()
        local BUCKET = 120
        local pinged, needCount = nil, nil

        local function countOnce(b)
            for _ = 1, 3 do
                if counterCall("/hit/" .. COUNTER_NS .. "/on" .. b) then return true end
                task.wait(2)
            end
            return false
        end

        -- dua pembacaan sekaligus (bukan berurutan)
        local function readOnline(b)
            local cur, prev, done = nil, nil, 0
            task.spawn(function() cur = counterCall("/get/" .. COUNTER_NS .. "/on" .. b); done += 1 end)
            task.spawn(function() prev = counterCall("/get/" .. COUNTER_NS .. "/on" .. (b - 1)); done += 1 end)
            local t0 = os.clock()
            while done < 2 and os.clock() - t0 < 20 do task.wait(0.1) end
            return cur, prev
        end

        local function show(n, reachable)
            if not (onlineLbl and onlineLbl.Parent) then return end
            if n > 0 then
                onlineLbl.Text = "Online : " .. n
                saveStat("online", n)
            elseif reachable then
                onlineLbl.Text = "Online : 0"
            else
                onlineLbl.Text = "Online : err"
            end
        end

        while gui.Parent do
            local b = math.floor(DateTime.now().UnixTimestamp / BUCKET)
            local reachable = false

            -- 1. tampilkan dulu angka yang sudah ada
            local cur, prev = readOnline(b)
            if cur or prev then
                reachable = true
                show(math.max(cur or 0, prev or 0), true)
            end

            -- 2. catat diri sendiri
            local changed = false
            if pinged ~= b then
                local v = counterCall("/hit/" .. COUNTER_NS .. "/o" .. b .. userKey())
                if v then
                    reachable = true
                    pinged = b
                    if v == 1 then needCount = b end
                end
            end
            if needCount == b then
                if countOnce(b) then needCount = nil; reachable = true; changed = true end
            elseif needCount then
                needCount = nil
            end

            -- 3. baca ulang kalau tadi ada perubahan atau belum dapat angka
            if changed or not (cur or prev) then
                cur, prev = readOnline(b)
                if cur or prev then reachable = true end
            end
            local n = math.max(cur or 0, prev or 0)
            if pinged == b then n = math.max(n, 1) end
            show(n, reachable)

            task.wait(reachable and 60 or 10)
        end
    end)
end

local fromTeleport = getgenv().ThrowAutoStart
getgenv().ThrowAutoStart = nil
local autoLoadFn = getgenv().__TFAAutoLoad
getgenv().__TFAAutoLoad = nil

if fromTeleport then
    -- dijalankan otomatis setelah pindah server: pulihkan status terakhir
    task.spawn(function()
        local t0 = os.clock()
        repeat task.wait(0.5) until (lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")) or os.clock() - t0 > 30
        task.wait(2)
        if isfile and readfile and isfile(LASTSTATE_FILE) then
            local okR, data = pcall(function()
                return HttpService:JSONDecode(readfile(LASTSTATE_FILE))
            end)
            if okR and typeof(data) == "table" then
                for _, k in ipairs(CONFIG_KEYS) do
                    if data[k] == true then applyState(k, true) end
                end
                setStatus("Status terakhir dipulihkan", C_GOOD)
            end
        end
    end)
elseif autoLoadFn then
    task.spawn(function()
        task.wait(2)
        autoLoadFn()
    end)
end
