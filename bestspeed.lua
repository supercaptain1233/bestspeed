--[[ Best Speed - locked walk speed, animation proof ]]
-- part 1 of 6: core, protection, math, panel
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local WS = game:GetService("Workspace")

local VER = "1.0"
local TAG = "[bestspeed]"
local ERRS = 0
local STEP = "init"

local function getEnv()
 local ok, env = pcall(function()
  if getgenv then return getgenv() end
  return nil
 end)
 if ok and type(env) == "table" then return env end
 return _G
end
local ENV = getEnv()

local function log(m)
 pcall(function() print(TAG .. " [" .. STEP .. "] " .. tostring(m)) end)
end
local function note(e)
 ERRS = ERRS + 1
 log("swallowed " .. tostring(e))
end
local function guard(fn)
 return function(...)
  local r = table.pack(pcall(fn, ...))
  if not r[1] then note(r[2]) end
  return table.unpack(r, 2, r.n)
 end
end

if ENV.BESTSPEED then
 pcall(function() ENV.BESTSPEED.destroy() end)
end

local REPAIR = {}
local function onRepair(name, fn)
 REPAIR[name] = fn
end
local function repairAll()
 for name, fn in pairs(REPAIR) do
  local ok = pcall(fn)
  if not ok then note("repair " .. name) end
 end
end

local CORE = nil
do
 local ok, res = pcall(function()
  if gethui then return gethui() end
  return nil
 end)
 if ok and res then CORE = res end
end
if not CORE then CORE = game:GetService("CoreGui") end

local LP = Players.LocalPlayer
local waited = 0
while not LP and waited < 80 do
 task.wait(0.1)
 LP = Players.LocalPlayer
 waited = waited + 1
end
if not LP then error("no LocalPlayer") end

local V3 = Vector3.new
local C3 = Color3.fromRGB
local UD2 = UDim2.new
local UD = UDim.new

local function clamp(v, lo, hi)
 if v < lo then return lo end
 if v > hi then return hi end
 return v
end
local function lerp(a, b, t)
 return a + (b - a) * t
end
local function dist2(a, b)
 local dx = a.X - b.X
 local dz = a.Z - b.Z
 return math.sqrt(dx * dx + dz * dz)
end
local function nowT()
 return os.clock()
end
local function sign(v)
 if v < 0 then return -1 end
 return 1
end
local function round(v)
 return math.floor(v + 0.5)
end
local function easeOutQuad(t)
 return 1 - (1 - t) * (1 - t)
end
local function easeInOutQuad(t)
 if t < 0.5 then return 2 * t * t end
 return 1 - math.pow(-2 * t + 2, 2) / 2
end
local function smoothStep(t)
 return t * t * (3 - 2 * t)
end
local function isNumber(text)
 if type(text) ~= "string" then return false end
 if text == "" then return false end
 return string.match(text, "^%d+%.?%d*$") ~= nil
end

local CFG = {
 panelW = 232,
 panelH = 148,
 chipSize = 34,
 minSpeed = 1,
 maxSpeed = 1000,
 defaultSpeed = 60,
 holdTick = 0.05,
 reassert = 0.12,
 errBudget = 18,
 guardTick = 0.45,
}

local ST = {
 alive = true,
 on = false,
 busy = false,
 beat = 0,
 onAt = 0,
 speed = CFG.defaultSpeed,
 typed = "",
 lastApplied = -1,
 reasserts = 0,
 fights = 0,
 diag = "idle",
}

local COL = C3(214, 62, 62)
local ON = C3(58, 208, 108)
local BG = C3(14, 15, 20)
local FG = C3(232, 236, 242)
local MUT = C3(140, 146, 158)
local CHIP = C3(30, 33, 40)
local ACC = C3(120, 200, 255)

STEP = "gui"
local gui = Instance.new("ScreenGui")
gui.Name = "BESTSPEED"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 878
pcall(function() gui.Parent = CORE end)
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
pcall(function() if protectgui then protectgui(gui) end end)
onRepair("gui", function()
 if gui and gui.Parent ~= CORE then
  pcall(function() gui.Parent = CORE end)
 end
end)

local function corner(inst, r)
 local c = Instance.new("UICorner")
 c.CornerRadius = r
 c.Parent = inst
 return c
end
local function stroke(inst, col, th, tr)
 local s = Instance.new("UIStroke")
 s.Color = col
 s.Thickness = th
 s.Transparency = tr or 0
 s.Parent = inst
 return s
end

STEP = "panel"
local panel = Instance.new("Frame")
panel.Size = UD2(0, CFG.panelW, 0, CFG.panelH)
panel.Position = UD2(0, 16, 0, 110)
panel.BackgroundColor3 = BG
panel.BackgroundTransparency = 0.05
panel.BorderSizePixel = 0
panel.Active = true
panel.Parent = gui
corner(panel, UD(0, 14))
local pStroke = stroke(panel, C3(70, 78, 92), 1, 0.5)
onRepair("panel", function()
 if panel and panel.Parent ~= gui then panel.Parent = gui end
end)

local title = Instance.new("TextLabel")
title.Size = UD2(0, 110, 0, 22)
title.Position = UD2(0, 10, 0, 5)
title.BackgroundTransparency = 1
title.Text = "Best Speed"
title.TextColor3 = FG
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.Parent = panel

local xBtn = Instance.new("TextButton")
xBtn.Size = UD2(0, 24, 0, 22)
xBtn.Position = UD2(1, -30, 0, 5)
xBtn.BackgroundColor3 = CHIP
xBtn.BorderSizePixel = 0
xBtn.Text = "x"
xBtn.TextColor3 = C3(255, 160, 160)
xBtn.TextSize = 13
xBtn.Font = Enum.Font.GothamBold
xBtn.AutoButtonColor = false
xBtn.Parent = panel
corner(xBtn, UD(0, 7))

STEP = "search"
local searchWrap = Instance.new("Frame")
searchWrap.Size = UD2(1, -20, 0, 34)
searchWrap.Position = UD2(0, 10, 0, 32)
searchWrap.BackgroundColor3 = C3(24, 26, 32)
searchWrap.BorderSizePixel = 0
searchWrap.Parent = panel
corner(searchWrap, UD(0, 9))
local sStroke = stroke(searchWrap, C3(58, 64, 76), 1, 0.5)

local search = Instance.new("TextBox")
search.Size = UD2(1, -16, 1, -8)
search.Position = UD2(0, 8, 0, 4)
search.BackgroundTransparency = 1
search.Text = ""
search.PlaceholderText = "walk speed number"
search.PlaceholderColor3 = C3(96, 102, 114)
search.TextColor3 = FG
search.TextXAlignment = Enum.TextXAlignment.Center
search.Font = Enum.Font.GothamBold
search.TextSize = 14
search.ClearTextOnFocus = false
search.Parent = searchWrap
onRepair("search", function()
 if search and search.Parent ~= searchWrap then search.Parent = searchWrap end
end)

STEP = "status"
local status = Instance.new("TextLabel")
status.Size = UD2(1, -20, 0, 18)
status.Position = UD2(0, 10, 0, 70)
status.BackgroundTransparency = 1
status.Text = " off"
status.TextColor3 = MUT
status.TextXAlignment = Enum.TextXAlignment.Center
status.Font = Enum.Font.Code
status.TextSize = 10
status.Parent = panel

STEP = "button"
local mainBtn = Instance.new("TextButton")
mainBtn.Size = UD2(1, -20, 0, 40)
mainBtn.Position = UD2(0, 10, 0, 94)
mainBtn.BackgroundColor3 = COL
mainBtn.BorderSizePixel = 0
mainBtn.Text = "activate"
mainBtn.TextColor3 = C3(255, 255, 255)
mainBtn.Font = Enum.Font.GothamBold
mainBtn.TextSize = 14
mainBtn.AutoButtonColor = false
mainBtn.Parent = panel
corner(mainBtn, UD(0, 11))

STEP = "chip"
local chip = Instance.new("TextButton")
chip.Size = UD2(0, CFG.chipSize, 0, CFG.chipSize)
chip.Position = UD2(0, 16, 0, 110)
chip.BackgroundColor3 = BG
chip.Text = "S"
chip.TextColor3 = ACC
chip.TextSize = 13
chip.Font = Enum.Font.GothamBold
chip.BorderSizePixel = 0
chip.AutoButtonColor = false
chip.Visible = false
chip.Parent = gui
corner(chip, UD(1, 0))
stroke(chip, C3(70, 78, 92), 1, 0.4)
onRepair("chip", function()
 if chip and chip.Parent ~= gui then chip.Parent = gui end
end)

STEP = "drag"
local function drag(frame)
 local held = false
 local sp = nil
 local si = nil
 frame.InputBegan:Connect(guard(function(i)
  if i.UserInputType == Enum.UserInputType.MouseButton1
   or i.UserInputType == Enum.UserInputType.Touch then
   held = true
   sp = frame.Position
   si = i.Position
  end
 end))
 UIS.InputChanged:Connect(guard(function(i)
  if not held then return end
  if i.UserInputType == Enum.UserInputType.MouseMovement
   or i.UserInputType == Enum.UserInputType.Touch then
   local d = i.Position - si
   frame.Position = UD2(0, sp.X.Offset + d.X, 0, sp.Y.Offset + d.Y)
  end
 end))
 UIS.InputEnded:Connect(guard(function(i)
  if i.UserInputType == Enum.UserInputType.MouseButton1
   or i.UserInputType == Enum.UserInputType.Touch then
   held = false
  end
 end))
end
drag(panel)
drag(chip)

local function say(t, col)
 pcall(function()
  status.Text = " " .. tostring(t)
  status.TextColor3 = col or MUT
 end)
end

xBtn.MouseButton1Click:Connect(guard(function()
 panel.Visible = false
 chip.Visible = true
 chip.Position = UD2(0, panel.Position.X.Offset, 0, panel.Position.Y.Offset)
end))
chip.MouseButton1Click:Connect(guard(function()
 chip.Visible = false
 panel.Visible = true
 panel.Position = UD2(0, chip.Position.X.Offset, 0, chip.Position.Y.Offset)
end))

STEP = "ready"
say("off", MUT)
log("part 1 loaded")
-- part 2 of 6: humanoid resolve, apply, reassert engine

STEP = "char"
local function currentChar()
 return LP.Character
end

local function resolveHum()
 local char = currentChar()
 if not char then return nil end
 return char:FindFirstChildOfClass("Humanoid")
end

local function hum()
 return resolveHum()
end

local function hasChar()
 if not currentChar() then return false end
 if not resolveHum() then return false end
 return true
end

STEP = "read"
local function readSpeed()
 local h = hum()
 if not h then return -1 end
 return h.WalkSpeed
end

local function readJump()
 local h = hum()
 if not h then return -1 end
 return h.JumpPower
end

local function stateOf()
 local h = hum()
 if not h then return "none" end
 local ok, st = pcall(function()
  return h:GetState()
 end)
 if not ok or not st then return "none" end
 return tostring(st)
end

STEP = "parse"
local function parseTyped()
 local raw = search.Text
 if not isNumber(raw) then
  return nil
 end
 local n = tonumber(raw)
 if not n then return nil end
 n = clamp(n, CFG.minSpeed, CFG.maxSpeed)
 return n
end

local function typedValid()
 return parseTyped() ~= nil
end

STEP = "apply"
local function applySpeed(n)
 local h = hum()
 if not h then return false end
 local ok = pcall(function()
  h.WalkSpeed = n
 end)
 if ok then
  ST.lastApplied = n
 end
 return ok
end

local function applyStored()
 if not ST.on then return false end
 return applySpeed(ST.speed)
end

STEP = "lock"
local lockConn = nil
local reassertConn = nil

local function lockTick()
 if not ST.alive then return end
 if not ST.on then return end
 if not hasChar() then return end
 local cur = readSpeed()
 if cur ~= ST.speed then
  applySpeed(ST.speed)
  ST.reasserts = ST.reasserts + 1
 end
end

local function startLock()
 if lockConn then return end
 lockConn = RunService.Heartbeat:Connect(guard(lockTick))
end

local function stopLock()
 if not lockConn then return end
 pcall(function() lockConn:Disconnect() end)
 lockConn = nil
end

local function reassertTick()
 if not ST.alive then return end
 if not ST.on then return end
 if not hasChar() then return end
 applySpeed(ST.speed)
 ST.fights = ST.fights + 1
end

local function startReassert()
 if reassertConn then return end
 reassertConn = RunService.Heartbeat:Connect(guard(reassertTick))
end

local function stopReassert()
 if not reassertConn then return end
 pcall(function() reassertConn:Disconnect() end)
 reassertConn = nil
end

STEP = "statehook"
local stateConn = nil

local function bindState()
 if stateConn then
  pcall(function() stateConn:Disconnect() end)
  stateConn = nil
 end
 local h = hum()
 if not h then return end
 stateConn = h.StateChanged:Connect(guard(function()
  if not ST.on then return end
  applyStored()
 end))
end

local function unbindState()
 if not stateConn then return end
 pcall(function() stateConn:Disconnect() end)
 stateConn = nil
end

STEP = "animhook"
local animConns = {}

local function clearAnimHooks()
 for _, c in ipairs(animConns) do
  pcall(function() c:Disconnect() end)
 end
 animConns = {}
end

local function bindAnimHooks()
 clearAnimHooks()
 local char = currentChar()
 if not char then return end
 local h = hum()
 if not h then return end
 local animator = h:FindFirstChildOfClass("Animator")
 if not animator then return end
 local ok = pcall(function()
  local c = animator.AnimationPlayed:Connect(guard(function()
   if not ST.on then return end
   applyStored()
  end))
  table.insert(animConns, c)
 end)
 if not ok then note("anim hook") end
end

STEP = "toolhook"
local toolConn = nil

local function bindToolHook()
 if toolConn then
  pcall(function() toolConn:Disconnect() end)
  toolConn = nil
 end
 local char = currentChar()
 if not char then return end
 local ok = pcall(function()
  toolConn = char.ChildAdded:Connect(guard(function(child)
   if not ST.on then return end
   if child:IsA("Tool") then
    task.wait(0.05)
    applyStored()
   end
  end))
 end)
 if not ok then note("tool hook") end
end

STEP = "seatwatch"
local function seatedNow()
 local h = hum()
 if not h then return false end
 local ok, st = pcall(function()
  return h:GetState()
 end)
 if not ok or not st then return false end
 return st == Enum.HumanoidStateType.Seated
end

local function leaveSeat()
 local h = hum()
 if not h then return false end
 local ok = pcall(function()
  h.Sit = false
 end)
 return ok
end

STEP = "seton"
local function setOn()
 local n = parseTyped()
 if not n then
  say("put a number in the bar", C3(255, 190, 130))
  return false
 end
 if not hasChar() then
  say("no character yet", C3(255, 190, 130))
  return false
 end
 ST.speed = n
 ST.on = true
 ST.onAt = nowT()
 ST.reasserts = 0
 ST.fights = 0
 applySpeed(ST.speed)
 startLock()
 startReassert()
 bindState()
 bindAnimHooks()
 bindToolHook()
 pcall(function()
  mainBtn.BackgroundColor3 = ON
  mainBtn.Text = "active " .. round(ST.speed)
  pStroke.Color = ON
  pStroke.Thickness = 2
  sStroke.Color = ON
 end)
 say("speed " .. round(ST.speed), ON)
 return true
end

local function setOff()
 ST.on = false
 stopLock()
 stopReassert()
 unbindState()
 clearAnimHooks()
 pcall(function()
  mainBtn.BackgroundColor3 = COL
  mainBtn.Text = "activate"
  pStroke.Color = C3(70, 78, 92)
  pStroke.Thickness = 1
  sStroke.Color = C3(58, 64, 76)
 end)
 say("off", MUT)
end

STEP = "toggle"
local function toggle()
 if ST.busy then return end
 ST.busy = true
 local ok = pcall(function()
  if ST.on then
   setOff()
  else
   setOn()
  end
 end)
 if not ok then note("toggle") end
 task.wait(0.1)
 ST.busy = false
end

mainBtn.MouseButton1Click:Connect(guard(toggle))

STEP = "typing"
search:GetPropertyChangedSignal("Text"):Connect(guard(function()
 ST.typed = search.Text
 if not ST.on then return end
 local n = parseTyped()
 if not n then return end
 ST.speed = n
 applySpeed(n)
 pcall(function()
  mainBtn.Text = "active " .. round(n)
 end)
 say("speed " .. round(n), ON)
end))

STEP = "part2ready"
say("off", MUT)
log("part 2 loaded")-- part 3 of 6: respawn chain, rebind, fight counters, seat and jump handling

STEP = "respawn"
local function rebindAll()
 if not ST.on then return end
 applyStored()
 bindState()
 bindAnimHooks()
 bindToolHook()
end

local function respawnRecover()
 if not ST.on then return end
 local waited = 0
 while waited < 6 do
  task.wait(0.1)
  waited = waited + 0.1
  if hasChar() then break end
 end
 if not hasChar() then
  say("character missing", C3(255, 180, 120))
  return
 end
 rebindAll()
 applyStored()
 say("reapplied after respawn", ON)
end

LP.CharacterAdded:Connect(guard(function()
 if ST.on then
  task.spawn(guard(respawnRecover))
 end
end))

LP.CharacterRemoving:Connect(guard(function()
 stopLock()
 stopReassert()
 unbindState()
 clearAnimHooks()
 ST.lastApplied = -1
end))

STEP = "fightcount"
local function noteFight()
 ST.fights = ST.fights + 1
 if ST.fights > 500 then
  ST.fights = 0
 end
end

local function fightSummary()
 local a = ST.reasserts
 local f = ST.fights
 ST.reasserts = 0
 ST.fights = 0
 if a > 0 or f > 0 then
  return "kept " .. a .. "/" .. f
 end
 return "steady"
end

STEP = "seatlogic"
local function handleSeat()
 if not ST.on then return end
 if not seatedNow() then return end
 applyStored()
end

local function handleUnseat()
 if not ST.on then return end
 task.wait(0.1)
 applyStored()
end

local function bindSeatHooks()
 local h = hum()
 if not h then return end
 pcall(function()
  h.Seated:Connect(guard(handleSeat))
 end)
 pcall(function()
  h.SeatSit:Connect(guard(handleSeat))
 end)
end

STEP = "jump"
local function storeJump()
 local h = hum()
 if not h then return nil end
 local ok, p = pcall(function()
  return h.JumpPower
 end)
 if ok then return p end
 return nil
end

local function applyJumpKeep()
 local h = hum()
 if not h then return end
 local base = storeJump()
 if not base then return end
 if base < 50 then
  pcall(function()
   h.JumpPower = 50
  end)
 end
end

STEP = "zeroguard"
local zeroHits = 0

local function zeroGuard()
 if not ST.on then return end
 if not hasChar() then return end
 local cur = readSpeed()
 if cur == 0 then
  zeroHits = zeroHits + 1
  if zeroHits > 2 then
   zeroHits = 0
   applyStored()
   say("unstuck from zero", C3(255, 200, 140))
  end
 else
  zeroHits = 0
 end
end

STEP = "slowguard"
local slowHits = 0

local function slowGuard()
 if not ST.on then return end
 if not hasChar() then return end
 local cur = readSpeed()
 if cur > 0 and cur < ST.speed * 0.5 then
  slowHits = slowHits + 1
  if slowHits > 3 then
   slowHits = 0
   applyStored()
  end
 else
  slowHits = 0
 end
end

STEP = "highguard"
local highHits = 0

local function highGuard()
 if not ST.on then return end
 if not hasChar() then return end
 local cur = readSpeed()
 if cur > ST.speed * 2 then
  highHits = highHits + 1
  if highHits > 3 then
   highHits = 0
   applyStored()
  end
 else
  highHits = 0
 end
end

STEP = "verify"
local function verifySpeed()
 local cur = readSpeed()
 if cur < 0 then return "no hum" end
 if cur == ST.speed then return "match" end
 return "drift " .. cur
end

local function selfCheck()
 local issues = {}
 if not hasChar() then table.insert(issues, "no char") end
 if not hum() then table.insert(issues, "no hum") end
 if not typedValid() then table.insert(issues, "bad number") end
 if #issues == 0 then return true, "ok" end
 return false, table.concat(issues, ", ")
end

STEP = "recover"
local function recover()
 local ok, why = selfCheck()
 if ok then return true end
 say("fixing: " .. why, C3(255, 190, 130))
 if not hasChar() then
  local waited = 0
  while waited < 4 and not hasChar() do
   task.wait(0.15)
   waited = waited + 0.15
  end
 end
 if not typedValid() then
  local n = parseTyped()
  if n then ST.speed = n end
 end
 if ST.on and hasChar() then
  rebindAll()
  applyStored()
 end
 return selfCheck()
end

STEP = "loopfix"
local prevSetOnSafe = setOn
setOn = guard(function()
 local ok = recover()
 if not ok then
  say("not ready", C3(255, 170, 120))
 end
 prevSetOnSafe()
end)

STEP = "clampnotice"
local function clampedNote()
 local raw = search.Text
 if not isNumber(raw) then return end
 local n = tonumber(raw)
 if not n then return end
 if n > CFG.maxSpeed then
  say("capped at " .. CFG.maxSpeed, C3(255, 200, 140))
 end
end

search.FocusLost:Connect(guard(clampedNote))

STEP = "part3ready"
say("off", MUT)
log("part 3 loaded")
      -- part 4 of 6: supervised guard loops, guardian, watchdog

STEP = "supervise"
local function supervise(name, body)
 task.spawn(function()
  while ST.alive do
   local ok = pcall(body)
   if not ok and ST.alive then
    note(name .. " loop died")
    task.wait(0.6)
   else
    task.wait(0.04)
   end
  end
 end)
end

STEP = "loops"
supervise("zero", function()
 if not ST.on then return end
 zeroGuard()
 task.wait(0.12)
end)

supervise("slow", function()
 if not ST.on then return end
 slowGuard()
 task.wait(0.2)
end)

supervise("high", function()
 if not ST.on then return end
 highGuard()
 task.wait(0.2)
end)

supervise("seat", function()
 if not ST.on then return end
 handleSeat()
 task.wait(0.3)
end)

supervise("verify", function()
 if not ST.on then return end
 local v = verifySpeed()
 if v ~= "match" then
  applyStored()
 end
 task.wait(0.25)
end)

supervise("jump", function()
 if not ST.on then return end
 applyJumpKeep()
 task.wait(0.7)
end)

supervise("bindwatch", function()
 if not ST.on then return end
 if not hasChar() then return end
 if not stateConn then
  bindState()
 end
 if #animConns == 0 then
  bindAnimHooks()
 end
 task.wait(0.9)
end)

supervise("summary", function()
 if not ST.on then return end
 local s = fightSummary()
 if s ~= "steady" then
  say(s, C3(140, 230, 255))
 end
 task.wait(1.4)
end)

STEP = "guardian"
supervise("guardian", function()
 ST.beat = ST.beat + 1
 if not gui.Parent then
  pcall(function() gui.Parent = CORE end)
 end
 if not panel.Visible and not chip.Visible then
  panel.Visible = true
 end
 if ST.beat % 7 == 0 then
  repairAll()
 end
 if ERRS > CFG.errBudget then
  ERRS = 0
  ST.busy = false
  say("recovered", ON)
 end
 if ST.on and mainBtn.BackgroundColor3 ~= ON then
  mainBtn.BackgroundColor3 = ON
  mainBtn.Text = "active " .. round(ST.speed)
 end
 if not ST.on and mainBtn.BackgroundColor3 ~= COL then
  mainBtn.BackgroundColor3 = COL
  mainBtn.Text = "activate"
 end
 if not ST.on and status.Text == " off" and ST.beat % 12 == 0 then
  local n = parseTyped()
  if n then
   say("ready: " .. round(n), MUT)
  end
 end
 task.wait(CFG.guardTick)
end)

STEP = "watchdog"
supervise("watchdog", function()
 if ST.busy and nowT() - ST.onAt > 6 then
  ST.busy = false
 end
 if ST.on and not hasChar() then
  say("waiting for character", C3(255, 210, 140))
 end
 if ST.on and ST.speed ~= ST.lastApplied then
  applyStored()
 end
 if ST.on and ST.reasserts > 400 then
  ST.reasserts = 0
 end
 task.wait(0.8)
end)

STEP = "idle"
supervise("idle", function()
 if ST.on then return end
 if not typedValid() then
  if status.Text == "" then
   say("off", MUT)
  end
 end
 task.wait(0.6)
end)

STEP = "hint"
supervise("hint", function()
 if ST.on then return end
 if search.Text == "" then
  if ST.beat % 20 == 0 then
   say("type a number, then activate", MUT)
  end
 end
 task.wait(0.7)
end)

STEP = "part4ready"
say("off", MUT)
log("part 4 loaded")
      -- part 5 of 6: protection layer

STEP = "protect"
local PROT = {
 unlocks = 0,
 lastTap = 0,
 lastRepair = 0,
 resets = 0,
}

local function touchTap()
 PROT.lastTap = nowT()
end

local function tapBlocked()
 if nowT() - PROT.lastTap < 0.18 then
  PROT.unlocks = PROT.unlocks + 1
  return true
 end
 return false
end

local function unstick()
 ST.busy = false
 PROT.unlocks = PROT.unlocks + 1
 say("unstuck", C3(255, 200, 140))
end

STEP = "budget"
local function budgetTick()
 if ERRS > CFG.errBudget then
  ERRS = 0
  PROT.resets = PROT.resets + 1
  ST.busy = false
  if ST.on then
   pcall(applyStored)
  end
  say("soft reset", C3(255, 190, 130))
 end
end

STEP = "repaircover"
onRepair("search", function()
 if search and search.Parent ~= searchWrap then
  search.Parent = searchWrap
 end
end)
onRepair("mainBtn", function()
 if mainBtn and mainBtn.Parent ~= panel then
  mainBtn.Parent = panel
 end
end)
onRepair("status", function()
 if status and status.Parent ~= panel then
  status.Parent = panel
 end
end)
onRepair("searchWrap", function()
 if searchWrap and searchWrap.Parent ~= panel then
  searchWrap.Parent = panel
 end
end)

STEP = "kepttext"
local function keepText()
 if ST.on then return end
 local t = search.Text
 if t ~= "" then
  ST.typed = t
 end
end

local function restoreText()
 if search.Text == "" and ST.typed ~= "" then
  search.Text = ST.typed
 end
end

STEP = "buttonlock"
local prevToggle = toggle
toggle = guard(function()
 touchTap()
 if tapBlocked() then return end
 if ST.busy then
  unstick()
  return
 end
 prevToggle()
end)

STEP = "textheal"
local function healText()
 if not ST.on then return end
 local raw = search.Text
 if isNumber(raw) then
  local n = tonumber(raw)
  if n then
   n = clamp(n, CFG.minSpeed, CFG.maxSpeed)
   if n ~= ST.speed then
    ST.speed = n
    applyStored()
   end
  end
  return
 end
 if raw == "" then return end
 local cleaned = string.gsub(raw, "[^%d%.]", "")
 if cleaned ~= raw then
  search.Text = cleaned
 end
end

STEP = "busyheal"
local function busyHeal()
 if not ST.busy then return end
 if nowT() - ST.onAt < 2.5 then return end
 ST.busy = false
end

STEP = "panic"
local function panic()
 if not ST.on then return end
 if not hasChar() then return end
 local cur = readSpeed()
 if cur <= 0 then
  applyStored()
  say("panic reapply", C3(255, 170, 130))
 end
end

STEP = "protloops"
supervise("budget", function()
 budgetTick()
 task.wait(0.7)
end)

supervise("busy", function()
 busyHeal()
 task.wait(0.5)
end)

supervise("text", function()
 healText()
 task.wait(0.6)
end)

supervise("panic", function()
 panic()
 task.wait(1.1)
end)

supervise("protstate", function()
 if ST.on then
  if mainBtn.Text ~= "active " .. round(ST.speed) then
   pcall(function()
    mainBtn.Text = "active " .. round(ST.speed)
   end)
  end
 else
  if mainBtn.Text ~= "activate" then
   pcall(function()
    mainBtn.Text = "activate"
   end)
  end
 end
 task.wait(0.9)
end)

STEP = "hidehooks"
xBtn.MouseButton1Click:Connect(guard(function()
 keepText()
end))

chip.MouseButton1Click:Connect(guard(function()
 restoreText()
end))

STEP = "guistorm"
local stormCount = 0

local function guiStorm()
 if not gui.Parent then
  pcall(function() gui.Parent = CORE end)
  stormCount = stormCount + 1
  if stormCount > 6 then
   stormCount = 0
   say("gui restored", C3(255, 200, 140))
  end
 end
end

supervise("guistorm", function()
 guiStorm()
 task.wait(0.55)
end)

STEP = "part5ready"
say("off", MUT)
log("part 5 loaded")
      -- part 6 of 6: teardown, restore, destroy

STEP = "base"
ST.baseSpeed = nil

local function captureBase()
 local h = hum()
 if not h then return end
 local ok, v = pcall(function()
  return h.WalkSpeed
 end)
 if ok and type(v) == "number" and v > 0 then
  ST.baseSpeed = v
 end
end

captureBase()

local function restoreSpeed()
 local h = hum()
 if not h then return end
 local target = ST.baseSpeed or 16
 pcall(function()
  h.WalkSpeed = target
 end)
end

STEP = "clearing"
local function clearAll()
 stopLock()
 stopReassert()
 unbindState()
 clearAnimHooks()
 if toolConn then
  pcall(function() toolConn:Disconnect() end)
  toolConn = nil
 end
end

STEP = "softoff"
local function softOff()
 if not ST.on then return end
 ST.on = false
 clearAll()
 restoreSpeed()
 pcall(function()
  mainBtn.BackgroundColor3 = COL
  mainBtn.Text = "activate"
  pStroke.Color = C3(70, 78, 92)
  pStroke.Thickness = 1
  sStroke.Color = C3(58, 64, 76)
 end)
 say("off, speed restored", MUT)
end

STEP = "destroy"
local function destroy()
 ST.alive = false
 ST.on = false
 pcall(clearAll)
 pcall(restoreSpeed)
 pcall(function() gui:Destroy() end)
 ENV.BESTSPEED = nil
 log("unloaded")
end
ENV.BESTSPEED = { destroy = destroy, version = VER, off = softOff }

STEP = "safety"
local function safetyOff()
 if not ST.on then return end
 softOff()
end

pcall(function()
 LP.OnTeleport:Connect(guard(safetyOff))
end)

pcall(function()
 UIS.WindowFocused:Connect(guard(function()
  if ST.on and hasChar() then
   applyStored()
  end
 end))
end)

pcall(function()
 UIS.WindowFocusReleased:Connect(guard(function()
  if ST.on and hasChar() then
   applyStored()
  end
 end))
end)

STEP = "reentry"
local function reentry()
 if not ST.alive then return end
 if not ST.on then return end
 if hasChar() then
  applyStored()
 end
end

supervise("reentry", function()
 reentry()
 task.wait(1.2)
end)

STEP = "finalcheck"
local function finalCheck()
 local issues = {}
 if not gui.Parent then table.insert(issues, "gui") end
 if not panel then table.insert(issues, "panel") end
 if not mainBtn then table.insert(issues, "button") end
 if not search then table.insert(issues, "search") end
 if #issues == 0 then
  say("ready", MUT)
  return
 end
 say("missing: " .. table.concat(issues, ", "), C3(255, 170, 120))
end

STEP = "boot"
say("off", MUT)
log("loaded v" .. VER)
task.delay(0.8, guard(finalCheck))
