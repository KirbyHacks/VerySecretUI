-- noxen UI. Runs on the game thread inside a protected call: no yields.
-- Sections (not toggles): Home / Scripts / Console / Cloud / Settings switch
-- the content area; the Console reads the live log table the execute prologue
-- fills and refreshes while it is visible. Cloud searches ScriptBlox and loads
-- a result straight into the editor.
local okPlayers, Players = pcall(function() return game:GetService("Players") end)
if not okPlayers or not Players then return "svc: " .. tostring(Players) end
local okLp, lp = pcall(function() return Players.LocalPlayer end)
if not okLp or not lp then return "lp: " .. tostring(lp) end
local okPg, playerGui = pcall(function() return lp:FindFirstChildOfClass("PlayerGui") end)
if not okPg or not playerGui then return "pg: " .. tostring(playerGui) end

local okPlace, placeId = pcall(function() return game.PlaceId end)
if not okPlace or type(placeId) ~= "number" or placeId == 0 then
    return "no-place: " .. tostring(placeId)
end
local okLoaded, loaded = pcall(function() return game:IsLoaded() end)
if okLoaded and loaded == false then return "loading" end

local vmToken = -1
do
    local okVm, v = pcall(function() return UiHost and UiHost.vm end)
    if okVm and type(v) == "number" then vmToken = v end
end

local okTween, TweenService = pcall(function() return game:GetService("TweenService") end)
if not okTween then TweenService = nil end

-- palette (noxen green)
local BG      = Color3.fromRGB(11, 11, 16)
local BAR     = Color3.fromRGB(13, 13, 19)
local CARD    = Color3.fromRGB(19, 19, 24)
local CARD2   = Color3.fromRGB(23, 23, 29)
local LINE    = Color3.fromRGB(33, 33, 44)
local TEXT    = Color3.fromRGB(236, 236, 243)
local MUTED   = Color3.fromRGB(138, 138, 153)
local DIM     = Color3.fromRGB(112, 112, 128)
local GREEN   = Color3.fromRGB(61, 220, 132)
local INK     = Color3.fromRGB(4, 23, 13)
local RED     = Color3.fromRGB(255, 107, 129)

local function apply(inst, props)
    if props.Text ~= nil then pcall(function() inst.AutoLocalize = false end) end
    for key, value in pairs(props) do
        pcall(function() inst[key] = value end)
    end
end
local function create(class, props, par)
    local ok, inst = pcall(Instance.new, class)
    if not ok or not inst then return nil end
    if props then apply(inst, props) end
    if par then pcall(function() inst.Parent = par end) end
    return inst
end
local function ensure(par, name, class)
    local ok, found = pcall(function() return par:FindFirstChild(name) end)
    if ok and found then
        local okClass, matches = pcall(function() return found:IsA(class) end)
        if okClass and matches then return found, false end
        pcall(function() found:Destroy() end)
    end
    return create(class, { Name = name }, par), true
end
local function corner(inst, r)
    local c = ensure(inst, "Corner", "UICorner")
    if c then apply(c, { CornerRadius = UDim.new(0, r or 8) }) end
end
-- A wire is stamped with the VM token (published as __gloop_vm): instances and
-- their attributes outlive the chunk, so a retry in the same VM must complete
-- the build instead of stacking a second handler on every click.
local function wire(inst, key, signal, handler)
    local attr = "W_" .. key
    local okAttr, token = pcall(function() return inst:GetAttribute(attr) end)
    if okAttr and vmToken >= 0 and token == vmToken then return end
    local ok = pcall(function() signal:Connect(handler) end)
    if ok then pcall(function() inst:SetAttribute(attr, vmToken) end) end
end
-- Tactile press feedback: AutoButtonColor is off on the custom buttons, so the
-- only cue a press has is the one drawn here. Exact properties, short tweens.
local function pressable(b, base)
    if not b or not TweenService then return end
    local function tint(color, duration)
        TweenService:Create(b, TweenInfo.new(duration, Enum.EasingStyle.Quad,
            Enum.EasingDirection.Out), { BackgroundColor3 = color }):Play()
    end
    wire(b, "down", b.MouseButton1Down, function() tint(base:Lerp(Color3.new(0, 0, 0), 0.18), 0.06) end)
    wire(b, "up", b.MouseButton1Up, function() tint(base, 0.12) end)
    wire(b, "out", b.MouseLeave, function() tint(base, 0.12) end)
end
-- Named strokes so a retry reuses them instead of drawing a second border.
local function stroke(inst, color, thickness)
    local s = ensure(inst, "Stroke", "UIStroke")
    if s then apply(s, { Color = color, Thickness = thickness or 1 }) end
    return s
end

-- screen gui
local function uiParent()
    local ok, h = pcall(function() return gethui and gethui() end)
    if ok and h then return h end
    return playerGui
end
local function findGui(par)
    local ok, found = pcall(function() return par:FindFirstChild("UiOverlay") end)
    if ok and found then
        local okClass, isGui = pcall(function() return found:IsA("ScreenGui") end)
        if okClass and isGui then return found end
    end
    return nil
end
local gui = findGui(uiParent())
if gui then
    local okVer, marker = pcall(function() return gui:FindFirstChild("Build") end)
    local version = nil
    if okVer and marker then
        local okValue, value = pcall(function() return marker.Value end)
        if okValue then version = value end
    end
    if version ~= "noxen1" then
        pcall(function() gui:Destroy() end)
        gui = nil
    end
end
if not gui then
    gui = create("ScreenGui", { Name = "UiOverlay" }, uiParent())
    if not gui then return false end
    create("StringValue", { Name = "Build", Value = "noxen1" }, gui)
end
-- IgnoreGuiInset stays false: gethui() already hands back a full-screen container,
-- and asking Roblox to ignore the 58 px top inset a second time pushed the whole
-- panel (top bar included) off the top edge (measured: absolute y = -28 on a
-- 853x480 viewport).
apply(gui, { ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 1000000000,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = true })

-- Roblox's own console: LogService.MessageOut carries every print/error of the
-- place (our chunks, the game's scripts, CoreScripts). The Console section shows
-- this buffer; no prologue and no file round-trip.
local LOG = NOXEN_LOG
if type(LOG) ~= "table" then LOG = {}; NOXEN_LOG = LOG end
pcall(function()
    local LogService = game:GetService("LogService")
    wire(gui, "log", LogService.MessageOut, function(msg)
        LOG[#LOG + 1] = tostring(msg)
        if #LOG > 300 then table.remove(LOG, 1) end
    end)
end)

local frame = ensure(gui, "Main", "Frame")
if not frame then return false end
apply(frame, { Size = UDim2.fromOffset(700, 370), Position = UDim2.fromOffset(30, 30),
    BackgroundColor3 = BG, BorderSizePixel = 0, Active = true, Visible = true,
    ClipsDescendants = true, ZIndex = 1000000 })
corner(frame, 14)
stroke(frame, LINE)

-- ================= top bar =================
local top = ensure(frame, "Top", "Frame")
apply(top, { Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = BAR, BorderSizePixel = 0, ZIndex = 2 })
corner(top, 0)

-- brand
local mark = ensure(top, "Mark", "Frame")
apply(mark, { Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(14, 15),
    BackgroundTransparency = 1, ZIndex = 3 })
do
    local cells = { {0,0}, {11,0}, {0,11}, {11,11} }
    local opac = { 0.95, 0.38, 0.6, 0.82 }
    for i = 1, 4 do
        local c = ensure(mark, "c" .. i, "Frame")
        apply(c, { Size = UDim2.fromOffset(9, 9), Position = UDim2.fromOffset(cells[i][1], cells[i][2]),
            BackgroundColor3 = GREEN, BorderSizePixel = 0, ZIndex = 4 })
        corner(c, 2)
    end
end
local brand = ensure(top, "Brand", "TextLabel")
apply(brand, { Size = UDim2.fromOffset(90, 20), Position = UDim2.fromOffset(40, 15),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = TEXT,
    TextXAlignment = Enum.TextXAlignment.Left, Text = "noxen", ZIndex = 3 })

-- pill nav (sections)
local pill = ensure(top, "Pill", "Frame")
apply(pill, { Size = UDim2.fromOffset(232, 38), Position = UDim2.new(0.5, -116, 0, 6),
    BackgroundColor3 = CARD2, BorderSizePixel = 0, ZIndex = 3 })
corner(pill, 11)
stroke(pill, LINE)

local sections = {}
local navButtons = {}
local activeName = nil
local function showSection(name)
    activeName = name
    for key, f in pairs(sections) do
        pcall(function() f.Visible = (key == name) end)
    end
    for key, b in pairs(navButtons) do
        local tag = b:FindFirstChild("Icon")
        if tag then
            if key == name then
                apply(b, { BackgroundColor3 = GREEN })
                apply(tag, { TextColor3 = INK })
            else
                apply(b, { BackgroundColor3 = CARD2 })
                apply(tag, { TextColor3 = MUTED })
            end
        end
    end
end

local setOpen = nil
local function makeNav(name, icon, x, handler)
    local b = ensure(pill, "Nav_" .. name, "TextButton")
    apply(b, { Size = UDim2.fromOffset(34, 30), Position = UDim2.fromOffset(x, 4),
        BackgroundColor3 = CARD2, BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 4,
        Text = "" })
    corner(b, 7)
    local t = ensure(b, "Icon", "TextLabel")
    apply(t, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = MUTED,
        Text = icon, ZIndex = 5 })
    wire(b, "click", b.MouseButton1Click, handler)
    navButtons[name] = b
    return b
end

-- X | home | scripts | console | cloud | settings
makeNav("close", "×", 6, function()
    if setOpen then setOpen(false) else pcall(function() frame.Visible = false end) end
end)
local sep = ensure(pill, "Sep", "Frame")
apply(sep, { Size = UDim2.fromOffset(1, 18), Position = UDim2.fromOffset(44, 10), BackgroundColor3 = LINE, BorderSizePixel = 0 })
makeNav("home", "⌂", 50, function() showSection("home") end)
makeNav("scripts", "<>", 86, function() showSection("scripts") end)
makeNav("console", "≡", 122, function() showSection("console") end)
makeNav("cloud", "☁", 158, function() showSection("cloud") end)
makeNav("settings", "⚙", 194, function() showSection("settings") end)

-- right chips
local function chip(name, x, w, text, color)
    local c = ensure(top, name, "Frame")
    apply(c, { Size = UDim2.fromOffset(w, 24), Position = UDim2.fromOffset(x, 13),
        BackgroundColor3 = CARD, BorderSizePixel = 0, ZIndex = 3 })
    corner(c, 7)
    stroke(c, LINE)
    local t = ensure(c, "T", "TextLabel")
    apply(t, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = color or TEXT,
        TextTruncate = Enum.TextTruncate.AtEnd, Text = text, ZIndex = 4 })
    return t
end
local fpsLabel = chip("FpsChip", 0, 62, "0 FPS", TEXT)
local clockLabel = chip("ClockChip", 0, 74, "00:00", MUTED)
apply(fpsLabel.Parent, { Position = UDim2.new(1, -162, 0, 13) })
apply(clockLabel.Parent, { Position = UDim2.new(1, -92, 0, 13) })

-- ================= sections =================
local content = ensure(frame, "Content", "Frame")
apply(content, { Size = UDim2.new(1, -24, 1, -74), Position = UDim2.fromOffset(12, 62),
    BackgroundTransparency = 1, ZIndex = 2 })

local function makeSection(name)
    local f = ensure(content, "Sec_" .. name, "Frame")
    apply(f, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 2 })
    sections[name] = f
    return f
end

-- ---- scripts ----
local editor, statusLine
local secScripts = makeSection("scripts")
do
    local tabsBar = ensure(secScripts, "TabsBar", "Frame")
    apply(tabsBar, { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 })
    local tab = ensure(tabsBar, "Tab", "Frame")
    apply(tab, { Size = UDim2.fromOffset(120, 28), Position = UDim2.fromOffset(0, 2),
        BackgroundColor3 = CARD2, BorderSizePixel = 0 })
    corner(tab, 8)
    stroke(tab, GREEN)
    local tabText = ensure(tab, "T", "TextLabel")
    apply(tabText, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = TEXT, Text = "Untitled" })

    local boxBg = ensure(secScripts, "EditorBg", "Frame")
    apply(boxBg, { Size = UDim2.new(1, 0, 1, -86), Position = UDim2.fromOffset(0, 38),
        BackgroundColor3 = Color3.fromRGB(9, 9, 13), BorderSizePixel = 0 })
    corner(boxBg, 10)
    stroke(boxBg, LINE)

    editor = ensure(boxBg, "Editor", "TextBox")
    apply(editor, { Size = UDim2.new(1, -20, 1, -64), Position = UDim2.fromOffset(10, 10),
        BackgroundTransparency = 1, BorderSizePixel = 0, Font = Enum.Font.Code, TextSize = 13,
        TextColor3 = Color3.fromRGB(201, 201, 214), TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, ClearTextOnFocus = false, MultiLine = true,
        TextWrapped = true, PlaceholderText = "-- write your script here", PlaceholderColor3 = DIM,
        Text = "--[[ Thank you for using noxen <3\n     press Execute to run this script ]]\n\nprint(\"hello, noxen\")" })
    -- Focus ring: the box border brightens to the accent while the editor owns
    -- input. Re-asserted from IsFocused so a rebuild does not lose it.
    local editorStroke = ensure(boxBg, "Stroke", "UIStroke")
    local function paintEditorFocus(on)
        if editorStroke then
            apply(editorStroke, { Color = on and GREEN or LINE, Transparency = on and 0.25 or 0 })
        end
    end
    wire(editor, "focus", editor.Focused, function() paintEditorFocus(true) end)
    wire(editor, "blur", editor.FocusLost, function() paintEditorFocus(false) end)
    local editorFocused = false
    pcall(function() editorFocused = editor:IsFocused() end)
    paintEditorFocus(editorFocused)

    local foot = ensure(boxBg, "Foot", "Frame")
    apply(foot, { Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 1, -44),
        BackgroundColor3 = BAR, BorderSizePixel = 0 })
    corner(foot, 10)
    local function action(name, x, w, text, bg, fg, handler)
        local b = ensure(foot, name, "TextButton")
        apply(b, { Size = UDim2.fromOffset(w, 30), Position = UDim2.fromOffset(x, 7),
            BackgroundColor3 = bg, BorderSizePixel = 0, AutoButtonColor = false,
            Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = fg, Text = text })
        corner(b, 8)
        wire(b, "click", b.MouseButton1Click, handler)
        pressable(b, bg)
        return b
    end

    statusLine = ensure(secScripts, "Status", "TextLabel")
    apply(statusLine, { Size = UDim2.new(1, -120, 0, 18), Position = UDim2.new(1, -110, 0, 8),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = DIM,
        TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd,
        Text = "" })

    local CON_FILE = "noxen_log.txt"
    local function app(line)
        pcall(function() appendfile(CON_FILE, line .. "\n") end)
    end
    local function execute()
        local src = editor.Text
        if src == "" then
            statusLine.Text = "nothing to run"
            statusLine.TextColor3 = RED
            return
        end
        LOG[#LOG + 1] = "> execute · " .. #src .. " bytes"
        local ok = pcall(writefile, "run.lua", src)
        if not ok then
            statusLine.Text = "no writefile"
            statusLine.TextColor3 = RED
            return
        end
        pcall(function() writefile("ui_cmd.txt", "exec") end)
        statusLine.Text = "queued " .. #src .. "B"
        statusLine.TextColor3 = GREEN
        showSection("console")
    end
    action("Exec", 8, 92, "Execute", GREEN, INK, execute)
    action("Clear", 108, 78, "Clear", CARD, MUTED, function()
        editor.Text = ""
        statusLine.Text = "cleared"
        statusLine.TextColor3 = DIM
    end)
    action("Paste", 194, 78, "Paste", CARD, MUTED, function()
        local ok, text = pcall(function() return getclipboard() end)
        if not ok or type(text) ~= "string" or text == "" then
            statusLine.Text = "clipboard empty"
            statusLine.TextColor3 = RED
            return
        end
        editor.Text = editor.Text .. text
        statusLine.Text = "pasted " .. #text .. "B"
        statusLine.TextColor3 = GREEN
    end)
    action("ExecClip", 280, 130, "Execute clipboard", CARD, MUTED, function()
        local ok, text = pcall(function() return getclipboard() end)
        if not ok or type(text) ~= "string" or text == "" then
            statusLine.Text = "clipboard empty"
            statusLine.TextColor3 = RED
            return
        end
        editor.Text = text
        execute()
    end)
end

-- ---- console ----
local lastConsoleCount = -1
local secConsole = makeSection("console")
local consoleText, consoleScroll
do
    local head = ensure(secConsole, "Head", "Frame")
    apply(head, { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 })
    local title = ensure(head, "Title", "TextLabel")
    apply(title, { Size = UDim2.fromOffset(200, 20), Position = UDim2.fromOffset(4, 4),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 12,
        TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, Text = "CONSOLE" })
    local clear = ensure(head, "ClearC", "TextButton")
    apply(clear, { Size = UDim2.fromOffset(60, 22), Position = UDim2.new(1, -64, 0, 3),
        BackgroundColor3 = CARD, BorderSizePixel = 0, AutoButtonColor = false,
        Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = MUTED, Text = "clear" })
    corner(clear, 6)
    wire(clear, "click", clear.MouseButton1Click, function()
        for i = #LOG, 1, -1 do LOG[i] = nil end
        lastConsoleCount = -1
    end)

    local bg = ensure(secConsole, "Bg", "Frame")
    apply(bg, { Size = UDim2.new(1, 0, 1, -34), Position = UDim2.fromOffset(0, 34),
        BackgroundColor3 = Color3.fromRGB(8, 8, 12), BorderSizePixel = 0 })
    corner(bg, 10)
    stroke(bg, LINE)
    consoleScroll = ensure(bg, "Scroll", "ScrollingFrame")
    apply(consoleScroll, { Size = UDim2.new(1, -16, 1, -16), Position = UDim2.fromOffset(8, 8),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
        CanvasSize = UDim2.new(0, 0, 0, 0), ScrollingDirection = Enum.ScrollingDirection.Y })
    consoleText = ensure(consoleScroll, "Lines", "TextLabel")
    apply(consoleText, { Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1,
        Font = Enum.Font.Code, TextSize = 12, TextColor3 = Color3.fromRGB(154, 154, 168),
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true, Text = "" })
    local statusLine2 = ensure(head, "Info", "TextLabel")
    apply(statusLine2, { Size = UDim2.fromOffset(120, 18), Position = UDim2.new(1, -190, 0, 6),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = DIM,
        TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd,
        Text = "" })
end

-- ---- home ----
local secHome = makeSection("home")
do
    local title = ensure(secHome, "Hi", "TextLabel")
    apply(title, { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = TEXT,
        TextXAlignment = Enum.TextXAlignment.Left, Text = "Welcome, " .. lp.Name })
    local sub = ensure(secHome, "Sub", "TextLabel")
    apply(sub, { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 28),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = DIM,
        TextXAlignment = Enum.TextXAlignment.Left, Text = "session ready · place " .. tostring(placeId) })

    local function card(name, x, label)
        local c = ensure(secHome, name, "Frame")
        apply(c, { Size = UDim2.fromOffset(220, 86), Position = UDim2.fromOffset(x, 62),
            BackgroundColor3 = CARD, BorderSizePixel = 0 })
        corner(c, 10)
        stroke(c, LINE)
        local l = ensure(c, "L", "TextLabel")
        apply(l, { Size = UDim2.new(1, -24, 0, 16), Position = UDim2.fromOffset(12, 12),
            BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = MUTED,
            TextXAlignment = Enum.TextXAlignment.Left, Text = label })
        local v = ensure(c, "V", "TextLabel")
        apply(v, { Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 36),
            BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 24, TextColor3 = TEXT,
            TextXAlignment = Enum.TextXAlignment.Left, Text = "0" })
        return v
    end
    local scriptsCard = card("CardScripts", 0, "Active Scripts")
    local memCard = card("CardMem", 228, "Memory")
    local vmCard = card("CardVm", 456, "VM")
    apply(scriptsCard, { Text = tostring(#LOG > 0 and "1" or "0") })
    apply(memCard, { Text = "—" })
    apply(vmCard, { Text = tostring(vmToken) })

    local go = ensure(secHome, "GoScripts", "TextButton")
    apply(go, { Size = UDim2.fromOffset(140, 32), Position = UDim2.fromOffset(0, 166),
        BackgroundColor3 = GREEN, BorderSizePixel = 0, AutoButtonColor = false,
        Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = INK, Text = "Open Scripts" })
    corner(go, 8)
    wire(go, "click", go.MouseButton1Click, function() showSection("scripts") end)
    pressable(go, GREEN)
    local gc = ensure(secHome, "GoConsole", "TextButton")
    apply(gc, { Size = UDim2.fromOffset(140, 32), Position = UDim2.fromOffset(148, 166),
        BackgroundColor3 = CARD, BorderSizePixel = 0, AutoButtonColor = false,
        Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = MUTED, Text = "Open Console" })
    corner(gc, 8)
    wire(gc, "click", gc.MouseButton1Click, function() showSection("console") end)
    pressable(gc, CARD)
end

-- ---- settings ----
local secSettings = makeSection("settings")
do
    local title = ensure(secSettings, "H", "TextLabel")
    apply(title, { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = TEXT,
        TextXAlignment = Enum.TextXAlignment.Left, Text = "Settings" })
    local rows = {
        { "Player", tostring(lp.Name) },
        { "Place", tostring(placeId) },
        { "VM", tostring(vmToken) },
        { "Build", "noxen1" },
        { "Theme", "green" },
        { "Toggle", "RightShift / F2 / chip" },
    }
    for i, r in ipairs(rows) do
        local l = ensure(secSettings, "K" .. i, "TextLabel")
        apply(l, { Size = UDim2.fromOffset(140, 20), Position = UDim2.fromOffset(0, 34 + (i - 1) * 30),
            BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = MUTED,
            TextXAlignment = Enum.TextXAlignment.Left, Text = r[1] })
        local v = ensure(secSettings, "V" .. i, "TextLabel")
        apply(v, { Size = UDim2.fromOffset(240, 20), Position = UDim2.fromOffset(140, 34 + (i - 1) * 30),
            BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = TEXT,
            TextXAlignment = Enum.TextXAlignment.Left, Text = r[2] })
    end
end

-- ---- cloud (ScriptBlox) ----
local secCloud = makeSection("cloud")
do
    local API = "https://scriptblox.com/api/script/search?q=%s&page=1&max=10"
    local head = ensure(secCloud, "Head", "Frame")
    apply(head, { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 })
    local searchBox = ensure(head, "SearchBox", "TextBox")
    apply(searchBox, { Size = UDim2.new(1, -92, 0, 30), BackgroundColor3 = CARD,
        BorderSizePixel = 0, ClearTextOnFocus = false, Font = Enum.Font.Gotham, TextSize = 12,
        TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left,
        PlaceholderText = "search ScriptBlox...", PlaceholderColor3 = DIM, Text = "" })
    corner(searchBox, 8)
    stroke(searchBox, LINE)
    local searchBtn = ensure(head, "SearchBtn", "TextButton")
    apply(searchBtn, { Size = UDim2.fromOffset(84, 30), Position = UDim2.new(1, -84, 0, 0),
        BackgroundColor3 = GREEN, BorderSizePixel = 0, AutoButtonColor = false,
        Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = INK, Text = "Search" })
    corner(searchBtn, 8)
    pressable(searchBtn, GREEN)

    local cloudStatus = ensure(secCloud, "CloudStatus", "TextLabel")
    apply(cloudStatus, { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 36),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = DIM,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        Text = "type a query and press Search" })

    local listBg = ensure(secCloud, "ListBg", "Frame")
    apply(listBg, { Size = UDim2.new(1, 0, 1, -58), Position = UDim2.fromOffset(0, 58),
        BackgroundColor3 = Color3.fromRGB(9, 9, 13), BorderSizePixel = 0 })
    corner(listBg, 10)
    stroke(listBg, LINE)
    local list = ensure(listBg, "List", "ScrollingFrame")
    apply(list, { Size = UDim2.new(1, -12, 1, -12), Position = UDim2.fromOffset(6, 6),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
        CanvasSize = UDim2.new(0, 0, 0, 0), ScrollingDirection = Enum.ScrollingDirection.Y })
    local layout = ensure(list, "Layout", "UIListLayout")
    apply(layout, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })

    local function clearRows()
        for _, c in ipairs(list:GetChildren()) do
            if c:IsA("TextButton") then pcall(function() c:Destroy() end) end
        end
    end
    local function loadScript(text, title)
        editor.Text = text
        if statusLine then
            statusLine.Text = "loaded: " .. title
            statusLine.TextColor3 = GREEN
        end
        showSection("scripts")
    end
    local function addRow(i, item)
        local fallback = tostring(item.script or "")
        local gameName = "unknown"
        pcall(function() gameName = tostring(item.game.name) end)
        local row = create("TextButton", { Name = "Result" .. i, Size = UDim2.new(1, 0, 0, 46),
            BackgroundColor3 = CARD, BorderSizePixel = 0, AutoButtonColor = false,
            Text = "", LayoutOrder = i }, list)
        if not row then return end
        corner(row, 8)
        stroke(row, LINE)
        create("TextLabel", { Name = "Title", Size = UDim2.new(1, -16, 0, 18),
            Position = UDim2.fromOffset(8, 6), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = TEXT,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
            Text = tostring(item.title or "untitled") }, row)
        create("TextLabel", { Name = "Sub", Size = UDim2.new(1, -16, 0, 14),
            Position = UDim2.fromOffset(8, 24), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = MUTED,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
            Text = gameName .. " · " .. tostring(item.views or 0) .. " views" }, row)
        pressable(row, CARD)
        wire(row, "load" .. i, row.MouseButton1Click, function()
            cloudStatus.Text = "loading " .. tostring(item.title)
            cloudStatus.TextColor3 = MUTED
            local function pull()
                local ok, raw = pcall(function()
                    return game:HttpGet("https://scriptblox.com/raw/" .. tostring(item.slug))
                end)
                if ok and type(raw) == "string" and #raw > 0 then
                    loadScript(raw, tostring(item.title))
                else
                    loadScript(fallback, tostring(item.title))
                end
            end
            if not pcall(function() task.spawn(pull) end) then pull() end
        end)
    end
    local function search()
        local q = searchBox.Text
        if q == "" then
            cloudStatus.Text = "enter a search query"
            cloudStatus.TextColor3 = RED
            return
        end
        local encoded = q:gsub("[^%w%-%._~]", function(c)
            return string.format("%%%02X", string.byte(c))
        end)
        cloudStatus.Text = "searching..."
        cloudStatus.TextColor3 = MUTED
        local function work()
            local ok, body = pcall(function() return game:HttpGet(string.format(API, encoded)) end)
            if not ok then
                cloudStatus.Text = "request failed"
                cloudStatus.TextColor3 = RED
                return
            end
            local okDecode, data = pcall(function()
                return game:GetService("HttpService"):JSONDecode(body)
            end)
            if not okDecode or type(data) ~= "table" or type(data.result) ~= "table" then
                cloudStatus.Text = "bad response"
                cloudStatus.TextColor3 = RED
                return
            end
            local scripts = data.result.scripts or {}
            clearRows()
            for i, item in ipairs(scripts) do addRow(i, item) end
            list.CanvasSize = UDim2.new(0, 0, 0, #scripts * 52)
            cloudStatus.Text = #scripts .. " results · tap one to load it"
            cloudStatus.TextColor3 = GREEN
        end
        if not pcall(function() task.spawn(work) end) then work() end
    end
    wire(searchBtn, "search", searchBtn.MouseButton1Click, search)
    wire(searchBox, "enter", searchBox.FocusLost, function(enter)
        if enter then search() end
    end)
end

-- default section
showSection("scripts")

-- ================= window drag =================
do
    local uis = game:GetService("UserInputService")
    local dragging, dragStart, startPos = false, nil, nil
    pcall(function()
        wire(top, "dragstart", top.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = frame.Position
            end
        end)
        wire(frame, "dragmove", uis.InputChanged, function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch) then
                local d = input.Position - dragStart
                frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end)
        wire(frame, "dragend", uis.InputEnded, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
    end)
end

-- ================= loading veil =================
-- The window is drawn before the place is finished loading, and Roblox's own
-- loading screen swallows input until it is gone: the panel is visible but every
-- button is dead for a few seconds. A small card sits over it, and once the
-- heartbeat proves the client is live it expands to the full window (showing
-- "noxen") and fades away.
local loading = ensure(frame, "Loading", "Frame")
apply(loading, { Size = UDim2.fromOffset(164, 46), Position = UDim2.new(0.5, -82, 0.5, -23),
    BackgroundColor3 = BG, BackgroundTransparency = 0.02, BorderSizePixel = 0, ZIndex = 1000001 })
corner(loading, 12)
do
    local veilMark = ensure(loading, "Mark", "Frame")
    apply(veilMark, { Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(14, 13),
        BackgroundTransparency = 1, ZIndex = 1000002 })
    local cells = { {0,0}, {11,0}, {0,11}, {11,11} }
    local opac = { 0.95, 0.38, 0.6, 0.82 }
    for i = 1, 4 do
        local c = ensure(veilMark, "c" .. i, "Frame")
        apply(c, { Size = UDim2.fromOffset(9, 9), Position = UDim2.fromOffset(cells[i][1], cells[i][2]),
            BackgroundColor3 = GREEN, BackgroundTransparency = 1 - opac[i],
            BorderSizePixel = 0, ZIndex = 1000003 })
        corner(c, 2)
    end
    local label = ensure(loading, "Label", "TextLabel")
    apply(label, { Size = UDim2.fromOffset(110, 20), Position = UDim2.fromOffset(42, 13),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 15,
        TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Text = "loading",
        ZIndex = 1000002 })
end
local revealing = false
local revealAt = 0
local function revealLoading()
    if revealing then return end
    revealing = true
    revealAt = os.clock()
    local label = loading:FindFirstChild("Label")
    if label then label.Text = "noxen" end
    if not TweenService then
        loading.Visible = false
        return
    end
    TweenService:Create(loading, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 0) }):Play()
    -- DelayTime inside the TweenInfo: the fade does not depend on a timer thread
    -- resuming, only on the engine's tween scheduler.
    local out = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.48)
    TweenService:Create(loading, out, { BackgroundTransparency = 1 }):Play()
    if label then TweenService:Create(label, out, { TextTransparency = 1 }):Play() end
    local mk = loading:FindFirstChild("Mark")
    if mk then
        for _, c in ipairs(mk:GetChildren()) do
            if c:IsA("Frame") then
                TweenService:Create(c, out, { BackgroundTransparency = 1 }):Play()
            end
        end
    end
    task.delay(0.8, function() pcall(function() loading.Visible = false end) end)
end
-- Hard fallback: if Heartbeat never fires in this VM, the card must still go.
pcall(function() task.delay(8, revealLoading) end)

-- ================= live console + chips =================
local frames = 0
local lastT = os.clock()
local function refreshConsole(force)
    local n = #LOG
    if not force and n == lastConsoleCount then return end
    lastConsoleCount = n
    local first = n > 150 and (n - 149) or 1
    local out = {}
    for i = first, n do out[#out + 1] = tostring(LOG[i]) end
    local text = table.concat(out, "\n")
    if consoleText.Text ~= text then
        consoleText.Text = text
        local h = math.max(1, #out) * 16
        consoleText.Size = UDim2.new(1, 0, 0, h)
        consoleScroll.CanvasSize = UDim2.new(0, 0, 0, h + 12)
        consoleScroll.CanvasPosition = Vector2.new(0, math.max(0, h))
    end
end
refreshConsole(true)

pcall(function()
    local rs = game:GetService("RunService")
    wire(gui, "heartbeat", rs.Heartbeat, function()
        frames = frames + 1
        -- The veil must never stay visible-but-transparent: it would swallow
        -- every click. The timer is a fallback; the heartbeat is the sure path.
        if revealing and loading.Visible and os.clock() - revealAt > 0.85 then
            loading.Visible = false
        end
        if loading.Visible and not revealing then
            local okLoaded, isLoaded = pcall(function() return game:IsLoaded() end)
            if frames % 10 == 0 then
                local label = loading:FindFirstChild("Label")
                if label then
                    label.Text = "loading" .. string.rep(".", math.floor(frames / 10) % 3 + 1)
                end
            end
            -- Reveal once the client is live (the FPS chip proves it) or after a
            -- hard cap, so a stuck signal can never lock the panel behind the veil.
            if (frames >= 10 and okLoaded and isLoaded) or frames > 2400 then
                revealLoading()
            end
        end
        if frames % 10 ~= 0 then return end   -- ~6 Hz, only while the console is open
        if activeName == "console" then refreshConsole(false) end
        local clock = os.date("%I:%M %p")
        if clockLabel.Text ~= clock then clockLabel.Text = clock end
        local now = os.clock()
        local dt = now - lastT
        lastT = now
        local fps = math.floor(10 / math.max(dt, 0.001))
        if fpsLabel.Text ~= (tostring(fps) .. " FPS") then fpsLabel.Text = tostring(fps) .. " FPS" end
    end)
end)

-- Floating toggle: always reachable after X (the keybind is a shortcut).
local chipBtn = ensure(gui, "ToggleChip", "TextButton")
apply(chipBtn, { Size = UDim2.fromOffset(38, 38), Position = UDim2.new(1, -62, 1, -150),
    BackgroundColor3 = BG, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
    Visible = false, ZIndex = 2000000 })
corner(chipBtn, 10)
stroke(chipBtn, GREEN)
do
    local t = ensure(chipBtn, "T", "TextLabel")
    apply(t, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = GREEN, Text = "n" })
end
setOpen = function(v)
    frame.Visible = v
    chipBtn.Visible = not v
end
chipBtn.Visible = false
wire(chipBtn, "click", chipBtn.MouseButton1Click, function() setOpen(true) end)
pressable(chipBtn, BG)

-- Toggle keys: RightShift / RightControl.
do
    local uis = game:GetService("UserInputService")
    pcall(function()
        wire(gui, "keys", uis.InputBegan, function(input, processed)
            if processed then return end
            local k = input.KeyCode
            if k == Enum.KeyCode.RightShift or k == Enum.KeyCode.RightControl
                or k == Enum.KeyCode.F2 then
                setOpen(not frame.Visible)
            end
        end)
    end)
end

GLOOP_UI_DONE = true
return true
