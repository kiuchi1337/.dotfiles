local M = {}
local api, uv = vim.api, vim.uv or vim.loop

local cfg = {
  fps = 30, black_start_ms = 180,
  rain_duration = 5000, dissolve_duration = 1000,
  number_chance = 0.10, letter_chance = 0.15, glyph_change_chance = 0.012,
  persistence_frames = 100,
  head_mutation_chance = 0.035,
  head_brightness_frames = 5,
  slow_speed = { 0.08, 0.15 },
  medium_speed = { 0.25, 0.40 },
  fast_speed = { 0.55, 0.80 },
  slow_share = 0.30, fast_share = 0.15,
  acceleration_strength = 0.10,
  acceleration_smoothing = 0.025,
  acceleration_change_chance = 0.012,
  spawn_delay_max = 65, respawn_delay_max = 80,
  gap_chance = 0.045,
}

local ns = api.nvim_create_namespace('MatrixPersistent3')
local key_ns = api.nvim_create_namespace('MatrixPersistent3Skip')
local kana = {}
for code = 0xFF66, 0xFF9D do
  kana[#kana + 1] = vim.fn.nr2char(code)
end
local letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
local function glyph()
  local r = math.random()
  if r < cfg.number_chance then
    return tostring(math.random(0, 9))
  elseif r < cfg.number_chance + cfg.letter_chance then
    local i = math.random(#letters)
    return letters:sub(i, i)
  end
  return kana[math.random(#kana)]
end
local function speed()
  local r = math.random()
  local range
  if r < cfg.slow_share then range = cfg.slow_speed
  elseif r < cfg.slow_share + cfg.fast_share then range = cfg.fast_speed
  else range = cfg.medium_speed end
  return range[1] + math.random() * (range[2] - range[1])
end

-- 16 aufeinander abgestimmte Gruentoene, ohne weisse Spitzen.
local palette = {
  '#9AFFA8', '#81FB94', '#6AF486', '#55EC79',
  '#43E46C', '#31DC60', '#20D353', '#10C849',
  '#00BC40', '#00AD39', '#009D34', '#008C30',
  '#007A2B', '#006324', '#004F1D', '#003B16',
}
local function setup_colors()
  for i, color in ipairs(palette) do
    api.nvim_set_hl(0, 'MatrixP3_' .. i, { fg = color, bg = '#000000' })
  end
  api.nvim_set_hl(0, 'MatrixP3_BG', { bg = '#000000', fg = '#003B16' })
end

function M.start()
  local width, height = vim.o.columns, vim.o.lines
  if width < 10 or height < 5 then return end
  math.randomseed((uv.hrtime() + vim.fn.getpid() * 9973) % 2147483647)
  setup_colors()

  local old = {
    laststatus = vim.o.laststatus,
    showtabline = vim.o.showtabline,
    cmdheight = vim.o.cmdheight,
    guicursor = vim.o.guicursor,
  }
  vim.o.laststatus, vim.o.showtabline, vim.o.cmdheight = 0, 0, 0
  local buf = api.nvim_create_buf(false, true)
  local blanks = {}
  for y = 1, height do blanks[y] = string.rep(' ', width) end
  api.nvim_buf_set_lines(buf, 0, -1, false, blanks)
  local win = api.nvim_open_win(buf, false, {
    relative = 'editor', row = 0, col = 0,
    width = width, height = height,
    style = 'minimal', focusable = false, zindex = 200,
  })
  vim.wo[win].wrap = false
  vim.wo[win].winhl = 'Normal:MatrixP3_BG'
  vim.o.guicursor = ''
  io.write('\27[?25l'); io.flush()

  local layers = {
    { depth = 0, density = 0.36, factor = 0.28, lifetime = 0.55 },
    { depth = 1, density = 0.68, factor = 0.55, lifetime = 0.75 },
    { depth = 2, density = 0.56, factor = 1.00, lifetime = 1.00 },
    { depth = 3, density = 0.19, factor = 1.35, lifetime = 1.20 },
  }
  local kinds = { 0.65, 1.0, 1.45 }
  local function choose_kind()
    local r = math.random()
    return r < 0.25 and kinds[1] or (r < 0.78 and kinds[2] or kinds[3])
  end
  local streams = {}
  for _, layer in ipairs(layers) do
    for x = 1, width do
      if math.random() < layer.density then
        local base = speed() * layer.factor
        streams[#streams + 1] = {
          x = x, depth = layer.depth, factor = layer.factor,
          head = -math.random(0, 8),
          speed = base, speed_base = base, speed_target = base,
          pause = math.random(0, cfg.spawn_delay_max),
          layer_lifetime = layer.lifetime,
          lifetime = math.max(8, math.floor(
            cfg.persistence_frames * layer.lifetime * choose_kind())),
          cells = {},
        }
      end
    end
  end

  local interval = math.max(1, math.floor(1000 / cfg.fps))
  local black_frames = math.ceil(cfg.black_start_ms / interval)
  local rain_frames = math.ceil(cfg.rain_duration / interval)
  local decay_frames = math.max(1, math.ceil(cfg.dissolve_duration / interval))
  local frame, stopped = 0, false
  local timer = assert(uv.new_timer())
  local function cleanup()
    if stopped then return end
    stopped = true
    vim.on_key(nil, key_ns)
    timer:stop(); timer:close()
    if api.nvim_win_is_valid(win) then api.nvim_win_close(win, true) end
    if api.nvim_buf_is_valid(buf) then api.nvim_buf_delete(buf, { force = true }) end
    vim.o.laststatus = old.laststatus
    vim.o.showtabline = old.showtabline
    vim.o.cmdheight = old.cmdheight
    vim.o.guicursor = old.guicursor
    io.write('\27[?25h'); io.flush()
  end
  vim.on_key(function(_, typed)
    if not stopped and typed and typed ~= '' then
      vim.schedule(cleanup)
      return ''
    end
  end, key_ns)

  local function render()
    if stopped then return end
    if not api.nvim_win_is_valid(win) or not api.nvim_buf_is_valid(buf) then
      cleanup(); return
    end
    frame = frame + 1
    if frame <= black_frames then return end
    local tick = frame - black_frames
    if tick > rain_frames + decay_frames then cleanup(); return end
    local decaying = tick > rain_frames
    local progress = decaying and (tick - rain_frames) / decay_frames or 0
    local screen, marks, depths = {}, {}, {}
    for y = 1, height do
      screen[y], marks[y], depths[y] = {}, {}, {}
      for x = 1, width do
        screen[y][x] = ' '
        depths[y][x] = -1
      end
    end

    for _, stream in ipairs(streams) do
      local x = stream.x
      if stream.pause > 0 then
        stream.pause = stream.pause - 1
      else
        if not decaying then
          if math.random() < cfg.acceleration_change_chance then
            local variation = (math.random() * 2 - 1) * cfg.acceleration_strength
            stream.speed_target = stream.speed_base * (1 + variation)
          end
          stream.speed = stream.speed +
            (stream.speed_target - stream.speed) * cfg.acceleration_smoothing
        end
        local slowdown = decaying and (1 - 0.92 * progress) or 1
        local previous = math.floor(stream.head)
        stream.head = stream.head + stream.speed * slowdown
        local current = math.floor(stream.head)
        if not decaying then
          for y = previous + 1, current do
            if y >= 1 and y <= height and math.random() >= cfg.gap_chance then
              stream.cells[y] = {
                char = glyph(), age = 0, life = stream.lifetime,
                brightness = math.random(-1, 1),
                head_glow = math.random() < 0.35,
                -- Eigene, feste Verblasskurve je Zeichen.
                fade_power = 0.7 + math.random() * 0.9,
              }
            end
          end
          if stream.head > height + stream.lifetime then
            stream.head = -math.random(1, 8)
            stream.speed_base = speed() * stream.factor
            stream.speed = stream.speed_base
            stream.speed_target = stream.speed_base
            stream.pause = math.random(0, cfg.respawn_delay_max)
            stream.lifetime = math.max(8, math.floor(
              cfg.persistence_frames * stream.layer_lifetime * choose_kind()))
            stream.cells = {}
          end
        end
      end

      for y, cell in pairs(stream.cells) do
        cell.age = cell.age + (decaying and (1 + progress * 5) or 1)
        if cell.age >= cell.life then
          stream.cells[y] = nil
        else
          if not decaying then
            local chance = cell.age <= cfg.head_brightness_frames
              and cfg.head_mutation_chance or cfg.glyph_change_chance
            if math.random() < chance then cell.char = glyph() end
          end
          local fraction = cell.age / cell.life
          local fade = fraction ^ cell.fade_power
          local level = math.min(16, math.floor(fade * 16) + 1)
          local offset = ({ [0] = 10, [1] = 6, [2] = 2, [3] = 0 })[stream.depth]
          level = math.max(1, math.min(16, level + offset + cell.brightness))
          if not decaying and cell.head_glow
              and cell.age <= cfg.head_brightness_frames then
            level = math.max(1, level - 3)
          end
          -- Organic Dissolve bleibt: sanftes Auslaufen und zufaelliger Zerfall.
          local decay = decaying and math.min(1, progress * (
            ({ [0] = 1.13, [1] = 1.07, [2] = 1.00, [3] = 0.94 })[stream.depth]
          )) or 0
          local visible = not decaying or math.random() > 0.92 * decay * decay
          if visible and y >= 1 and y <= height and stream.depth >= depths[y][x] then
            if decaying then level = math.min(16, level + math.floor(decay * 8)) end
            screen[y][x] = cell.char
            marks[y][x] = 'MatrixP3_' .. level
            depths[y][x] = stream.depth
          end
        end
      end
    end

    local lines, byte_marks = {}, {}
    for y = 1, height do
      local offsets, pos = {}, 0
      for x = 1, width do
        offsets[x] = pos
        pos = pos + #screen[y][x]
      end
      lines[y] = table.concat(screen[y])
      byte_marks[y] = {}
      for x, group in pairs(marks[y]) do
        byte_marks[y][#byte_marks[y] + 1] = {
          group = group, first = offsets[x], last = offsets[x] + #screen[y][x],
        }
      end
    end
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for y, row in ipairs(byte_marks) do
      for _, m in ipairs(row) do
        api.nvim_buf_add_highlight(buf, ns, m.group, y - 1, m.first, m.last)
      end
    end
  end
  timer:start(0, interval, vim.schedule_wrap(function()
    local ok, err = pcall(render)
    if not ok then
      cleanup()
      vim.schedule(function()
        vim.notify('Matrix-Intro: ' .. tostring(err), vim.log.levels.ERROR)
      end)
    end
  end))
end
return M
