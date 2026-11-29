--- gliter.textobj — targets.vim's quotes and separators.
---
--- QUOTE objects — ' " ` — that work ON and AROUND their delimiters
--- and SEEK like targets.vim when the cursor is outside every pair:
---   * on or inside a pair: Vim's own pairing, replicated from
---     Neovim's textobject.c — parity pairing when the cursor is ON a
---     quote, the pair around it when it is between one pair's quotes;
---   * `a"` includes the whitespace after the closing quote (or before
---     the opening one), like the built-in — on every variant;
---   * backslash-escaped quotes follow 'quoteescape', like the built-in;
---   * anywhere else — in the GAP between two strings, before the
---     first pair, after the last, on a line with no pairs — gliter
---     seeks, in this order (the order targets.vim itself scores):
---       1. the NEXT pair on the cursor's line (a count skips, like
---          `in"`) — the gap between two strings behaves exactly like
---          `in"` does;
---       2. the LAST pair before the cursor, still on the cursor's own
---          line (targets.vim's 'll' — back to the pair you just
---          passed; this is where a cursor standing after a quote
---          goes);
---       3. the NEAREST pair on another line within `seek_lines`,
---          distance in lines first, characters second; at a tie the
---          pair BEFORE the cursor wins.
---   * in"/il" (and an"/al"/In"/Il") keep targets.vim's forced
---     directions: the next/last pair strictly after/before the
---     cursor, this line first, then across lines, count skipping
---     pairs. From on or inside a pair the pair you are on never
---     counts as next or last — targets.vim's smart quote skipping.
---   Triple-quoted strings (``` fences, '''/""" docstrings) are NOT
---   detected — a run of quotes is just that many single quotes, the
---   way Vim's own objects read it; nvim-various-textobjs covers
---   those.
---   i" a" I"    inside / around / inside-trimmed
---   in" an" In" force the NEXT pair after the cursor (a count skips)
---   il" al" Il" force the LAST pair before it (a count skips)
---
--- SEPARATOR objects — , . ; : + - = ~ _ * # / \ | & $ by default — the
--- region between the nearest separator before the cursor and the nearest
--- one after it, across line boundaries when the list runs over them.
---
--- WRAPPED objects — any other plugin's text objects, the seek
---   behaviors the plugin that made them already have, added on top of
---   them. Map the base key yourself — nvim-various-textobjs, mini.ai,
---   nvim-treesitter-textobjects, whatever selects — at the plain key
---   or at the `i`-prefixed one (both conventions work), and wrap it:
---     vim.keymap.set({ 'o', 'x' }, 'u', vt.url)   -- or 'iu'
---     require('gliter.textobj').wrap 'u'
---   and the key gains the family the quotes have. THE PLUGIN IS NEVER
---   MODIFIED and never re-implemented — the wrapped object's own
---   selection machinery is the only engine, the rhs asked at a
---   position and the region it leaves read back off the selection,
---   nothing else, its calls never rewritten, never re-argued:
---     `iu`  i"'s own key — the simple rule the family runs on
---           everywhere: the object the cursor is on or inside first,
---           else whichever of the two directions is CLOSER — fewer
---           lines away wins (the forward candidate measured to its
---           start, the backward one to its end), a tie decided by
---           #chars, an exact tie forward;
---     `in`u FORWARD — exactly what the base object itself selects
---           from the cursor under the plugin that made it (a
---           various-style object answers the object the ask stands on
---           or in front of, else the first one below within its OWN
---           window — that window is the member's whole reach): one
---           ask at the cursor, [count] hopping the ask past each
---           answer's end;
---     `il`u BACKWARD — the mirror of the forward member, implemented
---           here on top of the forward rhs: the object ending closest
---           before the cursor, else the last object of the lines
---           above — up to THE OBJECT'S OWN WINDOW when it has one,
---           else up to seek_lines — [count] accumulating going back;
---           a line's objects are enumerated by asking forward from
---           its first byte — an ask past an answer's end yields the
---           next one, every answer a whole object, no ask per byte.
---   THE OBJECT'S OWN WINDOW — an nvim-various-textobjs pattern object
---   documents how far its own forward search looks (`forwardLooking`:
---   number 5 lines, url 15, subword the line only). The mirror and
---   the nearest step run with THAT window: `il`u looks at most as
---   many lines up as the object itself looks down, `i`u compares its
---   two windows' answers — the same window limit the object runs
---   with on its own key, read LIVE from the installed plugin's
---   config (the plugin itself untouched, upstream as it ships). Any
---   other rhs — a user closure, mini.ai, another plugin's object —
---   has no window of its own and runs with `seek_lines` instead,
---   never a guess.
---   The forward contract holds by construction: every ask sits at or
---   past the previous answer's end, and an answer that ENDS before
---   its ask (a nearest-style rhs answering the object behind it)
---   stops the enumeration instead of feeding it — no answer is ever
---   collected twice, no ask ever repeats a position.
---   THE FIRST PRESS IS THE FAMILY'S: every text-object press passes
---   through operator-pending or Visual the instant before its keys
---   are read, and a ModeChanged guard audits the family's keys right
---   there — a mapping installed after setup (a lazy loader's
---   placeholder, a plugin that maps the keys on load, a stale
---   direction-taking mapping an old setup left behind) loses the keys
---   before the press can hit it, no later guard needed. A
---   direction-taking various call (`url('nearest')` in its string)
---   is a FAMILY mapping, not an object mapping — never adopted as
---   the family's object: an upstream various ignores the argument
---   and answers forward, which is exactly the "first press did the
---   default behavior" failure.
---   THE LATE-LOADING rhs: the first press of a lazy-loaded object
---   invokes the loader's placeholder, whose only act is installing
---   the real object at the base key. The ask notices the rhs change
---   underneath and stops the member at once — no line sweep ever
---   burns over a no-op — and the press re-reads the rhs and takes
---   the member again with the real object, once.
---   The rhs is read LIVE at every press — from `iu` first, then the
---   snapshot of the inner key the takeover replaced, then `u`,
---   whichever is mapped right now — so the mapping can be remade
---   anytime; a Lua-function rhs is called, a `<cmd>lua …<CR>` one run
---   as Ex, and a rhs that names another mapping (a `<Plug>` chain,
---   the nvim-treesitter-textobjects convention) is followed to its.
---   A mapping at `iu` is taken over, its rhs snapshotted at the
---   family's build — and the reclaim guards re-snapshot it whenever
---   it is remapped, so the wrap always wraps the newest object.
---   setup { wrap = { 'u' } } builds the same family at setup time;
---   whatever objects another plugin selects are the ones asked,
--- Everything behaves like Vim's built-ins at the edges:
---   * `ci"` on `""` inserts BETWEEN the quotes (the one-character-space
---     trick targets.vim and mini.ai use), `di"` deletes nothing, `yi"`
---     yanks nothing;
---   * `vi"` on `""` leaves exactly the selection Vim's own `vi"` leaves
---     (cursor on the opening quote, anchor on the closing one);
---   * no pair anywhere: the pending operator is CANCELLED, like Vim's
---     E348 — nothing is changed, nothing is inserted;
---   * `ci"new<Esc>` then `.` repeats, and the cursor column rules are
---     Vim's (selection ends on the closing delimiter).
---
--- Mappings created after setup() win in Vim, so the keys are guarded:
--- re-asserted once every plugin has loaded (VimEnter), audited three
--- seconds in, and audit-first on BufEnter/FileType/UIEnter/InsertEnter
--- — while the keys are gliter's nothing at all happens; a guard that
--- finds one gone maps every key again (the last mapping created wins
--- in Vim) and deletes a buffer-local thief first. `reclaim = false`
--- opts out of every guard; :GliterTextobjClaim re-asserts on demand
--- and :GliterTextobjCheck names who owns a key.
---
--- HOW THE MAPPINGS ARE MADE (every idiom verified against real nvims
--- 0.10 and 0.12):
---   * the OPERATOR-pending side is an <expr> mapping returning one of
---     two strings: '<Esc>' — which cancels the pending operator when
---     there is nothing to select — or '<Plug>(gliter-textobj)', a
---     plain mapping that performs the selection (cursor to the start,
---     `normal! v`, cursor to the end; for an empty region and the
---     operators that can act on one — c and d — one space is inserted
---     and selected, so the operator eats the space, not the quotes);
---   * the VISUAL side is a plain Lua mapping: force charwise, cursor to
---     the start, `o` (swap corners), cursor to the end — the selection
---     is exactly the region whichever corner the user started from.
---
--- USAGE (from your init.lua)
---   require('gliter.textobj').setup()                -- defaults
---   require('gliter.textobj').setup { seek_lines = 0 } -- current line only
---   require('gliter.textobj').setup { reclaim = false } -- keep whoever mapped later
---   vim.keymap.set({ 'o', 'x' }, 'u', vt.url)      -- your own text object
---   require('gliter.textobj').wrap 'u'               -- iu/inu/ilu on top of it
---   require('gliter').setup { textobj = true }        -- through gliter

local M = {}

M.did_setup = false

-- the last wrapped press's ask count, for tests and for
-- `:lua =require('gliter.textobj').last_walk` debugging:
-- { trials = n } — the rhs invocations the last press spent (the
-- disambiguation probe's included); `delegated = true` + `via` —
-- 'plugin-direction' (the user's own family mapping answered) or
-- 'object-direction' (the wrapped object's own engine answered, one
-- invocation) — when the press never walked
M.last_walk = nil

local defaults = {
  -- the quote characters that get i/a/I objects (with in/an/il/al when
  -- seek is on); set the list to change which are mapped
  quotes = { '"', "'", '`' },
  -- targets.vim's default separator set; each gets i/a/I objects
  separators = { ',', '.', ';', ':', '+', '-', '=', '~', '_', '*', '#', '/', '\\', '|', '&', '$' },
  seek = true, -- quotes work from on/around a pair, and look
  -- next/last when the cursor is outside every pair (in"/an"/il"/al")
  seek_lines = 200, -- how many lines each way a quote seek and a
  -- wrapped object's backward member and nearest step look. The
  -- forward member's reach is the rhs's own (a various-style
  -- object looks a few lines below on its own); the backward one
  -- asks the rhs about one line at a time going up, so an unfound
  -- `il`u costs about two asks a line — lower this (and the
  -- forward member is untouched: it is the rhs's own behavior)
  -- for a snappier give-up. A press's asks are hard-capped at 512
  -- whatever this says; over the cap the press gives up with a
  -- notice instead of burning
  multiline_sep = 50, -- how many lines each way a separator object
  -- searches for its delimiters
  reclaim = true, -- re-assert the mappings on VimEnter, after every
  -- plugin has loaded — mappings created later win in Vim, so this
  -- takes gliter's keys back from whatever mapped over them

  -- the foreign base keys whose i<key>/in<key>/il<key> family setup
  -- builds on top of the user's own o/x mapping for the key — at the
  -- plain key or at the `i`-prefixed one, either place (wrap() takes a
  -- key anytime, even after setup)
  wrap = {},
}
local cfg = vim.deepcopy(defaults)

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = 'gliter.textobj' })
end

local function say_later(msg)
  -- never from inside the expression itself: the message area belongs to
  -- the mapping's caller
  vim.schedule(function()
    notify(msg)
  end)
end

---------------------------------------------------------------- regions --

--- The cursor as (row, 1-based byte col) — nil (with a reason) when the
--- editor will not give one up: exotic call contexts must not turn into
--- arithmetic-on-nil.
---@return integer? row
---@return integer? col
---@return string? why
local function here()
  local ok, pos = pcall(vim.api.nvim_win_get_cursor, 0)
  if not ok or type(pos) ~= 'table' or type(pos[1]) ~= 'number' or type(pos[2]) ~= 'number' then
    return nil, nil, 'no cursor to work from here'
  end
  if pos[1] < 1 or pos[2] < 0 then
    return nil, nil, 'no cursor to work from here'
  end
  return pos[1], pos[2] + 1, nil
end

--- 'quoteescape' as a string of escape bytes (never empty).
local function qe()
  local v = vim.bo.quoteescape
  if type(v) ~= 'string' or v == '' then
    return '\\'
  end
  return v
end

--- One line's line as it is in the buffer.
local function line_at(l)
  return vim.api.nvim_buf_get_lines(0, l - 1, l, false)[1] or ''
end

------------------------------------------------------------- vim's own --
-- Neovim's textobject.c, translated: the pairing the built-in
-- i"/a" do on a line, so that on or inside a string gliter picks the
-- very same pair the built-in picks. quote_pairs below IS the
-- algorithm: quotes pair up from the line start (parity), a quote
-- escaped by 'quoteescape' is content, and a quote with no partner
-- opens nothing. The pair the built-in selects from `col` is then:
--   * the pair whose quotes contain `col` — on either quote (parity
--     decides which pair a quote belongs to, exactly the built-in's
--     loop over find_next_quote pairs) or strictly between them;
-- everywhere else (the gap between two pairs, before the first, after
-- the last, no pairs at all) the built-in either pairs the gap between
-- two adjacent quotes as a pseudo-string or FAILS — gliter does neither:
-- it seeks (next pair on the line, then last, then nearest), the
-- order targets.vim itself scores.

--- The `q` quote bytes of one line, left to right (1-based). A quote
--- escaped by 'quoteescape' is content, not a delimiter.
---@param line string
---@param q string
---@return table
local function quote_cols(line, q)
  local esc = qe()
  local out = {}
  local i, n = 1, #line
  while i <= n do
    local c = line:sub(i, i)
    if esc:find(c, 1, true) then
      i = i + 2 -- escaped chars stay inside the string
    elseif c == q then
      out[#out + 1] = i
      i = i + 1
    else
      i = i + 1
    end
  end
  return out
end

--- The quote pairs of one line, as {s = open col, e = close col}
--- (1-based bytes), paired in parity order — Vim's own pairing. A
--- quote with no partner opens nothing.
---@param line string
---@param q string
---@return table[]
local function quote_pairs(line, q)
  local out = {}
  local open_at = nil
  for _, p in ipairs(quote_cols(line, q)) do
    if open_at then
      out[#out + 1] = { s = open_at, e = p }
      open_at = nil
    else
      open_at = p
    end
  end
  return out
end

--- The pair a forced direction picks from ONE line's pairs: 'around' the
--- cursor (on or inside a pair), the 'next' one starting after it, or
--- the 'last' one ending before it; `count` skips that many. nil when
--- there is none.
---@param pairs table[]
---@param col integer the cursor's 1-based byte column
---@param where 'around'|'next'|'last'
---@param count integer
---@return table?
local function seek_pair(pairs, col, where, count)
  if where == 'around' then
    for _, p in ipairs(pairs) do
      if col >= p.s and col <= p.e then
        return p
      end
    end
    return nil
  end
  if where == 'next' then
    local n = 0
    for _, p in ipairs(pairs) do
      if p.s > col then
        n = n + 1
        if n >= count then
          return p
        end
      end
    end
    return nil
  end
  local n = 0
  for i = #pairs, 1, -1 do
    if pairs[i].e < col then
      n = n + 1
      if n >= count then
        return pairs[i]
      end
    end
  end
  return nil
end

------------------------------------------------------------- all pairs --
-- Every same-line pair in the buffer, in document order — what the
-- forced directions walk, so their count keeps accumulating across
-- lines. Cached per buffer + changedtick: an edit invalidates, a
-- scroll or a repeat does not.

local all_cache = {} -- [buf] = { tick, q, pairs }

--- EVERY same-line pair in document order, for the forced directions
--- and their counts.
---@param q string
---@return table[] pairs {sl, sc, el, ec}
local function all_pairs_buf(q)
  local buf = vim.api.nvim_get_current_buf()
  local tick = vim.b[buf].changedtick or 0
  local c = all_cache[buf]
  if c and c.tick == tick and c.q == q then
    return c.pairs
  end
  local total = vim.api.nvim_buf_line_count(0)
  local lines = vim.api.nvim_buf_get_lines(0, 0, total, false)
  local pairs = {}
  for r, line in ipairs(lines) do
    if line:find(q, 1, true) then
      for _, p in ipairs(quote_pairs(line, q)) do
        pairs[#pairs + 1] = { sl = r, sc = p.s, el = r, ec = p.e }
      end
    end
  end
  all_cache = { [buf] = { tick = tick, q = q, pairs = pairs } }
  return pairs
end

------------------------------------------------------------- the objects --

-- The mapped objects, by index. The operator-pending side is an <expr>
-- mapping (it must be able to say '<Esc>'), and expression mappings
-- cannot run :normal — so the expr side computes the region and returns
-- '<Plug>(gliter-textobj-N)', a PLAIN per-object mapping (side effects
-- allowed) that selects the region — computing it AGAIN, so that a
-- dot-repeat, which replays the plug keys directly, follows the cursor
-- instead of a stale stash.
local objects = {}

--- A found region {sl, sc, el, ec} turned into the region of kind
--- 'i'/'a'/'I': between the delimiters, the delimiters plus Vim's
--- whitespace rule, or the trimmed inside — whitespace stripped.
---@param reg table
---@param kind 'i'|'a'|'I'
---@return integer sl
---@return integer sc
---@return integer el
---@return integer ec
local function finish_region(reg, kind)
  local sl, sc, el, ec = reg.sl, reg.sc, reg.el, reg.ec
  if kind == 'a' then
    -- the built-in's a" rule, on every variant: the quotes plus every
    -- space/tab after the closing quote, or before the opening one when
    -- there is none after
    local tclose = line_at(el)
    if tclose:sub(ec + 1, ec + 1):find('^[ \t]') then
      while ec < #tclose and tclose:sub(ec + 1, ec + 1):find('^[ \t]') do
        ec = ec + 1
      end
    else
      local topen = line_at(sl)
      while sc > 1 and topen:sub(sc - 1, sc - 1):find('^[ \t]') do
        sc = sc - 1
      end
    end
  else
    sc, ec = sc + 1, ec - 1
    if kind == 'I' then
      -- the spaces/tabs around the content, stripped
      local l = line_at(sl)
      while sc <= ec and l:sub(sc, sc):find('^%s') do
        sc = sc + 1
      end
      local l2 = line_at(el)
      while ec >= sc and l2:sub(ec, ec):find('^%s') do
        ec = ec - 1
      end
    end
  end
  return sl, sc, el, ec
end

--- One separator region: the region between the nearest `sep` before the
--- cursor and the nearest one after it — on this line or up to
--- multiline_sep lines away — raw between the delimiters for 'i',
--- whitespace-trimmed for 'I', delimiters included for 'a'. nil (with a
--- reason) when a side is missing.
---@param sep string
---@param kind 'i'|'a'|'I'
---@return integer? sl
---@return integer? sc
---@return integer? el
---@return integer? ec
---@return string? why
local function separator_region(sep, kind)
  local row, col = here()
  if not row then
    return nil, nil, nil, nil, col
  end
  local total = vim.api.nvim_buf_line_count(0)
  local span = math.max(0, tonumber(cfg.multiline_sep) or 0)
  local from = math.max(1, row - span)
  local to = math.min(total, row + span)
  local lines = vim.api.nvim_buf_get_lines(0, from - 1, to, false)

  -- a flat string over the slice (a separator never matches across
  -- lines: the seams are \n), with every line's start offset recorded
  local offsets, parts, off = {}, {}, 0
  for i, l in ipairs(lines) do
    offsets[i] = off + 1
    parts[#parts + 1] = l
    parts[#parts + 1] = '\n'
    off = off + #l + 1
  end
  local flat = table.concat(parts)
  local cur = offsets[row - from + 1] + col - 1 -- 1-based byte of the cursor

  local bs, as = nil, nil
  for i = cur, 1, -1 do
    if flat:sub(i, i) == sep then
      bs = i
      break
    end
  end
  for i = cur + 1, #flat do
    if flat:sub(i, i) == sep then
      as = i
      break
    end
  end
  if not bs or not as then
    local shown = sep == '\\' and '\\' or sep
    return nil, nil, nil, nil, ('no %s before and after the cursor'):format(shown)
  end

  local s, e = bs, as
  if kind ~= 'a' then
    -- 'i': the raw content between the delimiters, nothing trimmed
    -- 'I': the content with leading/trailing whitespace (space, tab,
    -- newline) stripped
    s, e = bs + 1, as - 1
    if kind == 'I' then
      while s <= e and (flat:sub(s, s) == ' ' or flat:sub(s, s) == '\t' or flat:sub(s, s) == '\n') do
        s = s + 1
      end
      while e >= s and (flat:sub(e, e) == ' ' or flat:sub(e, e) == '\t' or flat:sub(e, e) == '\n') do
        e = e - 1
      end
    end
  end
  -- `,,` (or all-whitespace content for 'I'): s ends up past e, which is
  -- the empty region sc == ec + 1 — the caller's empty handling applies
  -- (c and d get the space trick, visual gets Vim's own selection)

  -- flat offsets back to (line, column)
  local function at(off, is_start)
    local idx = 1
    while idx < #offsets and offsets[idx + 1] <= off do
      idx = idx + 1
    end
    if flat:sub(off, off) == '\n' then
      -- a seam: no Vim selection sits ON a newline. The start snaps
      -- forward to the next line's first column; the end snaps back to
      -- its line's LAST character (a selection through the newline is
      -- not representable — the newline is simply not taken) — the raw
      -- inner object once failed outright here ("the region landed on
      -- a line seam") on every wrapped call whose separator ended its
      -- line
      if is_start and idx < #offsets then
        return from + idx, 1
      end
      return from + idx - 1, math.max(1, #lines[idx])
    end
    return from + idx - 1, off - offsets[idx] + 1
  end
  local sl, sc = at(s, true)
  local el, ec = at(e, false)
  if not (sl and el) then
    return nil, nil, nil, nil, 'the region landed on a line seam'
  end
  return sl, sc, el, ec
end

------------------------------------------------------ wrapped objects --
-- Any other plugin's text objects with the seek behaviors the plugin
-- that made them already has, the rhs asked at a position and its
-- answer read back off the selection — nothing else. See the header
-- for the family's contract. THE PIECES:
--   * wrap_ask      ONE rhs invocation at ONE position, the answer
--                   read back; nil when it selected nothing there
--   * wrap_forward  the forward member — the rhs's own behavior
--                   from the cursor, [count] hopping past answers
--   * line_objects  one line's objects, enumerated by asking forward
--                   from its first byte — the mirror's primitive
--   * wrap_backward the backward member — the mirror of the forward
--   * wrap_nearest  the plain member — i"'s own cascade
--
-- HAZARD CONTROLS (the ones the asks still need — the walk's own are
-- gone with the walk):
--   * a RE-ENTRY LATCH: an rhs that invokes the family again (plugin
--     delegation through maparg, a `:normal iu`) is refused — the
--     naive engine recurses without bound (a hang, or E5108 stack
--     overflow) otherwise;
--   * a SHAPE GUARD on every ask: an rhs that changes the buffer's
--     line count mid-press makes every cached row stale — the press
--     abandons instead of restoring "the ask's line" onto whatever
--     text sits at that stale row (which destroyed user data);
--   * the rhs's own "not found" chime would ring on every empty ask
--     — the press is synchronous, so nothing can interleave, and the
--     chime is muted for its duration alone (the latch above keeps
--     the save/restore balanced: no nested press can interleave).
--
-- THE FIXED BOUNDS (Power of Ten: every loop a literal cap, no
-- user-grown input inside one) —
local MAX_COUNT = 99  -- [count] past 99 is refused, not walked
local MAX_HOPS = 64   -- objects one line's enumeration may yield
local MAX_ASKS = 512  -- rhs invocations one press may spend, then a
-- notice instead of burning
-- the press's ask state: the counter for M.last_walk, the base for
-- the notices. One press at a time (the latch); reset by the body.
local ask_count = 0
local ask_base = '?'
-- the press's RELOAD WATCH: the family's object, its rhs's identity
-- (the function or the command string), and whether a reload was
-- already taken. A lazy loader's placeholder installs the real object
-- at the base key as its only act; an ask that notices the rhs changed
-- underneath stops the member at once (the marker below) and the press
-- re-reads the rhs and takes the member again, once
local watch_o = nil
local watch_id = nil
local watch_done = false
local RELOAD_MARK = 'rhs reloaded mid-press'
-- the press latch: one wrapped press at a time (a nested invocation —
-- an rhs that delegates back into the family — is refused, never
-- recursed into)
local in_press = false

--- Is this mapping gliter's own? Never invoked as a wrapped rhs:
--- that is this very family (the takeover's own `iu`, another
--- gliter key a user's rhs names). PRECISELY: ours are the mappings
--- apply_maps creates — every one carries the 'gliter.textobj: '
--- desc prefix — and gliter's own <Plug> mappings. A foreign rhs
--- that merely MENTIONS gliter in its code (a user wrapper calling
--- a gliter object — `require('gliter.…')`) is NOT ours; the old
--- substring test ate exactly those.
local function map_is_ours(m)
  if type(m) ~= 'table' or vim.tbl_isempty(m) then
    return false
  end
  if type(m.lhs) == 'string' and m.lhs:find('^<Plug>%(gliter') then
    return true
  end
  return type(m.desc) == 'string'
    and m.desc:find('^gliter%.textobj: ') ~= nil
end

--- One mapping as an invocable rhs: { fn } for a Lua callback, or
--- { cmd } for a `<cmd>…<CR>`/`:…<CR>` Ex body. A rhs that names
--- another mapping (a `<Plug>` chain, the nvim-treesitter-textobjects
--- convention) is followed to what it names, mapping by mapping, up
--- to a small bound — gliter's own never followed into. nil when the
--- mapping carries nothing usable (an <expr> string, raw keys).
local function map_to_rhs(m, mode)
  for _ = 1, 8 do
    if type(m) ~= 'table' or vim.tbl_isempty(m) then
      return nil
    end
    if type(m.callback) == 'function' then
      return { fn = m.callback }
    end
    if type(m.rhs) ~= 'string' or m.rhs == '' then
      return nil
    end
    local body = m.rhs:match('^<[cC][mM][dD]>(.*)<[cC][rR]>$')
      or m.rhs:match('^:(.*)<[cC][rR]>$')
    if body then
      return { cmd = body }
    end
    -- a rhs that names a mapping: follow it (never gliter's — a user
    -- rhs naming one of gliter's keys is a self-reference, not an
    -- object)
    local next_m = vim.fn.maparg(m.rhs, mode, false, true)
    if type(next_m) == 'table' and not vim.tbl_isempty(next_m)
      and not map_is_ours(next_m) and next_m.rhs ~= m.rhs then
      m = next_m
    else
      return nil
    end
  end
  return nil
end

--- The wrapped family's rhs, read LIVE: the user's own mapping at the
--- inner key (`iu`) first, then at the plain base key (`u`) —
--- whichever is mapped right now, whichever plugin mapped it, in
--- either mode. gliter's own mappings are never the rhs (this very
--- family would recurse into itself); when both places are gliter's
--- or unmapped, the inner key's SNAPSHOT stands — the i-convention
--- object the takeover replaced (various' default keymaps put a
--- DIFFERENT object at plain `n` — nearEoL — while the wrapped one is
--- the `in` number), read at the family's build and re-read by every
--- apply_maps pass (the reclaim guards run them, so a remapped object
--- is adopted again).
local function wrap_rhs(o)
  local inner = 'i' .. o.base
  for _, lhs in ipairs({ inner, o.base }) do
    for _, mode in ipairs({ 'x', 'o' }) do
      local m = vim.fn.maparg(lhs, mode, false, true)
      if not map_is_ours(m) then
        local r = map_to_rhs(m, mode)
        if r then
          return r
        end
      end
    end
    if lhs == inner and o.snapin then
      return o.snapin
    end
  end
  return nil
end

--- (ar, ac) at or before (br, bc) — positions as (row, 1-based byte).
local function pos_le(ar, ac, br, bc)
  return ar < br or (ar == br and ac <= bc)
end

--- (ar, ac) strictly before (br, bc).
local function pos_lt(ar, ac, br, bc)
  return ar < br or (ar == br and ac < bc)
end

--- One byte forward/backward, across the line seams — past a line's
--- last byte is the next line's first, before its first the previous
--- line's last. nil at the buffer's edge.
local function pos_step(pos, fwd)
  local n = #line_at(pos[1])
  if fwd then
    if pos[2] < n then
      return { pos[1], pos[2] + 1 }
    end
    if pos[1] >= vim.api.nvim_buf_line_count(0) then
      return nil
    end
    return { pos[1] + 1, 1 }
  end
  if pos[2] > 1 then
    return { pos[1], pos[2] - 1 }
  end
  if pos[1] <= 1 then
    return nil
  end
  return { pos[1] - 1, math.max(1, #line_at(pos[1] - 1)) }
end

--- The byte just past a region's end. nil at the buffer's edge.
local function pos_after(reg)
  if reg.ecol < #line_at(reg.erow) then
    return { reg.erow, reg.ecol + 1 }
  end
  if reg.erow >= vim.api.nvim_buf_line_count(0) then
    return nil
  end
  return { reg.erow + 1, 1 }
end

--- Does the region contain the position?
local function reg_covers(reg, row, col)
  return pos_le(reg.srow, reg.scol, row, col) and pos_le(row, col, reg.erow, reg.ecol)
end

--- A cursor position clamped into the buffer as it stands RIGHT NOW —
--- nvim_win_set_cursor does NOT clamp past the line's end, and a
--- stale (row, col) after an rhs reshaped the buffer must not
--- become a cursor past EOL or a selection that cannot exist
local function clamp_pos(row, col)
  local total = vim.api.nvim_buf_line_count(0)
  if row < 1 then
    row = 1
  end
  if row > total then
    row = total
  end
  local len = #(vim.api.nvim_buf_get_lines(0, row - 1, row, false)[1] or '')
  if col < 1 or len == 0 then
    col = 1
  elseif col > len then
    col = len
  end
  return row, col
end

--- The live selection's corners as a normalized region (1-based
--- bytes): the anchor and the cursor, whichever leads.
local function sel_region()
  local dot = vim.api.nvim_win_get_cursor(0)
  local anc = vim.fn.getpos('v')
  if pos_le(dot[1], dot[2] + 1, anc[2], anc[3]) then
    return { srow = dot[1], scol = dot[2] + 1, erow = anc[2], ecol = anc[3] }
  end
  return { srow = anc[2], scol = anc[3], erow = dot[1], ecol = dot[2] + 1 }
end

--- In any of the six selection modes right now.
local function in_visual()
  local m = vim.api.nvim_get_mode().mode
  return m == 'v' or m == 'V' or m == '\22'
    or m == 's' or m == 'S' or m:sub(1, 1) == '\19'
end

--- One ask: the rhs invoked at `pos` — the selection reset to the
--- single byte at pos (the ANCHOR too, so an extending rhs reads a
--- clean start and a no-op rhs leaves exactly that), the rhs run,
--- the region it left read back off the selection. nil when the
--- invocation selected nothing there. nil + why when the press must
--- stop (the rhs failed, edited the buffer's shape, or left Visual
--- from operator-pending).
---
--- THE ONE-BYTE DISAMBIGUATION: an answer exactly equal to the reset
--- — the single byte at pos — is either nothing (a no-op rhs) or a
--- REAL one-byte object right at the ask position (the number
--- object's `5`, a one-character subword), and one ask at the byte
--- before tells them apart: its own reset is THAT position, so a
--- one-byte object at pos answers [pos, pos] there (it lies at or
--- ahead of the byte) and a no-op answers its own reset. The one
--- extra ask is paid only when the first answered nothing.
--- A zero-width object's dance (some rhs's `<Esc>i <Esc>v`: a space
--- INSERTED, Visual left) is undone — the trial line restored, the
--- object dropped; an rhs that left Visual empty-handed gets it back
--- (from Visual, where nothing is pending); from operator-pending
--- the press is abandoned instead — the dance's <Esc> took the
--- pending operator with it, and nothing left could act on a
--- selection.
local function wrap_ask(pos, rhs, probing, from_o)
  if ask_count >= MAX_ASKS then
    return nil, ('the %s lookahead spent its %d rhs invocations — narrow seek_lines or wrap a lighter object')
      :format(ask_base, MAX_ASKS)
  end
  ask_count = ask_count + 1
  local tick = vim.b.changedtick or 0
  local lc0 = vim.api.nvim_buf_line_count(0)
  local linetext = line_at(pos[1])
  -- reset: cursor to pos, `o` (the anchor lands on pos), cursor back —
  -- a one-byte selection, both corners pos
  vim.api.nvim_win_set_cursor(0, { pos[1], pos[2] - 1 })
  vim.cmd('normal! o')
  vim.api.nvim_win_set_cursor(0, { pos[1], pos[2] - 1 })
  -- invoke
  if type(rhs.fn) == 'function' then
    local ok, err = pcall(rhs.fn)
    if not ok then
      return nil, ('the wrapped rhs failed: %s'):format(tostring(err))
    end
  else
    local ok, err = pcall(vim.api.nvim_exec2, rhs.cmd, { output = false })
    if not ok then
      return nil, ('the wrapped rhs failed: %s'):format(tostring(err))
    end
  end
  -- the RELOAD WATCH: the rhs gliter would read NOW differs from the
  -- one this press holds — a lazy loader's placeholder has just
  -- installed the real object as its only act, and the no-op answer
  -- it leaves is a lie about the object. Stop the member right here,
  -- marker in hand, before any line sweep burns over the no-op; the
  -- press re-reads the rhs and takes the member again
  if watch_o and not watch_done and watch_id ~= nil then
    local fresh = wrap_rhs(watch_o)
    if fresh and (fresh.fn or fresh.cmd) ~= watch_id then
      watch_done = true
      return nil, RELOAD_MARK
    end
  end
  -- the SHAPE guard, before any restore: the buffer's line count
  -- changed, so every row the press holds is stale — "restoring" the
  -- captured line at pos's row would clobber whatever text sits
  -- there now, which destroyed user data (a measured failure: the
  -- buffer rewritten wholesale). The rhs's own edit stands (undo is
  -- the user's), the press dies
  if (vim.b.changedtick or 0) ~= tick
    and vim.api.nvim_buf_line_count(0) ~= lc0 then
    return nil, 'the wrapped rhs changed the buffer\'s shape — the selection press is abandoned'
  end
  -- the dance guard: the buffer was touched — the line back, and the
  -- ask counts as empty-handed
  if (vim.b.changedtick or 0) ~= tick then
    vim.api.nvim_buf_set_lines(0, pos[1] - 1, pos[1], false, { linetext })
    if not in_visual() then
      if from_o then
        return nil, 'the wrapped rhs edited the buffer and left Visual mode — the pending operator is gone'
      end
      vim.cmd('normal! v')
    end
    vim.api.nvim_win_set_cursor(0, { pos[1], pos[2] - 1 })
    return nil
  end
  if not in_visual() then
    -- the rhs left Visual empty-handed. From Visual (nothing pending)
    -- it is entered again and the ask counts as nothing; from
    -- operator-pending the press is abandoned — an rhs that Escapes
    -- mid-ask took the operator with it
    local m = vim.api.nvim_get_mode().mode
    if from_o or (m ~= 'n' and m ~= 'no') then
      return nil, 'the wrapped rhs left Visual mode — nothing done'
    end
    vim.cmd('normal! v')
    vim.api.nvim_win_set_cursor(0, { pos[1], pos[2] - 1 })
    return nil
  end
  local reg = sel_region()
  if reg.srow == pos[1] and reg.scol == pos[2]
    and reg.erow == pos[1] and reg.ecol == pos[2] then
    -- exactly the reset: nothing here — or a real one-byte object at
    -- the ask position (see above). One more ask, at the byte before
    if not probing then
      local back = pos_step(pos, false)
      if back then
        local preg, pwhy = wrap_ask(back, rhs, true, from_o)
        if pwhy then
          return nil, pwhy
        end
        if preg and preg.srow == pos[1] and preg.scol == pos[2]
          and preg.erow == pos[1] and preg.ecol == pos[2] then
          return preg
        end
      end
    end
    return nil
  end
  return reg
end

--- One line's objects, in line order — the mirror's primitive: an
--- ask at the line's first byte yields the line's first object (a
--- various-style rhs answers the first object at or after the
--- position), an ask past an answer's end the next one, every
--- answer a whole object. The enumeration ends at the first empty
--- ask (nothing at or after the ask on the line), at the first
--- answer from another line (an answer from a line BELOW the asked
--- one — the rhs's own forward window — proves the asked line has
--- nothing more), or — on the cursor's line, `upto` given — at the
--- first answer ending at/after the cursor's byte: nothing later on
--- the line ends before it. Bounded by MAX_HOPS. An empty line is
--- never asked (no byte, no object — various' own empty-line guard).
---@param rhs table
---@param l integer the line to enumerate
---@param upto_row integer? the cursor's row, when `l` is it
---@param upto_col integer? the cursor's 1-based byte column
---@param from_o boolean
---@return table? objs nil + why on a hard stop
local function line_objects(rhs, l, upto_row, upto_col, from_o)
  local objs = {}
  local total = vim.api.nvim_buf_line_count(0)
  if l < 1 or l > total or #line_at(l) == 0 then
    return objs
  end
  local pos = { l, 1 }
  for _ = 1, MAX_HOPS do
    local ans, why = wrap_ask(pos, rhs, false, from_o)
    if why then
      return nil, why
    end
    if not ans or ans.erow ~= l then
      break -- nothing more on the line
    end
    -- FORWARD PROGRESS: an answer that ENDS before the ask position is
    -- the rhs seeking backward from the ask (a nearest-style object
    -- answers the object behind the ask, not the one at or after it) —
    -- the enumeration's every assumption is off, so it stops instead
    -- of re-asking into the same answer forever (the measured burn: a
    -- nearest rhs, its own last answer returned at every hop, MAX_HOPS
    -- wasted per line). An answer COVERING the ask (starting before
    -- it, ending at or after it) stays legitimate — a forward rhs
    -- answers the object the ask stands on.
    if pos_lt(ans.erow, ans.ecol, pos[1], pos[2]) then
      break -- the rhs answered behind the ask: no forward progress
    end
    if upto_row and not pos_lt(ans.erow, ans.ecol, upto_row, upto_col) then
      break -- ends at/after the cursor: nothing later ends before it
    end
    objs[#objs + 1] = ans
    local nxt = pos_after(ans)
    if not nxt or nxt[1] ~= l then
      break -- the line is done
    end
    pos = nxt
  end
  return objs
end

--- FORWARD — the forward member: exactly what the base object itself
--- selects from the cursor under the plugin that made it, ONE ask at
--- the cursor, [count] hopping the ask past each answer's end. The
--- member's reach is the rhs's own (a various-style object looks a
--- few lines below on its own) — the press never walks past what the
--- rhs itself would answer.
local function wrap_forward(o, rhs, count, from_o, row0, col0, soft)
  local pos = { row0, col0 }
  local reg
  for i = 1, count do
    local ans, why = wrap_ask(pos, rhs, false, from_o)
    if why then
      return nil, why
    end
    if not ans then
      if soft then
        return nil -- the caller compares candidates, no message here
      end
      return nil, ('no %s object after the cursor'):format(o.base)
    end
    -- FORWARD PROGRESS on the hops: the first ask may be answered by
    -- the object the cursor stands ON (it starts before the cursor,
    -- legitimately); every later ask sits past the previous answer's
    -- end, and an answer ending before its ask is the rhs going
    -- backward — there is no next object, and re-asking would only
    -- feed it the same position
    if i > 1 and pos_lt(ans.erow, ans.ecol, pos[1], pos[2]) then
      return nil, ('no %s object after the cursor'):format(o.base)
    end
    reg = ans
    local nxt = pos_after(ans)
    if not nxt then
      if i < count then
        return nil, ('no %s object after the cursor'):format(o.base)
      end
      break
    end
    pos = nxt
  end
  return reg
end

--- BACKWARD — the mirror of the forward member, on top of the
--- forward rhs: the object ending closest BEFORE the cursor (not
--- standing on it), [count] skipping objects going back over the
--- cursor's line and the lines above, up to `span` lines away — the
--- cursor's line contributes the objects that end strictly before
--- the cursor's byte, a line above all of its own, and the first
--- line that has any wins the remaining count.
local function wrap_backward(o, rhs, count, span, from_o, row0, col0, soft)
  local need = count
  local bottom = math.max(1, row0 - math.max(0, span))
  for l = row0, bottom, -1 do
    local objs, why
    if l == row0 then
      objs, why = line_objects(rhs, l, row0, col0, from_o)
    else
      objs, why = line_objects(rhs, l, nil, nil, from_o)
    end
    if why then
      return nil, why
    end
    local k = #objs
    if k >= need then
      return objs[k - need + 1] -- the need-th from the line's end
    end
    need = need - k
  end
  if soft then
    return nil -- the caller compares candidates, no message here
  end
  return nil, ('no %s object before the cursor'):format(o.base)
end

--- A candidate's distance to the cursor, as various' nearest branch
--- measures it: LINES first (the forward candidate measured to the
--- row its start is on, the backward one to the row its end is on,
--- empty lines counting like any other), then #BYTES between the
--- cursor and the candidate's NEAR edge — the start of one at/after
--- the cursor, the end of one before it — with every line in between
--- counting its length plus its newline.
---@param reg table {srow, scol, erow, ecol} 1-based bytes
---@param row0 integer the cursor's row
---@param col0 integer the cursor's 1-based byte column
---@return integer lines
---@return integer bytes
local function cand_distance(reg, row0, col0)
  local function llen(l)
    return #line_at(l) + 1
  end
  if reg.srow > row0 or (reg.srow == row0 and reg.scol > col0) then
    -- ahead: to the START, through the lines in between
    local bytes = 0
    for l = row0, reg.srow - 1 do
      bytes = bytes + llen(l)
    end
    return reg.srow - row0, bytes - col0 + reg.scol - 1
  end
  -- behind: to the END, through the lines in between
  local bytes = 0
  for l = reg.erow, row0 - 1 do
    bytes = bytes + llen(l)
  end
  return row0 - reg.erow, bytes - reg.ecol + col0 - 1
end

--- NEAREST — the plain member, the simple rule the family runs on
--- everywhere (the one various' nearest branch itself uses):
---   1. the object the cursor is ON or INSIDE — the cursor ask's
---      answer, when it covers the cursor;
---   2. else whichever of the two directions is CLOSER — the forward
---      candidate (the rhs's own answer, its window its whole forward
---      reach, hopped when a count is given) against the backward
---      candidate (the mirror's, count included): fewer LINES away
---      wins, a tie decided by #bytes to the near edge, an exact tie
---      forward.
local function wrap_nearest(o, rhs, count, span, from_o, row0, col0)
  -- 1. the object at the cursor
  local fwd, why = wrap_ask({ row0, col0 }, rhs, false, from_o)
  if why then
    return nil, why
  end
  if fwd and reg_covers(fwd, row0, col0) then
    return fwd
  end
  -- 2. the two candidates, both soft — a missing side is simply no
  -- candidate; the hard stops (a failed rhs, a reshaped buffer, the
  -- ask cap) still propagate
  local freg = fwd
  if count > 1 then
    freg, why = wrap_forward(o, rhs, count, from_o, row0, col0, true)
    if why then
      return nil, why
    end
  end
  local breg = wrap_backward(o, rhs, count, span, from_o, row0, col0, true)
  if not freg and not breg then
    return nil, ('no %s object within %d lines of the cursor'):format(o.base, span)
  end
  if not freg then
    return breg
  end
  if not breg then
    return freg
  end
  -- 3. the simple rule: fewer lines away, then fewer bytes, then
  -- forward
  local fl, fb = cand_distance(freg, row0, col0)
  local bl, bb = cand_distance(breg, row0, col0)
  if bl < fl then
    return breg
  end
  if fl < bl then
    return freg
  end
  if bb < fb then
    return breg
  end
  return freg
end

-------------------------------------------------- the object's own window --
-- A wrapped object whose plugin DOCUMENTS how far its own forward
-- search looks — nvim-various-textobjs' pattern-based objects, the
-- `forwardLooking` config: `number` 5 lines, `url` 15, `subword` the
-- line only — gets the mirror bounded BY THAT WINDOW: `il`u looks at
-- most as many lines up as the object itself looks down, `i`u compares
-- its two windows' answers. The window is read LIVE from the
-- INSTALLED plugin's config — the plugin itself never modified, never
-- re-implemented (an upstream install answers `forwardLooking`
-- unchanged); an unrecognized rhs (a user closure, another plugin's
-- object) has no window of its own and runs with `seek_lines` instead,
-- never a guess. The object's NAME comes from the rhs itself — the
-- plugin's own redirecting closure or its command string — and the
-- name decides the window the way the plugin's own README table does.
-- Nothing is rewritten, nothing is called with arguments the user's
-- own mapping did not pass.

-- the pattern-based various objects and the window each documents in
-- its own README overview (subword's own source passes 0 — the line
-- only); every other object of the plugin (linewise, diagnostic, …)
-- has no window here — `seek_lines` is its bound
local VT_WINDOW = {
  toNextClosingBracket = 'small', anyBracket = 'small', anyQuote = 'small',
  toNextQuotationMark = 'small', lineCharacterwise = 'small', value = 'small',
  key = 'small', number = 'small', chainMember = 'small', emoji = 'small',
  argument = 'small', color = 'small', doubleSquareBrackets = 'small',
  url = 'big', filepath = 'big', closedFold = 'big',
  subword = 0,
}

--- The rhs's nvim-various-textobjs object name, when the rhs IS one of
--- the plugin's own objects; nil otherwise (a user closure, another
--- plugin's rhs — never guessed at). Two shapes, both of them the
--- plugin's own README conventions for mapping an object:
---   * a Lua-function rhs of the plugin's own code — the module's
---     redirecting closure (`vim.keymap.set('u', vt.url)` evaluates
---     exactly init.lua's `__index` closure, whose `key` upvalue names
---     the object), else a module function found by identity;
---   * a `<cmd>lua require('various-textobjs').number('inner')<CR>`
---     rhs — the object's name is right there in the string. ONLY the
---     name is read: the call is never rewritten, never re-argued.
---@param rhs table { fn } or { cmd }
---@return string? name
local function various_object(rhs)
  if type(rhs) ~= 'table' then
    return nil
  end
  if type(rhs.fn) == 'function' then
    local ok, info = pcall(debug.getinfo, rhs.fn, 'S')
    if not ok or type(info) ~= 'table' then
      return nil
    end
    local src = tostring(info.short_src or info.source or '')
    if not src:find('various-textobjs', 1, true) then
      return nil -- not the plugin's own code (a user closure walks)
    end
    -- the redirect closure's `key` upvalue, else the module function
    -- found by identity
    for i = 1, 4 do
      local oku, un, uv = pcall(debug.getupvalue, rhs.fn, i)
      if not oku or un == nil then
        break
      end
      if un == 'key' and type(uv) == 'string' then
        return uv
      end
    end
    for _, mod in ipairs({ 'charwise', 'linewise', 'subword', 'diagnostic', 'blockwise', 'emoji' }) do
      local okm, m = pcall(require, 'various-textobjs.textobjs.' .. mod)
      if okm and type(m) == 'table' then
        for k, f in pairs(m) do
          if f == rhs.fn then
            return k
          end
        end
      end
    end
    return nil
  end
  if type(rhs.cmd) ~= 'string' then
    return nil
  end
  local _, name = rhs.cmd:match(
    '^%s*lua%s+require%s*%(%s*(["\'])various%-textobjs%1%s*%)%.([%w_]+)')
  return name
end

--- The rhs's own window — how many lines the object's own forward
--- search looks ahead of the cursor — when the rhs is a various
--- pattern object that documents one; nil otherwise. Read LIVE from
--- the installed plugin's config, so the user's own `forwardLooking`
--- values apply; nil (never a guess) when anything is off: the plugin
--- absent, an older layout, a renamed config.
---@param rhs table { fn } or { cmd }
---@return integer? window
local function various_window(rhs)
  local name = various_object(rhs)
  if not name then
    return nil
  end
  local w = VT_WINDOW[name]
  if w == nil then
    return nil
  end
  if w == 0 then
    return 0
  end
  local ok, mc = pcall(require, 'various-textobjs.config.config')
  if ok and type(mc) == 'table' and type(mc.config) == 'table'
    and type(mc.config.forwardLooking) == 'table' then
    local v = tonumber(mc.config.forwardLooking[w])
    if v then
      return math.max(0, math.floor(v))
    end
  end
  return nil
end

--- The wrapped family's mapping body — the entry both sides take (the
--- o-side is a PLAIN mapping: the asks must run :normal, which an
--- <expr> mapping cannot; the pending operator acts on the selection
--- the press leaves, the moment the mapping returns — the plug's own
--- mechanism). The rhs is read LIVE, wrap_rhs's way: the inner key
--- (`iu`) first, then the base key (`u`), the takeover's snapshot
--- behind them. The plugin is never modified and never re-implemented:
--- every answer is the rhs's own selection, read back where it left
--- it.
---
--- The RE-ENTRY LATCH wraps it: an rhs that invokes the family again
--- (plugin delegation through maparg, a `:normal iu`) would recurse
--- without bound — a hang, or an E5108 stack overflow — so a nested
--- press is refused outright (a notice, nothing done) and the outer
--- press owns the outcome.
local function wrap_select_body(i)
  local o = objects[i]
  if not (o and o.t == 'wrap') then
    return
  end
  local m0 = vim.api.nvim_get_mode().mode
  local from_o = not in_visual()
  local rhs = wrap_rhs(o)
  if not rhs then
    if from_o then
      vim.api.nvim_feedkeys('\27', 'nx', false) -- cancel the pending operator
    end
    return say_later(('the wrapped key %s (or i%s) maps nothing to invoke — map the base key, or wrap another key')
      :format(o.base, o.base))
  end
  local count = math.max(1, vim.v.count1 or 1)
  if count > MAX_COUNT then
    if from_o then
      vim.api.nvim_feedkeys('\27', 'nx', false) -- cancel the pending operator
    end
    return say_later(('the count %d is beyond the wrap\'s bound of %d — nothing done')
      :format(count, MAX_COUNT))
  end
  local span = math.max(0, tonumber(cfg.seek_lines) or 0)
  -- THE OBJECT'S OWN WINDOW: a various pattern object's mirror and
  -- nearest step run with the window limit the object itself runs
  -- with on its own key — its `forwardLooking`, read live from the
  -- installed, unmodified plugin: `il`u looks at most as many lines up
  -- as the object looks down. Everything else runs with seek_lines
  local win = various_window(rhs)
  if win then
    span = win
  end
  local orow, ocol = here()
  local lc0 = vim.api.nvim_buf_line_count(0)
  -- the press's ask state: every rhs invocation this press makes (the
  -- disambiguation probe's included) counts against the cap and is
  -- reported by M.last_walk when it ends
  ask_count = 0
  ask_base = o.base
  -- the reload watch: the first press of a lazy-loaded object invokes
  -- the loader's placeholder, whose only act is installing the real
  -- object — an ask that notices the rhs changed underneath stops the
  -- member at once, and the re-read + retake happens below
  watch_o = o
  watch_id = rhs.fn or rhs.cmd
  watch_done = false
  local sel0
  if from_o then
    -- the pending operator stays pending: `v` enters Visual on it,
    -- and it acts on whatever selection stands when this mapping
    -- returns — the same mechanism the plug's selection uses
    vim.cmd('normal! v')
  else
    if m0 == 's' or m0 == 'S' or m0:sub(1, 1) == '\19' then
      -- Select mode REPLACES its selection with a printable key —
      -- leave it first; the press's own selection replaces it anyway
      vim.api.nvim_feedkeys('\27', 'nx', false)
    end
    if vim.api.nvim_get_mode().mode ~= 'v' then
      vim.cmd('normal! v') -- V and CTRL-V become charwise, anchor kept
    end
    sel0 = sel_region()
  end
  -- the rhs's own "not found" chime would ring on every empty ask —
  -- the press is synchronous, so nothing can interleave, and the
  -- chime is muted for its duration alone (the latch above keeps the
  -- save/restore balanced: no nested press can interleave)
  local real_notify = vim.notify
  vim.notify = function() end
  local function run_member(r)
    if o.w == 'nearest' then
      return pcall(wrap_nearest, o, r, count, span, from_o, orow, ocol)
    elseif o.w == 'next' then
      return pcall(wrap_forward, o, r, count, from_o, orow, ocol)
    end
    return pcall(wrap_backward, o, r, count, span, from_o, orow, ocol)
  end
  local ok, reg, why = run_member(rhs)
  -- THE LATE-LOADING rhs, take two: the first ask stopped the member —
  -- the mapping the rhs came from changed underneath the invocation,
  -- a lazy loader's placeholder installing the real object. Re-read
  -- the rhs, take the member again with the real object; a second
  -- reload gives up with a notice (bounded, never a loop)
  if why == RELOAD_MARK then
    rhs = wrap_rhs(o) or rhs
    watch_id = rhs.fn or rhs.cmd
    -- the window is the REAL object's now, not the placeholder's
    local win2 = various_window(rhs)
    if win2 then
      span = win2
    else
      span = math.max(0, tonumber(cfg.seek_lines) or 0)
    end
    ask_count = 0
    ok, reg, why = run_member(rhs)
    if why == RELOAD_MARK then
      reg, why = nil, 'the wrapped rhs keeps reloading — the press gives up'
    end
  end
  vim.notify = real_notify
  M.last_walk = { trials = ask_count, window = span }
  if not ok then
    reg, why = nil, ('the selection press failed: %s'):format(tostring(reg))
  end
  if not reg then
    if from_o then
      vim.api.nvim_feedkeys('\27', 'nx', false) -- cancel the pending operator
      if orow then
        local cr, cc = clamp_pos(orow, ocol)
        vim.api.nvim_win_set_cursor(0, { cr, cc - 1 })
      end
    else
      -- the user's own selection back: leave Visual, anchor at one
      -- corner, re-enter at the other — but NEVER with coordinates
      -- an rhs made stale: a shape-changing press abandoned with the
      -- entry selection recorded before the shift, and a restore
      -- onto the shifted rows leaves a selection that cannot exist
      -- (past a line's end, on the wrong text). Leave Normal, the
      -- cursor clamped into the buffer as it stands — the honest
      -- state after an rhs rebuilt the buffer mid-press
      pcall(vim.cmd, [[execute "normal! \<Esc>"]])
      local lc1 = vim.api.nvim_buf_line_count(0)
      if sel0 and lc1 == lc0 then
        vim.api.nvim_win_set_cursor(0, { sel0.srow, sel0.scol - 1 })
        vim.cmd('normal! v')
        vim.api.nvim_win_set_cursor(0, { sel0.erow, sel0.ecol - 1 })
      elseif orow then
        local cr, cc = clamp_pos(orow, ocol)
        vim.api.nvim_win_set_cursor(0, { cr, cc - 1 })
      end
    end
    if why then
      say_later(why)
    end
    return
  end
  -- the last ask left SOME selection standing — establish the
  -- winner's own, the x-side's idiom: start, `o` (the anchor lands
  -- there), end; then bring it on screen
  if not in_visual() then
    vim.cmd('normal! v')
  end
  vim.api.nvim_win_set_cursor(0, { reg.srow, reg.scol - 1 })
  vim.cmd('normal! o')
  vim.api.nvim_win_set_cursor(0, { reg.erow, math.max(0, reg.ecol - 1) })
  pcall(vim.cmd, 'normal! zv')
end

--- The mapping's latched entry: one press at a time. A nested
--- invocation (an rhs that delegates back into the family) is
--- refused with a notice; an unexpected error inside the body can
--- never reach the editor (the operator, if one is pending, is
--- cancelled instead)
local function wrap_select(i)
  if in_press then
    return say_later('the wrapped rhs invoked the family again mid-walk — the nested press is refused')
  end
  in_press = true
  local ok, err = pcall(wrap_select_body, i)
  in_press = false
  watch_o = nil -- the watch dies with its press
  if not ok then
    if not in_visual() then
      vim.api.nvim_feedkeys('\27', 'nx', false) -- cancel the pending operator
    end
    say_later(('the lookahead failed: %s'):format(tostring(err)))
  end
end

--- Compute the region of one object spec — the shared body of the
--- mapped objects and the direct API.
---@param o table an objects[] entry
---@return integer? sl
---@return integer? sc
---@return integer? el
---@return integer? ec
---@return string? why
local function region_from(o)
  if o.t == 'quote' then
    local row, col = here()
    if not row then
      return nil, nil, nil, nil, col
    end
    local total = vim.api.nvim_buf_line_count(0)
    local span = math.max(0, tonumber(cfg.seek_lines) or 0)
    local count = math.max(1, vim.v.count1 or 1)
    local where = o.w or 'around'
    local line = vim.api.nvim_get_current_line() or ''
    local function pairs_at(l)
      return quote_pairs(line_at(l), o.c)
    end

    if where == 'around' then
      -- 1. the pair the cursor is ON or INSIDE — Vim's own pairing:
      -- quote_pairs pairs quotes from the line start, so a cursor on a
      -- quote gets the pair parity gives it, and one between a pair's
      -- quotes gets that pair
      local ps = quote_pairs(line, o.c)
      for _, p in ipairs(ps) do
        if p.s <= col and col <= p.e then
          return finish_region({ sl = row, sc = p.s, el = row, ec = p.e }, o.k)
        end
      end

      -- 2. the cursor is OUTSIDE every pair: the NEXT pair on this
      -- line first (the gap between two strings takes the next STRING,
      -- the way `in"` does and the built-in does not; a count skips,
      -- like on the forced variants)
      local p = seek_pair(ps, col, 'next', count)
      if not p then
        -- 3. then the LAST pair before the cursor, still on this line —
        -- targets.vim's 'll': back to the pair you just passed, which
        -- is where a cursor standing after a quote goes
        p = seek_pair(ps, col, 'last', count)
      end
      if p then
        return finish_region({ sl = row, sc = p.s, el = row, ec = p.e }, o.k)
      end
      if not cfg.seek then
        return nil, nil, nil, nil, ('no %s pair around, before or after the cursor on this line'):format(o.c)
      end

      -- 4. the NEAREST pair on another line — distance in lines
      -- first, and at a tie the pair BEFORE the cursor ("back to the
      -- quotes you passed")
      local up, up_d = nil, nil
      for l = row - 1, math.max(1, row - span), -1 do
        local ps2 = pairs_at(l)
        local p2 = ps2[#ps2]
        if p2 then
          up = { sl = l, sc = p2.s, el = l, ec = p2.e }
          up_d = row - l
          break -- the nearest line above that has a pair, period
        end
      end
      local down, down_d = nil, nil
      for l = row + 1, math.min(total, row + span) do
        local p2 = pairs_at(l)[1]
        if p2 then
          down = { sl = l, sc = p2.s, el = l, ec = p2.e }
          down_d = l - row
          break
        end
      end
      local pick = nil
      if up and down then
        -- strictly nearer below wins; at a tie the pair above (the one
        -- BEFORE the cursor) stays
        pick = down_d < up_d and down or up
      elseif down then
        pick = down
      elseif up then
        pick = up
      end
      if pick then
        return finish_region(pick, o.k)
      end
      return nil, nil, nil, nil, ('no %s pair within %d lines of the cursor'):format(o.c, span)
    end

    -- forced next/last: targets.vim's skip-countable seeking — every
    -- pair in the buffer in document order, so the count KEEPS
    -- ACCUMULATING across lines (`3in"` with two pairs left on the
    -- line and one below finds the one below). A pair containing the
    -- cursor never counts — targets.vim's smart quote skipping.
    local allp = all_pairs_buf(o.c)
    if where == 'next' then
      local n = 0
      for _, p in ipairs(allp) do
        if p.sl > row + span then
          break -- document order: everything after is out of range too
        end
        if p.sl > row or (p.sl == row and p.sc > col) then
          n = n + 1
          if n >= count then
            return finish_region(p, o.k)
          end
        end
      end
      return nil, nil, nil, nil, ('no %s pair after the cursor'):format(o.c)
    end
    local n = 0
    for ii = #allp, 1, -1 do
      local p = allp[ii]
      if p.el < row - span then
        break -- document order: everything earlier ends even earlier
      elseif p.el < row or (p.el == row and p.ec < col) then
        n = n + 1
        if n >= count then
          return finish_region(p, o.k)
        end
      end
    end
    return nil, nil, nil, nil, ('no %s pair before the cursor'):format(o.c)
  end
  return separator_region(o.c, o.k)
end

--- Compute the region of object `i` (the mapped registry's entry).
---@param i integer
---@return integer? sl
---@return integer? sc
---@return integer? el
---@return integer? ec
---@return string? why
local function region_of(i)
  local o = objects[i]
  if not o then
    return nil, nil, nil, nil, 'no such object'
  end
  return region_from(o)
end

------------------------------------------------------------ selection --

--- The ANCHOR of a region's start (set in normal mode): the byte
--- before the region's first byte, 0-based.
local function start_corner(sl, sc)
  return sl, sc - 1
end

--- The MOVING corner of a region's end (set in visual mode): the
--- region's last byte, 0-based. A degenerate region ending before its
--- line's first byte (the empty-line phantom a `^…$` pattern can
--- return from an empty line below the cursor) has none — the column
--- clamps to 0, the line's first position, instead of throwing out of
--- nvim_win_set_cursor.
local function end_corner(el, ec)
  return el, math.max(0, ec - 1)
end

--- True while the editor sits in one of the three Visual modes — or
--- one of the three Select ones, which are selection modes all the
--- same and must be gated identically: a printable key typed into a
--- Select mode REPLACES its selection (the corruption `normal! v`
--- would commit there), and the subword camel adjustment must not
--- fire from one either (its #121).
local function visual_mode()
  local m = vim.api.nvim_get_mode().mode
  return m == 'v' or m == 'V' or m == '\22'
    or m == 's' or m == 'S' or m:sub(1, 1) == '\19'
end

--- Establish the visual selection of a computed region — the shared
--- tail of the plug mapping, dot-repeats and the direct API. The
--- empty-region path is the plug's: the operator that can act on one
--- byte (c and d) gets the one-space trick; the callers that cannot
--- act on it must have cancelled before getting here.
local function select_region(sl, sc, el, ec)
  if sl == el and sc > ec then
    -- targets.vim's (and mini.ai's) way to let `ci"` on `""` insert
    -- between the quotes: put one space there, select it, and let the
    -- still-pending operator eat the space.
    --
    -- We must NOT send <Esc> here — that would cancel the pending
    -- operator before it ever acts. Instead: insert the space directly
    -- with the API (no mode change, no key events), then establish the
    -- visual selection the way the normal path does, so the pending
    -- operator (c or d) sees exactly one character to act on.
    local ei = vim.o.eventignore
    vim.o.eventignore = 'all'
    -- sc-1 is the 0-based byte of the closing quote; the space goes there
    vim.api.nvim_buf_set_text(0, sl - 1, sc - 1, sl - 1, sc - 1, { ' ' })
    -- cursor to the space (0-based: sc-1), then v-select it
    vim.api.nvim_win_set_cursor(0, { sl, sc - 1 })
    vim.o.eventignore = ei
    pcall(vim.cmd, 'normal! zv')
    vim.cmd('normal! v')
    -- the space occupies exactly one byte; the selection ends on it
    vim.api.nvim_win_set_cursor(0, { sl, sc - 1 })
    pcall(vim.cmd, 'normal! zv')
    return
  end
  local ar, ac = start_corner(sl, sc)
  vim.api.nvim_win_set_cursor(0, { ar, ac })
  pcall(vim.cmd, 'normal! zv')
  vim.cmd('normal! v')
  local er, ec2 = end_corner(el, ec)
  vim.api.nvim_win_set_cursor(0, { er, ec2 })
  pcall(vim.cmd, 'normal! zv')
end

--- The plain per-object <Plug> mapping the operator-pending expr
--- returns to — and the one a dot-repeat replays directly (the redo
--- buffer holds the plug keys, NOT the expression), so it RECOMPUTES
--- the region from the current cursor instead of trusting a stash.
---@param i integer
local function plug_select(i)
  local o = objects[i]
  -- captured before the selection flips the mode
  local can_mutate = not visual_mode()
  local sl, sc, el, ec = region_of(i)
  if not sl then
    -- the buffer changed under a dot-repeat: cancel the pending
    -- operator (the one way a plain mapping can: an immediately
    -- processed <Esc>)
    return vim.api.nvim_feedkeys('\27', 'nx', false)
  end
  select_region(sl, sc, el, ec)
  if can_mutate and o and o.mutate then
    -- subword's deletion adjustment, the original's camel-case
    -- preservation (#113) — a selection-time rewrite of the line,
    -- event-ignored so nothing fires mid-operator
    local ei = vim.o.eventignore
    vim.o.eventignore = 'all'
    local okr = pcall(o.mutate, sl, sc, el, ec)
    vim.o.eventignore = ei
    if not okr then
      say_later('the object\'s adjustment failed — the selection stands')
    end
  end
end

--- The operator-pending <expr> body: compute, cancel or delegate.
---@param i integer
---@return string
local function o_rhs(i)
  local sl, sc, el, ec, why = region_of(i)
  if not sl then
    say_later(why or 'no region')
    return '<Esc>' -- cancel the pending operator, Vim's E348 style
  end
  if sl == el and sc > ec and not (vim.v.operator == 'c' or vim.v.operator == 'd') then
    -- the empty region (""), and an operator that cannot act on one
    say_later('the region is empty — nothing to do')
    return '<Esc>'
  end
  return ('<Plug>(gliter-textobj-%d)'):format(i)
end

--- The visual-mode body: reselect exactly the region, charwise.
---@param i integer
local function x_rhs(i)
  local sl, sc, el, ec, why = region_of(i)
  if not sl then
    return say_later(why or 'no region')
  end
  local m = vim.api.nvim_get_mode().mode
  if m ~= 'v' then
    vim.cmd('normal! v') -- V and CTRL-V become charwise, anchor kept
  end
  -- from, swap corners, to: the selection is exactly [from, to] — and
  -- for an empty region, to is from-1, which is exactly the selection
  -- Vim's own `vi"` leaves on `""` (cursor on the opening quote, anchor
  -- on the closing one).
  local sr, sc2 = start_corner(sl, sc)
  vim.api.nvim_win_set_cursor(0, { sr, sc2 })
  pcall(vim.cmd, 'normal! zv')
  vim.cmd('normal! o')
  local er, ec2 = end_corner(el, ec)
  vim.api.nvim_win_set_cursor(0, { er, ec2 })
  pcall(vim.cmd, 'normal! zv')
end

------------------------------------------------------------------ setup --

--- Is this rhs a DIRECTION-taking nvim-various-textobjs call — a
--- family-style mapping, a searchDirection argument inside its
--- command string (`url('nearest')`, `number('inner','backward')`),
--- not the plain object mapping the plugin's own README documents?
--- Such a mapping (a seeking-branch keymap expansion an old setup
--- may still leave behind) never becomes the family's object: an
--- upstream various ignores the argument and answers forward with it.
local function rhs_is_direction_call(r)
  if type(r) ~= 'table' or type(r.cmd) ~= 'string' then
    return false
  end
  local _, _, args = r.cmd:match(
    '^%s*lua%s+require%s*%(%s*(["\'])various%-textobjs%1%s*%)%.([%w_]+)%s*%((.*)%)[%s;]*$')
  if not args or args:match('^%s*$') then
    return false
  end
  for tok in args:gmatch('[^,]+') do
    local _, lit = tok:match('^%s*(["\'])(.-)%1%s*$')
    if lit == 'forward' or lit == 'backward' or lit == 'nearest' then
      return true
    end
  end
  return false
end

--- Re-read the wrapped families' snapshots: the rhs mapped at the
--- inner key or the plain base key RIGHT NOW is the family's object —
--- read before the family's own keys are (re-)mapped, so a mapping
--- about to be taken over is remembered, and read again by every
--- apply_maps pass (the reclaim guards run them: a remapped object
--- is adopted again, and the wrap keeps wrapping the newest thing
--- the user mapped).
local function refresh_wraps()
  for _, o in ipairs(objects) do
    if o.t == 'wrap' then
      -- the INNER key's pre-takeover mapping, the i-convention object
      -- the family took the key over from (various' defaults put a
      -- different one at the plain `n`): the newest foreign mapping at
      -- the key always wins the slot, and a deleted one never erases
      -- the last known object. A DIRECTION-taking various call
      -- (`url('nearest')` in its string) is a FAMILY mapping, not an
      -- OBJECT mapping — never adopted: an upstream various ignores
      -- the argument and answers forward, which is exactly the
      -- "first press did the default behavior" failure
      for _, mode in ipairs({ 'x', 'o' }) do
        local m = vim.fn.maparg('i' .. o.base, mode, false, true)
        if not map_is_ours(m) then
          local r = map_to_rhs(m, mode)
          if r and not rhs_is_direction_call(r) then
            o.snapin = r
            break
          end
        end
      end
    end
  end
end

--- Create (or re-create — the last mapping created wins in Vim) every
--- key the configured objects map. setup() calls it, the reclaim
--- guards call it when they find a key gone, and :GliterTextobjClaim
--- calls it anytime.
local function apply_maps()
  refresh_wraps() -- the takeover's rhs read before the takeover
  for i, o in ipairs(objects) do
    if o.t == 'wrap' then
      -- the wrapped family's operator-pending side is a PLAIN mapping,
      -- not the <expr> idiom the quotes use: the lookahead walk must be
      -- able to run :normal, which an expression mapping cannot. The
      -- pending operator acts on the selection the walk leaves the
      -- moment the mapping returns
      vim.keymap.set('o', o.lhs, function()
        wrap_select(i)
      end, {
        silent = true,
        desc = o.desc,
      })
    else
      -- the plain per-object mapping the expr delegates to: LHS starting
      -- with <Plug> is remappable by default, which is what makes the
      -- delegation work — and it recomputes the region, so a dot-repeat
      -- (which replays these keys, not the expression) stays honest
      vim.keymap.set('o', ('<Plug>(gliter-textobj-%d)'):format(i), function()
        plug_select(i)
      end, {
        silent = true,
        desc = o.desc,
      })
      vim.keymap.set('o', o.lhs, function()
        return o_rhs(i)
      end, {
        expr = true,
        silent = true,
        desc = o.desc,
      })
    end
    -- the Visual side: the wrapped family walks, the rest reselect
    vim.keymap.set('x', o.lhs, function()
      if o.t == 'wrap' then
        wrap_select(i)
      else
        x_rhs(i)
      end
    end, {
      silent = true,
      desc = o.desc,
    })
  end
end

--- Which of gliter's keys something else owns right now — the audit
--- behind the reclaim guards. A key is stolen when the map that
--- would answer it is not gliter's: another plugin's, an init line's,
--- a map somebody deleted, or a buffer-local override — which beats
--- every global map, whoever made it.
local function stolen_keys()
  local out, seen = {}, {}
  for _, o in ipairs(objects) do
    for _, mode in ipairs({ 'o', 'x' }) do
      local m = vim.fn.maparg(o.lhs, mode, false, true)
      -- PRECISELY ours: the desc prefix every apply_maps mapping
      -- carries — a foreign rhs that merely MENTIONS gliter is not
      -- ours (map_is_ours)
      if not map_is_ours(m) then
        local k = mode .. o.lhs
        if not seen[k] then
          seen[k] = true
          out[#out + 1] = {
            lhs = o.lhs,
            mode = mode,
            buflocal = type(m) == 'table' and not vim.tbl_isempty(m) and m.buffer == 1 or false,
          }
        end
      end
    end
  end
  return out
end

--- The guards' body: re-assert, but only when a key was actually
--- taken — while the keys are gliter's this costs a few maparg calls
--- and changes nothing. A buffer-local thief is deleted first (it
--- would keep winning however late gliter maps), then every key is
--- mapped again, which wins them all back — silently: the keys just
--- work again.
local function reclaim_audit()
  local stolen = stolen_keys()
  if #stolen == 0 then
    return
  end
  -- adopt BEFORE the deletes: a foreign mapping at a wrapped family's
  -- inner key is the family's newest object (the user remapped it) —
  -- snapshot it while it still exists, before a buffer-local thief is
  -- deleted below and the rhs is lost
  refresh_wraps()
  for _, s in ipairs(stolen) do
    if s.buflocal then
      pcall(vim.keymap.del, s.mode, s.lhs, { buffer = 0 })
    end
  end
  apply_maps()
end

---@param opts? table
function M.setup(opts)
  M.did_setup = true
  opts = (type(opts) == 'table') and opts or {}
  -- a fresh cfg from the defaults every call — setup() is idempotent:
  -- an option a previous setup set is UNSET by this one when it does
  -- not repeat it (anything else leaks state between setup calls —
  -- a measured failure: a seek = false from one setup leaked into
  -- every later one, and no option could ever be turned off again).
  -- The wrap list alone carries over: a wrap is a promise (there is
  -- no unwrap)
  local keep_wrap = type(cfg.wrap) == 'table' and cfg.wrap or {}
  cfg = vim.deepcopy(defaults)
  cfg.wrap = keep_wrap
  for k, v in pairs(opts) do
    if k == 'quotes' or k == 'separators' then
      cfg[k] = (type(v) == 'table') and v or cfg[k]
    elseif k == 'wrap' then
      -- the wrap list only GROWS: setup() rebuilds the registry from
      -- the config alone, so the keys wrap() remembered before setup()
      -- ran must survive it — an explicit list here ADDS to them, it
      -- never replaces (a wrap is a promise; there is no unwrap)
      if type(v) == 'table' then
        if type(cfg.wrap) ~= 'table' then
          cfg.wrap = {}
        end
        for _, kk in ipairs(v) do
          local known = false
          for _, e in ipairs(cfg.wrap) do
            if e == kk then
              known = true
              break
            end
          end
          if not known then
            cfg.wrap[#cfg.wrap + 1] = kk
          end
        end
      end
    else
      cfg[k] = v
    end
  end

  objects = {}

  local function map_object(spec, lhs, desc)
    spec.lhs = lhs
    spec.desc = desc
    objects[#objects + 1] = spec
  end

  local kindname = { i = 'inside', a = 'around', I = 'inside trimmed' }

  for _, q in ipairs(cfg.quotes) do
    local maps = {
      { lhs = 'i' .. q, kind = 'i', where = nil },
      { lhs = 'a' .. q, kind = 'a', where = nil },
      { lhs = 'I' .. q, kind = 'I', where = nil },
    }
    if cfg.seek then
      maps[#maps + 1] = { lhs = 'in' .. q, kind = 'i', where = 'next' }
      maps[#maps + 1] = { lhs = 'an' .. q, kind = 'a', where = 'next' }
      maps[#maps + 1] = { lhs = 'In' .. q, kind = 'I', where = 'next' }
      maps[#maps + 1] = { lhs = 'il' .. q, kind = 'i', where = 'last' }
      maps[#maps + 1] = { lhs = 'al' .. q, kind = 'a', where = 'last' }
      maps[#maps + 1] = { lhs = 'Il' .. q, kind = 'I', where = 'last' }
    end
    for _, m in ipairs(maps) do
      local where_s = m.where == 'next' and 'next pair '
        or m.where == 'last' and 'last pair ' or ''
      map_object({ t = 'quote', c = q, k = m.kind, w = m.where }, m.lhs,
        ('gliter.textobj: %s %s%s quotes'):format(kindname[m.kind], where_s, q))
    end
  end

  for _, s in ipairs(cfg.separators) do
    for kind, name in pairs({ i = 'between', a = 'around', I = 'between trimmed' }) do
      map_object({ t = 'sep', c = s, k = kind }, kind .. s,
        ('gliter.textobj: %s the %s separators'):format(name, s == '\\' and '\\' or s))
    end
  end

  -- the wrapped foreign objects — the user's own o/x mappings, the
  -- in<key>/il<key> family built on top of them (the base keys' rhs is
  -- read LIVE at every press, so the mappings can be made after setup)
  if type(cfg.wrap) == 'table' then
    for _, k in ipairs(cfg.wrap) do
      M.wrap(k)
    end
  end

  apply_maps()

  -- :GliterTextobjClaim — map gliter's keys again, right now: the last
  -- mapping created wins in Vim, so whatever took a key over after
  -- setup() (another plugin, an old line in an init file, a lazy
  -- loader) loses it back. The companion to :GliterTextobjCheck.
  vim.api.nvim_create_user_command('GliterTextobjClaim', function()
    apply_maps()
    notify(('mapped %d text-object keys again'):format(#objects))
  end, { desc = 'gliter.textobj: re-assert every mapping (the last one created wins in Vim)' })

  -- mappings created AFTER gliter's setup win in Vim — so when
  -- something else takes a key over, gliter maps its keys again and
  -- wins them back. The guards, all opted out with reclaim = false:
  --   * ModeChanged — THE FIRST PRESS: every text-object press enters
  --     operator-pending or Visual the instant before its keys are
  --     read, and the audit runs right there, so a mapping installed
  --     after setup (a lazy loader's placeholder, a plugin that maps
  --     the keys on load) loses the keys BEFORE the first press can
  --     hit it. Audit-first (a no-op while the keys are gliter's);
  --     the engine's own mode flaps mid-press are skipped (in_press);
  --   * VimEnter — one re-map once every plugin has loaded;
  --   * a deferred audit three seconds in — timers, LSP handlers and
  --     other late starters that map after the startup dust settles;
  --   * BufEnter and FileType, audit-first (nothing happens while the
  --     keys are gliter's) — lazy loaders that map on file events;
  --   * UIEnter and InsertEnter, once each, audit-first too.
  -- :GliterTextobjClaim does the same on demand, anytime.
  if cfg.reclaim ~= false then
    local group = vim.api.nvim_create_augroup('GliterTextobjReclaim', { clear = true })
    if vim.v.vim_did_enter == 0 then
      vim.api.nvim_create_autocmd('VimEnter', {
        group = group,
        once = true,
        callback = apply_maps,
      })
      vim.api.nvim_create_autocmd('VimEnter', {
        group = group,
        once = true,
        callback = function()
          vim.defer_fn(reclaim_audit, 3000)
        end,
      })
    end
    -- the first press: an operator or a Visual mode is ALWAYS entered
    -- before a text-object key is read, and the audit right there
    -- re-takes any key installed after setup — before the keys arrive
    vim.api.nvim_create_autocmd('ModeChanged', {
      group = group,
      callback = function()
        if in_press then
          return -- the engine's own mode flaps are not thefts
        end
        local m = vim.api.nvim_get_mode().mode
        if m == 'v' or m == 'V' or m == '\22' or m == 's' or m == 'S'
          or m:sub(1, 1) == '\19' or m == 'no' or m:sub(1, 2) == 'no' then
          reclaim_audit()
        end
      end,
    })
    vim.api.nvim_create_autocmd({ 'BufEnter', 'FileType' }, {
      group = group,
      callback = reclaim_audit,
    })
    vim.api.nvim_create_autocmd({ 'UIEnter', 'InsertEnter' }, {
      group = group,
      once = true,
      callback = reclaim_audit,
    })
  end

  -- :GliterTextobjCheck — the first thing to run when a key does not
  -- behave: every operator-pending key gliter maps, with who owns it
  -- right now — the FILE a foreign Lua callback was defined in — and
  -- Visual-mode keys are audited too.
  vim.api.nvim_create_user_command('GliterTextobjCheck', function()
    local lines = { 'gliter.textobj — who owns the operator-pending keys:' }
    local foreign = 0
    local function show(lhs, mode)
      local m = vim.fn.maparg(lhs, mode, false, true)
      if type(m) ~= 'table' or vim.tbl_isempty(m) then
        if mode == 'o' then
          lines[#lines + 1] = ('  %-4s (unmapped — a built-in text object answers)'):format(lhs)
        end
        return
      end
      local rhs = m.rhs or (m.callback and '<Lua callback>') or '?'
      if m.lhs and m.lhs:find('^<Plug>%(gliter%-textobj') then
        if mode == 'o' then
          lines[#lines + 1] = ('  %-32s gliter'):format(lhs)
        end
      elseif map_is_ours(m) then
        if mode == 'o' then
          local desc2 = type(m.desc) == 'string' and m.desc or ''
          lines[#lines + 1] = ('  %-4s gliter%s'):format(lhs,
            desc2 ~= '' and (' — ' .. desc2) or '')
        end
      else
        foreign = foreign + 1
        local script = type(m.script) == 'string' and m.script or ''
        local desc = type(m.desc) == 'string' and m.desc or ''
        local from = ''
        if type(m.callback) == 'function' then
          -- name the file behind a foreign Lua callback — the one
          -- thing :verbose omap cannot show for a callback
          local ok, info = pcall(debug.getinfo, m.callback, 'S')
          if ok and type(info) == 'table' and info.short_src then
            from = (' (defined at %s:%d)'):format(info.short_src, info.linedefined or 0)
          end
        end
        lines[#lines + 1] = ('  %-4s %-2s FOREIGN: %s%s%s%s'):format(lhs, mode, rhs, from,
          script ~= '' and ('  (from ' .. script .. ')') or '',
          desc ~= '' and (' — ' .. desc) or '')
      end
    end
    local keys = {}
    for _, q in ipairs(cfg.quotes) do
      for _, lhs in ipairs({ 'i' .. q, 'a' .. q, 'I' .. q, 'in' .. q, 'an' .. q, 'In' .. q, 'il' .. q, 'al' .. q, 'Il' .. q }) do
        keys[#keys + 1] = lhs
      end
    end
    for _, s in ipairs(cfg.separators) do
      for _, pfx in ipairs({ 'i', 'a', 'I' }) do
        keys[#keys + 1] = pfx .. s
      end
    end
    local seen = {}
    for _, o in ipairs(objects) do
      if not seen[o.lhs] then
        seen[o.lhs] = true
        keys[#keys + 1] = o.lhs
      end
    end
    for _, lhs in ipairs(keys) do
      show(lhs, 'o')
    end
    for _, lhs in ipairs(keys) do
      show(lhs, 'x')
    end
    for i = 1, #objects do
      local d = vim.fn.maparg(('<Plug>(gliter-textobj-%d)'):format(i), 'o', false, true)
      if type(d) ~= 'table' or vim.tbl_isempty(d) then
        lines[#lines + 1] = ('  <Plug>(gliter-textobj-%d) MISSING — run setup() again'):format(i)
      end
    end
    if foreign > 0 then
      lines[#lines + 1] = ('%d key%s owned by something else — :GliterTextobjClaim maps them again (the last mapping created wins); :verbose omap <key> confirms.'):format(
        foreign, foreign == 1 and ' is' or 's are')
    else
      lines[#lines + 1] = '  every operator-pending and Visual key is gliter\'s'
    end
    vim.api.nvim_echo(vim.tbl_map(function(l)
      return { l, 'None' }
    end, lines), true, {})
  end, { desc = 'gliter.textobj: who owns every operator-pending text-object key' })

  return M
end
--- Wrap a base key the user has mapped — or will map — in
--- operator-pending and/or Visual mode: give the text object that key
--- selects the quotes' own family, targets.vim's lookahead on top of
--- any plugin's object.
---   vim.keymap.set({ 'o', 'x' }, 'u', vt.url)   -- or 'iu'
---   require('gliter.textobj').wrap 'u'
--- makes `iu` the nearest of the family — the object the cursor is on
--- or inside, else whichever direction's answer is closer (fewer
--- lines, then fewer chars, a tie forward) — and `inu`/`ilu` force the
--- direction, [count] skipping objects, up to seek_lines lines.
--- THE OBJECT'S OWN WINDOW: a wrapped nvim-various-textobjs pattern
--- object (mapped the way its README documents — the function itself,
--- `vt.url`, or the `<cmd>lua require(...)...<CR>` string) runs its
--- backward and nearest members with the object's own `forwardLooking`
--- window, read live from the installed, unmodified plugin — `il`u
--- looks at most as many lines up as the object looks down, the same
--- window limit it runs with on its own key. A user closure hides the
--- object from that and the family runs with `seek_lines` instead,
--- which is correct but costs a handful of rhs invocations a press.
--- The rhs is read LIVE at every press — from
--- `iu` first, then `u` — so the mapping can be remade anytime (a
--- Lua-function rhs, a `<cmd>lua …<CR>` one, or a `<Plug>` chain); a
--- mapping at `iu` is taken over, its rhs snapshotted and re-read by
--- the reclaim guards whenever it is remapped. setup { wrap = { 'u' } }
--- builds the same family at setup time — and a wrap made BEFORE
--- setup survives it: the key is remembered in the setup's own wrap
--- list, and setup re-registers it (setup() rebuilds the whole
--- registry otherwise).
---@param key string the base key — 'u'; the inner form ('iu') and the
---full family keys ('inu', 'ilu') are normalized to it
---@return table M
function M.wrap(key)
  if type(key) ~= 'string' or key == '' or key:sub(1, 1) == '<' then
    say_later(('wrap: %s is not a base key to wrap'):format(tostring(key)))
    return M
  end
  -- 'iu', 'inu', 'ilu' (and the a-forms) all mean the base key 'u'
  local base = key
  for _, pfx in ipairs({ 'il', 'in', 'i', 'al', 'an', 'a' }) do
    if #base > #pfx and base:sub(1, #pfx) == pfx then
      base = base:sub(#pfx + 1)
      break
    end
  end
  -- the family the quotes have: i<key> nearest, in<key> next,
  -- il<key> last
  local family = {
    { w = 'nearest', lhs = 'i' .. base },
    { w = 'next', lhs = 'in' .. base },
    { w = 'last', lhs = 'il' .. base },
  }
  for _, f in ipairs(family) do
    for _, o in ipairs(objects) do
      if o.lhs == f.lhs then
        if o.t == 'wrap' and o.base == base then
          f.known = true -- the same family, already built
        else
          say_later(('wrap: %s is already mapped — %s — not wrapping %s')
            :format(f.lhs, o.desc or 'another object', base))
          return M
        end
      end
    end
  end
  -- remember the base in the setup's own wrap list: setup() rebuilds
  -- the registry from the config alone, and a wrap made before it ran
  -- would be wiped by its objects = {} without this
  if type(cfg.wrap) ~= 'table' then
    cfg.wrap = {}
  end
  local known = false
  for _, k in ipairs(cfg.wrap) do
    if k == base then
      known = true
      break
    end
  end
  if not known then
    cfg.wrap[#cfg.wrap + 1] = base
  end
  for _, f in ipairs(family) do
    if not f.known then
      objects[#objects + 1] = {
        t = 'wrap', base = base, w = f.w, lhs = f.lhs,
        desc = ('gliter.textobj: %s %s (lookahead)'):format(f.w, base),
      }
    end
  end
  if M.did_setup then
    apply_maps() -- a wrap made after setup: map the family right away
  end
  return M
end

return M
