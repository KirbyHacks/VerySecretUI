-- Gloop in-game UI. Runs on the game thread inside a protected call:
-- no yields (task.wait / WaitForChild). Re-executed ~1x/sec, so idempotent.
-- Rendered from PlayerGui with a huge DisplayOrder/ZIndex so it stays above
-- the game's own UI layers.

local okPlayers, Players = pcall(function() return game:GetService("Players") end)
if not okPlayers or not Players then return "svc: " .. tostring(Players) end
local okLp, lp = pcall(function() return Players.LocalPlayer end)
if not okLp or not lp then return "lp: " .. tostring(lp) end
local okPg, playerGui = pcall(function() return lp:FindFirstChildOfClass("PlayerGui") end)
if not okPg or not playerGui then return "pg: " .. tostring(playerGui) end

-- Refuse to build in the menu/loader VM. The client runs two Luau VMs at once;
-- a ScreenGui parented to the menu's PlayerGui is never drawn, and its handlers
-- belong to a VM the place does not resume. That combination -- panel rendered,
-- every button inert -- is what the 2026-11-15 02:00-03:30 loop was chasing.
local okPlace, placeId = pcall(function() return game.PlaceId end)
if not okPlace or type(placeId) ~= "number" or placeId == 0 then
    return "no-place: " .. tostring(placeId)
end

-- Which VM this run executes in (published by the executor before the chunk
-- loads). Every wire is stamped with it: a re-run in the same VM is a no-op, and
-- a run in a new VM rebinds exactly once. The old BoolValue marker could not
-- express that -- instances outlive the VM, so a dead panel kept reporting
-- "bound" forever.
local vmToken = -1
do
    local okVm, v = pcall(function() return __gloop_vm end)
    if okVm and type(v) == "number" then vmToken = v end
end

local GREEN = Color3.fromRGB(150, 220, 150)
local YELLOW = Color3.fromRGB(220, 200, 120)
local RED = Color3.fromRGB(230, 120, 120)

local function apply(inst, props)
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

-- Reuse a same-named child of the expected class, otherwise create it.
local function ensure(par, name, class)
    local ok, found = pcall(function() return par:FindFirstChild(name) end)
    if ok and found then
        local okClass, matches = pcall(function() return found:IsA(class) end)
        if okClass and matches then return found, false end
        pcall(function() found:Destroy() end)
    end
    return create(class, { Name = name }, par), true
end

-- Parent the overlay where place scripts cannot enumerate it: gethui() when the
-- surface provides one, otherwise PlayerGui. The names carry no executor
-- identity either way (a place script searching PlayerGui for "GloopUI" was a
-- one-line fingerprint).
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

-- Look for the panel where it is created. It used to search PlayerGui while
-- the overlay is parented to gethui(), so every spawn made a new copy
-- (measured: six UiOverlay ScreenGuis in CoreGui).
local gui = findGui(uiParent())
if gui then
    local okVer, marker = pcall(function() return gui:FindFirstChild("Build") end)
    local version = nil
    if okVer and marker then
        local okValue, value = pcall(function() return marker.Value end)
        if okValue then version = value end
    end
    if version ~= "2" then
        pcall(function() gui:Destroy() end)
        gui = nil
    end
end
if not gui then
    local parent = uiParent()
    gui = create("ScreenGui", { Name = "UiOverlay" }, parent)
    if not gui then return false end
    create("StringValue", { Name = "Build", Value = "2" }, gui)
end
apply(gui, { ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000000000,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = true })

local frame, frameNew = ensure(gui, "Main", "Frame")
if not frame then return false end
if frameNew then
    apply(frame, { Size = UDim2.fromOffset(460, 300), Position = UDim2.fromOffset(40, 80),
        BackgroundColor3 = Color3.fromRGB(18, 18, 22), BackgroundTransparency = 0.05,
        BorderSizePixel = 0, Active = true, Draggable = true })
end
apply(frame, { ZIndex = 1000000, Visible = true })
local corner = ensure(frame, "Corner", "UICorner")
if corner then apply(corner, { CornerRadius = UDim.new(0, 8) }) end

local title = ensure(frame, "Title", "TextLabel")
if not title then return false end
apply(title, { Size = UDim2.new(1, -70, 0, 26), Position = UDim2.fromOffset(14, 8),
    BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 16,
    TextColor3 = Color3.fromRGB(235, 235, 240),
    TextXAlignment = Enum.TextXAlignment.Left, Text = "Gloop", ZIndex = 1000001 })

local status, statusNew = ensure(frame, "Status", "TextLabel")
if not status then return false end
apply(status, { Size = UDim2.new(1, -170, 0, 22), Position = UDim2.new(0, 14, 1, -36),
    BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 1000001 })
if statusNew then apply(status, { Text = "ready", TextColor3 = GREEN }) end

local box, boxNew = ensure(frame, "Source", "TextBox")
if not box then return false end
apply(box, { Size = UDim2.new(1, -28, 0, 186), Position = UDim2.fromOffset(14, 40),
    BackgroundColor3 = Color3.fromRGB(28, 28, 34), BorderSizePixel = 0,
    ClearTextOnFocus = false, MultiLine = true, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    Font = Enum.Font.Code, TextSize = 14, TextColor3 = Color3.fromRGB(230, 230, 235),
    ZIndex = 1000001 })
if boxNew then
    apply(box, { PlaceholderText = "print('hello')", Text = "print('hello from gloop')" })
end

local exec, execNew = ensure(frame, "Execute", "TextButton")
if not exec then return false end
apply(exec, { Size = UDim2.fromOffset(116, 30), Position = UDim2.new(1, -130, 1, -44),
    BackgroundColor3 = Color3.fromRGB(70, 120, 220), BorderSizePixel = 0,
    Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.fromRGB(255, 255, 255),
    ZIndex = 1000001 })
if execNew then apply(exec, { Text = "Execute" }) end
local execCorner = ensure(exec, "Corner", "UICorner")
if execCorner then apply(execCorner, { CornerRadius = UDim.new(0, 6) }) end

-- Long scripts cannot be pasted: the engine truncates TextBox.Text at 2048
-- characters (measured in game: a 5000-char assignment read back as 2048), so a
-- file path is the way to run anything bigger. Execute falls back to run.lua in
-- the executor workspace when the box is empty, and this button runs it on demand.
local runFileBtn, runFileNew = ensure(frame, "RunFile", "TextButton")
if not runFileBtn then return false end
apply(runFileBtn, { Size = UDim2.fromOffset(96, 30), Position = UDim2.new(1, -234, 1, -44),
    BackgroundColor3 = Color3.fromRGB(52, 84, 150), BorderSizePixel = 0,
    Font = Enum.Font.GothamBold, TextSize = 14,
    TextColor3 = Color3.fromRGB(235, 235, 240), ZIndex = 1000001 })
if runFileNew then apply(runFileBtn, { Text = "File" }) end
local runFileCorner = ensure(runFileBtn, "Corner", "UICorner")
if runFileCorner then apply(runFileCorner, { CornerRadius = UDim.new(0, 6) }) end

-- Paste: the engine truncates TextBox.Text on the input path at 2048 chars, so a
-- long paste never reaches the box intact. Read the clipboard directly instead:
-- short text goes into the box, anything longer is saved to run.lua and executed
-- from the string (and stays there for the File button).
local pasteBtn, pasteNew = ensure(frame, "Paste", "TextButton")
if not pasteBtn then return false end
apply(pasteBtn, { Size = UDim2.fromOffset(96, 30), Position = UDim2.new(1, -338, 1, -44),
    BackgroundColor3 = Color3.fromRGB(52, 84, 150), BorderSizePixel = 0,
    Font = Enum.Font.GothamBold, TextSize = 14,
    TextColor3 = Color3.fromRGB(235, 235, 240), ZIndex = 1000001 })
if pasteNew then apply(pasteBtn, { Text = "Paste" }) end
local pasteCorner = ensure(pasteBtn, "Corner", "UICorner")
if pasteCorner then apply(pasteCorner, { CornerRadius = UDim.new(0, 6) }) end

local close = ensure(frame, "Close", "TextButton")
if not close then return false end
apply(close, { Size = UDim2.fromOffset(22, 22), Position = UDim2.new(1, -32, 0, 10),
    BackgroundColor3 = Color3.fromRGB(60, 60, 70), BorderSizePixel = 0,
    Font = Enum.Font.GothamBold, TextSize = 14,
    TextColor3 = Color3.fromRGB(235, 235, 240), Text = "X", ZIndex = 1000001 })

-- Persistent handle. X hides only the window (never this chip), so the chip is
-- the way back in and the whole UI is togglable without executing a script.
local chip = ensure(gui, "Toggle", "TextButton")
if not chip then return false end
apply(chip, { Size = UDim2.fromOffset(44, 44), Position = UDim2.new(1, -60, 0, 90),
    BackgroundColor3 = Color3.fromRGB(20, 20, 26), BackgroundTransparency = 0.05,
    BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 18,
    TextColor3 = GREEN, Text = "G", Visible = true, ZIndex = 1000002 })
local chipCorner = ensure(chip, "Corner", "UICorner")
if chipCorner then apply(chipCorner, { CornerRadius = UDim.new(0, 22) }) end

-- Wire one button, once per VM. The token lives on the button as an attribute, so
-- it is engine-side state that survives the VM: a re-run in the same VM sees its
-- own token and does not stack a second connection, while a run in a new VM sees
-- a foreign token and reconnects -- which is exactly what a dead panel needs.
local boundCount = 0
local function bind(button, handler)
    local okAttr, wired = pcall(function() return button:GetAttribute("GloopVm") end)
    if okAttr and vmToken >= 0 and wired == vmToken then
        boundCount = boundCount + 1
        return true
    end
    local okConnect, cerr = pcall(function() button.MouseButton1Click:Connect(handler) end)
    if not okConnect then return false, cerr end
    pcall(function() button:SetAttribute("GloopVm", vmToken) end)
    boundCount = boundCount + 1
    return true
end

-- The executor's __gloop_exec only queues the source; it cannot report what the
-- script printed (that goes to CreatorOutput). This is the immediate acknowledgement:
-- queued, or the exact reason it was not.
local function showResult(ok, result)
    pcall(function()
        if ok and result == true then
            status.Text = "queued"
            status.TextColor3 = GREEN
        elseif ok then
            status.Text = "queued: " .. tostring(result)
            status.TextColor3 = GREEN
        else
            status.Text = tostring(result)
            status.TextColor3 = RED
        end
    end)
end

local function runSource(src)
    pcall(function()
        status.Text = "running..."
        status.TextColor3 = YELLOW
    end)
    local ok, result = pcall(__gloop_exec, src)
    showResult(ok, result)
end

local boundExec, bindErr1 = bind(exec, function()
    local src = box.Text
    if src == "" and type(readfile) == "function" then
        local okFile, file = pcall(readfile, "run.lua")
        if okFile and type(file) == "string" then src = file end
    end
    runSource(src)
end)

local boundFile, bindErr4 = bind(runFileBtn, function()
    local okFile, file = pcall(readfile, "run.lua")
    if not okFile or type(file) ~= "string" then
        pcall(function()
            status.Text = "run.lua missing"
            status.TextColor3 = RED
        end)
        return
    end
    runSource(file)
end)

local boundPaste, bindErr5 = bind(pasteBtn, function()
    if type(getclipboard) ~= "function" then
        pcall(function()
            status.Text = "no getclipboard"
            status.TextColor3 = RED
        end)
        return
    end
    local okClip, text = pcall(getclipboard)
    if not okClip or type(text) ~= "string" or text == "" then
        pcall(function()
            status.Text = "clipboard empty"
            status.TextColor3 = RED
        end)
        return
    end
    if #text > 1800 then
        pcall(writefile, "run.lua", text)
        pcall(function()
            status.Text = "run.lua " .. #text .. "B"
            status.TextColor3 = GREEN
        end)
        runSource(text)
        return
    end
    pcall(function()
        box.Text = text
        status.Text = "pasted " .. #text .. "B"
        status.TextColor3 = GREEN
    end)
end)

local boundClose, bindErr2 = bind(close, function()
    pcall(function() frame.Visible = false end)
end)

local boundToggle, bindErr3 = bind(chip, function()
    pcall(function() frame.Visible = not frame.Visible end)
end)

if not boundExec or not boundClose or not boundToggle or not boundFile or not boundPaste then
    return "bind: " .. tostring(bindErr1 or bindErr2 or bindErr3 or bindErr4 or bindErr5)
end

-- Engine-side health, readable by the executor's probe from any VM:
--   GloopVm    the VM that wired this panel (the token above)
--   GloopBind  how many buttons that VM holds connections for
--   GloopHb    a Heartbeat counter incremented by a connection made here
-- GloopHb advancing is the only proof the panel is alive. The Instances render
-- whether or not their VM still exists, so existence is not evidence.
pcall(function()
    gui:SetAttribute("GloopVm", vmToken)
    gui:SetAttribute("GloopBind", boundCount)
    gui:SetAttribute("GloopPlace", placeId)
end)
local okHb, hbVm = pcall(function() return gui:GetAttribute("GloopHbVm") end)
if not (okHb and vmToken >= 0 and hbVm == vmToken) then
    local okHeartbeat, hbErr = pcall(function()
        local beats = 0
        game:GetService("RunService").Heartbeat:Connect(function()
            -- Twice a second, not every frame: the counter only has to prove that
            -- this VM's connections still fire, and each SetAttribute is a
            -- replicated property write (audit: 60/s for the whole session).
            beats = beats + 1
            if beats % 30 ~= 0 then return end
            pcall(function()
                gui:SetAttribute("GloopHb", (gui:GetAttribute("GloopHb") or 0) + 1)
            end)
        end)
    end)
    if not okHeartbeat then return "hb: " .. tostring(hbErr) end
    pcall(function() gui:SetAttribute("GloopHbVm", vmToken) end)
end

-- Name the VM on screen. A panel whose status line says another token than the
-- probe's live VM is a corpse, and that is visible without a click.
pcall(function()
    status.Text = "vm" .. tostring(vmToken) .. " wired " .. tostring(boundCount)
    status.TextColor3 = GREEN
end)
return true
