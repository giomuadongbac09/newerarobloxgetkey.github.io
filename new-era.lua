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
    WEB     = "https://giomuadongbac09.github.io/newerarobloxgetkey.github.io/getkey2.html",

    -- 2b) link DỰ PHÒNG để tải hub — mạng VN hay chặn raw.githubusercontent.com
    --     Script tự thử lần lượt: HUB_URL -> các link dưới đây
    HUB_MIRRORS = {
        "https://cdn.jsdelivr.net/gh/giomuadongbac09/newerarobloxgetkey.github.io@main/hub.lua",
        "https://raw.githack.com/giomuadongbac09/newerarobloxgetkey.github.io/main/hub.lua",
        "https://gh-proxy.com/https://raw.githubusercontent.com/giomuadongbac09/newerarobloxgetkey.github.io/main/hub.lua",
    },

    -- 3) địa chỉ SERVER KEY (Worker) — dán vào đây, KHÔNG có dấu / ở cuối
    KEY_API   = "https://newerakeys.tientai10909.workers.dev",

    -- ==== giữ nguyên ====
    GATEWAY   = "https://gtraffic.io/st",
    API_KEY   = "05175ba054c742938445c0d7e9f2a2bb",
    TTL       = 86400,            -- dùng khi server không trả về hạn (mặc định 24h)
    STATE     = "ne_state.txt",
    BRAND     = "NEW ERA",
    VERSION   = "v2.1",
}

--==========================================================
-- Đổi giao diện hub sau khi nạp (xoá dấu vết bản gốc)
--==========================================================
local SKIN = {
    ENABLED = true,

    -- ===== BẢNG MÀU: nền sáng, chữ đậm =====
    THEME = {
        bg        = Color3.fromRGB(255, 255, 255),   -- nền cửa sổ
        panel     = Color3.fromRGB(246, 247, 250),   -- sidebar
        card      = Color3.fromRGB(250, 251, 253),   -- từng dòng
        stroke    = Color3.fromRGB(226, 229, 236),   -- viền mảnh
        text      = Color3.fromRGB(17, 24, 39),      -- chữ chính
        dim       = Color3.fromRGB(108, 115, 130),   -- chữ phụ
        accent    = Color3.fromRGB(255, 200, 61),    -- vàng nhấn
        tabActive = Color3.fromRGB(255, 246, 222),   -- nền tab đang chọn
        iconDark  = Color3.fromRGB(46, 52, 64),      -- icon sáng -> icon đậm
    },
    CORNER = 8,

    -- ===== BỐ CỤC: thanh chức năng bên trái =====
    SIDEBAR = true,
    LAYOUT = {
        W       = 158,   -- độ rộng sidebar
        TAB_H   = 34,    -- chiều cao 1 mục
        TAB_GAP = 6,
        GAP     = 10,    -- khoảng cách sidebar <-> nội dung
    },

    -- ===== ẢNH VUÔNG KHI MỞ MENU =====
    -- Roblox chỉ nhận ID ảnh (rbxassetid), không nhận link http.
    -- Up ảnh lên Roblox -> Decals -> dán ID vào đây (0 = giữ ảnh gốc của hub)
    ICON_ID  = 0,
    ICON_URL = "",
    ICON_MIN = 24,
    ICON_MAX = 140,

    -- Thay chữ thương hiệu
    REPLACE_WORDS = {
        "vinh yeager", "vinhyeager", "vinh", "yeager", "yeager hub",
        "vy hub", "vyhub", "vinh hub",
    },
    BRAND_TEXT = "NEW ERA",

    -- Ẩn hẳn khỏi menu
    HIDE_WORDS = {
        "vinh", "yeager", "vy hub", "vyhub",
        "discord", "youtube", "tiktok", "telegram",
        "credit", "changelog", "update log", "key system",
        "special thanks", "thanks to", "donate", "buy me",
    },
    HIDE_ROWS = {},

    -- Bật = ghi danh sách UI ra ne_ui_tree.txt (để chỉnh layout chính xác)
    DUMP = false,

    -- Bật = in log ra console executor (dùng khi cần soi lỗi bố cục)
    DEBUG = false,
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

-- Key KHÔNG còn được tính ở máy nữa — key do server sinh và giữ.
-- Máy chỉ giữ mã phiên (token) để server biết key thuộc tài khoản nào.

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

--==========================================================
-- Kiểm tra key với SERVER (không tính key ở máy nữa)
--==========================================================
local REASON_TEXT = {
    not_found    = "Key không có trên hệ thống — kiểm tra lại từng ký tự.",
    revoked      = "Key này đã bị thu hồi. Vào trang lấy key mới.",
    expired      = "Key đã hết hạn 24 giờ. Vào trang lấy key mới.",
    other_device = "Key này thuộc tài khoản khác. Lấy key cho đúng tài khoản của bạn.",
    bad_key      = "Key sai định dạng (đúng dạng NE-XXXX-XXXX).",
    bad_token    = "Mã phiên không hợp lệ — mở lại script.",
    rate_limit   = "Bạn thử quá nhiều lần. Đợi vài phút rồi thử lại.",
    server_error = "Server key đang lỗi. Thử lại sau ít phút.",
}

-- true = hợp lệ (kèm hạn), false = bị từ chối (kèm lý do), nil = không gọi được server
local function serverVerify(key, tk)
    if CONFIG.KEY_API == nil or CONFIG.KEY_API == "" then return nil, "no_api" end
    tk = normToken(tk or state.token or "")
    if #tk ~= 8 then return nil, "bad_token" end
    local url = CONFIG.KEY_API .. "/api/verify?t=" .. urlEncode(tk)
        .. "&k=" .. urlEncode(normKey(key))
    local raw = httpGet(url)
    if not raw then return nil, "offline" end
    if raw:find('"ok":true', 1, true) then
        return true, tonumber(raw:match('"exp"%s*:%s*(%d+)')) or 0
    end
    local reason = raw:match('"reason"%s*:%s*"([%w_]+)"') or "server_error"
    return false, reason
end

local function keyValidCache()
    if not state.key then return false end
    return (state.exp or 0) > (os.time and os.time() or 0)
end

local function clearKey()
    state.key = nil
    state.exp = 0
    saveState()
    if keyBox then keyBox.Text = "" end
end

--==========================================================
-- Lớp đổi giao diện hub (v3: sidebar trái + nền sáng, dễ đọc)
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

local T = SKIN.THEME
local L = SKIN.LAYOUT
local iconSrc
local collectTabs

local skinned    = setmetatable({}, { __mode = "k" })
local hiddenObjs = setmetatable({}, { __mode = "k" })
local labelWatch = setmetatable({}, { __mode = "k" })
local iconDone   = setmetatable({}, { __mode = "k" })
local colorWatch = setmetatable({}, { __mode = "k" })
local remapping  = setmetatable({}, { __mode = "k" })
local layoutDone = setmetatable({}, { __mode = "k" })
local shiftInfo  = setmetatable({}, { __mode = "k" })
local ourObjs    = setmetatable({}, { __mode = "k" })
local keeper     = setmetatable({}, { __mode = "k" })   -- vật của hub, ta chỉ "mượn" chỗ
local shiftList  = setmetatable({}, { __mode = "k" })
local refreshMap = setmetatable({}, { __mode = "k" })
local dumpDone   = false
local suppressHook = false

local function lum(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end
local function chro(c) return math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B) end

local function isA(obj, cls)
    local ok, r = pcall(function() return obj:IsA(cls) end)
    if ok and r then return true end
    return false
end

local function isOurs(obj)
    if keeper[obj] then return false end
    local o, i = obj, 0
    while o and i < 10 do
        if ourObjs[o] then return true end
        local ok, n = pcall(function() return o.Name end)
        if ok and (n == "NEPane" or n == "NEtabs") then return true end
        o = o.Parent
        i = i + 1
    end
    return false
end

--== bảng màu: nền tối -> sáng, chữ sáng -> đậm ==
local function mapBg(c)
    local l, s = lum(c), chro(c)
    if s > 0.16 and l > 0.25 and l < 0.85 then return c end        -- giữ màu nhấn (vàng/đỏ/xanh)
    if l < 0.18 then return T.bg end                                -- nền tối -> trắng
    if l < 0.45 then return T.panel end                             -- nền xám đậm -> xám nhạt
    if l < 0.75 then return T.card end
    if l > 0.96 then return T.bg end
    return T.panel
end

local function mapText(c)
    local l, s = lum(c), chro(c)
    if s > 0.18 and l > 0.20 then return c end                       -- chữ màu (đang chọn) giữ nguyên
    if l >= 0.52 then return T.text end
    if l >= 0.28 then return T.dim end
    return T.text
end

local function mapTint(c)
    local l = lum(c)
    if l > 0.75 then return T.iconDark end
    return c
end

local function themeGradient(g)
    local ok, cs = pcall(function() return g.Color end)
    if not ok or not cs then return end
    local kps = cs.Keypoints
    local nk = {}
    for i, k in ipairs(kps) do
        nk[i] = ColorSequenceKeypoint.new(k.Time, mapBg(k.Color))
    end
    if #nk >= 2 then pcall(function() g.Color = ColorSequence.new(nk) end) end
    pcall(function() g.Transparency = NumberSequence.new(0) end)
end

local function insideScroll(obj, depth)
    local p, i = obj.Parent, 0
    while p and i < (depth or 4) do
        if isA(p, "ScrollingFrame") then return true end
        p = p.Parent
        i = i + 1
    end
    return false
end

local function addCorner(obj, radius)
    local ok, c = pcall(function() return obj:FindFirstChildOfClass("UICorner") end)
    if ok and c then
        pcall(function()
            if radius and radius > 0 then c.CornerRadius = UDim.new(0, radius) end
        end)
        return c
    end
    local cc = Instance.new("UICorner")
    cc.CornerRadius = UDim.new(0, radius or 8)
    cc.Parent = obj
    if not ourObjs[obj] then ourObjs[cc] = true end
    return cc
end

local function addStroke(obj, col, th)
    local ok, s = pcall(function() return obj:FindFirstChild("NEStroke") end)
    if ok and s then
        pcall(function() s.Color = col or T.stroke; s.Thickness = th or 1 end)
        return s
    end
    local st = Instance.new("UIStroke")
    st.Name = "NEStroke"
    st.Color = col or T.stroke
    st.Thickness = th or 1
    st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    st.Parent = obj
    ourObjs[st] = true
    return st
end

local function textOf(obj)
    local ok, t = pcall(function() return obj.Text end)
    if ok and type(t) == "string" then return t end
    return ""
end

-- lấy chữ của một đối tượng, kể cả khi chữ nằm trong TextLabel con
local function labelOf(obj)
    local t = textOf(obj)
    t = t:gsub("^%s+", ""):gsub("%s+$", "")
    if t ~= "" then return t end
    local ok, kids = pcall(function() return obj:GetChildren() end)
    if ok then
        for _, c in ipairs(kids) do
            if isA(c, "TextLabel") or isA(c, "TextButton") then
                local ok2, v = pcall(function() return c.Text end)
                if ok2 and type(v) == "string" then
                    local s = v:gsub("^%s+", ""):gsub("%s+$", "")
                    if s ~= "" then return s end
                end
            end
        end
    end
    return ""
end

local function absSize(obj)
    local ok, s = pcall(function() return obj.AbsoluteSize end)
    if ok and s then return s.X, s.Y end
    return 0, 0
end

local function absPos(obj)
    local ok, s = pcall(function() return obj.AbsolutePosition end)
    if ok and s then return s.X, s.Y end
    return 0, 0
end

local function isShown(o)
    local p, i = o, 0
    while p and i < 10 do
        local ok, v = pcall(function() return p.Visible end)
        if ok and v == false then return false end
        p = p.Parent
        i = i + 1
    end
    return true
end

local function collectGuis()
    local roots = {}
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok and cg then table.insert(roots, cg) end
    local plr = Players.LocalPlayer
    if plr then
        local ok2, pg = pcall(function() return plr:FindFirstChild("PlayerGui") end)
        if ok2 and pg then table.insert(roots, pg) end
    end
    return roots
end

--== DÒ MENU: tìm một HÀNG nút có chữ (thanh tab) trong toàn bộ GUI ==
local function scanTabRow()
    local bestList, bestParent, bestScore = nil, nil, 0

    -- items: {o=, label=, x=, y=, w=, h=, cls=}
    local function consider(items)
        -- gom theo parent
        local byParent = {}
        for _, it in ipairs(items) do
            local p = it.o.Parent
            if p then
                byParent[p] = byParent[p] or {}
                table.insert(byParent[p], it)
            end
        end

        for p, list in pairs(byParent) do
            if #list >= 3 then
                -- gom theo dòng ngang bên trong parent
                table.sort(list, function(a, b)
                    if math.abs(a.y - b.y) > 12 then return a.y < b.y end
                    return a.x < b.x
                end)
                local rows = {}
                for _, it in ipairs(list) do
                    local hit = false
                    for _, r in ipairs(rows) do
                        if math.abs(it.y - r.y) <= 16 then
                            table.insert(r.list, it)
                            r.y = (r.y * (#r.list - 1) + it.y) / #r.list
                            hit = true
                            break
                        end
                    end
                    if not hit then table.insert(rows, { y = it.y, list = { it } }) end
                end

                for _, r in ipairs(rows) do
                    if #r.list >= 3 then
                        local sw, sh = 0, 0
                        for _, it in ipairs(r.list) do sw = sw + it.w; sh = sh + it.h end
                        sw, sh = sw / #r.list, sh / #r.list

                        local same, labels, btnCount = true, {}, 0
                        for _, it in ipairs(r.list) do
                            if math.abs(it.w - sw) > sw * 0.30 or math.abs(it.h - sh) > sh * 0.30 then
                                same = false
                                break
                            end
                            if it.cls ~= "Frame" then btnCount = btnCount + 1 end
                            labels[it.label] = true
                        end
                        -- mỗi mục phải là một chữ khác nhau (tránh nhặt nhầm 1 hàng toggle giống nhau)
                        local uniq = 0
                        for _ in pairs(labels) do uniq = uniq + 1 end

                        if same and uniq >= math.max(3, math.floor(#r.list * 0.7)) then
                            -- nút thật được ưu tiên hơn Frame
                            local score = #r.list * 10 + btnCount
                            if score > bestScore then
                                bestScore = score
                                bestList = r.list
                                bestParent = p
                            end
                        end
                    end
                end
            end
        end
    end

    for _, root in ipairs(collectGuis()) do
        local ok, kids = pcall(function() return root:GetChildren() end)
        if ok then
            for _, sg in ipairs(kids) do
                if isA(sg, "ScreenGui") and not isOurs(sg) then
                    local okd, desc = pcall(function() return sg:GetDescendants() end)
                    if okd then
                        local items = {}
                        for _, d in ipairs(desc) do
                            if not isOurs(d) then
                                local cls = nil
                                pcall(function() cls = d.ClassName end)
                                if cls == "TextButton" or cls == "ImageButton" or cls == "Frame" then
                                    local lab = labelOf(d)
                                    if #lab >= 1 and #lab <= 42 then
                                        local w, h = absSize(d)
                                        if w >= 30 and w <= 420 and h >= 14 and h <= 78 then
                                            local x, y = absPos(d)
                                            if x > -60 and y > -60 and isShown(d) then
                                                table.insert(items, {
                                                    o = d, label = lab, x = x, y = y,
                                                    w = w, h = h, cls = cls,
                                                })
                                            end
                                        end
                                    end
                                end
                            end
                        end
                        if #items >= 3 then
                            local okc, err = pcall(consider, items)
                            if not okc and SKIN.DEBUG then print("[NE] scan: " .. tostring(err)) end
                        end
                    end
                end
            end
        end
    end

    if not bestList then return nil end
    local tabs = {}
    for _, it in ipairs(bestList) do table.insert(tabs, it.o) end
    table.sort(tabs, function(a, b)
        local ax, ay = absPos(a)
        local bx, by = absPos(b)
        if math.abs(ay - by) > 12 then return ay < by end
        return ax < bx
    end)
    return tabs, bestParent
end

local knownMain, knownTabs, knownTabsParent
local warnMiss = false

-- vật còn nằm trong cây GUI thật không (hub có thể đã dựng lại cửa sổ mới)
local function attached(o)
    local roots = collectGuis()
    local p, i = o, 0
    while p and i < 30 do
        for _, r in ipairs(roots) do
            if p == r then return true end
        end
        p = p.Parent
        i = i + 1
    end
    return false
end

--== cửa sổ chính = tổ tiên lớn nhất chứa thanh tab ==
local function findWindow()
    -- đã dựng xong rồi thì dùng lại, khỏi quét lại toàn bộ GUI
    if knownMain and layoutDone[knownMain] then
        local ok, par = pcall(function() return knownMain.Parent end)
        local alive = ok and par and isShown(knownMain) and knownTabs and knownTabs[1]
        if alive then
            local ok2, p2 = pcall(function() return knownTabs[1].Parent end)
            alive = ok2 and p2 ~= nil and attached(knownMain)
        end
        if alive then
            return knownMain, knownTabs, knownTabsParent
        end
        knownMain, knownTabs, knownTabsParent = nil, nil, nil
    end

    local tabs, tp = scanTabRow()
    if not tabs or #tabs < 3 or not tp then
        if not warnMiss then
            warnMiss = true
            print("[NE] chua tim thay thanh tab - menu giu nguyen bo cuc goc")
        end
        return nil
    end
    local main, bestArea = nil, 0
    local o, guard = tp, 0
    while o and guard < 10 do
        if isA(o, "GuiObject") then
            local w, h = absSize(o)
            local area = w * h
            if h > 70 and area > bestArea then
                main, bestArea = o, area
            end
        end
        local par = o.Parent
        if not par then break end
        if isA(par, "ScreenGui") or isA(par, "CoreGui") then break end
        o = par
        guard = guard + 1
    end
    if not main then main = tp end

    knownMain, knownTabs, knownTabsParent = main, tabs, tp
    if SKIN.DEBUG then
        print(string.format("[NE] window=%s  tabs=%d  parent=%s",
            tostring(main and main.Name), #tabs, tostring(tp and tp.Name)))
        local names = {}
        for i, b in ipairs(tabs) do names[i] = labelOf(b) end
        print("[NE] tab list: " .. table.concat(names, " | "))
    end
    return main, tabs, tp
end

--== style 1 mục trong sidebar ==
local function styleTab(btn, active)
    if not btn then return end
    pcall(function()
        remapping[btn] = true
        btn.BackgroundTransparency = active and 0 or 1
        btn.BackgroundColor3 = active and T.tabActive or T.panel
        btn.TextColor3 = active and T.text or T.dim
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.TextScaled = false
        btn.TextWrapped = false
        btn.AutoButtonColor = false
        btn.BorderSizePixel = 0
        btn.ZIndex = 12
    end)
    pcall(function()
        local lbl = btn:FindFirstChildOfClass("TextLabel")
        if lbl then
            remapping[lbl] = true
            lbl.TextColor3 = active and T.text or T.dim
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.TextScaled = false
            lbl.ZIndex = 12
            remapping[lbl] = nil
        end
    end)
    addCorner(btn, 6)
    pcall(function()
        local pad = btn:FindFirstChild("NEPad")
        if not pad then
            pad = Instance.new("UIPadding")
            pad.Name = "NEPad"
            pad.PaddingLeft = UDim.new(0, 12)
            pad.Parent = btn
            ourObjs[pad] = true
        end
    end)
    pcall(function()
        local bar = btn:FindFirstChild("NEbar")
        if not bar then
            bar = Instance.new("Frame")
            bar.Name = "NEbar"
            bar.Size = UDim2.new(0, 3, 0, 16)
            bar.Position = UDim2.new(0, 0, 0.5, -8)
            bar.BackgroundColor3 = T.accent
            bar.BorderSizePixel = 0
            bar.ZIndex = 13
            bar.Parent = btn
            ourObjs[bar] = true
            addCorner(bar, 2)
        end
        bar.Visible = active and true or false
    end)
end

--== dựng sidebar trái + dời nội dung sang phải ==
local function buildLayoutInner(main, tabs, tabsParent)
    if not main or not tabs or #tabs < 3 then return end
    if layoutDone[main] then return end

    local mainW, mainH = absSize(main)
    local tw, th = absSize(tabs[1])

    local W = L.W
    if mainW > 0 then
        W = math.floor(math.min(W, math.max(104, mainW * 0.34)))
    end

    pcall(function()
        main.BackgroundColor3 = T.bg
        main.BorderSizePixel = 0
    end)
    addCorner(main, 10)
    addStroke(main, T.stroke, 1)

    -- dọn trang trí của thanh tab gốc
    if tabsParent and tabsParent ~= main then
        pcall(function()
            for _, c in ipairs(tabsParent:GetChildren()) do
                local isTab = false
                for _, b in ipairs(tabs) do
                    if b == c then isTab = true break end
                end
                if not isTab and not isOurs(c) then
                    local w2, h2 = absSize(c)
                    if h2 > 0 and h2 <= (th + 24) then
                        pcall(function() c.Visible = false end)
                    end
                end
            end
            tabsParent.BackgroundTransparency = 1
            pcall(function() tabsParent.ClipsDescendants = false end)
        end)
    end

    -- ẩn tiêu đề cũ nằm trong vùng sidebar
    pcall(function()
        local mainX, mainY = absPos(main)
        local tabSet = {}
        for _, b in ipairs(tabs) do tabSet[b] = true end
        local function dig(node, depth)
            if depth > 3 then return end
            local ok, kids = pcall(function() return node:GetChildren() end)
            if not ok then return end
            for _, c in ipairs(kids) do
                if tabSet[c] or isOurs(c) or isA(c, "ScrollingFrame") then
                    -- bỏ qua thanh tab và ruột danh sách
                elseif isA(c, "TextLabel") then
                    local cx, cy = absPos(c)
                    local w2, h2 = absSize(c)
                    if (cy - mainY) < (th + 46) and h2 > 0 and h2 < 46 then
                        if (cx - mainX) < W + 40 and (cx + w2 - mainX) < W + 160 then
                            pcall(function() c.Visible = false end)
                        end
                    end
                elseif isA(c, "TextButton") or isA(c, "ImageButton") or isA(c, "Frame") then
                    dig(c, depth + 1)
                end
            end
        end
        dig(main, 0)
    end)

    local side = Instance.new("Frame")
    side.Name = "NEPane"
    ourObjs[side] = true
    side.BackgroundColor3 = T.panel
    side.BorderSizePixel = 0
    side.Position = UDim2.new(0, 0, 0, 0)
    side.Size = UDim2.new(0, W, 1, 0)
    side.ZIndex = 10
    side.ClipsDescendants = true
    side.Parent = main
    addCorner(side, 10)
    addStroke(side, T.stroke, 1)

    -- brand
    local src = iconSrc()
    local headTop = 12
    if src then
        local ic = Instance.new("ImageLabel")
        ic.Name = "NEicon"
        ourObjs[ic] = true
        ic.BackgroundTransparency = 1
        ic.Image = src
        ic.ScaleType = Enum.ScaleType.Crop
        ic.Size = UDim2.new(0, 30, 0, 30)
        ic.Position = UDim2.new(0, 14, 0, 12)
        ic.ZIndex = 11
        ic.Parent = side
        addCorner(ic, 8)
    end

    local head = Instance.new("TextLabel")
    head.Name = "NEbrand"
    ourObjs[head] = true
    head.BackgroundTransparency = 1
    head.Text = SKIN.BRAND_TEXT
    head.Font = Enum.Font.GothamBold
    head.TextSize = 14
    head.TextColor3 = T.text
    head.TextXAlignment = Enum.TextXAlignment.Left
    head.Size = UDim2.new(1, -24, 0, 20)
    head.Position = src and UDim2.new(0, 52, 0, 17) or UDim2.new(0, 14, 0, headTop)
    head.ZIndex = 11
    head.Parent = side

    local line = Instance.new("Frame")
    line.Name = "NEline"
    ourObjs[line] = true
    line.BackgroundColor3 = T.stroke
    line.BorderSizePixel = 0
    line.Size = UDim2.new(1, -24, 0, 1)
    line.Position = UDim2.new(0, 12, 0, 50)
    line.ZIndex = 11
    line.Parent = side

    local holder = Instance.new("ScrollingFrame")
    holder.Name = "NEtabs"
    ourObjs[holder] = true
    holder.BackgroundTransparency = 1
    holder.BorderSizePixel = 0
    holder.Position = UDim2.new(0, 0, 0, 58)
    holder.Size = UDim2.new(1, 0, 1, -66)
    holder.ZIndex = 11
    holder.ScrollBarThickness = 3
    holder.ScrollBarImageColor3 = T.stroke
    holder.ScrollingDirection = Enum.ScrollingDirection.Y
    holder.CanvasSize = UDim2.new(0, 0, 0, 0)
    holder.AutomaticCanvasSize = Enum.AutomaticSize.Y
    holder.Parent = side

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 10)
    ourObjs[pad] = true
    pad.Parent = holder

    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, L.TAB_GAP)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
    lay.Parent = holder
    ourObjs[lay] = true

    local active = tabs[1]
    local function refresh()
        for _, b in ipairs(tabs) do styleTab(b, b == active) end
    end

    -- chiều cao mỗi mục: co lại nếu cửa sổ thấp mà nhiều tab
    local itemH = L.TAB_H
    if mainH and mainH > 140 then
        local avail = mainH - 58 - 8
        local need = #tabs * (L.TAB_H + L.TAB_GAP)
        if need > avail then
            itemH = math.max(20, math.floor(avail / #tabs) - L.TAB_GAP)
        end
    end

    -- Ưu tiên bê NGUYÊN thanh tab gốc vào sidebar: giữ y nguyên logic click của hub
    local movedHost = false
    if tabsParent and tabsParent ~= main and tabsParent ~= holder then
        movedHost = pcall(function()
            keeper[tabsParent] = true
            tabsParent.Parent = holder
            tabsParent.Position = UDim2.new(0, 0, 0, 0)
            tabsParent.Size = UDim2.new(1, 0, 1, 0)
            tabsParent.BackgroundTransparency = 1
            tabsParent.BorderSizePixel = 0
            for _, c in ipairs(tabsParent:GetChildren()) do
                if isA(c, "UIListLayout") or isA(c, "UIGridLayout") or isA(c, "UIPadding") then
                    pcall(function() c:Destroy() end)
                end
            end
            local l2 = Instance.new("UIListLayout")
            l2.Padding = UDim.new(0, L.TAB_GAP)
            l2.SortOrder = Enum.SortOrder.LayoutOrder
            l2.HorizontalAlignment = Enum.HorizontalAlignment.Center
            l2.Parent = tabsParent
            ourObjs[l2] = true
        end)
        if not movedHost then
            keeper[tabsParent] = nil
            pcall(function() tabsParent.Parent = main end)
        end
    end

    for i, btn in ipairs(tabs) do
        keeper[btn] = true
        if not movedHost then
            pcall(function() btn.Parent = holder end)
        end
        pcall(function()
            btn.LayoutOrder = i
            btn.Size = UDim2.new(1, -6, 0, itemH)
            btn.TextSize = math.min(13, math.max(11, itemH - 18))
            btn.TextTruncate = Enum.TextTruncate.AtEnd
        end)
        -- nếu là Frame bọc chữ thì chỉnh luôn TextLabel con
        pcall(function()
            local lbl = btn:FindFirstChildOfClass("TextLabel")
            if lbl then
                lbl.Size = UDim2.new(1, 0, 1, 0)
                lbl.Position = UDim2.new(0, 0, 0, 0)
                lbl.TextSize = math.min(13, math.max(11, itemH - 18))
                lbl.TextXAlignment = Enum.TextXAlignment.Left
            end
        end)
        styleTab(btn, btn == active)
        pcall(function()
            btn.MouseButton1Click:Connect(function()
                active = btn
                refresh()
                spawnFn(function()
                    for _ = 1, 4 do
                        waitFn(0.08)
                        pcall(refresh)
                    end
                end)
            end)
        end)
        pcall(function()
            btn.InputBegan:Connect(function(input)
                local t = input.UserInputType
                if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
                    active = btn
                    spawnFn(function()
                        waitFn(0.05)
                        pcall(refresh)
                    end)
                end
            end)
        end)
    end

    -- dời các khối nội dung sang phải (mọi khối lớn, không chỉ 1)
    local shifts = {}
    local baseX = W + L.GAP
    local mainX, mainY = absPos(main)
    pcall(function()
        for _, c in ipairs(main:GetChildren()) do
            if c ~= side and c ~= tabsParent and not isOurs(c) and isA(c, "GuiObject") then
                local w2, h2 = absSize(c)
                local okv, vis = pcall(function() return c.Visible end)
                if vis ~= false and h2 > 70 and w2 > 90 then
                    local cx, cy = absPos(c)
                    local relY = math.max(0, cy - mainY)
                    local okp, pos = pcall(function() return c.Position end)
                    if okp and pos then
                        shifts[#shifts + 1] = {
                            obj = c,
                            px = baseX,
                            sx = -(baseX + L.GAP),
                            py = relY,
                            sy = -(relY + L.GAP),
                        }
                    end
                end
            end
        end
        for _, s in ipairs(shifts) do
            pcall(function()
                s.obj.Position = UDim2.new(0, s.px, 0, s.py)
                s.obj.Size = UDim2.new(1, s.sx, 1, s.sy)
            end)
        end
    end)
    shiftList[main] = shifts
    refreshMap[main] = refresh

    -- kéo cửa sổ bằng sidebar
    pcall(function()
        local dragging, startPos, startInput = false, nil, nil
        side.InputBegan:Connect(function(input)
            local t = input.UserInputType
            if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
                dragging = true
                startInput = input.Position
                startPos = main.Position
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then dragging = false end
                end)
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if not dragging then return end
            local t = input.UserInputType
            if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
                local d = input.Position - startInput
                main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end)
    end)

    layoutDone[main] = true
    if SKIN.DEBUG then
        print(string.format("[NE] sidebar OK  W=%d  items=%d  shifted=%d", W, #tabs, #shifts))
    end
end

local function buildLayout(main, tabs, tabsParent)
    suppressHook = true
    local ok, err = pcall(buildLayoutInner, main, tabs, tabsParent)
    suppressHook = false
    if not ok then
        print("[NE] layout error: " .. tostring(err))
    end
end

--== ẩn mục thừa / đổi tên thương hiệu ==
local function hideNode(node)
    if not node or hiddenObjs[node] then return end
    hiddenObjs[node] = true
    pcall(function() node.Visible = false end)
    pcall(function() node.Size = UDim2.new(0, 0, 0, 0) end)
end

local function hideTarget(obj)
    local best = obj
    local node, p = obj, obj.Parent
    local guard = 0
    while p and guard < 3 do
        if isA(p, "ScrollingFrame") then break end
        local hh, kids = 0, 0
        pcall(function()
            local _, h = absSize(node)
            hh = h
            kids = #node:GetChildren()
        end)
        if hh > 90 or kids >= 4 then break end
        best = node
        node = p
        p = p.Parent
        guard = guard + 1
    end
    if isA(obj, "TextButton") or isA(obj, "ImageButton") then best = obj end
    return best
end

local function applyLabel(obj)
    if not SKIN.ENABLED then return end
    local txt = textOf(obj)
    if txt == "" then return end
    local lower = txt:lower()
    local canHide = isA(obj, "TextButton") or isA(obj, "ImageButton") or insideScroll(obj, 6)
    if canHide then
        for _, w in ipairs(SKIN.HIDE_WORDS) do
            if lower:find(w, 1, true) then hideNode(hideTarget(obj)); return end
        end
        for _, w in ipairs(SKIN.HIDE_ROWS) do
            if lower == w:lower() or lower:find(w:lower(), 1, true) then hideNode(hideTarget(obj)); return end
        end
    end
    local new = txt
    for _, w in ipairs(SKIN.REPLACE_WORDS) do
        new = iReplace(new, w, SKIN.BRAND_TEXT)
    end
    if new ~= txt then pcall(function() obj.Text = new end) end
end

--== ảnh vuông lúc mở menu -> icon riêng ==
iconSrc = function()
    local id = tonumber(SKIN.ICON_ID)
    if id and id > 0 then return "rbxassetid://" .. tostring(math.floor(id)) end
    if type(SKIN.ICON_URL) == "string" and SKIN.ICON_URL ~= "" then return SKIN.ICON_URL end
    return nil
end

local function applyIcon(obj)
    local src = iconSrc()
    if not src then return end
    if not (isA(obj, "ImageLabel") or isA(obj, "ImageButton")) then return end
    local ok, img = pcall(function() return obj.Image end)
    if not ok or type(img) ~= "string" or img == "" then return end
    if img == src then return end
    local hits = iconDone[obj] or 0
    if hits >= 6 then return end
    if insideScroll(obj, 3) then return end
    local w, h = absSize(obj)
    local m = math.max(w, h)
    if m < SKIN.ICON_MIN or m > SKIN.ICON_MAX then return end
    if math.abs(w - h) > m * 0.22 then return end
    iconDone[obj] = hits + 1
    pcall(function()
        obj.Image = src
        obj.ScaleType = Enum.ScaleType.Crop
        obj.ImageTransparency = 0
        obj.ImageColor3 = Color3.fromRGB(255, 255, 255)
    end)
end

--== đổi màu 1 đối tượng ==
local function themeOne(obj)
    if not SKIN.ENABLED or skinned[obj] or isOurs(obj) then return end
    if not isA(obj, "GuiObject") then return end
    skinned[obj] = true
    local w, h = absSize(obj)

    pcall(function()
        local tr = obj.BackgroundTransparency
        if tr ~= nil and tr < 0.98 then
            obj.BackgroundColor3 = mapBg(obj.BackgroundColor3)
            obj.BorderSizePixel = 0
        end
    end)

    if isA(obj, "TextLabel") or isA(obj, "TextButton") or isA(obj, "TextBox") then
        pcall(function()
            obj.TextColor3 = mapText(obj.TextColor3)
            obj.TextStrokeTransparency = 1
        end)
        if isA(obj, "TextBox") then
            pcall(function() obj.PlaceholderColor3 = T.dim end)
        end
    end

    if isA(obj, "ScrollingFrame") then
        pcall(function()
            obj.ScrollBarImageColor3 = T.stroke
            obj.ScrollBarThickness = 4
            obj.BorderSizePixel = 0
        end)
    end

    if isA(obj, "ImageLabel") or isA(obj, "ImageButton") then
        pcall(function() obj.ImageColor3 = mapTint(obj.ImageColor3) end)
    end

    local okg, g = pcall(function() return obj:FindFirstChildOfClass("UIGradient") end)
    if okg and g then themeGradient(g) end

    -- bo góc nhẹ cho khối lớn (không đụng icon nhỏ để tránh vỡ hình)
    if w >= 24 and h >= 18 and not insideScroll(obj, 1) then
        addCorner(obj, math.min(SKIN.CORNER, math.floor(math.min(w, h) / 2)))
    end
end

-- hub tự đổi màu sau khi dựng (hover, tab, toggle) -> map lại
local function watchColors(obj)
    if colorWatch[obj] then return end
    colorWatch[obj] = true
    pcall(function()
        obj:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
            if remapping[obj] or isOurs(obj) then return end
            remapping[obj] = true
            pcall(function()
                if obj.BackgroundTransparency < 0.98 then
                    obj.BackgroundColor3 = mapBg(obj.BackgroundColor3)
                end
            end)
            remapping[obj] = nil
        end)
    end)
    if isA(obj, "TextLabel") or isA(obj, "TextButton") or isA(obj, "TextBox") then
        pcall(function()
            obj:GetPropertyChangedSignal("TextColor3"):Connect(function()
                if remapping[obj] or isOurs(obj) then return end
                remapping[obj] = true
                pcall(function() obj.TextColor3 = mapText(obj.TextColor3) end)
                remapping[obj] = nil
            end)
        end)
    end
end

local function handleOne(obj)
    if not isA(obj, "GuiObject") or isOurs(obj) then return end
    themeOne(obj)
    watchColors(obj)
    if isA(obj, "TextLabel") or isA(obj, "TextButton") then
        applyLabel(obj)
        if not labelWatch[obj] then
            labelWatch[obj] = true
            pcall(function()
                obj:GetPropertyChangedSignal("Text"):Connect(function() applyLabel(obj) end)
            end)
        end
    end
    applyIcon(obj)
end

--== dump cây UI (để chỉnh layout chính xác) ==
local function dumpMenu()
    if dumpDone then return end
    dumpDone = true
    local lines = {}
    local function walk(o, d)
        if d > 10 then return end
        local cls = "?"
        pcall(function() cls = o.ClassName end)
        local nm = ""
        pcall(function() nm = tostring(o.Name) end)
        local w, h = absSize(o)
        local x, y = absPos(o)
        local line = string.rep("  ", d) .. cls .. "|" .. nm .. "|" .. math.floor(w) .. "x" .. math.floor(h) ..
            "|" .. math.floor(x) .. "," .. math.floor(y)
        if isA(o, "TextLabel") or isA(o, "TextButton") or isA(o, "TextBox") then
            local t = textOf(o)
            if t ~= "" then line = line .. "|T=" .. t:gsub("\n", " ") end
        end
        table.insert(lines, line)
        local ok, kids = pcall(function() return o:GetChildren() end)
        if ok then
            for _, c in ipairs(kids) do
                if isA(c, "GuiObject") then walk(c, d + 1) end
            end
        end
    end
    for _, root in ipairs(collectGuis()) do
        local ok, kids = pcall(function() return root:GetChildren() end)
        if ok then
            for _, sg in ipairs(kids) do
                if isA(sg, "ScreenGui") and not isOurs(sg) then walk(sg, 0) end
            end
        end
    end
    local body = table.concat(lines, "\n")
    print("[NE-DUMP]\n" .. body)
    local wf = rawget(_G, "writefile")
    if type(wf) == "function" then pcall(wf, "ne_ui_tree.txt", body) end
end

local function scanAll()
    for _, root in ipairs(collectGuis()) do
        local ok, kids = pcall(function() return root:GetChildren() end)
        if ok then
            for _, sg in ipairs(kids) do
                if isA(sg, "ScreenGui") and not isOurs(sg) then
                    local okd, desc = pcall(function() return sg:GetDescendants() end)
                    if okd then
                        for _, d in ipairs(desc) do handleOne(d) end
                    end
                end
            end
        end
    end
    local main, tabs, tp = findWindow()
    if main then
        pcall(buildLayout, main, tabs, tp)
        local rf = refreshMap[main]
        if rf then pcall(rf) end
        -- giữ nội dung đúng chỗ nếu hub tự reset vị trí
        local shifts = shiftList[main]
        if shifts then
            for _, s in ipairs(shifts) do
                pcall(function()
                    if s.obj.Position.X.Offset ~= s.px then
                        s.obj.Position = UDim2.new(0, s.px, 0, s.py)
                        s.obj.Size = UDim2.new(1, s.sx, 1, s.sy)
                    end
                end)
            end
        end
    end
end

local function startSkin()
    if not SKIN.ENABLED then return end

    pcall(function()
        local realNew = Instance.new
        Instance.new = function(cls, parent)
            local inst = realNew(cls, parent)
            if not suppressHook then pcall(handleOne, inst) end
            return inst
        end
    end)

    spawnFn(function()
        local t0 = (tick and tick() or os.clock())
        local tickCount = 0
        while true do
            tickCount = tickCount + 1
            local elapsed = (tick and tick() or os.clock()) - t0
            if elapsed > 300 then break end
            pcall(scanAll)
            if SKIN.DUMP and elapsed > 5 and not dumpDone then dumpMenu() end
            if elapsed < 12 then
                waitFn(0.25)
            elseif elapsed < 60 then
                waitFn(1.2)
            else
                waitFn(3)
            end
        end
    end)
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
elseif CONFIG.KEY_API == nil or CONFIG.KEY_API == "" then
    setStatus("Chưa nối server key: dán địa chỉ Worker vào KEY_API ở đầu file.", C.err)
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

    local urls = { CONFIG.HUB_URL }
    for _, u in ipairs(CONFIG.HUB_MIRRORS or {}) do urls[#urls + 1] = u end

    local src, used = nil, nil
    for i, u in ipairs(urls) do
        setStatus("Đang tải hub... (" .. i .. "/" .. #urls .. ")", C.ok)
        local s = httpGet(u)
        if s and #s > 500 then
            src, used = s, u
            break
        end
    end

    if not src then
        loading = false
        setStatus("Không tải được hub — mạng đang chặn GitHub. Thử lại sau hoặc dùng 4G/WiFi khác.", C.err)
        print("[NE] hub download failed: " .. tostring(CONFIG.HUB_URL))
        return
    end
    if SKIN.DEBUG then print("[NE] hub loaded from " .. tostring(used)) end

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

    local tk = ensureToken()

    if CONFIG.KEY_API == nil or CONFIG.KEY_API == "" then
        setStatus("Chưa cấu hình server key: điền KEY_API ở đầu file.", C.err)
        keyStroke.Color = C.err
        return
    end

    setStatus("Đang kiểm tra key với server...", C.dim)

    local okv, detail = serverVerify(input, tk)

    if okv == nil then
        -- không gọi được server: chỉ cho vào khi máy còn bản lưu chưa hết hạn
        if keyValidCache() and normKey(state.key) == input then
            keyStroke.Color = C.ok
            setStatus("Server không phản hồi — dùng bản lưu còn hạn.", C.ok)
            waitFn(0.3)
            loadHub()
        else
            keyStroke.Color = C.err
            setStatus("Không kết nối được server key. Kiểm tra mạng rồi thử lại.", C.err)
        end
        return
    end

    if okv == false then
        keyStroke.Color = C.err
        setStatus(REASON_TEXT[detail] or "Key không hợp lệ.", C.err)
        if detail == "expired" or detail == "revoked" or detail == "not_found"
            or detail == "other_device" then
            clearKey()
        end
        return
    end

    local now = os.time and os.time() or 0
    state.key = input
    state.exp = (tonumber(detail) and tonumber(detail) > 0) and tonumber(detail) or (now + CONFIG.TTL)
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

-- tự vào nếu đã có key còn hạn (kiểm tra lại với server cho chắc)
spawnFn(function()
    if not keyValidCache() then
        setStatus("Bấm nút phía trên để lấy link, làm xác minh rồi lấy key.", C.dim)
        return
    end
    setStatus("Đang kiểm tra key...", C.dim)
    local tk = ensureToken()
    local okv, detail = serverVerify(state.key, tk)
    if okv == true then
        setStatus("Key còn hạn — đang vào...", C.ok)
        waitFn(0.4)
        loadHub()
    elseif okv == false then
        clearKey()
        setStatus(REASON_TEXT[detail] or "Key không còn hợp lệ — lấy key mới.", C.err)
    else
        setStatus("Server không phản hồi — dùng bản lưu còn hạn.", C.dim)
        waitFn(0.4)
        loadHub()
    end
end)
