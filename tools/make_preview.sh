#!/bin/sh
# Builds preview.html: the real jun_run.lua running in a browser, with a fake TI-Nspire screen.
# Run from the project folder after editing jun_run.lua:  sh tools/make_preview.sh
cd "$(dirname "$0")/.." || exit 1
{
cat <<'EOF'
<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>JUN RUN - laptop preview</title>
<style>
  body { margin: 0; background: #1d1f2b; color: #eee; font: 15px sans-serif; text-align: center; }
  .calc { display: inline-block; margin-top: 24px; padding: 22px 22px 14px; background: #2b2e3d; border-radius: 26px; box-shadow: 0 8px 30px #0008; }
  canvas { width: 636px; height: 424px; image-rendering: pixelated; background: #000; border: 4px solid #111; border-radius: 6px; }
  p { margin: 10px; }
  kbd { background: #444; border-radius: 4px; padding: 1px 6px; }
</style></head><body>
<div class="calc">
  <canvas id="screen" width="318" height="212"></canvas>
  <p>TI-Nspire CX II-T preview: the same game code as <b>JunRun.tns</b></p>
</div>
<p><kbd>←</kbd> <kbd>→</kbd> run &nbsp; <kbd>↑</kbd> / <kbd>Enter</kbd> jump &nbsp; <kbd>↓</kbd> stop &nbsp; <kbd>Esc</kbd> pause &nbsp; (number keys 4 6 8 2 work too)</p>
<script>window.ctx = document.getElementById("screen").getContext("2d");</script>
<script src="https://unpkg.com/fengari-web@0.1.4/dist/fengari-web.js" integrity="sha384-aqYZ5bBpWDOXcXQUTRXOLnaFjrqrMw1BiHjk/1cz75A3ytQtdNkW1QfTe7kTlLR6" crossorigin="anonymous"></script>
<script type="application/lua">
-- fake TI-Nspire Lua API on top of the browser canvas
local js = require "js"
local ctx, floor = js.global.ctx, math.floor
local dirty = true
platform = {window = {invalidate = function() dirty = true end}}
on = {}
gc = {}
function gc:setColorRGB(r, g, b)
  local s = "rgb(" .. floor(r) .. "," .. floor(g) .. "," .. floor(b) .. ")"
  ctx.fillStyle = s ctx.strokeStyle = s
end
function gc:fillRect(x, y, w, h) ctx:fillRect(x, y, w, h) end
function gc:drawRect(x, y, w, h) ctx.lineWidth = 1 ctx:strokeRect(x + 0.5, y + 0.5, w, h) end
function gc:fillArc(x, y, w, h, s, a)
  local cx, cy = x + w / 2, y + h / 2
  ctx:beginPath() ctx:moveTo(cx, cy)
  ctx:ellipse(cx, cy, w / 2, h / 2, 0, -math.rad(s), -math.rad(s + a), true)
  ctx:fill()
end
function gc:fillPolygon(t)
  ctx:beginPath() ctx:moveTo(t[1], t[2])
  for i = 3, #t, 2 do ctx:lineTo(t[i], t[i + 1]) end
  ctx:closePath() ctx:fill()
end
function gc:setFont(f, s, size) ctx.font = "bold " .. floor(size * 1.2) .. "px sans-serif" end
function gc:drawString(s, x, y) ctx.textBaseline = "top" ctx:fillText(s, x, y) end
function gc:getStringWidth(s) return ctx:measureText(s).width end
local started = false
timer = {stop = function() end, start = function(sec)
  if started then return end
  started = true
  js.global:setInterval(function()
    if on.timer then on.timer() end
    if dirty and on.paint then dirty = false on.paint(gc) end
  end, sec * 1000)
end}
local keys = {ArrowLeft = "left", ArrowRight = "right", ArrowUp = "up", ArrowDown = "down"}
js.global.document:addEventListener("keydown", function(_, ev)
  local k = ev.key
  if keys[k] then ev:preventDefault() if on.arrowKey then on.arrowKey(keys[k]) end
  elseif k == "Enter" then if on.enterKey then on.enterKey() end
  elseif k == "Escape" then if on.escapeKey then on.escapeKey() end
  elseif #k == 1 then if k == " " then ev:preventDefault() end if on.charIn then on.charIn(k) end end
end)
</script>
<script type="application/lua">
EOF
cat jun_run.lua
cat <<'EOF'
</script>
<script type="application/lua">
on.construction()
</script>
</body></html>
EOF
} > preview.html
echo "wrote preview.html"
