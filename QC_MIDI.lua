-- @description QC MIDI - drag-and-drop MIDI commands for Neural DSP Quad Cortex
-- @version 1.0
-- @about
--   A small window with every incoming MIDI command of the Quad Cortex (CorOS 4.2).
--   Grey buttons pick a preset. Coloured tiles with dots: drag them onto a track.
--   Drop a tile on a block made by this window to add the command to it (sent at the same moment).
--   No VST, no connection to the Quad Cortex, no extensions needed.
--   Presets load only if the Program Change reaches the unit: keep VST3 plugins off the track with the blocks.
--   Unofficial. Not affiliated with or endorsed by Neural DSP.

local CHANNEL = 1               -- MIDI channel of the Quad Cortex (1-16)
local DEVICE  = "Quad Cortex"   -- part of the MIDI output name (Preferences > MIDI Outputs)
local STEP    = 20              -- spacing (ticks) between commands that share one CC at the same moment

local L = { "A", "B", "C", "D", "E", "F", "G", "H" }
local EXT = "QC_MIDI2"
local function load(key, def, lo, hi)
  local v = tonumber(reaper.GetExtState(EXT, key)) or def
  return math.max(lo, math.min(hi, math.floor(v)))
end
local function save(key, v) reaper.SetExtState(EXT, key, tostring(v), true) end

local setlist, bank, letter = load("setlist", 1, 0, 12), load("bank", 1, 1, 32), load("letter", 1, 1, 8)
local status, warn, typed = "Drag a coloured tile onto a track", false, ""

-- CC32: 0 = Factory Presets, 1 = My Presets, 2 = your first setlist, 3 = second...
local function setlist_name(n) return n == 0 and "Factory Presets" or n == 1 and "My Presets" or "Setlist " .. (n - 1) end

---------------------------------------------------------------- colours
local BG, PANEL, BTN, BTNH, SEL = { .11, .11, .12 }, { .16, .16, .18 }, { .23, .23, .25 }, { .31, .31, .34 }, { .85, .45, .12 }
local BLUE, GREEN, TEAL, PURPLE = { .13, .37, .66 }, { .14, .47, .30 }, { .10, .42, .46 }, { .40, .27, .60 }
local RED, OLIVE, GRAY = { .60, .20, .20 }, { .45, .42, .12 }, { .34, .38, .46 }

---------------------------------------------------------------- commands
local label_of = {}           -- CC*1000+value -> name (used to name the blocks)
local function cc(label, name, num, val, color)
  label_of[num * 1000 + val] = name
  return { label = label, name = name, color = color, info = "CC" .. num .. " = " .. val, msgs = { { 176, num, val, 0 } } }
end
local function group(list, num, color, prefix)
  local t = {}
  for i, e in ipairs(list) do t[i] = cc(e[1], (prefix or "") .. (e[3] or e[1]), e[4] or num, e[2], color) end
  return t
end

local scenes, stomps = {}, {}
for i = 1, 8 do
  scenes[i] = cc(L[i], "Scene " .. L[i], 43, i - 1, GREEN)
  stomps[i] = cc(L[i], "Footswitch " .. L[i], 34 + i, 127, TEAL)
end
local modes = group({ { "Mode PRESET", 0 }, { "Mode SCENE", 1 }, { "Mode STOMP", 2 },
  { "◄ Preset", 0, "Previous preset", 63 }, { "Preset ►", 1, "Next preset", 63 } }, 47, PURPLE)
local other = group({ { "Tap", 127, "Tap tempo", 44 }, { "Tuner ON", 127, nil, 45 }, { "Tuner OFF", 0, nil, 45 },
  { "Gig ON", 127, "Gig View ON", 46 }, { "Gig OFF", 0, "Gig View OFF", 46 },
  { "IgnPC ON", 127, "Ignore Duplicate PC ON", 62 }, { "IgnPC OFF", 0, "Ignore Duplicate PC OFF", 62 } }, 44, GRAY)

local expr = {}
for n = 1, 2 do
  expr[#expr + 1] = cc(n .. " heel", "EXP " .. n .. " heel", n, 0, OLIVE)
  expr[#expr + 1] = cc(n .. " toe", "EXP " .. n .. " toe", n, 127, OLIVE)
  for _, d in ipairs { { "up", 0, 127 }, { "down", 127, 0 } } do
    expr[#expr + 1] = { label = n .. " " .. d[1], name = "EXP " .. n .. " " .. d[1], color = OLIVE,
      info = "CC" .. n .. " = " .. d[2] .. " to " .. d[3] .. ", smooth over 4 beats (move the last point to change the length)",
      msgs = { { 176, n, d[2], 0, 1 }, { 176, n, d[3], 4 } } }
  end
end

local grid = {}
for r = 1, 4 do
  local num, R = 64 + r, "Row " .. r .. " "
  grid[r] = { { cc("ON", R .. "Input Gate ON", num, 5, GREEN), cc("OFF", R .. "Input Gate OFF", num, 0, RED) } }
  for s = 1, 8 do
    grid[r][s + 1] = { cc("ON", R .. "slot " .. s .. " ON", num, s * 10 + 5, GREEN), cc("BYP", R .. "slot " .. s .. " bypass", num, s * 10, RED) }
  end
  grid[r][10] = { cc("ON", R .. "Mute ON", num, 95, OLIVE), cc("OFF", R .. "Mute OFF", num, 90, GRAY) }
  grid[r][11] = { cc("ON", R .. "Solo ON", num, 105, OLIVE), cc("OFF", R .. "Solo OFF", num, 100, GRAY) }
end

local looper = group({
  { "Rec / Overdub", 127, nil, 53 }, { "Stop Rec", 0, nil, 53 }, { "Play / Stop", 127, nil, 54 },
  { "Undo / Redo", 127, nil, 56 }, { "Duplicate", 127, nil, 49 }, { "Half Speed", 127, nil, 51 },
  { "Reverse", 127, nil, 55 }, { "One Shot", 127, nil, 50 }, { "Punch In/Out", 127, nil, 52 },
  { "Punch Out", 0, nil, 52 }, { "Open editor", 127, "open editor", 48 }, { "Close editor", 0, "close editor", 48 },
  { "Perform", 0, "Perform mode", 60 }, { "Parameters", 1, "Parameters mode", 60 }, { "Dup Free", 0, "Duplicate Free", 57 },
  { "Dup Sync", 1, "Duplicate Sync", 57 }, { "Clock Free", 0, "Clock Start Free", 59 }, { "Clock Sync", 1, "Clock Start Sync", 59 } },
  53, PURPLE, "Looper ")
local quant = { cc("Off", "Looper Quantize Off", 58, 0, TEAL) }
for i = 1, 8 do quant[i + 1] = cc(i, "Looper Quantize " .. i, 58, i, TEAL) end
quant[10] = cc("16", "Looper Quantize 16", 58, 9, TEAL)
local routing = {}
for i, n in ipairs { "Grid", "In 1", "In 2", "Ret 1", "Ret 2", "In 1/2", "Ret 1/2", "Out 1", "Out 2", "Out 3", "Out 4", "Out 1/2", "Out 3/4", "Multi" } do
  routing[i] = cc(n, "Looper Routing " .. n, 61, i - 1, GRAY)
end

local function preset_cue()
  local i = (bank - 1) * 8 + letter - 1
  return { label = "PRESET " .. bank .. L[letter], name = string.format("Preset %d%s (%s)", bank, L[letter], setlist_name(setlist)),
    color = BLUE, info = string.format("CC0 = %d   CC32 = %d   PC %d", i // 128, setlist, i % 128),
    msgs = { { 176, 0, i // 128, 0 }, { 176, 32, setlist, 0 }, { 192, i % 128, 0, 0 } } }
end
local function part_cues()
  local half = (bank - 1) // 16
  return { label = "setlist only", name = "Only " .. setlist_name(setlist), color = BLUE, info = "CC32 = " .. setlist, msgs = { { 176, 32, setlist, 0 } } },
         { label = half == 0 and "banks 1-16 only" or "banks 17-32 only", name = "Only banks " .. (half == 0 and "1-16" or "17-32"), color = BLUE,
           info = "CC0 = " .. half, msgs = { { 176, 0, half, 0 } } }
end

---------------------------------------------------------------- blocks
local ghost, ghost_name

local function events(take)
  local t, _, _, n = {}, reaper.MIDI_CountEvts(take)
  for i = 0, n - 1 do
    local _, _, _, ppq, st, ch, a, v = reaper.MIDI_GetCC(take, i)
    local _, shape = reaper.MIDI_GetCCShape(take, i)
    t[#t + 1] = { i = i, ppq = ppq, st = st, ch = ch, a = a, v = v, shape = shape }
  end
  return t
end
local function put(take, ppq, st, ch, a, v, shape)
  reaper.MIDI_InsertCC(take, false, false, ppq, st, ch, a, v)
  if shape == 1 then
    for _, e in ipairs(events(take)) do
      if e.ppq == ppq and e.st == st and e.ch == ch and e.a == a and e.v == v then reaper.MIDI_SetCCShape(take, e.i, 1, 0, true) end
    end
  end
end

-- block name, built from what it really contains
local function describe(take)
  local out, msb, lsb, last = {}, nil, nil, {}
  local ev = events(take)
  for k, e in ipairs(ev) do
    if e.st == 192 then
      local i = (msb or 0) * 128 + e.a
      out[#out + 1] = string.format("Preset %d%s", i // 8 + 1, L[i % 8 + 1]) .. (lsb and " (" .. setlist_name(lsb) .. ")" or "")
      msb, lsb = nil, nil
    elseif e.st == 176 and e.a == 0 then msb = e.v
    elseif e.st == 176 and e.a == 32 then lsb = e.v
    elseif e.st == 176 then
      if e.shape == 1 and e.a <= 2 then
        out[#out + 1] = "EXP " .. e.a .. (e.v == 0 and " up" or " down"); last[e.a] = true
      elseif last[e.a] then last[e.a] = nil
      else out[#out + 1] = label_of[e.a * 1000 + e.v] or ("CC" .. e.a .. "=" .. e.v) end
    end
  end
  if msb then out[#out + 1] = "Only banks " .. (msb == 0 and "1-16" or "17-32") end
  if lsb then out[#out + 1] = "Only " .. setlist_name(lsb) end
  return table.concat(out, " + ")
end

local function is_ours(item)
  local _, m = reaper.GetSetMediaItemInfo_String(item, "P_EXT:QC", "", false)
  return m == "1"
end

-- where the command goes: track, time and possibly an existing MIDI item
local function target(x, y)
  local tr, info = reaper.GetThingFromPoint(x, y)
  info = info or ""
  if info:find("^tcp") or info:find("^mcp") or not (tr or info:find("^arrange")) then return end
  local pos = reaper.GetSet_ArrangeView2(0, false, x, x + 1)
  local t = { tr = tr }
  local raw = pos
  if reaper.GetToggleCommandState(1157) == 1 then pos = reaper.SnapToGrid(0, pos) end
  t.pos = math.max(0, pos)
  if tr then
    for i = 0, reaper.CountTrackMediaItems(tr) - 1 do
      local it = reaper.GetTrackMediaItem(tr, i)
      local tk = it ~= ghost and reaper.GetActiveTake(it)
      if tk and reaper.TakeIsMIDI(tk) then
        local a = reaper.GetMediaItemInfo_Value(it, "D_POSITION")
        local len = reaper.GetMediaItemInfo_Value(it, "D_LENGTH")
        if raw >= a and raw < a + len then
          t.item, t.take, t.ours = it, tk, is_ours(it)
          local qn = reaper.TimeMap2_timeToQN(0, a + len) - reaper.TimeMap2_timeToQN(0, a)
          -- short block made by this window: add at its start, i.e. at the same moment
          if t.ours and qn <= 4.3 then t.pos, t.merge = a, true
          else t.pos = math.max(a, math.min(t.pos, a + len - 0.001)) end
        end
      end
    end
  end
  return t
end

local function end_time(pos, qn) return reaper.TimeMap2_QNToTime(0, reaper.TimeMap2_timeToQN(0, pos) + qn) end
local function cue_len(cue)   -- sweeps: slightly longer block, so the last point is played too
  local last = cue.msgs[#cue.msgs][4]
  return last > 0 and last + 0.25 or 1
end
local function native(c)
  return reaper.ColorToNative(math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255)) | 0x1000000
end

local function kill_ghost()
  if ghost and reaper.ValidatePtr2(0, ghost, "MediaItem*") then
    reaper.DeleteTrackMediaItem(reaper.GetMediaItemTrack(ghost), ghost)
    reaper.UpdateArrange()
  end
  ghost = nil
end

-- preview: a real block that follows the mouse along the track
local function show_ghost(cue, t)
  if not (t and t.tr) or t.item then kill_ghost() return end
  local len = end_time(t.pos, cue_len(cue)) - t.pos
  if not (ghost and reaper.ValidatePtr2(0, ghost, "MediaItem*")) then
    ghost = reaper.CreateNewMIDIItemInProj(t.tr, t.pos, t.pos + len, false)
    if not ghost then return end
    reaper.GetSetMediaItemTakeInfo_String(reaper.GetActiveTake(ghost), "P_NAME", cue.name, true)
    reaper.SetMediaItemInfo_Value(ghost, "I_CUSTOMCOLOR", native(cue.color))
  end
  if reaper.GetMediaItemTrack(ghost) ~= t.tr then reaper.MoveMediaItemToTrack(ghost, t.tr) end
  reaper.SetMediaItemInfo_Value(ghost, "D_POSITION", t.pos)
  reaper.SetMediaItemInfo_Value(ghost, "D_LENGTH", len)
  reaper.UpdateArrange()
end

-- a track without a MIDI output gets the Quad Cortex output
local function check_output(tr)
  if reaper.GetMediaTrackInfo_Value(tr, "I_MIDIHWOUT") >= 0 then return true end
  for dev = 0, reaper.GetNumMIDIOutputs() - 1 do
    local ok, n = reaper.GetMIDIOutputName(dev, "")
    if ok and n:lower():find(DEVICE:lower(), 1, true) then
      reaper.SetMediaTrackInfo_Value(tr, "I_MIDIHWOUT", dev * 32)
      return true, true
    end
  end
  return false
end

local function rank(e)
  if e.st == 192 then return 3 end
  if e.st ~= 176 then return 6 end
  return e.a == 0 and 1 or e.a == 32 and 2 or e.a == 47 and 4 or 5
end

local function insert(cue, t)
  reaper.Undo_BeginBlock()
  reaper.PreventUIRefresh(1)
  local tr, item, take = t.tr, t.item, t.take
  if not tr then
    local i = reaper.CountTracks(0)
    reaper.InsertTrackAtIndex(i, false)
    tr = reaper.GetTrack(0, i)
    reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "QC MIDI", true)
  end
  local has_out, set_out = check_output(tr)
  local need = end_time(t.pos, cue_len(cue))
  if not item then
    item = reaper.CreateNewMIDIItemInProj(tr, t.pos, need, false)
    take = reaper.GetActiveTake(item)
    reaper.GetSetMediaItemInfo_String(item, "P_EXT:QC", "1", true)
    reaper.SetMediaItemInfo_Value(item, "I_CUSTOMCOLOR", native(cue.color))
  elseif t.ours and need > reaper.GetMediaItemInfo_Value(item, "D_POSITION") + reaper.GetMediaItemInfo_Value(item, "D_LENGTH") + 0.001 then
    reaper.MIDI_SetItemExtents(item, reaper.TimeMap2_timeToQN(0, reaper.GetMediaItemInfo_Value(item, "D_POSITION")),
      reaper.TimeMap2_timeToQN(0, need))
  end

  local ch, start = CHANNEL - 1, nil
  for _, m in ipairs(cue.msgs) do
    local at = m[4] == 0 and t.pos or end_time(t.pos, m[4])
    local ppq = math.max(0, math.floor(reaper.MIDI_GetPPQPosFromProjTime(take, at) + 0.5))
    start = start or ppq
    local row = m[1] == 176 and m[2] >= 65 and m[2] <= 68
    -- the same command at the same place is replaced; for rows (CC65-68) only the same slot
    local ev = events(take)
    for k = #ev, 1, -1 do
      local e = ev[k]
      local d = e.ppq - ppq
      if e.st == m[1] and e.ch == ch and (e.st == 192 or e.a == m[2]) then
        if (row and d > -1 and d <= STEP * 11 and e.v // 10 == m[3] // 10) or (not row and math.abs(d) < 1) then
          reaper.MIDI_DeleteCC(take, e.i)
        end
      end
    end
    if row then
      local used = {}
      for _, e in ipairs(events(take)) do if e.st == 176 and e.ch == ch and e.a == m[2] then used[math.floor(e.ppq + 0.5)] = true end end
      while used[ppq] do ppq = ppq + STEP end
    end
    put(take, ppq, m[1], ch, m[2], m[3], m[5])
  end
  reaper.MIDI_Sort(take)

  -- order within one moment: bank, setlist, preset, mode, the rest
  local same = {}
  for _, e in ipairs(events(take)) do if math.abs(e.ppq - start) < 1 then same[#same + 1] = e end end
  if #same > 1 then
    for k = #same, 1, -1 do reaper.MIDI_DeleteCC(take, same[k].i) end
    for r = 1, 6 do
      for _, e in ipairs(same) do if rank(e) == r then put(take, e.ppq, e.st, e.ch, e.a, e.v, e.shape) end end
    end
    reaper.MIDI_Sort(take)
  end

  if not t.item or t.ours then
    reaper.GetSetMediaItemTakeInfo_String(take, "P_NAME", describe(take), true)
  end
  reaper.PreventUIRefresh(-1)
  reaper.UpdateArrange()
  reaper.Undo_EndBlock("QC: " .. cue.name, -1)

  warn = false
  status = (t.merge and "Added to block: " or t.item and "Inserted into existing item: " or "Inserted: ") .. cue.name
  if set_out then status = status .. ". Track MIDI output set to the Quad Cortex." end
  local pc = false
  for _, m in ipairs(cue.msgs) do pc = pc or m[1] == 192 end
  if not has_out then
    warn, status = true, "WARNING: the track has no MIDI output to the Quad Cortex (Route > MIDI Hardware Output)"
  elseif pc and reaper.TrackFX_GetCount(tr) > 0 then
    warn, status = true, "WARNING: there is a plugin on this track, it may block the preset change"
  end
end

---------------------------------------------------------------- window
local last_cap, press, dragging, px, py = 0, nil, false, 0, 0
local click, down, up, hover
local tip = ""

local function rect(x, y, w, h, c, f) f = f or 1; gfx.set(c[1] * f, c[2] * f, c[3] * f, 1); gfx.rect(x, y, w, h, 1) end
local function text(s, x, y, w, h, size, v, align)
  s = tostring(s)
  gfx.setfont(1, "Arial", size)
  while size > 9 and gfx.measurestr(s) > w do size = size - 1; gfx.setfont(1, "Arial", size) end
  gfx.set(v, v, v, 1)
  gfx.x, gfx.y = x, y
  gfx.drawstr(s, (align or 1) | 4, x + w, y + h)
end
local function hit(x, y, w, h) return gfx.mouse_x >= x and gfx.mouse_x < x + w and gfx.mouse_y >= y and gfx.mouse_y < y + h end
local function head(s, note, x, y, w)
  text(s, x, y, w, 18, 14, .95, 0)
  text(note or "", x, y, w, 18, 12, .55, 2)
end

local function choice(label, x, y, w, h, on)
  rect(x, y, w, h, on and SEL or (hit(x, y, w, h) and not press) and BTNH or BTN)
  text(label, x, y, w, h, 14, on and 1 or .75)
  return click and hit(x, y, w, h)
end

-- draggable tile: light edge, shadow and grip dots
local function draw_tile(cue, x, y, w, h, size, sub, f)
  rect(x + 2, y + 2, w, h, { .04, .04, .05 })
  rect(x, y, w, h, cue.color, f)
  rect(x, y, w, 2, cue.color, f * 1.5)
  if w > 34 then
    gfx.set(1, 1, 1, .55)
    for r = 0, (h > 30 and 3 or 2) - 1 do
      gfx.rect(x + 4, y + 5 + r * 4, 2, 2, 1)
      gfx.rect(x + 8, y + 5 + r * 4, 2, 2, 1)
    end
  end
  if sub then
    text(cue.label, x, y + 3, w, h * .58, size, 1)
    text(sub, x, y + h * .58, w, h * .36, 12, .85)
  else
    text(cue.label, x + (w > 34 and 12 or 0), y, w - (w > 34 and 14 or 0), h, size, 1)
  end
end
local function tile(id, cue, x, y, w, h, size, sub)
  local over = hit(x, y, w, h)
  if over and not press then hover = cue end
  local f = (press and press.id == id) and .45 or (over and not press) and 1.35 or 1
  draw_tile(cue, x, y, w, h, size, sub, f)
  if click and over then press, dragging, px, py = { id = id, cue = cue }, false, gfx.mouse_x, gfx.mouse_y end
end
local function row(id, list, x, y, w, h, cols, size, sub)
  local g = 4
  local tw = (w - (cols - 1) * g) / cols
  for i, c in ipairs(list) do
    local col, r = (i - 1) % cols, (i - 1) // cols
    tile(id .. i, c, x + col * (tw + g), y + r * (h + g), tw, h, size, sub and c.info)
  end
  return y + math.ceil(#list / cols) * (h + g)
end

local function set_tip(s, x, y)
  if s ~= "" or tip ~= "" then reaper.TrackCtl_SetToolTip(s, x or 0, y or 0, true) end
  tip = s
end

local function stop_drag()
  press, dragging = nil, false
  kill_ghost()
  set_tip("")
end

local function drag_frame(W, H)
  local x, y = reaper.GetMousePosition()
  if hit(0, 0, W, H) then
    kill_ghost(); set_tip("")
    local w = 170
    draw_tile(press.cue, gfx.mouse_x - 20, gfx.mouse_y - 14, w, 34, 16, nil, 1.2)
    status = "Dragging: " .. press.cue.name .. ". Drop it on a track."
    return
  end
  local t = target(x, y)
  show_ghost(press.cue, t)
  local s
  if not t then s = press.cue.name .. "\ncannot drop here, use a track"
  else
    local where = reaper.format_timestr_pos(t.pos, "", 2)
    if t.merge then
      s = "+ " .. press.cue.name .. "\nadd to block, sent at the same moment"
    elseif t.item then s = press.cue.name .. "\ninsert into MIDI item, " .. where
    elseif not t.tr then s = press.cue.name .. "\nnew track QC MIDI, " .. where
    else s = press.cue.name .. "\n" .. where end
  end
  set_tip(s, x + 18, y + 22)
  warn, status = false, "Dragging: " .. press.cue.name
end

---------------------------------------------------------------- docking and start with REAPER
local _, _, _, CMD = reaper.get_action_context()

local function toggle_dock()
  if gfx.dock(-1) & 1 == 1 then gfx.dock(0)
  else
    local where = 0
    for i = 0, 15 do if reaper.DockGetPosition(i) == 0 then where = i break end end   -- first docker at the bottom
    gfx.dock(1 | where << 8)
  end
  save("dock", math.floor(gfx.dock(-1)))
end

local START_FILE = reaper.GetResourcePath() .. "/Scripts/__startup.lua"
local MARK_A, MARK_B = "-- >>> QC MIDI", "-- <<< QC MIDI"
local function read_start()
  local f = io.open(START_FILE, "rb")
  if not f then return "" end
  local t = f:read("a"); f:close()
  return t
end
local autostart = read_start():find(MARK_A, 1, true) ~= nil

-- adds / removes its own marked part in Scripts/__startup.lua and leaves the rest of the file alone
local function toggle_autostart()
  local old, new = read_start(), nil
  local a, b = old:find(MARK_A, 1, true), select(2, old:find(MARK_B, 1, true))
  if a and b then
    new = old:sub(1, a - 1):gsub("\n$", "") .. old:sub(b + 1):gsub("^\r?\n", "")
  elseif not a then
    local id = CMD and CMD > 0 and reaper.ReverseNamedCommandLookup(CMD)
    if not id then warn, status = true, "First add the script via Actions > New action > Load ReaScript" return end
    new = old .. (old ~= "" and "\n" or "") .. MARK_A .. "\nreaper.defer(function()\n  local id = reaper.NamedCommandLookup(\"_" .. id ..
      "\")\n  if id > 0 then reaper.Main_OnCommand(id, 0) end\nend)\n" .. MARK_B .. "\n"
  end
  if not new or not _G.load(new) then warn, status = true, "Scripts/__startup.lua cannot be edited safely, left unchanged" return end
  local f = io.open(START_FILE, "wb")
  if not f then warn, status = true, "Cannot write to Scripts/__startup.lua" return end
  f:write(new); f:close()
  autostart = not a
  warn, status = false, autostart and "The window will now open when REAPER starts" or "The window will no longer open when REAPER starts"
end

---------------------------------------------------------------- sections (each returns the y where it ended)
local G = 4
local function sec_preset(x, y, cw)
  local g = G
  rect(x - 4, y - 4, cw + 8, 172, PANEL)
  head("PICK A PRESET", "click, or type e.g. 5D", x, y, cw)
  y = y + 22
  local lab = 50
  local x0, rw = x + lab, cw - lab
  text("Setlist", x, y, lab, 24, 13, .65, 0)
  local w = (rw - 6 * g) / 7
  local wide = (3 * w + g) / 2
  for i = 0, 12 do
    local cx, cy, bw = x0, y, w
    if i < 2 then cx, bw = x0 + i * (wide + g), wide
    elseif i < 6 then cx = x0 + (i + 1) * (w + g)
    else cx, cy = x0 + (i - 6) * (w + g), y + 26 end
    if choice(setlist_name(i), cx, cy, bw, 22, setlist == i) then setlist = i; save("setlist", i) end
  end
  y = y + 56
  text("Bank", x, y, lab, 46, 13, .65, 0)
  w = (rw - 15 * g) / 16
  for i = 1, 32 do
    if choice(i, x0 + (i - 1) % 16 * (w + g), y + (i - 1) // 16 * 25, w, 21, bank == i) then bank = i; save("bank", i) end
  end
  y = y + 54
  text("Preset", x, y, lab, 24, 13, .65, 0)
  w = (rw - 7 * g) / 8
  for i = 1, 8 do if choice(L[i], x0 + (i - 1) * (w + g), y, w, 24, letter == i) then letter = i; save("letter", i) end end
  y = y + 40
  head("PRESET", "drag coloured tiles onto a track", x, y, cw); y = y + 20
  local p, p1, p2 = preset_cue(), part_cues()
  local big = math.floor(cw * .6)
  tile("preset", p, x, y, big, 54, 22, p.info)
  local rest = (cw - big - 2 * g) / 2
  tile("part1", p1, x + big + g, y, rest, 54, 13, p1.info)
  tile("part2", p2, x + big + 2 * g + rest, y, rest, 54, 13, p2.info)
  return y + 62
end
local function sec_live(x, y, cw)
  head("SCENES", "CC43", x, y, cw); y = row("sc", scenes, x, y + 20, cw, 42, 8, 19, true) + 4
  head("FOOTSWITCHES (STOMPS)", "CC35-42", x, y, cw); y = row("fs", stomps, x, y + 20, cw, 28, 8, 16) + 4
  head("MODE AND PRESET STEP", "CC47, CC63", x, y, cw); y = row("md", modes, x, y + 20, cw, 28, 5, 14) + 4
  head("EXPRESSION PEDALS", "CC1, CC2", x, y, cw); y = row("ex", expr, x, y + 20, cw, 28, 8, 13) + 4
  head("OTHER", "CC44, 45, 46, 62", x, y, cw)
  return row("ot", other, x, y + 20, cw, 28, 7, 13) + 4
end
local function sec_grid(x, y, cw)
  local g, lab = G, 42
  head("GRID: ON / BYPASS", "CC65-68", x, y, cw); y = y + 20
  local w = (cw - lab - 10 * g) / 11
  for i, n in ipairs { "Gate", 1, 2, 3, 4, 5, 6, 7, 8, "Mute", "Solo" } do
    text(n, x + lab + (i - 1) * (w + g), y, w, 16, 12, .65)
  end
  y = y + 18
  for r = 1, 4 do
    text("Row " .. r, x, y, lab, 44, 13, .65, 0)
    for i, c in ipairs(grid[r]) do
      local cx = x + lab + (i - 1) * (w + g)
      tile("g" .. r .. "." .. i .. "a", c[1], cx, y, w, 21, 12)
      tile("g" .. r .. "." .. i .. "b", c[2], cx, y + 23, w, 21, 12)
    end
    y = y + 51
  end
  return y + 4
end
local function sec_looper(x, y, cw)
  head("LOOPER X", "CC48-60", x, y, cw); y = row("lo", looper, x, y + 20, cw, 30, 6, 13) + 4
  head("LOOPER QUANTIZE (beats)", "CC58", x, y, cw); y = row("qu", quant, x, y + 20, cw, 28, 10, 14) + 4
  head("LOOPER ROUTING", "CC61", x, y, cw)
  return row("ro", routing, x, y + 20, cw, 28, 7, 13) + 4
end

local scroll, content = 0, 0
local BAR = 26

local function bar_button(label, x, y, w, on)
  rect(x, y + 3, w, BAR - 6, on and SEL or hit(x, y, w, BAR) and not press and BTNH or BTN)
  text(label, x, y, w, BAR, 13, .95)
  return hit(x, y, w, BAR)
end

local function frame()
  local W, H = gfx.w, gfx.h
  down = gfx.mouse_cap & 1 == 1
  local real_click = down and last_cap & 1 == 0
  up = not down and last_cap & 1 == 1
  last_cap, hover = gfx.mouse_cap, nil
  local view = H - BAR
  local in_view = gfx.mouse_y < view
  click = real_click and in_view
  rect(0, 0, W, H, BG)

  if gfx.mouse_wheel ~= 0 then scroll = scroll - gfx.mouse_wheel / 3; gfx.mouse_wheel = 0 end
  scroll = math.floor(math.max(0, math.min(scroll, content - view)))

  -- wide window (docked at the bottom) = 4 columns, normal = 2, narrow (docked at the side) = 1
  local cols
  if W >= 1500 then cols = { { sec_preset }, { sec_live }, { sec_grid }, { sec_looper } }
  elseif W >= 820 then cols = { { sec_preset, sec_live }, { sec_grid, sec_looper } }
  else cols = { { sec_preset, sec_live, sec_grid, sec_looper } } end
  local m, low = 10, 0
  local cw = math.floor((W - (#cols + 1) * m) / #cols)
  for i, c in ipairs(cols) do
    local y = m - scroll
    for _, sec in ipairs(c) do y = sec(m + (i - 1) * (cw + m), y, cw) end
    low = math.max(low, y + scroll)
  end
  content = low
  if content > view then      -- scrollbar
    local bh = math.max(20, view * view / content)
    rect(W - 4, scroll / (content - view) * (view - bh), 3, bh, BTNH)
  end
  if not in_view then hover = nil end

  ---------------- dragging
  if press then
    if down and math.abs(gfx.mouse_x - px) + math.abs(gfx.mouse_y - py) > 5 then dragging = true end
    if dragging and down then drag_frame(W, H) end
    if up then
      local cue, inside, was = press.cue, hit(0, 0, W, H), dragging
      stop_drag()
      if was and not inside then
        local t = target(reaper.GetMousePosition())
        if t then insert(cue, t) else warn, status = false, "Cannot drop there, drop the tile on a track" end
      else
        warn, status = false, "Grab the tile and drag it out of the window onto a track"
      end
    end
  end
  if gfx.setcursor then gfx.setcursor(press and 32646 or hover and 32649 or 32512) end

  ---------------- status bar
  local s, bad = status, warn
  local docked = gfx.dock(-1) & 1 == 1
  if hover and not press then s, bad = hover.name .. "    " .. hover.info, false end
  if typed ~= "" then s, bad = "Preset: " .. typed .. "_", false end
  rect(0, view, W, BAR, bad and RED or { .07, .07, .08 })
  local b1, b2 = 100, 130
  text(s, 8, view, W - b1 - b2 - 24, BAR, 14, .95, 0)
  local on_dock = bar_button(docked and "Undock" or "Dock at bottom", W - b1 - 4, view, b1, docked)
  local on_start = bar_button("Start with REAPER", W - b1 - b2 - 8, view, b2, autostart)
  if real_click and on_dock then toggle_dock() elseif real_click and on_start then toggle_autostart() end
end

local function key(ch)
  if ch >= 48 and ch <= 57 then typed = (typed .. string.char(ch)):sub(-2)
  elseif ch == 8 then typed = ""
  elseif ch == 32 then reaper.Main_OnCommand(40044, 0)      -- space: play / stop
  elseif ch > 32 and ch < 127 then
    local i, n = ("ABCDEFGH"):find(string.char(ch):upper(), 1, true), tonumber(typed)
    if i and (typed == "" or (n and n >= 1 and n <= 32)) then
      if n then bank = n; save("bank", n) end
      letter = i; save("letter", i)
    end
    typed = ""
  end
end

local function loop()
  local ch = gfx.getchar()
  while ch > 0 do
    if ch == 27 then
      if press then stop_drag() elseif gfx.dock(-1) & 1 == 0 then return end
    else key(ch) end
    ch = gfx.getchar()
  end
  if ch < 0 then return end
  frame()
  gfx.update()
  reaper.defer(loop)
end

-- running it again closes the window; the toolbar button is lit while it is open (REAPER 7.03+)
if reaper.set_action_options then reaper.set_action_options(1 | 4) end
gfx.init("QC MIDI", 1100, 590, tonumber(reaper.GetExtState(EXT, "dock")) or 0)
reaper.atexit(function()
  stop_drag()
  save("dock", math.floor(gfx.dock(-1)))
  if reaper.set_action_options then reaper.set_action_options(8) end
  gfx.quit()
end)
loop()
