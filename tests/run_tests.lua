-- Laptop self-check for jun_run.lua: run with  luajit tests/run_tests.lua  from the project folder.
local unpack = unpack or table.unpack -- Lua 5.1 (calculator) and 5.3 (browser preview)
-- Stubs the TI-Nspire API, draws every screen, and lets a simple bot play all 32 levels.

local floor = math.floor
local fails = 0
local function check(ok, m) if not ok then fails = fails + 1 print("FAIL: " .. m) end end

-- strict graphics stub: every call must get numbers/strings, like the real calculator
local gc = {}
local function nums(name, ...)
  for i = 1, select("#", ...) do
    local v = select(i, ...)
    assert(type(v) == "number" and v == v, name .. " arg " .. i .. " is " .. tostring(v))
  end
end
function gc:setColorRGB(r, g, b) nums("setColorRGB", r, g, b) assert(r >= 0 and r <= 255 and g >= 0 and g <= 255 and b >= 0 and b <= 255, "color out of range") end
function gc:fillRect(...) nums("fillRect", ...) end
function gc:drawRect(...) nums("drawRect", ...) end
function gc:fillArc(...) nums("fillArc", ...) end
function gc:fillPolygon(t) assert(type(t) == "table" and #t % 2 == 0) nums("fillPolygon", unpack(t)) end
function gc:setFont(f, s, z) assert(type(f) == "string" and type(s) == "string") nums("setFont", z) end
function gc:drawString(s, x, y, a) assert(type(s) == "string", "drawString text") nums("drawString", x, y) end
function gc:getStringWidth(s) return 6 * #s end

platform = {window = {invalidate = function() end, width = function() return 318 end, height = function() return 212 end}}
timer = {start = function() end, stop = function() end}
on = {}
dofile("jun_run.lua")
local J = JUNRUN
on.construction()
on.paint(gc)

check(#J.levels >= 31, "need 31+ levels, have " .. #J.levels)

-- bot: run right, jump at walls, gaps and lava
local function bot(i)
  JUNRUN_GOD = true
  J.load(i)
  local best, since = 0, 0
  for f = 1, 9000 do
    local st, p = J.get()
    if st == "clear" then JUNRUN_GOD = nil return true, f end
    if st ~= "play" then JUNRUN_GOD = nil return false, "state " .. st .. " at x=" .. floor(p.x / 16) end
    if f % 3 == 0 then on.arrowKey("right") end
    local fc = floor((p.x + p.w + 6) / 16) + 1
    local wall, gap = false, true
    for r = floor(p.y / 16) + 1, floor((p.y + p.h - 0.01) / 16) + 1 do
      if J.solid[J.tile(fc, r)] then wall = true end
    end
    for r = floor((p.y + p.h) / 16) + 1, 13 do
      local t = J.tile(fc, r)
      if J.solid[t] or t == "=" then gap = false break end
    end
    if p.ground and (wall or gap) then on.arrowKey("up") end
    on.timer()
    if f % 7 == 0 then on.paint(gc) end
    if p.x > best + 1 then best, since = p.x, 0 else since = since + 1 end
    if since > 400 then JUNRUN_GOD = nil return false, "stuck at col " .. floor(p.x / 16) end
  end
  JUNRUN_GOD = nil
  return false, "timeout"
end

for i = 1, #J.levels do
  local ok, info = bot(i)
  check(ok, "level " .. i .. " (" .. J.levels[i].name .. ") not finishable by bot: " .. tostring(info))
end

-- title secrets: konami code and typing "jun"
J.set("state", "title")
local before = select(4, J.get())
for _, k in ipairs({"up","up","down","down","left","right","left","right"}) do on.arrowKey(k) end
on.charIn("j") on.charIn("u") on.charIn("n")
local _, _, _, eggs = J.get()
check(eggs - before == 2, "title codes should give 2 eggs, got " .. (eggs - before))

-- egg 2: bump the hidden block in 1-1 (col 41, row 7 zero-based)
J.load(1)
local _, p = J.get()
p.x, p.y = 41 * 16 + 3, 11 * 16 - p.h
on.arrowKey("up")
for _ = 1, 40 do on.timer() end
check(J.tile(41, 3) == "o", "1-1 HI coins should appear after bumping the hidden block")

-- egg 3: warp tube in 2-3 leads to Coin Heaven
J.load(8)
_, p = J.get()
p.x, p.y = 40 * 16 + 4, 9 * 16 - p.h
for _ = 1, 5 do on.timer() end
on.arrowKey("down")
local _, _, lvl = J.get()
check(lvl == 31, "warp in 2-3 should go to level 31, went to " .. tostring(lvl))

-- egg 8: warp in 6-5 to credits, then the ending
J.load(30)
_, p = J.get()
p.x, p.y = 90 * 16 + 4, 9 * 16 - p.h
for _ = 1, 5 do on.timer() end
on.arrowKey("down")
_, _, lvl = J.get()
check(lvl == 32, "warp in 6-5 should go to level 32")
check(bot(32), "credits level should finish")
for _ = 1, 80 do on.timer() end
local st = J.get()
check(st == "end", "credits flag should show the ending, got " .. st)
on.paint(gc)

-- egg 5 room exists in 4-4 behind the fake wall
check(J.levels[19].egg == 5, "4-4 has egg 5")


-- egg 4: in 3-2 stand on the brown blocks, bump the hidden block, climb on it, jump to the sky secret
J.load(12)
_, p = J.get()
p.x, p.y = 31 * 16 + 3, 7 * 16 - p.h
for _ = 1, 3 do on.timer() end
on.arrowKey("up")
for _ = 1, 40 do on.timer() end
check(J.tile(32, 5) == "u", "3-2 hidden block should appear")
p.x, p.y = 31 * 16 + 3, 4 * 16 - p.h
for _ = 1, 3 do on.timer() end
local e0 = select(4, J.get())
on.arrowKey("up")
for _ = 1, 30 do on.timer() end
check(select(4, J.get()) == e0 + 1, "3-2 sky secret should give an egg")

-- egg 5: in 4-4 walk left through the fake wall into the treasure room
J.load(19)
_, p = J.get()
p.x, p.y = 56 * 16 + 2, 11 * 16 - p.h
e0 = select(4, J.get())
for f = 1, 200 do if f % 3 == 0 then on.arrowKey("left") end on.timer() end
check(select(4, J.get()) == e0 + 1, "4-4 fake wall room should give an egg")

-- egg 7: stand still in 5-5 for 10 seconds
J.load(25)
e0 = select(4, J.get())
JUNRUN_GOD = true -- the first Blob walks into a standing player
for _ = 1, 420 do on.timer() end
JUNRUN_GOD = nil
check(select(4, J.get()) == e0 + 1, "5-5 idle sun should give an egg")
on.paint(gc)

-- every screen draws
for _, s in ipairs({"pause", "over", "title"}) do J.set("state", s) on.paint(gc) end

_, _, _, eggs = J.get()
print("eggs found by tests: " .. eggs .. "/8")
print(fails == 0 and "ALL TESTS PASSED" or (fails .. " FAILURE(S)"))
os.exit(fails == 0 and 0 or 1)
