platform.apiLevel = "2.0"
-- JUN RUN: an original platformer for the TI-Nspire CX / CX II (Lua).
-- Jun is late for the fireworks at Namsan Tower. Run across 6 worlds to get there!

local floor, max, min, sin, abs = math.floor, math.max, math.min, math.sin, math.abs
local SW, SH, TS, ROWS = 318, 212, 16, 13
local GRAV, JUMPV, MAXV = 0.38, -6.6, 2.6
local HOLD = 14 -- Nspire Lua only reports key presses/repeats, never "held", so a press keeps Jun running this many frames

local WORLDS = {
  {name="Han River Park", sky={120,195,255}, top={70,205,90},   dirt={150,95,45},  deco={95,175,95}},
  {name="Sand Dunes",     sky={255,215,150}, top={245,195,95},  dirt={205,140,65}, deco={225,160,80}},
  {name="Frozen Peak",    sky={195,235,255}, top={245,250,255}, dirt={120,185,230},deco={230,245,255}, ice=true},
  {name="Crystal Cave",   sky={45,25,70},    top={150,95,210},  dirt={85,55,125},  deco={110,70,170}},
  {name="Cloud Kingdom",  sky={255,190,225}, top={255,255,255}, dirt={205,225,255},deco={255,235,248}},
  {name="Volcano Fort",   sky={70,15,15},    top={120,105,105}, dirt={60,45,45},   deco={110,35,25}},
  {name="Secret",         sky={255,240,160}, top={255,210,0},   dirt={225,170,0},  deco={255,250,210}},
}

-- Level building blocks. Columns/rows are 0-based; the ground is rows 11-12.
-- Tiles: # ground  B brick  ? coin block  K kimbap block  G ginseng block  H hidden block  U hidden 1-up
--        o coin  h secret coin  ^ spikes  = cloud  T tube  W warp tube  F flag  X fake wall  L lava  * secret
--        e Blob  s Spiker  f Flapper  b Bouncer
local function S(c, r, s) return {"S", c, r, s} end
local function T(c, h) return {"T", c, h} end
local function Wp(c, h) return {"W", c, h} end
local function ST(c, h, d) return {"ST", c, h, d} end
local function R(c, r, w, h, ch) return {"R", c, r, w, h, ch} end
local function F(c) return {"F", c} end

local LEVELS = {
  -- WORLD 1: Han River Park
  {len=80, gaps={{24,3},{52,3}}, egg=2, ops={S(9,7,"B?BKB"), S(16,10,"e"), T(19,2), S(24,7,"ooo"), ST(30,3,1), ST(33,3,-1),
    S(38,10,"e"), S(41,7,"H"), S(40,2,"h.h.h"), S(40,3,"h.h.h"), S(40,4,"hhh.h"), S(40,5,"h.h.h"), S(40,6,"h.h.h"),
    S(46,10,"e"), S(48,7,"?"), S(56,10,"e.e"), T(62,3), S(66,10,"e"), ST(69,4,1), F(76)}},
  {len=90, gaps={{20,2},{44,4},{70,3}}, ops={S(8,7,"?B?"), S(12,10,"e"), S(26,8,"BBBBB"), S(26,7,"o.o.o"), S(30,10,"e"),
    S(36,6,"f"), S(44,6,"oooo"), T(50,2), S(53,10,"e"), T(56,3), S(60,7,"K"), S(64,5,"f"), S(66,10,"ee"), ST(75,3,1), F(84)}},
  {len=100, gaps={{14,3},{30,4},{48,4},{64,3},{80,4}}, ops={S(14,8,"ooo"), S(22,7,"B?B"), S(25,10,"e"), S(38,8,"BBB"),
    S(39,7,"o"), S(42,10,"e"), S(48,7,"oooo"), S(55,7,"?K?"), S(58,10,"e"), S(64,8,"=="), S(70,6,"f"), S(73,10,"e.e"),
    S(80,7,"oooo"), T(87,2), F(94)}},
  {len=90, gaps={{32,3},{41,2},{68,4}}, ops={T(10,2), S(13,10,"e"), T(16,3), S(19,10,"e"), T(22,2), S(27,7,"B?B?B"),
    ST(38,3,1), ST(43,3,-1), S(50,10,"e"), S(52,6,"f"), T(56,3), S(60,10,"ee"), S(64,7,"?G?"), S(68,7,"oooo"),
    S(76,10,"e"), ST(78,3,1), F(85)}},
  {len=100, gaps={{18,3},{40,4},{62,3},{78,4}}, ops={S(8,7,"?BKB?"), S(12,10,"e"), S(15,10,"e"), S(22,8,"BBB"),
    S(26,10,"e"), S(30,5,"f"), T(34,3), S(44,7,"BBBB"), S(44,6,"oooo"), S(50,10,"e.e.e"), S(56,4,"f"), S(66,7,"?"),
    S(68,10,"e"), T(72,2), S(78,7,"oooo"), S(84,10,"ee"), ST(88,4,1), F(95)}},
  -- WORLD 2: Sand Dunes
  {len=90, gaps={{20,3},{50,3}}, ops={S(10,10,"^^"), S(14,7,"?"), S(24,10,"s"), T(28,2), S(32,7,"B?B"), S(36,10,"e"),
    S(42,10,"^^^"), S(46,6,"f"), S(56,10,"s"), ST(60,3,1), ST(63,3,-1), S(68,7,"K"), S(72,10,"e.s"), S(80,10,"^"), F(85)}},
  {len=95, gaps={{30,4},{64,3}}, ops={R(14,10,7,1,"#"), R(15,9,5,1,"#"), R(16,8,3,1,"#"), S(17,7,"o"), S(25,10,"e"),
    S(30,7,"oooo"), S(38,10,"s"), S(42,7,"?B?B?"), S(48,10,"ee"), R(54,10,7,1,"#"), R(55,9,5,1,"#"), R(56,8,3,1,"#"),
    S(57,7,"o"), S(70,10,"^^^"), S(75,10,"s"), T(80,3), F(89)}},
  {len=100, gaps={{18,3},{55,4},{78,3}}, egg=3, warp=31, ops={S(8,7,"B?B"), S(12,10,"s"), T(24,2), S(28,10,"e"), T(32,3),
    S(36,10,"e"), Wp(40,2), S(40,6,"oo"), T(46,3), S(50,10,"s"), S(55,7,"oooo"), S(62,7,"?K?"), S(66,10,"ee"),
    S(72,10,"^^"), S(84,10,"s"), ST(88,3,1), F(94)}},
  {len=95, gaps={{10,3},{36,4},{58,3}}, ops={S(14,10,"e"), R(20,9,8,2,"#"), S(22,8,"s"), S(30,10,"^^"), S(36,7,"oooo"),
    S(42,7,"?G?"), R(48,8,6,3,"#"), S(50,7,"s"), S(62,10,"e.e"), S(68,6,"f"), T(72,3), S(76,10,"s"), ST(82,3,1), F(90)}},
  {len=105, gaps={{14,3},{34,4},{58,4},{80,3}}, ops={S(8,10,"s"), S(18,7,"B?BKB"), S(22,10,"e"), S(26,10,"^^^"), T(30,2),
    S(34,7,"oooo"), S(40,10,"s.s"), S(46,5,"f"), R(50,9,5,2,"#"), S(52,8,"e"), S(58,7,"oooo"), S(64,10,"^^"), S(68,7,"?"),
    S(70,10,"s"), T(74,3), S(84,10,"ee"), S(90,10,"^^^"), ST(94,4,1), F(101)}},
  -- WORLD 3: Frozen Peak (slippery!)
  {len=90, gaps={{16,3},{36,3},{60,4}}, ops={S(10,10,"b"), S(20,7,"?B?"), S(26,10,"e"), T(30,2), S(40,10,"b"),
    S(44,7,"BKB"), S(50,10,"e.e"), S(60,7,"oooo"), S(66,10,"b"), ST(72,3,1), ST(75,3,-1), S(80,10,"e"), F(86)}},
  {len=95, gaps={{14,3},{44,4},{66,3}}, egg=4, ops={S(10,10,"e"), S(20,7,"?"), S(24,10,"b"), S(28,7,"uuuuu"), S(31,4,"H"),
    S(29,1,"ooooo"), S(31,0,"*"), S(36,10,"e"), S(44,7,"oooo"), S(50,7,"B?B"), S(54,10,"b.e"), T(60,3), S(70,10,"b"),
    S(76,7,"K"), S(80,10,"e"), ST(84,3,1), F(91)}},
  {len=100, gaps={{20,4},{30,4},{40,4},{55,3},{70,4}}, ops={S(10,7,"?"), S(14,10,"e"), S(26,10,"e"), S(36,10,"b"),
    S(44,7,"BB?BB"), S(46,10,"e"), S(50,5,"f"), S(58,7,"K"), S(62,10,"b"), S(70,7,"oooo"), T(78,2), S(82,10,"e.e"),
    ST(88,3,1), F(95)}},
  {len=95, gaps={{26,4},{50,3},{66,4}}, ops={S(8,10,"b"), ST(14,3,1), ST(17,3,-1), S(22,10,"b"), S(26,6,"oooo"),
    S(34,7,"?K?"), S(38,10,"b.b"), T(44,3), S(54,10,"e"), R(58,9,5,2,"#"), S(60,8,"b"), S(66,7,"oooo"), S(74,10,"e"),
    S(78,7,"B?B"), ST(84,4,1), F(91)}},
  {len=105, gaps={{12,3},{28,4},{46,4},{64,3},{82,4}}, ops={S(8,7,"?B?"), S(18,10,"b"), S(22,10,"e"), T(34,2),
    S(38,10,"b"), S(41,6,"f"), S(46,7,"oooo"), S(52,7,"BKB"), S(56,10,"e.b"), R(68,9,6,2,"#"), S(70,8,"e"), S(76,4,"f"),
    S(82,7,"oooo"), S(88,10,"b.b"), ST(94,4,1), F(101)}},
  -- WORLD 4: Crystal Cave
  {len=90, ceiling=true, gaps={{18,3},{42,4},{66,3}}, ops={S(10,7,"?B?"), S(14,10,"e"), R(24,1,8,3,"#"), S(28,10,"s"),
    S(34,7,"BKB"), S(38,10,"e"), S(42,7,"oooo"), T(50,3), S(54,10,"s.e"), S(60,6,"f"), S(72,7,"?"), S(76,10,"e"),
    ST(80,3,1), F(86)}},
  {len=95, ceiling=true, gaps={{14,3},{40,4},{60,3},{76,4}}, ops={S(8,7,"?"), R(20,1,15,5,"#"), S(25,10,"e"), S(30,10,"s"),
    S(40,7,"oooo"), S(46,7,"?G?"), S(50,10,"e.e"), R(52,1,10,4,"#"), S(56,10,"s"), S(66,10,"b"), S(70,7,"BKB"),
    S(82,10,"e"), ST(84,3,1), F(91)}},
  {len=100, ceiling=true, gaps={{30,4},{62,3},{84,3}}, ops={S(12,10,"^^^"), S(20,7,"?B?"), S(24,10,"s"), S(30,7,"oooo"),
    S(38,10,"^^"), S(42,10,"e"), T(46,3), S(52,10,"^^^"), S(57,10,"s"), S(68,7,"BKB"), S(72,10,"e.s"), S(78,10,"^^"),
    S(90,10,"e"), F(95)}},
  {len=100, ceiling=true, gaps={{14,3},{64,4},{82,3}}, egg=5, ops={S(8,7,"?B?"), S(18,10,"e"), S(24,7,"BKB"), S(28,10,"s"),
    ST(34,6,1), R(40,5,16,6,"#"), R(43,7,10,4,"."), R(53,9,3,2,"X"), R(44,8,8,2,"o"), S(44,10,"*"), S(44,3,"oooo"),
    S(60,10,"e"), S(64,7,"oooo"), S(70,7,"?"), S(74,10,"s.e"), T(78,2), S(88,10,"b"), ST(90,3,1), F(96)}},
  {len=110, ceiling=true, gaps={{12,3},{26,4},{44,4},{62,3},{78,4},{94,3}}, ops={S(8,10,"e"), S(16,7,"?BKB?"),
    S(20,10,"s"), S(32,10,"b"), S(36,6,"f"), T(38,3), S(44,7,"oooo"), S(50,10,"s.e"), R(54,1,6,4,"#"), S(56,10,"e"),
    S(66,7,"B?B"), S(70,10,"s"), S(74,5,"f"), S(78,7,"oooo"), S(84,10,"b.s"), T(90,2), S(98,10,"e"), ST(100,4,1), F(106)}},
  -- WORLD 5: Cloud Kingdom
  {len=95, gaps={{12,4},{24,4},{38,3},{52,4},{66,4},{80,3}}, ops={S(8,7,"?"), S(18,10,"e"), S(20,6,"f"), S(30,7,"?K?"),
    S(33,10,"e"), S(44,5,"f"), S(46,10,"b"), S(52,7,"oooo"), S(58,10,"e"), S(60,7,"BB?BB"), S(72,10,"e.b"), S(76,4,"f"),
    S(86,10,"e"), F(91)}},
  {len=100, gaps={{14,3},{22,4},{30,4},{46,4},{60,3},{72,4}}, ops={S(22,8,"===="), S(30,8,"===="), S(30,7,"oooo"),
    S(10,10,"e"), S(18,10,"b"), S(26,10,"e"), S(36,7,"?G?"), S(40,10,"e.e"), S(46,7,"oooo"), S(50,5,"f"), S(54,10,"b"),
    S(64,7,"BKB"), S(68,10,"e"), S(78,10,"b"), S(80,6,"f"), ST(86,3,1), F(94)}},
  {len=100, gaps={{16,4},{34,4},{52,4},{70,4}}, ops={S(10,6,"f"), S(20,7,"?B?"), S(24,5,"f"), S(28,10,"e"), S(34,7,"oooo"),
    S(40,4,"f"), S(44,7,"f"), S(46,10,"b"), S(58,7,"BKB"), S(62,5,"f"), S(64,10,"e"), S(70,6,"oooo"), S(76,7,"f"),
    S(80,10,"e.b"), S(84,4,"f"), ST(88,3,1), F(95)}},
  {len=100, gaps={{30,4},{36,4},{42,4},{64,4},{86,3}}, ops={R(30,8,20,1,"="), R(30,7,20,1,"o"), S(10,7,"?K?"), S(16,10,"b"),
    S(20,5,"f"), S(26,10,"e"), S(34,10,"e"), S(40,10,"e"), S(54,10,"b"), S(58,7,"B?B"), S(64,7,"oooo"), S(70,10,"e.e"),
    S(74,5,"f"), T(80,3), S(90,10,"b"), F(95)}},
  {len=105, gaps={{12,4},{24,4},{40,4},{56,4},{72,4},{88,3}}, egg=7, ops={S(8,10,"e"), S(18,7,"?B?B?"), S(20,10,"b"),
    S(28,5,"f"), S(32,10,"e"), S(40,8,"===="), S(40,7,"oooo"), S(46,7,"BKB"), S(50,10,"e.b"), S(56,7,"oooo"), S(62,4,"f"),
    S(66,10,"e"), S(72,7,"oooo"), S(78,7,"?G?"), S(82,10,"b.e"), S(92,10,"e"), ST(95,4,1), F(101)}},
  -- WORLD 6: Volcano Fort (the pits are lava!)
  {len=95, lava=true, gaps={{14,3},{30,4},{50,3},{68,4}}, ops={S(8,7,"?"), S(18,10,"s"), S(22,7,"BKB"), S(26,10,"e"),
    T(36,2), S(40,10,"^^"), S(44,10,"b"), S(54,7,"?B?"), S(58,10,"s.e"), S(62,5,"f"), S(74,10,"^^^"), S(80,10,"e"),
    ST(84,3,1), F(91)}},
  {len=100, lava=true, ceiling=true, gaps={{12,4},{28,4},{44,3},{60,4},{76,4}}, ops={S(8,10,"e"), S(18,7,"?B?"),
    S(22,10,"s"), S(34,7,"BKB"), S(38,10,"b"), S(48,10,"^^"), S(52,10,"s"), S(56,6,"f"), S(66,7,"?G?"), S(70,10,"e.s"),
    S(82,10,"b"), S(86,10,"^^"), ST(89,3,1), F(96)}},
  {len=105, lava=true, gaps={{10,4},{18,4},{26,4},{40,4},{48,4},{62,4},{78,4},{90,3}}, ops={S(15,7,"o"), S(23,7,"o"),
    S(30,7,"?K?"), S(34,10,"s"), S(44,7,"oooo"), S(44,10,"e"), S(52,7,"BB?BB"), S(56,10,"b"), S(58,5,"f"), S(66,10,"s"),
    S(70,7,"?"), S(72,10,"e.b"), S(82,10,"s"), S(86,6,"f"), ST(95,3,1), F(101)}},
  {len=100, lava=true, gaps={{16,3},{36,4},{60,3},{78,4}}, ops={S(8,7,"?B?"), S(12,10,"s"), R(22,9,8,2,"#"), S(24,8,"^^"),
    S(32,10,"b"), S(42,7,"BKB"), S(46,10,"s.s"), R(50,8,6,3,"#"), S(52,7,"e"), S(64,10,"^^^"), S(68,10,"b"), S(70,6,"f"),
    T(72,3), S(84,10,"s"), ST(88,4,1), F(96)}},
  {len=108, lava=true, warp=32, next="end", gaps={{12,3},{24,4},{38,4},{52,3},{66,4},{80,4}}, ops={S(8,7,"?K?"),
    S(16,10,"s"), S(20,10,"e"), S(24,7,"oooo"), S(30,5,"f"), S(34,10,"b"), T(44,3), S(48,10,"s.s"), S(56,7,"B?BGB"),
    S(60,10,"e"), S(62,10,"^^"), S(66,7,"oooo"), S(72,10,"s"), S(76,4,"f"), S(86,10,"e.b"), Wp(90,2), ST(94,4,1), F(102)}},
  -- SECRET LEVELS
  {name="Coin Heaven", w=7, len=70, next=9, ops={R(5,9,55,2,"o"), R(10,8,8,1,"="), R(10,7,8,1,"o"), R(26,8,8,1,"="),
    R(26,7,8,1,"o"), S(44,7,"?????"), F(64)}},
  {name="Secret Credits", w=7, len=44, egg=8, next="end", ops={S(3,10,"*"), R(8,9,24,2,"o"), F(38)},
    text={{60,24,"JUN RUN - SECRET CREDITS ROOM"}, {60,42,"Thanks for playing!"}, {60,60,"Made with Claude Code"},
          {60,78,"Say hi to everyone at the fireworks!"}}},
}
for i = 1, 30 do
  local L = LEVELS[i]
  L.w = floor((i - 1) / 5) + 1
  L.name = L.w .. "-" .. ((i - 1) % 5 + 1)
end

local SOLID = {["#"]=true, B=true, ["?"]=true, K=true, G=true, u=true, T=true, W=true}
local ENEMY = {e=0.6, s=0.5, f=0.8, b=0.7}

local function buildMap(L)
  local m = {}
  for r = 1, ROWS do m[r] = {} for c = 1, L.len do m[r][c] = "." end end
  local function set(c, r, ch) if c >= 0 and c < L.len and r >= 0 and r < ROWS then m[r + 1][c + 1] = ch end end
  for c = 0, L.len - 1 do set(c, 11, "#") set(c, 12, "#") if L.ceiling then set(c, 0, "#") end end
  for _, g in ipairs(L.gaps or {}) do
    for c = g[1], g[1] + g[2] - 1 do set(c, 11, ".") set(c, 12, L.lava and "L" or ".") end
  end
  for _, o in ipairs(L.ops) do
    local k = o[1]
    if k == "S" then
      for i = 1, #o[4] do set(o[2] + i - 1, o[3], o[4]:sub(i, i)) end
    elseif k == "T" or k == "W" then
      for r = 11 - o[3], 10 do set(o[2], r, k) set(o[2] + 1, r, k) end
    elseif k == "ST" then
      for i = 0, o[3] - 1 do
        local h = o[4] > 0 and i + 1 or o[3] - i
        for r = 11 - h, 10 do set(o[2] + i, r, "#") end
      end
    elseif k == "R" then
      for c = o[2], o[2] + o[4] - 1 do for r = o[3], o[3] + o[5] - 1 do set(c, r, o[6]) end end
    elseif k == "F" then
      for r = 3, 10 do set(o[2], r, "F") end
    end
  end
  return m
end

---------------------------------------------------------------- game state
local state, frame, stT = "title", 0, 0
local lvlI, L, world, map, mapW
local p, ents, items, fx = nil, {}, {}, {}
local camX, lives, coins, big = 0, 5, 0, false
local eggs, eggCount = {}, 0
local rainbow, moon, sunOut = false, false, false
local holdDir, holdT, jumpBuf, coyote, idle = 0, 0, 0, 0, 0
local msg, msgT = "", 0
local selWorld, keyLog, typed = 1, "", ""
local timerOn = false

local function tile(c, r)
  if r < 1 or r > ROWS then return "." end
  if c < 1 or c > mapW then return "#" end
  return map[r][c]
end
local function isFloor(t) return SOLID[t] or t == "=" end
local function say(s, t) msg, msgT = s, t or 90 end
local function giveEgg(id)
  if id and not eggs[id] then
    eggs[id] = true
    eggCount = eggCount + 1
    say("EASTER EGG FOUND!  " .. eggCount .. "/8", 150)
  end
end
local function addCoin(n)
  coins = coins + (n or 1)
  if coins >= 100 then coins = coins - 100 lives = lives + 1 say("1-UP!", 60) end
end
local function overlap(a, b)
  return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

local function loadLevel(i)
  lvlI, L = i, LEVELS[i]
  world, mapW = WORLDS[L.w], L.len
  map = buildMap(L)
  ents, items, fx = {}, {}, {}
  for r = 1, ROWS do
    for c = 1, mapW do
      local ch = map[r][c]
      if ENEMY[ch] then
        ents[#ents + 1] = {k=ch, x=(c-1)*TS + 2, y=(r-1)*TS + 4, w=12, h=12, vx=-ENEMY[ch], vy=0, by=(r-1)*TS + 4, t=0}
        map[r][c] = "."
      end
    end
  end
  p = {x=2*TS + 3, y=0, w=10, h=big and 26 or 14, vx=0, vy=0, ground=false, face=1, inv=0, star=0, anim=0}
  p.y = 11*TS - p.h
  holdT, jumpBuf, coyote, idle, camX, sunOut = 0, 0, 0, 0, 0, false
  state = "play"
  say((i <= 30 and "WORLD " or "") .. L.name .. "   " .. world.name, 70)
end

local function startGame()
  lives, coins, big = 5, 0, false
  loadLevel((selWorld - 1) * 5 + 1)
end

local function die()
  if state ~= "play" then return end
  state, stT = "dead", 0
  p.vy, big = -6, false
  lives = lives - 1
end

local function hurt()
  if p.inv > 0 or p.star > 0 or JUNRUN_GOD then return end -- JUNRUN_GOD: set only by the laptop test bot
  if big then
    big, p.h, p.inv = false, 14, 90
    p.y = p.y + 12
    say("Ouch!", 40)
  else
    die()
  end
end

local function setBig()
  if not big then big, p.h, p.y = true, 26, p.y - 12 end
end

local function win()
  if state ~= "play" then return end
  state, stT, p.vx = "clear", 0, 0
  say("COURSE CLEAR!", 80)
end

local function nextLevel()
  local n = L.next or lvlI + 1
  if n == "end" then state, stT = "end", 0 else loadLevel(n) end
end

-- move along x, stop at walls; returns true when a wall was hit
local function moveX(e)
  e.x = e.x + e.vx
  local r1, r2 = floor(e.y / TS) + 1, floor((e.y + e.h - 0.01) / TS) + 1
  if e.vx > 0 then
    local c = floor((e.x + e.w - 0.01) / TS) + 1
    for r = r1, r2 do if SOLID[tile(c, r)] then e.x, e.vx = (c-1)*TS - e.w, 0 return true end end
  elseif e.vx < 0 then
    local c = floor(e.x / TS) + 1
    for r = r1, r2 do if SOLID[tile(c, r)] then e.x, e.vx = c*TS, 0 return true end end
  end
  return false
end

local function bump(c, r)
  local t = map[r][c]
  local bx, by = (c-1)*TS, (r-1)*TS
  if t == "?" or t == "H" then
    map[r][c] = "u"
    addCoin()
    fx[#fx + 1] = {k="coin", x=bx + 4, y=by - 12, t=0}
    if t == "H" and L.egg == 2 then
      for rr = 1, ROWS do for cc = 1, mapW do if map[rr][cc] == "h" then map[rr][cc] = "o" end end end
      giveEgg(2)
    end
  elseif t == "K" or t == "G" then
    map[r][c] = "u"
    items[#items + 1] = {k=t, x=bx + 2, y=by - 13, w=12, h=12, vx=1.0, vy=-2, t=0}
  elseif t == "U" then
    map[r][c] = "u"
    lives = lives + 1
    say("1-UP!", 60)
  elseif t == "B" and big then
    map[r][c] = "."
    fx[#fx + 1] = {k="brick", x=bx, y=by, t=0}
  end
  for _, e in ipairs(ents) do
    if not e.dead and abs(e.x + 6 - (bx + 8)) < 14 and abs(e.y + e.h - by) < 3 then e.dead = 1 end
  end
end

-- move along y; lands on floors and clouds, bumps blocks from below (player only)
local function moveY(e, isPlayer)
  local oldBottom = e.y + e.h
  e.y = e.y + e.vy
  e.ground = false
  local c1, c2 = floor(e.x / TS) + 1, floor((e.x + e.w - 0.01) / TS) + 1
  if e.vy > 0 then
    local r = floor((e.y + e.h - 0.01) / TS) + 1
    local top = (r - 1) * TS
    for c = c1, c2 do
      local t = tile(c, r)
      if SOLID[t] or (t == "=" and oldBottom <= top + 0.01) then
        e.y, e.vy, e.ground = top - e.h, 0, true
        return
      end
    end
  elseif e.vy < 0 then
    local r = floor(e.y / TS) + 1
    local cm = floor((e.x + e.w / 2) / TS) + 1
    for _, c in ipairs({cm, c1, c2}) do
      local t = tile(c, r)
      if SOLID[t] or (isPlayer and (t == "H" or t == "U")) then
        e.y, e.vy = r * TS, 0
        if isPlayer and r >= 1 then bump(c, r) end
        return
      end
    end
  end
end

local function walker(e, turnAtEdges)
  e.vy = min(e.vy + GRAV, 7)
  local dir = e.vx
  if moveX(e) then e.vx = -dir end
  moveY(e)
  if turnAtEdges and e.ground and e.vx == dir then
    local fc = dir > 0 and floor((e.x + e.w) / TS) + 1 or floor((e.x - 1) / TS) + 1
    if not isFloor(tile(fc, floor((e.y + e.h) / TS) + 1)) then e.vx = -dir end
  end
end

local function updatePlayer()
  local ice = world.ice
  local acc, fric = ice and 0.2 or 0.45, ice and 0.05 or 0.35
  if holdT > 0 then holdT = holdT - 1 end
  local dir = holdT > 0 and holdDir or 0
  if dir ~= 0 then p.face = dir end
  if p.ground then
    if dir ~= 0 then
      p.vx = p.vx + dir * acc
    elseif p.vx > 0 then p.vx = max(0, p.vx - fric)
    else p.vx = min(0, p.vx + fric) end
  elseif dir ~= 0 then
    p.vx = p.vx + dir * acc * 0.6 -- no air friction: the run carries through a jump even when keys stop repeating
  end
  p.vx = max(-MAXV, min(MAXV, p.vx))
  if jumpBuf > 0 then jumpBuf = jumpBuf - 1 end
  if p.ground then coyote = 6 elseif coyote > 0 then coyote = coyote - 1 end
  if jumpBuf > 0 and coyote > 0 then
    p.vy, jumpBuf, coyote = moon and -6.2 or JUMPV, 0, 0
  end
  p.vy = min(p.vy + (moon and 0.2 or GRAV), 7)
  moveX(p)
  moveY(p, true)
  if p.vx ~= 0 and p.ground then p.anim = p.anim + abs(p.vx) end

  local c1, c2 = floor(p.x / TS) + 1, floor((p.x + p.w - 0.01) / TS) + 1
  local r1, r2 = max(1, floor(p.y / TS) + 1), min(ROWS, floor((p.y + p.h - 0.01) / TS) + 1)
  for r = r1, r2 do
    for c = max(1, c1), min(mapW, c2) do
      local t = map[r][c]
      if t == "o" then
        map[r][c] = "."
        addCoin()
      elseif t == "^" and p.y + p.h > (r-1)*TS + 7 then
        hurt()
        if state == "play" then p.vy = -5 end
      elseif t == "L" and p.y + p.h > (r-1)*TS + 4 then
        die()
      elseif t == "*" then
        map[r][c] = "."
        giveEgg(L.egg)
        if L.egg == 4 then lives = lives + 3 say("SKY SECRET! +3 LIVES", 150) end
      elseif t == "F" then
        win()
      end
    end
  end
  if p.y > ROWS * TS + 8 then die() end
end

local function updatePlay()
  p.inv, p.star = max(0, p.inv - 1), max(0, p.star - 1)
  idle = idle + 1
  updatePlayer()
  if state ~= "play" then return end

  for _, e in ipairs(ents) do
    if e.dead then
      e.dead = e.dead + 1
    elseif not e.on then
      if e.x < camX + SW + 16 then e.on = true end
    else
      e.t = e.t + 1
      if e.k == "f" then
        e.x = e.x + e.vx
        e.y = e.by + sin(e.t * 0.07) * 20
      elseif e.k == "b" then
        walker(e, false)
        if e.ground then e.vy = -5 end
      else
        walker(e, true)
      end
      if e.y > ROWS * TS or e.x < camX - 200 then e.dead = 99 end
      if not e.dead and overlap(p, e) then
        if p.star > 0 then
          e.dead = 1
        elseif e.k ~= "s" and p.vy > 0 and p.y + p.h - p.vy <= e.y + 6 then
          e.dead, p.vy = 1, -4.5
        else
          hurt()
        end
      end
    end
  end

  for _, it in ipairs(items) do
    if not it.gone then
      it.t = it.t + 1
      walker(it, false)
      if it.k == "G" and it.ground then it.vy = -4 end
      if it.y > ROWS * TS then it.gone = true end
      if overlap(p, it) then
        it.gone = true
        if it.k == "K" then
          if big then addCoin(5) else setBig() end
          say("KIMBAP POWER!", 60)
        else
          p.star = 400
          say("GOLDEN GINSENG!", 60)
        end
      end
    end
  end

  for _, f in ipairs(fx) do f.t = f.t + 1 end

  camX = max(0, min(p.x - 120, mapW * TS - SW))
  if L.egg == 7 and not sunOut and idle > 400 and p.ground then
    sunOut = true
    giveEgg(7)
  end
end

local function update()
  frame = frame + 1
  if msgT > 0 then msgT = msgT - 1 end
  if state == "play" then
    updatePlay()
  elseif state == "dead" then
    stT = stT + 1
    p.vy = min(p.vy + GRAV, 7)
    p.y = p.y + p.vy
    if stT > 70 then
      if lives <= 0 then state = "over" else loadLevel(lvlI) end
    end
  elseif state == "clear" then
    stT = stT + 1
    if stT > 70 then nextLevel() end
  elseif state == "end" then
    stT = stT + 1
  end
end

---------------------------------------------------------------- drawing
local function rgb(gc, c) gc:setColorRGB(c[1], c[2], c[3]) end
local function box(gc, x, y, w, h) gc:fillRect(floor(x), floor(y), w, h) end
local function text(gc, s, x, y, size, r, g, b, shadow)
  gc:setFont("sansserif", "b", size)
  if shadow then gc:setColorRGB(0, 0, 0) gc:drawString(s, x + 1, y + 1, "top") end
  gc:setColorRGB(r, g, b)
  gc:drawString(s, x, y, "top")
end
local function ctext(gc, s, y, size, r, g, b, shadow)
  gc:setFont("sansserif", "b", size)
  text(gc, s, floor((SW - gc:getStringWidth(s)) / 2), y, size, r, g, b, shadow)
end
local function rainbowColor(t)
  local k = floor(t / 4) % 6
  local cols = {{255,60,60},{255,160,30},{255,230,40},{60,210,80},{60,140,255},{180,80,255}}
  return cols[k + 1]
end

local SMALL = {cap=4, hair=1, face=4, jacket=3, legs=2}
local BIG = {cap=5, hair=2, face=6, jacket=9, legs=4}
local function drawJun(gc, x, y, isBig, face, step, jc)
  x, y = floor(x), floor(y)
  local s = isBig and BIG or SMALL
  -- cap with a little red/blue taegeuk badge
  gc:setColorRGB(220, 35, 45) gc:fillRect(x - 1, y, 12, s.cap)
  gc:fillRect(face > 0 and x + 8 or x - 4, y + s.cap - 2, 6, 2)
  gc:setColorRGB(255, 255, 255) gc:fillRect(x + 3, y + 1, 4, s.cap - 2)
  gc:setColorRGB(230, 30, 50) gc:fillRect(x + 3, y + 1, 4, 1)
  gc:setColorRGB(30, 70, 200) gc:fillRect(x + 3, y + s.cap - 2, 4, 1)
  local fy = y + s.cap
  gc:setColorRGB(25, 20, 20) gc:fillRect(x - 1, fy, 12, s.hair)
  gc:setColorRGB(245, 205, 160) gc:fillRect(x, fy + s.hair, 10, s.face)
  gc:setColorRGB(25, 20, 20)
  gc:fillRect(face > 0 and x or x + 8, fy + s.hair, 2, s.face - 1) -- hair at the back
  local ey = fy + s.hair + 1
  if face > 0 then gc:fillRect(x + 5, ey, 1, 2) gc:fillRect(x + 8, ey, 1, 2)
  else gc:fillRect(x + 1, ey, 1, 2) gc:fillRect(x + 4, ey, 1, 2) end
  if isBig then
    gc:setColorRGB(200, 70, 70) gc:fillRect(face > 0 and x + 6 or x + 2, ey + 3, 2, 1)
  end
  local jy = fy + s.hair + s.face
  rgb(gc, jc) gc:fillRect(x - 1, jy, 12, s.jacket)
  if isBig then gc:setColorRGB(255, 255, 255) gc:fillRect(x + 4, jy, 2, s.jacket) end
  local ly = jy + s.jacket
  local a = floor(step / 6) % 2
  gc:setColorRGB(40, 40, 70)
  gc:fillRect(x + a, ly, 4, s.legs)
  gc:fillRect(x + 6 - a, ly, 4, s.legs)
end

local function drawEnemy(gc, e, x)
  local y = floor(e.y)
  local flat = e.dead and e.dead < 20
  if e.k == "e" then
    gc:setColorRGB(150, 80, 205)
    if flat then gc:fillRect(x, y + 8, 12, 4) return end
    gc:fillArc(x, y, 12, 14, 0, 180) gc:fillRect(x, y + 7, 12, 5)
    gc:setColorRGB(255, 255, 255) gc:fillRect(x + 2, y + 4, 3, 3) gc:fillRect(x + 7, y + 4, 3, 3)
    gc:setColorRGB(0, 0, 0) gc:fillRect(x + 3, y + 5, 1, 2) gc:fillRect(x + 8, y + 5, 1, 2)
    gc:setColorRGB(90, 40, 130) gc:fillRect(x + (floor(frame / 8) % 2) * 6, y + 11, 6, 1)
  elseif e.k == "s" then
    if flat then return end
    gc:setColorRGB(235, 235, 235)
    gc:fillPolygon({x, y + 6, x + 3, y, x + 6, y + 6})
    gc:fillPolygon({x + 6, y + 6, x + 9, y, x + 12, y + 6})
    gc:setColorRGB(220, 60, 40) gc:fillRect(x, y + 5, 12, 7)
    gc:setColorRGB(255, 255, 255) gc:fillRect(x + 2, y + 7, 3, 2) gc:fillRect(x + 7, y + 7, 3, 2)
  elseif e.k == "f" then
    gc:setColorRGB(255, 220, 40)
    if flat then gc:fillRect(x, y + 8, 12, 4) return end
    gc:fillArc(x + 1, y + 1, 10, 10, 0, 360)
    gc:setColorRGB(255, 255, 255)
    local up = floor(frame / 5) % 2 == 0
    gc:fillRect(x - 3, up and y + 1 or y + 6, 4, 3) gc:fillRect(x + 11, up and y + 1 or y + 6, 4, 3)
    gc:setColorRGB(0, 0, 0) gc:fillRect(x + 3, y + 4, 2, 2) gc:fillRect(x + 7, y + 4, 2, 2)
    gc:setColorRGB(255, 130, 0) gc:fillRect(x + 5, y + 7, 2, 2)
  else -- bouncer
    gc:setColorRGB(255, 140, 30)
    if flat then gc:fillRect(x, y + 8, 12, 4) return end
    gc:fillArc(x, y, 12, 10, 0, 360)
    gc:setColorRGB(150, 150, 160) gc:fillRect(x + 3, y + 9, 6, 1) gc:fillRect(x + 4, y + 11, 4, 1)
    gc:setColorRGB(0, 0, 0) gc:fillRect(x + 3, y + 3, 2, 2) gc:fillRect(x + 7, y + 3, 2, 2)
  end
end

local function drawTile(gc, t, x, y, c, r)
  if t == "#" or t == "X" then
    local above = tile(c, r - 1)
    rgb(gc, world.dirt) gc:fillRect(x, y, TS, TS)
    if not SOLID[above] and above ~= "X" then rgb(gc, world.top) gc:fillRect(x, y, TS, 5) end
    if (c + r) % 3 == 0 then gc:setColorRGB(0, 0, 0) gc:drawRect(x + 9, y + 9, 1, 1) end
    if t == "X" then gc:setColorRGB(0, 0, 0) gc:drawRect(x + 3, y + 7, 1, 1) end -- tiny hint the wall is fake
  elseif t == "B" then
    gc:setColorRGB(200, 90, 50) gc:fillRect(x, y, TS, TS)
    gc:setColorRGB(120, 50, 30)
    gc:fillRect(x, y + 7, TS, 1) gc:fillRect(x, y + 15, TS, 1)
    gc:fillRect(x + 7, y, 1, 7) gc:fillRect(x + 3, y + 8, 1, 7) gc:fillRect(x + 12, y + 8, 1, 7)
  elseif t == "?" or t == "K" or t == "G" then
    local glow = floor(frame / 10) % 2 == 0 and 40 or 0
    gc:setColorRGB(250, 195 + glow / 2, 40) gc:fillRect(x, y, TS, TS)
    gc:setColorRGB(160, 100, 20) gc:drawRect(x, y, TS - 1, TS - 1)
    gc:fillRect(x + 5, y + 3, 6, 2) gc:fillRect(x + 10, y + 4, 2, 4) gc:fillRect(x + 7, y + 7, 3, 2)
    gc:fillRect(x + 7, y + 11, 2, 2)
  elseif t == "u" then
    gc:setColorRGB(165, 115, 65) gc:fillRect(x, y, TS, TS)
    gc:setColorRGB(110, 70, 35) gc:drawRect(x, y, TS - 1, TS - 1)
  elseif t == "o" then
    local wd = ({8, 6, 2, 6})[floor(frame / 6) % 4 + 1]
    gc:setColorRGB(255, 205, 0) gc:fillArc(x + 8 - wd / 2, y + 2, wd, 12, 0, 360)
    gc:setColorRGB(255, 245, 150) gc:fillRect(x + 7, y + 5, 1, 6)
  elseif t == "^" then
    gc:setColorRGB(200, 200, 210)
    gc:fillPolygon({x, y + 16, x + 4, y + 6, x + 8, y + 16})
    gc:fillPolygon({x + 8, y + 16, x + 12, y + 6, x + 16, y + 16})
  elseif t == "=" then
    gc:setColorRGB(255, 255, 255)
    gc:fillArc(x - 2, y, 20, 12, 0, 360)
  elseif t == "T" or t == "W" then
    local top = tile(c, r - 1) ~= t
    local left = tile(c - 1, r) ~= t
    gc:setColorRGB(40, 185, 75) gc:fillRect(x, y, TS, TS)
    gc:setColorRGB(130, 235, 140) gc:fillRect(left and x + 3 or x + 1, y, 3, TS)
    gc:setColorRGB(20, 110, 40) gc:fillRect(left and x or x + TS - 1, y, 1, TS)
    if top then gc:setColorRGB(20, 110, 40) gc:fillRect(x, y, TS, 3) end
  elseif t == "L" then
    gc:setColorRGB(255, 70, 0) gc:fillRect(x, y, TS, TS)
    gc:setColorRGB(255, 200, 0) gc:fillRect(x + (frame + c * 5) % 12, y + 2, 4, 2)
  elseif t == "F" then
    gc:setColorRGB(220, 220, 220) gc:fillRect(x + 7, y, 2, TS)
    if tile(c, r - 1) ~= "F" then
      gc:setColorRGB(255, 255, 255) gc:fillRect(x - 13, y + 1, 20, 13)
      gc:setColorRGB(220, 30, 50) gc:fillArc(x - 7, y + 3, 8, 8, 0, 180)
      gc:setColorRGB(30, 70, 200) gc:fillArc(x - 7, y + 3, 8, 8, 180, 180)
      gc:setColorRGB(255, 215, 0) gc:fillArc(x + 4, y - 5, 7, 7, 0, 360)
    end
  end
end

local function drawBackground(gc)
  rgb(gc, world.sky) gc:fillRect(0, 0, SW, SH)
  if sunOut then
    gc:setColorRGB(255, 220, 40) gc:fillArc(250, 14, 44, 44, 0, 360)
    gc:setColorRGB(0, 0, 0) gc:fillRect(262, 28, 4, 4) gc:fillRect(278, 28, 4, 4)
    gc:fillArc(262, 34, 20, 12, 180, 180)
    gc:setColorRGB(255, 220, 40) gc:fillArc(264, 33, 16, 9, 180, 180)
  end
  for i = 0, 4 do
    local bx = floor((i * 110 - camX * 0.4) % 550) - 120
    rgb(gc, world.deco)
    local w = L.w
    if w == 1 then
      gc:fillArc(bx, 130, 130, 100, 0, 180)
      gc:setColorRGB(255, 255, 255) gc:fillArc(bx + 40, 30 + (i % 2) * 20, 40, 14, 0, 360)
    elseif w == 2 then
      gc:fillPolygon({bx, 176, bx + 55, 105, bx + 110, 176})
    elseif w == 3 then
      gc:fillPolygon({bx, 176, bx + 60, 70, bx + 120, 176})
      gc:setColorRGB(255, 255, 255) gc:fillPolygon({bx + 45, 89, bx + 60, 70, bx + 75, 89})
    elseif w == 4 then
      gc:fillPolygon({bx + 20, 176, bx + 32, 100, bx + 44, 176})
      gc:setColorRGB(200, 130, 255) gc:fillPolygon({bx + 60, 176, bx + 68, 130, bx + 76, 176})
    elseif w == 5 then
      gc:fillArc(bx, 110, 90, 40, 0, 360) gc:fillArc(bx + 40, 95, 70, 40, 0, 360)
    elseif w == 6 then
      gc:fillPolygon({bx, 176, bx + 45, 100, bx + 75, 100, bx + 120, 176})
      gc:setColorRGB(255, 110, 20) gc:fillRect(bx + 47, 98, 26, 4)
    else
      gc:fillArc(bx + 30, 40 + (i % 3) * 30, 8, 8, 0, 360)
    end
  end
end

local function drawWorld(gc)
  drawBackground(gc)
  local cx = floor(camX)
  local c0 = floor(cx / TS) + 1
  for r = 1, ROWS do
    local row = map[r]
    for c = c0, min(mapW, c0 + 20) do
      local t = row[c]
      if t ~= "." and t ~= "H" and t ~= "U" and t ~= "h" and t ~= "*" then
        drawTile(gc, t, (c-1)*TS - cx, (r-1)*TS, c, r)
      end
    end
  end
  if L.text then
    for _, tx in ipairs(L.text) do text(gc, tx[3], tx[1] - cx, tx[2], 11, 255, 255, 255, true) end
  end
  for _, it in ipairs(items) do
    if not it.gone then
      local x, y = floor(it.x) - cx, floor(it.y)
      if it.k == "K" then
        gc:setColorRGB(20, 30, 20) gc:fillArc(x, y, 12, 12, 0, 360)
        gc:setColorRGB(255, 255, 255) gc:fillArc(x + 2, y + 2, 8, 8, 0, 360)
        gc:setColorRGB(255, 140, 0) gc:fillRect(x + 4, y + 4, 2, 2)
        gc:setColorRGB(40, 180, 60) gc:fillRect(x + 6, y + 4, 2, 2)
        gc:setColorRGB(250, 220, 40) gc:fillRect(x + 5, y + 6, 2, 2)
      else
        rgb(gc, rainbowColor(frame)) gc:fillPolygon({x + 3, y + 4, x + 9, y + 4, x + 6, y + 12})
        gc:setColorRGB(40, 190, 70) gc:fillRect(x + 2, y, 3, 4) gc:fillRect(x + 7, y, 3, 4)
      end
    end
  end
  for _, e in ipairs(ents) do
    if e.on and (not e.dead or e.dead < 20) then
      local x = floor(e.x) - cx
      if x > -20 and x < SW + 20 then drawEnemy(gc, e, x) end
    end
  end
  for _, f in ipairs(fx) do
    if f.t < 25 then
      local x = floor(f.x) - cx
      if f.k == "coin" then
        gc:setColorRGB(255, 205, 0) gc:fillArc(x, f.y - f.t, 8, 10, 0, 360)
      else
        gc:setColorRGB(200, 90, 50)
        local d = f.t * 2
        gc:fillRect(x - d, f.y + f.t, 5, 5) gc:fillRect(x + 12 + d, f.y + f.t, 5, 5)
        gc:fillRect(x - d / 2, f.y - 6 + f.t, 5, 5) gc:fillRect(x + 12 + d / 2, f.y - 6 + f.t, 5, 5)
      end
    end
  end
  if not (p.inv > 0 and frame % 4 < 2) then
    local jc = {40, 80, 200}
    if p.star > 0 or rainbow then jc = rainbowColor(frame) end
    drawJun(gc, p.x - camX, p.y, big, p.face, p.anim, jc)
  end
  -- HUD
  text(gc, L.name, 4, 2, 9, 255, 255, 255, true)
  gc:setColorRGB(255, 205, 0) gc:fillArc(70, 4, 8, 10, 0, 360)
  text(gc, "x " .. coins, 81, 2, 9, 255, 255, 255, true)
  text(gc, "JUN x " .. lives, 130, 2, 9, 255, 255, 255, true)
  if moon then text(gc, "MOON", 270, 2, 9, 200, 220, 255, true) end
end

local function panel(gc, y, h)
  gc:setColorRGB(20, 20, 40) gc:fillRect(40, y, SW - 80, h)
  gc:setColorRGB(255, 205, 0) gc:drawRect(40, y, SW - 81, h - 1)
end

local function drawTitle(gc)
  local top, bot = {120, 195, 255}, {255, 190, 225}
  for i = 0, 7 do
    local k = i / 7
    gc:setColorRGB(floor(top[1] + (bot[1]-top[1])*k), floor(top[2] + (bot[2]-top[2])*k), floor(top[3] + (bot[3]-top[3])*k))
    gc:fillRect(0, i * 27, SW, 27)
  end
  -- Namsan Tower
  gc:setColorRGB(70, 80, 120)
  gc:fillPolygon({230, 212, 270, 140, 310, 212})
  gc:fillRect(267, 70, 6, 75) gc:fillRect(259, 92, 22, 10) gc:fillRect(269, 52, 2, 20)
  gc:setColorRGB(70, 170, 90) gc:fillRect(0, 186, SW, 26)
  local letters = {{"J",{255,70,70}},{"U",{255,160,30}},{"N",{255,225,40}},{" ",{0,0,0}},{"R",{70,210,90}},{"U",{70,150,255}},{"N",{185,90,255}}}
  gc:setFont("sansserif", "b", 24)
  local x = 70
  for i, l in ipairs(letters) do
    local bounce = floor(sin(frame * 0.12 + i) * 3)
    gc:setColorRGB(0, 0, 0) gc:drawString(l[1], x + 2, 14 + bounce + 2, "top")
    rgb(gc, l[2]) gc:drawString(l[1], x, 14 + bounce, "top")
    x = x + gc:getStringWidth(l[1]) + 2
  end
  ctext(gc, "Get to Namsan Tower before the fireworks!", 50, 9, 255, 255, 255, true)
  drawJun(gc, 30, 150, true, 1, frame, rainbow and rainbowColor(frame) or {40, 80, 200})
  panel(gc, 72, 42)
  ctext(gc, "< WORLD " .. selWorld .. ": " .. WORLDS[selWorld].name .. " >", 78, 11, 255, 255, 255)
  ctext(gc, "up / down to choose a world", 96, 9, 200, 200, 230)
  if floor(frame / 15) % 2 == 0 then ctext(gc, "Press ENTER to start", 122, 12, 255, 255, 80, true) end
  ctext(gc, "Run: left/right or 4/6    Jump: up, 8 or enter", 146, 9, 255, 255, 255, true)
  ctext(gc, "Stop: down or 2    Pause: esc", 160, 9, 255, 255, 255, true)
  if eggCount > 0 then ctext(gc, "Easter eggs found: " .. eggCount .. "/8", 192, 9, 255, 255, 255, true) end
end

local function drawFireworks(gc)
  local cols = {{255,80,80},{255,220,60},{90,220,255},{200,110,255},{120,255,120}}
  for k = 1, 5 do
    local t = (frame + k * 23) % 70
    local seed = floor((frame + k * 23) / 70) + k * 7
    local cx, cy = 30 + (seed * 97) % 260, 30 + (seed * 61) % 90
    rgb(gc, cols[k])
    for a = 0, 7 do
      local ang = a * 0.785
      gc:fillRect(floor(cx + math.cos(ang) * t * 0.7), floor(cy + sin(ang) * t * 0.7), 3, 3)
    end
  end
end

function on.paint(gc)
  if not timerOn then timer.start(0.025) timerOn = true end
  if state == "title" then drawTitle(gc) return end
  if state == "end" then
    gc:setColorRGB(15, 15, 45) gc:fillRect(0, 0, SW, SH)
    drawFireworks(gc)
    gc:setColorRGB(70, 80, 120)
    gc:fillPolygon({230, 212, 270, 150, 310, 212})
    gc:fillRect(267, 80, 6, 75) gc:fillRect(259, 100, 22, 10)
    drawJun(gc, 120, 168, true, 1, frame, rainbow and rainbowColor(frame) or {40, 80, 200})
    ctext(gc, "YOU MADE IT!", 50, 24, 255, 220, 60, true)
    ctext(gc, "Jun reached Namsan Tower just in time!", 88, 11, 255, 255, 255, true)
    ctext(gc, "Easter eggs found: " .. eggCount .. "/8", 108, 11, 255, 255, 255, true)
    if eggCount < 8 then ctext(gc, "Some eggs are still hidden...", 126, 9, 200, 200, 255, true) end
    if stT > 60 then ctext(gc, "ENTER: back to title", 194, 9, 255, 255, 255, true) end
    return
  end
  drawWorld(gc)
  if msgT > 0 then ctext(gc, msg, 34, 12, 255, 255, 80, true) end
  if state == "pause" then
    panel(gc, 60, 80)
    ctext(gc, "PAUSED", 68, 16, 255, 255, 255)
    ctext(gc, "Easter eggs found: " .. eggCount .. "/8", 94, 9, 255, 220, 60)
    ctext(gc, "ENTER: resume     ESC: quit to title", 114, 9, 255, 255, 255)
  elseif state == "over" then
    panel(gc, 70, 60)
    ctext(gc, "GAME OVER", 78, 16, 255, 80, 80)
    ctext(gc, "ENTER: back to title", 104, 9, 255, 255, 255)
  end
end

---------------------------------------------------------------- input
local function key(k)
  idle = 0
  if state == "title" then
    if k == "up" then selWorld = selWorld == 1 and 6 or selWorld - 1
    elseif k == "down" then selWorld = selWorld % 6 + 1 end
    local code = ({up="U", down="D", left="L", right="R"})[k]
    if code then
      keyLog = (keyLog .. code):sub(-8)
      if keyLog == "UUDDLRLR" then rainbow = true giveEgg(1) end
    end
  elseif state == "play" then
    if k == "left" or k == "right" then
      holdDir, holdT = k == "left" and -1 or 1, HOLD
    elseif k == "up" then
      jumpBuf = 6
    elseif k == "down" then
      holdT = 0
      local t = tile(floor((p.x + p.w / 2) / TS) + 1, floor((p.y + p.h + 1) / TS) + 1)
      if p.ground and t == "W" and L.warp then
        if L.warp == 31 then giveEgg(3) end
        loadLevel(L.warp)
      end
    end
  end
end

function on.arrowKey(k) key(k) end

function on.charIn(ch)
  local map4 = {["4"]="left", ["6"]="right", ["8"]="up", ["2"]="down", ["5"]="down", [" "]="up"}
  if map4[ch] then key(map4[ch]) return end
  if state == "title" then
    typed = (typed .. ch:lower()):sub(-3)
    if typed == "jun" then moon = true giveEgg(6) end
  end
end

function on.enterKey()
  idle = 0
  if state == "title" then startGame()
  elseif state == "play" then jumpBuf = 6
  elseif state == "pause" then state = "play"
  elseif state == "over" then state = "title"
  elseif state == "end" and stT > 60 then state = "title" end
end
on.returnKey = on.enterKey

function on.escapeKey()
  if state == "play" then state = "pause"
  elseif state == "pause" or state == "over" then state = "title" end
end

function on.timer()
  update()
  platform.window:invalidate()
end

function on.construction() timer.start(0.025) timerOn = true end
function on.activate() timer.start(0.025) timerOn = true end

-- read-only hooks so the laptop test bot can inspect the game; unused on the calculator
JUNRUN = {levels=LEVELS, load=loadLevel, tile=tile, solid=SOLID,
  get=function() return state, p, lvlI, eggCount, lives, coins end,
  set=function(k, v) if k == "big" then big = v elseif k == "state" then state = v end end}
