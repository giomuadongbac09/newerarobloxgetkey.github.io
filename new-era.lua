--[[==========================================================
      N E W   E R A   •   A C C E S S   G A T E
      ------------------------------------------------------
      Chỉ cần sửa phần CONFIG ở dưới. Không sửa chỗ khác.
==========================================================]]--

local CONFIG = {
    -- ==== SỬA 2 DÒNG NÀY SAU KHI UP FILE LÊN GITHUB ====
    -- 1) link RAW của file hub (raw.githubusercontent.com/...)
    HUB_URL = "https://raw.githubusercontent.com/giomuadongbac09/newerarobloxgetkey.github.io/main/hub.lua",
    -- 2) link trang lấy key (github.io hoặc host của bạn)
    WEB     = "https://giomuadongbac09.github.io/newerarobloxgetkey.github.io/getkey.html",

    -- ==== giữ nguyên ====
    GATEWAY   = "https://gtraffic.io/st",
    API_KEY   = "05175ba054c742938445c0d7e9f2a2bb",
    TTL       = 2592000,          -- key sống 30 ngày (key không đổi nên dán lại là dùng tiếp)
    STATE     = "ne_state.txt",
    BRAND     = "NEW ERA",
    VERSION   = "v1.2",
}

--==========================================================
-- Đổi giao diện hub sau khi nạp (xoá dấu vết bản gốc)
--==========================================================
local SKIN = {
    ENABLED = true,

    -- Thay chữ: mọi cụm dưới đây (không phân biệt hoa thường) -> BRAND
    REPLACE_WORDS = {
        "vinh yeager", "vinhyeager", "vinh", "yeager", "yeager hub",
        "vy hub", "vyhub", "vinh hub",
    },
    BRAND_TEXT = "NEW ERA",

    -- Ẩn phần thừa: cụm nào chứa các từ dưới đây thì ẩn nút/nhãn đó đi
    HIDE_WORDS = {
        "discord", "youtube", "tiktok", "telegram",
        "credits", "changelog", "update log", "key system",
    },

    -- Bật cái này = in ra console toàn bộ chữ trong menu hub
    -- (dùng để biết chính xác tên nút nào cần thêm vào HIDE_WORDS)
    DUMP = false,
}

--==========================================================
-- Tiện ích
--==========================================================
local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local waitFn  = (task and task.wait)  or wait
local spawnFn = (task and task.spawn) or spawn

local function guiParent()
    if typeof(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok and cg then return cg end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function urlEncode(s)
    return (tostring(s):gsub("([^%w%-%_%.%~])", function(c)
        return string.format("%%%02X", c:byte())
    end))
end

local function httpGet(url)
    local ok, res = pcall(function() return game:HttpGet(url, true) end)
    if ok and type(res) == "string" and #res > 0 then return res end
    ok, res = pcall(function() return game:HttpGet(url) end)
    if ok and type(res) == "string" and #res > 0 then return res end
    return nil
end

local function copyText(txt)
    txt = tostring(txt)
    for _, fn in ipairs({ "setclipboard", "toclipboard", "writeclipboard" }) do
        if typeof(_G[fn]) == "function" then
            if pcall(_G[fn], txt) then return true end
        end
    end
    return false
end

local function notify(title, text, dur)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = title, Text = text, Duration = dur or 6,
        })
    end)
end

--==========================================================
-- Sinh key (giữ đúng thuật toán với trang web)
--==========================================================
local P     = 4294967291
local CH36  = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
local ALPHA = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

local function hashStr(s, seed)
    local h = seed % P
    for i = 1, #s do
        h = (h * 131 + s:byte(i)) % P
    end
    return h
end

local function b36(n, len)
    local out = ""
    for _ = 1, len do
        local d = n % 36
        out = CH36:sub(d + 1, d + 1) .. out
        n = math.floor(n / 36)
    end
    return out
end

local function normToken(t)
    return (tostring(t or ""):upper():gsub("[^A-Z0-9]", ""))
end

local function normKey(k)
    return (tostring(k or ""):upper():gsub("[^A-Z0-9]", ""))
end

local function makeKey(token)
    local t = normToken(token)
    if #t == 0 then return nil end
    return "NE-" .. b36(hashStr(t, 7919), 4) .. "-" .. b36(hashStr(t, 104729), 4)
end

-- Seed cố định theo thiết bị + tài khoản.
-- Nhờ vậy token KHÔNG đổi khi thoát ra vào lại game (nguyên nhân lỗi "key sai").
local function stableSeed()
    -- Ưu tiên UserId: Roblox giữ nguyên vĩnh viễn cho 1 tài khoản
    local ok, uid = pcall(function() return Players.LocalPlayer.UserId end)
    if ok and uid and tonumber(uid) and tonumber(uid) > 0 then
        return "ne|u" .. tostring(uid)
    end
    -- Không lấy được UserId mới tới HWID (một số executor trả HWID ngẫu nhiên,
    -- nên chỉ dùng khi thật sự cần)
    for _, fn in ipairs({ "gethwid", "get_hwid", "getdeviceid", "get_device_id" }) do
        local f = _G[fn]
        if typeof(f) == "function" then
            local o, v = pcall(f)
            if o and v and tostring(v) ~= "" then return "ne|h" .. tostring(v) end
        end
    end
    local st = rawget(_G, "state")
    if type(st) == "table" and st.token and #normToken(st.token) == 8 then
        return "ne|t" .. normToken(st.token)
    end
    return "ne|x" .. tostring((os.time and math.floor(os.time() / 86400)) or 1)
end

-- Token cố định: cùng 1 máy + 1 tài khoản => luôn ra cùng 1 token => cùng 1 key
local function newToken()
    local tk = b36(hashStr(stableSeed(), 31337), 8)
    -- đảm bảo đủ 8 ký tự và chỉ gồm A-Z0-9
    tk = normToken(tk)
    while #tk < 8 do tk = tk .. "0" end
    return tk:sub(1, 8)
end

--==========================================================
-- Lưu trạng thái
--==========================================================
local state = { token = nil, key = nil, exp = 0, hist = {} }

local function histAdd(tk)
    tk = normToken(tk)
    if #tk ~= 8 then return end
    for _, v in ipairs(state.hist) do
        if v == tk then return end
    end
    state.hist[#state.hist + 1] = tk
    while #state.hist > 12 do table.remove(state.hist, 1) end
end

local function saveState()
    if typeof(writefile) ~= "function" then return end
    pcall(writefile, CONFIG.STATE, table.concat({
        tostring(state.token or ""),
        tostring(state.exp or 0),
        tostring(state.key or ""),
        table.concat(state.hist, ","),
    }, "|"))
end

local function readState()
    if typeof(isfile) ~= "function" or typeof(readfile) ~= "function" then return end
    local ok, exists = pcall(isfile, CONFIG.STATE)
    if not ok or not exists then return end
    local ok2, data = pcall(readfile, CONFIG.STATE)
    if not ok2 or type(data) ~= "string" then return end
    local t, e, k, h = data:match("^([^|]*)|([^|]*)|([^|]*)|(.*)$")
    if not t then t, e, k = data:match("^([^|]*)|([^|]*)|([^|]*)$") end
    state.token = (t and t ~= "") and t or nil
    state.exp   = tonumber(e) or 0
    state.key   = (k and k ~= "") and k or nil
    if h and h ~= "" then
        for part in string.gmatch(h, "[^,]+") do histAdd(part) end
    end
    histAdd(state.token)
end

readState()

local function keyMatches(input)
    input = normKey(input)
    if #input == 0 then return false end
    local cur = normToken(state.token or "")
    if #cur == 8 and input == normKey(makeKey(cur)) then return true end
    for _, tk in ipairs(state.hist) do
        if input == normKey(makeKey(tk)) then return true end
    end
    return false
end

local function keyValid()
    if not state.key then return false end
    if (state.exp or 0) <= (os.time and os.time() or 0) then return false end
    return keyMatches(state.key)
end

--==========================================================
-- Lớp đổi giao diện hub
--==========================================================
local function iReplace(s, word, rep)
    local lower, w = s:lower(), word:lower()
    local out, i = {}, 1
    while true do
        local a, b = lower:find(w, i, true)
        if not a then
            out[#out + 1] = s:sub(i)
            break
        end
        out[#out + 1] = s:sub(i, a - 1)
        out[#out + 1] = rep
        i = b + 1
    end
    return table.concat(out)
end

local skinWatched = setmetatable({}, { __mode = "k" })
local dumpDone = false

local function skinOne(obj)
    if not SKIN.ENABLED or skinWatched[obj] then return end
    local okClass, isText = pcall(function()
        return obj:IsA("TextLabel") or obj:IsA("TextButton")
    end)
    if not okClass or not isText then return end
    skinWatched[obj] = true

    local function apply()
        local ok, txt = pcall(function() return obj.Text end)
        if not ok or type(txt) ~= "string" or txt == "" then return end

        local lower = txt:lower()
        for _, w in ipairs(SKIN.HIDE_WORDS) do
            if lower:find(w, 1, true) then
                pcall(function() obj.Visible = false end)
                pcall(function()
                    local p = obj.Parent
                    if p and (p:IsA("TextButton") or p:IsA("ImageButton")) then p.Visible = false end
                end)
                return
            end
        end

        local new = txt
        for _, w in ipairs(SKIN.REPLACE_WORDS) do
            new = iReplace(new, w, SKIN.BRAND_TEXT)
        end
        if new ~= txt then
            pcall(function() obj.Text = new end)
        end
    end

    pcall(apply)
    pcall(function() obj:GetPropertyChangedSignal("Text"):Connect(apply) end)
end

local function skinTree(root)
    if not SKIN.ENABLED or not root then return end
    pcall(function()
        for _, d in ipairs(root:GetDescendants()) do
            skinOne(d)
        end
        skinOne(root)
    end)
end

local function startSkin()
    if not SKIN.ENABLED then return end

    -- Bắt mọi UI tạo mới
    pcall(function()
        local realNew = Instance.new
        if typeof(realNew) ~= "function" then return end
        Instance.new = function(cls, parent)
            local inst = realNew(cls, parent)
            pcall(skinOne, inst)
            return inst
        end
    end)

    spawnFn(function()
        local t0 = (tick and tick() or 0)
        while true do
            local elapsed = (tick and tick() or 0) - t0
            if elapsed > 120 then break end
            pcall(function()
                local cs = { game:GetService("CoreGui") }
                local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
                if pg then table.insert(cs, pg) end
                for _, c in ipairs(cs) do
                    for _, child in ipairs(c:GetChildren()) do
                        if child:IsA("ScreenGui") or child:IsA("LayerCollector") then
                            skinTree(child)
                        end
                    end
                end
            end)
            waitFn(elapsed < 40 and 0.5 or 2)
        end
    end)

    if SKIN.DUMP then
        spawnFn(function()
            waitFn(6)
            if dumpDone then return end
            dumpDone = true
            local lines = {}
            pcall(function()
                for _, c in ipairs(game:GetService("CoreGui"):GetChildren()) do
                    if c:IsA("ScreenGui") then
                        for _, d in ipairs(c:GetDescendants()) do
                            if d:IsA("TextLabel") or d:IsA("TextButton") then
                                if d.Text and d.Text ~= "" then
                                    table.insert(lines, d.ClassName .. " | " .. d.Text)
                                end
                            end
                        end
                    end
                end
            end)
            for _, l in ipairs(lines) do
                print("[NE-DUMP] " .. l)
            end
            if typeof(writefile) == "function" then
                pcall(writefile, "ne_ui_dump.txt", table.concat(lines, "\n"))
            end
        end)
    end
end

--==========================================================
-- Giao diện gate
--==========================================================
local C = {
    bg      = Color3.fromRGB(8, 9, 14),
    panel   = Color3.fromRGB(19, 21, 30),
    panel2  = Color3.fromRGB(26, 28, 40),
    stroke  = Color3.fromRGB(44, 48, 64),
    cyan    = Color3.fromRGB(34, 211, 238),
    violet  = Color3.fromRGB(139, 92, 246),
    text    = Color3.fromRGB(237, 239, 247),
    dim     = Color3.fromRGB(130, 137, 156),
    ok      = Color3.fromRGB(74, 222, 128),
    err     = Color3.fromRGB(248, 113, 113),
}

local function corner(o, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 10)
    c.Parent = o
    return c
end

local function stroke(o, col, th)
    local s = Instance.new("UIStroke")
    s.Color = col or C.stroke
    s.Thickness = th or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = o
    return s
end

local gui = Instance.new("ScreenGui")
gui.Name = "NECore"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 120
gui.Parent = guiParent()

if typeof(syn) == "table" and typeof(syn.protect_gui) == "function" then
    pcall(syn.protect_gui, gui)
end

local main = Instance.new("Frame")
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.new(0.5, 0, 0.5, 0)
main.Size = UDim2.new(0, 462, 0, 338)
main.BackgroundColor3 = C.bg
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.Active = true
main.Parent = gui
corner(main, 20)
stroke(main, C.stroke, 1)

-- thanh màu dọc bên trái (điểm nhấn thiết kế mới)
local rail = Instance.new("Frame")
rail.Size = UDim2.new(0, 4, 1, 0)
rail.BackgroundColor3 = C.violet
rail.BorderSizePixel = 0
rail.ZIndex = 2
rail.Parent = main
local railG = Instance.new("UIGradient")
railG.Rotation = 90
railG.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, C.cyan),
    ColorSequenceKeypoint.new(1, C.violet),
}
railG.Parent = rail

-- header
local header = Instance.new("Frame")
header.Size = UDim2.new(1, -4, 0, 86)
header.Position = UDim2.new(0, 4, 0, 0)
header.BackgroundColor3 = Color3.fromRGB(13, 15, 23)
header.BorderSizePixel = 0
header.ZIndex = 2
header.Parent = main

local hgrad = Instance.new("UIGradient")
hgrad.Rotation = 20
hgrad.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(16, 26, 52)),
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(44, 24, 82)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(11, 12, 20)),
}
hgrad.Parent = header

local logo = Instance.new("Frame")
logo.Size = UDim2.new(0, 42, 0, 42)
logo.Position = UDim2.new(0, 20, 0, 22)
logo.BackgroundColor3 = C.violet
logo.BorderSizePixel = 0
logo.ZIndex = 4
logo.Parent = header
corner(logo, 12)
local logoG = Instance.new("UIGradient")
logoG.Rotation = 45
logoG.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, C.cyan),
    ColorSequenceKeypoint.new(1, C.violet),
}
logoG.Parent = logo

local logoTxt = Instance.new("TextLabel")
logoTxt.Size = UDim2.new(1, 0, 1, 0)
logoTxt.BackgroundTransparency = 1
logoTxt.Text = "NE"
logoTxt.Font = Enum.Font.GothamBlack
logoTxt.TextSize = 16
logoTxt.TextColor3 = Color3.fromRGB(255, 255, 255)
logoTxt.ZIndex = 5
logoTxt.Parent = logo

local title = Instance.new("TextLabel")
title.Position = UDim2.new(0, 74, 0, 22)
title.Size = UDim2.new(0, 220, 0, 22)
title.BackgroundTransparency = 1
title.Text = "N E W   E R A"
title.Font = Enum.Font.GothamBlack
title.TextSize = 16
title.TextColor3 = C.text
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 4
title.Parent = header

local subtitle = Instance.new("TextLabel")
subtitle.Position = UDim2.new(0, 74, 0, 44)
subtitle.Size = UDim2.new(0, 240, 0, 16)
subtitle.BackgroundTransparency = 1
subtitle.Text = "access gate  •  " .. CONFIG.VERSION
subtitle.Font = Enum.Font.GothamMedium
subtitle.TextSize = 11
subtitle.TextColor3 = C.dim
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.ZIndex = 4
subtitle.Parent = header

local close = Instance.new("TextButton")
close.Size = UDim2.new(0, 26, 0, 26)
close.Position = UDim2.new(1, -38, 0, 14)
close.BackgroundColor3 = Color3.fromRGB(28, 30, 42)
close.BackgroundTransparency = 0.3
close.BorderSizePixel = 0
close.Text = "✕"
close.Font = Enum.Font.GothamBold
close.TextSize = 12
close.TextColor3 = C.dim
close.AutoButtonColor = false
close.ZIndex = 5
close.Parent = header
corner(close, 8)

-- 3 chip bước
local steps = { "1  LẤY LINK", "2  XÁC MINH", "3  DÁN KEY" }
for i = 1, 3 do
    local chip = Instance.new("TextLabel")
    chip.Position = UDim2.new(0, 20 + (i - 1) * 146, 0, 98)
    chip.Size = UDim2.new(0, 138, 0, 24)
    chip.BackgroundColor3 = C.panel
    chip.BorderSizePixel = 0
    chip.Text = steps[i]
    chip.Font = Enum.Font.GothamBold
    chip.TextSize = 10
    chip.TextColor3 = i == 1 and C.cyan or C.dim
    chip.ZIndex = 3
    chip.Parent = main
    corner(chip, 8)
    stroke(chip, C.stroke, 1)
end

-- body
local body = Instance.new("Frame")
body.Position = UDim2.new(0, 20, 0, 132)
body.Size = UDim2.new(1, -40, 1, -150)
body.BackgroundTransparency = 1
body.ZIndex = 3
body.Parent = main

local getBtn = Instance.new("TextButton")
getBtn.Size = UDim2.new(1, 0, 0, 44)
getBtn.BackgroundColor3 = C.violet
getBtn.BorderSizePixel = 0
getBtn.Font = Enum.Font.GothamBold
getBtn.TextSize = 14
getBtn.Text = "🔑   NHẬN LINK LẤY KEY"
getBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
getBtn.AutoButtonColor = false
getBtn.ZIndex = 3
getBtn.Parent = body
corner(getBtn, 12)

local gg = Instance.new("UIGradient")
gg.Rotation = 8
gg.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, C.cyan),
    ColorSequenceKeypoint.new(0.6, C.violet),
    ColorSequenceKeypoint.new(1, C.violet),
}
gg.Parent = getBtn

local linkBox = Instance.new("TextBox")
linkBox.Position = UDim2.new(0, 0, 0, 54)
linkBox.Size = UDim2.new(1, 0, 0, 34)
linkBox.BackgroundColor3 = C.panel
linkBox.BorderSizePixel = 0
linkBox.Font = Enum.Font.Code
linkBox.TextSize = 11
linkBox.TextColor3 = C.text
linkBox.PlaceholderText = "link lấy key hiện ở đây..."
linkBox.PlaceholderColor3 = C.dim
linkBox.Text = ""
linkBox.ClearTextOnFocus = false
linkBox.TextEditable = false
linkBox.TextXAlignment = Enum.TextXAlignment.Left
linkBox.ZIndex = 3
linkBox.Parent = body
corner(linkBox, 9)
stroke(linkBox, C.stroke, 1)

local keyLbl = Instance.new("TextLabel")
keyLbl.Position = UDim2.new(0, 2, 0, 100)
keyLbl.Size = UDim2.new(1, 0, 0, 14)
keyLbl.BackgroundTransparency = 1
keyLbl.Text = "KEY"
keyLbl.Font = Enum.Font.GothamBold
keyLbl.TextSize = 10
keyLbl.TextColor3 = C.dim
keyLbl.TextXAlignment = Enum.TextXAlignment.Left
keyLbl.ZIndex = 3
keyLbl.Parent = body

local keyBox = Instance.new("TextBox")
keyBox.Position = UDim2.new(0, 0, 0, 117)
keyBox.Size = UDim2.new(0, 286, 0, 38)
keyBox.BackgroundColor3 = C.panel2
keyBox.BorderSizePixel = 0
keyBox.Font = Enum.Font.Code
keyBox.TextSize = 13
keyBox.TextColor3 = C.text
keyBox.PlaceholderText = "NE-XXXX-XXXX"
keyBox.PlaceholderColor3 = C.dim
keyBox.Text = state.key or ""
keyBox.ClearTextOnFocus = false
keyBox.TextXAlignment = Enum.TextXAlignment.Left
keyBox.ZIndex = 3
keyBox.Parent = body
corner(keyBox, 9)
local keyStroke = stroke(keyBox, C.stroke, 1)

local enterBtn = Instance.new("TextButton")
enterBtn.Position = UDim2.new(1, -118, 0, 117)
enterBtn.Size = UDim2.new(0, 118, 0, 38)
enterBtn.BackgroundColor3 = C.panel2
enterBtn.BorderSizePixel = 0
enterBtn.Font = Enum.Font.GothamBold
enterBtn.TextSize = 12
enterBtn.Text = "▶  VÀO"
enterBtn.TextColor3 = C.text
enterBtn.AutoButtonColor = false
enterBtn.ZIndex = 3
enterBtn.Parent = body
corner(enterBtn, 9)
stroke(enterBtn, C.stroke, 1)

local status = Instance.new("TextLabel")
status.Position = UDim2.new(0, 0, 0, 162)
status.Size = UDim2.new(1, 0, 0, 14)
status.BackgroundTransparency = 1
status.Font = Enum.Font.GothamMedium
status.TextSize = 10.5
status.TextColor3 = C.dim
status.Text = "Bấm nút phía trên để nhận link lấy key."
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextWrapped = true
status.ZIndex = 3
status.Parent = body

local function setStatus(txt, col)
    status.Text = tostring(txt)
    status.TextColor3 = col or C.dim
end

-- cảnh báo nếu chưa điền link GitHub
if CONFIG.HUB_URL:find("TEN_GITHUB", 1, true) or CONFIG.WEB:find("TEN_GITHUB", 1, true) then
    setStatus("Chưa điền link: sửa HUB_URL và WEB ở đầu file.", C.err)
end

--==========================================================
-- Kéo thả
--==========================================================
do
    local dragging, startPos, dragStart
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging  = true
            dragStart = input.Position
            startPos  = main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            main.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y
            )
        end
    end)
end

--==========================================================
-- Nạp hub (có đổi giao diện)
--==========================================================
local loading = false

local function loadHub()
    if loading then return end
    loading = true

    setStatus("Đang tải...", C.ok)
    local src = httpGet(CONFIG.HUB_URL)
    if not src or #src < 200 then
        loading = false
        setStatus("Không tải được hub — kiểm tra mạng hoặc link HUB_URL.", C.err)
        return
    end

    local loader = loadstring or (getgenv and getgenv().loadstring) or load
    if typeof(loader) ~= "function" then
        loading = false
        setStatus("Executor này không hỗ trợ loadstring.", C.err)
        return
    end

    local fn, err = loader(src)
    if not fn then
        loading = false
        setStatus("Lỗi nạp: " .. tostring(err):sub(1, 50), C.err)
        return
    end

    gui:Destroy()
    startSkin()          -- đổi giao diện trước khi hub dựng UI
    local ok, runErr = pcall(fn)
    if not ok then
        print("[NE] " .. tostring(runErr))
    end
end

--==========================================================
-- Nút
--==========================================================
-- Token luôn là token cố định của thiết bị: vào lại game KHÔNG đổi => key cũ vẫn đúng
local function ensureToken()
    histAdd(state.token)
    local tk = newToken()
    state.token = tk
    histAdd(tk)
    saveState()          -- lưu ngay, không đợi nhập key thành công
    return tk
end

local function buildLink()
    local target = CONFIG.WEB .. "?t=" .. ensureToken()
    return CONFIG.GATEWAY
        .. "?apikey=" .. urlEncode(CONFIG.API_KEY)
        .. "&url=" .. urlEncode(target)
end

getBtn.MouseButton1Click:Connect(function()
    local link = buildLink()
    linkBox.Text = link
    if copyText(link) then
        setStatus("Đã copy link — mở trình duyệt, dán, xác minh rồi lấy key.", C.ok)
        notify(CONFIG.BRAND, "Đã copy link lấy key.", 6)
    else
        setStatus("Bôi đen link ở trên rồi copy, mở bằng trình duyệt.", C.ok)
    end
end)

local function tryEnter()
    local input = normKey(keyBox.Text)
    if #input == 0 then
        setStatus("Chưa nhập key.", C.err)
        keyStroke.Color = C.err
        return
    end

    ensureToken()

    if not keyMatches(input) then
        setStatus("Key không đúng. Bấm lấy link, làm xác minh rồi copy đúng key NE-XXXX-XXXX.", C.err)
        keyStroke.Color = C.err
        return
    end

    state.key = (keyBox.Text or ""):gsub("%s+", "")
    state.exp = (os.time and os.time() or 0) + CONFIG.TTL
    saveState()

    keyStroke.Color = C.ok
    setStatus("Key hợp lệ — đang vào...", C.ok)
    waitFn(0.3)
    loadHub()
end

enterBtn.MouseButton1Click:Connect(tryEnter)
keyBox.FocusLost:Connect(function(enter) if enter then tryEnter() end end)
keyBox:GetPropertyChangedSignal("Text"):Connect(function() keyStroke.Color = C.stroke end)
close.MouseButton1Click:Connect(function() gui:Destroy() end)

--==========================================================
-- Mở
--==========================================================
main.BackgroundTransparency = 0.2
TweenService:Create(main, TweenInfo.new(0.28, Enum.EasingStyle.Quint), {
    BackgroundTransparency = 0,
}):Play()

-- hiện sẵn link cố định (cùng 1 link mỗi lần vào, không đổi sau khi thoát game)
pcall(function() linkBox.Text = buildLink() end)

if keyValid() then
    setStatus("Key còn hiệu lực — đang vào...", C.ok)
    spawnFn(function() waitFn(0.6); loadHub() end)
else
    setStatus("Link + key của bạn cố định theo máy: thoát ra vào lại cứ dán key cũ là vào được.", C.dim)
end
