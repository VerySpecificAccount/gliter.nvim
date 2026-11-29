# gliter.textobj

targets.vim's quotes and separators, ported (Neovim 0.9+): text objects
that work **on** and **around** their delimiters, and that **look** for
the pair when the cursor is not inside it — plus targets.vim's lookahead
added **on top of** any other plugin's text objects (nvim-various-textobjs,
mini.ai, nvim-treesitter-textobjects, …): map the base key yourself, wrap
it, and it gains the quotes' own family — `i<key>` nearest-with-lookahead,
`in<key>`/`il<key>` forced.

## Stolen from Vim

From [targets.vim](https://github.com/wellle/targets.vim) (2014) — the
quote text objects every Vim user installs at some point. Vim's built-in
`vi"` only ever pairs quotes *around* the cursor: with the cursor past
the last quote on the line it finds nothing at all. targets.vim's fix is
the whole reason this module exists:

```
[cursor]"word"      vi"   -> selects word   (cursor ON the quote)
"word"[cursor]      vi"   -> selects word   (nothing ahead: looked BACK)
```

Where the cursor sits **between** two strings, Vim's own object selects
the text **between** them (the two adjacent quotes are the pair) — a
pseudo-string nobody asked for. The plain object takes the **next
string** instead, exactly what `in"` picks there:

```
"one" [cursor] "two"   vi"   -> selects two   (the gap goes to in"'s rule:
                                             the NEXT pair, like targets.vim)
```

The seeking order, wherever the cursor is not on or inside a pair:

1. the **next** pair after the cursor, still on the line (a count skips
   pairs, exactly like `in"` — the gap case above, and a cursor before
   every string lands on the first one this way);
2. otherwise the **last** pair before the cursor, still on the line
   (targets.vim calls this the `ll` range — this is where a cursor
   standing after a quote goes: *back to the pair it just passed*);
3. otherwise the **nearest** pair on another line, up to `seek_lines`
   lines each way — nearer line wins, and at a tie the pair *before*
   the cursor ("back to the quotes you passed").

The `n` / `l` variants force a direction, and a count skips pairs
(`2yin"` yanks the second string ahead — the count keeps accumulating
when it runs past the line's last pair, so `3in"` with two pairs left
on the line and one below finds the one below):

| Key | Object |
|-----|--------|
| `i"` `a"` `I"` | inside / around / inside-trimmed quotes (`'` and `` ` `` too) |
| `in"` `an"` `In"` | the same, but the NEXT pair after the cursor |
| `il"` `al"` `Il"` | the same, but the LAST pair before it |
| `i,` `a,` `I,` | raw-between / around / trimmed-between the separators around the cursor |

`a"` takes the quotes and, like the built-in, the whitespace after the
closing quote — or before the opening one when there is none after.
Backslash-escaped quotes follow `'quoteescape'` (default `\`): they are
content, not delimiters.

## Exactly like Vim at the edges

- `ci"` on `""` inserts **between** the quotes — the empty region is
  completed as empty (one sacrificial space is inserted and selected,
  so the operator eats the space, never a quote; the trick is
  targets.vim's and mini.ai's — the space is inserted through the API
  and no `<Esc>` is sent, so the pending operator survives). `di"`
  deletes nothing; `yi"` yanks
  nothing; other operators cancel with a notice.
- `vi"` on `""` leaves exactly the selection Vim's own `vi"` leaves —
  cursor on the opening quote, anchor on the closing one (yes, Vim's
  own `vi"` followed by `d` eats both quotes there; so does this).
- No pair anywhere in range: the pending operator is **cancelled**, the
  way Vim's own E348 does — nothing is changed, nothing is inserted at
  the cursor, and a notice says why. (One Vim habit to know: keys typed
  *after* a failed object run in normal mode — gliter is no different
  from the built-in there.)
- `ci"new<Esc>` then `.` repeats — the dot-repeat recomputes the region
  at the new cursor, so it follows the buffer, not a stale position.
- `Vi"` from linewise (or blockwise) visual ends up charwise, like
  Vim's own objects; the selection always finishes on the closing
  delimiter.

## Where gliter differs — and where it matches

The whole plain-object behavior was verified against the real plugin,
scenario by scenario (a fresh process per case, `targets#o` called
directly). The plain object agrees with targets.vim on the gap between
two strings too; the remaining deliberate spots, all in the plain
object:

| Situation | gliter | targets.vim |
|-----------|--------|-------------|
| cursor in the gap between two pairs on one line | the **next pair** (like `in"`, the requested behavior) | the next pair |
| cursor's line has no pair at all (plain line between quoted lines) | the **nearest complete pair** by line distance, ties to the one before | the region between the nearest quote above and the nearest quote below (crossing lines — distance-blind) |
| cursor inside an unterminated string | the nearest **complete** pair | the open quote paired with the next line's quote |

Everything else — inside, on, before, after the quotes; the forced
`in"`/`il"` directions and their counts, this line first then across
lines; escaped quotes — behaves like targets.vim, and the forced
objects match it exactly. `a"` takes Vim's whitespace rule on every
variant (`an"` and `al"` included).

## Separators

The default set is targets.vim's:

```
,  .  ;  :  +  -  =  ~  _  *  #  /  \  |  &  $
```

`i,` selects the region between the nearest `,` before the cursor and
the nearest one after it — the **raw** content, spaces and all (`ci,`
on `foo(a, b, c)` changes ` b `, spaces included). `I,` is the trimming
twin — it strips the spaces, tabs and newlines around the content, so
`cI,` changes just `b`; `a,` takes the commas along. The search crosses
line boundaries when the list runs over them (`multiline_sep` lines each
way) — an argument list spread over lines still selects its argument.
Empty separator regions (`ci,` on `foo(a,,b)`) behave like empty
strings: the insert lands between the separators.

## Wrapped objects — any plugin's text objects

targets.vim's lookahead, added on top of the text objects any other
plugin selects. Map the base key yourself — at the plain key, or at the
`i`-prefixed one (nvim-various-textobjs' own convention) — and wrap it:

```lua
local vt = require('various-textobjs')
vim.keymap.set({ 'o', 'x' }, 'iu', vt.url)   -- or 'u'
require('gliter.textobj').wrap 'u'
```

and the key gains the family the quotes have. **The plugin is never
modified and never re-implemented** — the wrapped object's own
selection machinery is the only engine: the rhs asked at a position,
the region it leaves read back off the selection, nothing else — its
calls never rewritten, never re-argued (no direction arguments, no
re-implemented patterns; upstream nvim-various-textobjs as it ships is
the reference rhs):

- `iu` is the family's **nearest**, the simple rule everywhere: the
  object the cursor is on or inside first; else whichever of the two
  directions' answers is **closer** — fewer lines away wins (the
  forward candidate measured to its start, the backward one to its
  end), a tie decided by #chars, an exact tie forward.
- `inu` is **forward** — exactly what the base object itself selects
  from the cursor under the plugin that made it. A various-style object
  answers the object the ask stands on or in front of, else the first
  one below within its OWN window — and that window is the member's
  whole reach: the press asks the rhs once at the cursor, `[count]`
  hops the ask past each answer's end, and whatever the rhs would
  answer is the answer the member gives (no smart skipping, no
  marching — `in` is the base key's own behavior, forced).
- `ilu` is **backward** — the mirror of the forward member, implemented
  here on top of the forward rhs: the object ending closest *before*
  the cursor, `[count]` accumulating going back over the cursor's line
  and the lines above — up to **the object's own window** when it has
  one (below), else up to `seek_lines`. A line's objects are
  enumerated by asking forward from its first byte — an ask at byte 1
  yields the line's first object, an ask past an answer's end the next
  one, every answer a whole object — so the mirror costs a handful of
  invocations, never one per byte. Whatever the last ask selected
  stands: in operator-pending the pending operator eats it, in Visual
  it is the new selection.

**The object's own window** — an nvim-various-textobjs pattern object
documents how far its own forward search looks (its `forwardLooking`
config: `number` 5 lines, `url` 15, `subword` the line only). The
mirror and the nearest step run with THAT window, read live from the
installed, unmodified plugin: `ilu` looks at most as many lines up as
the object itself looks down, `iu` compares its two windows' answers
— the same window limit the object runs with on its own key, `vi"`-fast,
never the 200-line sweep `seek_lines` would allow. Map the object the
way various' own README does — the function itself (`vt.url`, the
plugin's redirecting closure) or the
`<cmd>lua require('various-textobjs').url()<CR>` string — and the
window is the object's own; a user CLOSURE hides the object's name
and the family runs with `seek_lines` instead (correct, a few more
invocations). Any other plugin's object (mini.ai, treesitter) runs
with `seek_lines` too — never a guess at its reach.

**The first press is the family's** — every text-object press passes
through operator-pending or Visual the instant before its keys are
read, and a `ModeChanged` guard audits the family's keys right there:
a mapping installed after `setup()` (a lazy loader's placeholder, a
plugin that maps the keys on load, a stale direction-taking mapping an
old setup left behind) loses the keys before the first press can hit
it — and a direction-taking various call (`url('nearest')` in its
string) is never adopted as the family's object at all: an upstream
various ignores the argument and answers forward, which is exactly
the "first press did the default behavior" failure. **The
late-loading rhs**: the first press of a lazy-loaded object invokes
the loader's placeholder, whose only act is installing the real object
at the base key — the ask notices the rhs change underneath, stops the
member before any line sweep burns over the no-op, and the press
re-reads the rhs and takes the member again with the real object,
once.

The engines that asked a black-box rhs at (almost) every byte of
`seek_lines` lines each way burned seconds of CPU per press on
real-world rhs's, and they are gone. The
forward contract holds by construction: every ask sits at
or past the previous answer's end, and an answer that ENDS before its
ask (a nearest-style rhs answering the object behind it) stops the
enumeration instead of feeding it — no answer is ever collected twice,
no ask ever repeats a position.

The rhs is read **live** at every press — from `iu` first, then the
snapshot of the inner key the takeover replaced, then `u`, whichever
is mapped right now — so the mapping can be remade anytime: a
Lua-function rhs is called, a `<cmd>lua …<CR>` (or `:lua …<CR>`)
string rhs is run as Ex, and a rhs that names another mapping (a
`<Plug>` chain, the nvim-treesitter-textobjects convention) is
followed to what it names. A mapping at `iu` is taken over (it is
gliter's `iu` now): its rhs is snapshotted at the family's build —
`inu` and `ilu` the same, when foreign mappings hold them — and the
reclaim guards re-snapshot them whenever they are remapped, so the
wrap always wraps the newest object the user mapped. The plain base
key `u` itself is never touched.

```lua
require('gliter.textobj').setup { wrap = { 'u', 'n' } }
```

`wrap()` takes a key anytime after setup too — and the inner form
(`wrap 'iu'`) and the full family keys (`wrap 'inu'`) are normalized
to the base key. Wrapping a key whose `iu`/`inu`/`ilu` family is
already mapped (a quote's `in"`, a separator's own) refuses with a
notice; re-wrapping the same base is a no-op. The wrap list only
grows: a `wrap()` made before `setup()` survives it (the key is
remembered in the setup's own list, and a `setup { wrap = … }` list
adds to what is remembered, it never replaces — a wrap is a promise;
there is no unwrap). The press is hardened against the rhs's own
edges: a zero-width object's dance (some rhs's insert a space and
leave Visual mid-ask) is undone — the ask's line restored, the object
dropped; an rhs that leaves Visual during an operator-pending press
aborts it (its `<Esc>` already took the pending operator); the rhs's
own "not found" chime is muted for the ENGINE's duration alone (the
engine's probes are what must be silent, not the object's own voice);
and a real one-character object at
the ask position — indistinguishable from the ask's reset selection —
is told apart by one probe invocation from the byte before it.

**The press's hard limits** — every loop the engine runs has a fixed
bound (the NASA rule), each one sized to the honest cost of the ask it
bounds:

- the **count** at 99 — a `[count]` past it is refused with a notice,
  not walked;
- a line's **enumeration** at 64 objects (the backward member's
  primitive);
- the press's **asks** at 512 rhs invocations — the disambiguation
  probe's included. Over it the press gives up with a notice instead
  of burning; an unfound `ilu` costs about two asks a line going up,
  so the default `seek_lines` (200) fits inside it — and a
  window-bounded various object stops far earlier still: lower
  `seek_lines` for a snappier give-up on the others. The last press's
  spend is in `require('gliter.textobj').last_walk` —
  `{ trials = n, window = w }` with the rhs invocations the press spent
  and the span the backward and nearest members ran with (the object's
  own window when it has one, else the configured `seek_lines`).
- a **re-entry latch**: an rhs that invokes the family again (plugin
  delegation through `maparg`, a `:normal iu`) is refused with a
  notice — the naive engine recursed without bound, a hang or an
  E5108 stack overflow.
- a **shape guard**: an rhs that changes the buffer's line count
  mid-press makes every row the press holds stale; the press abandons
  (with a notice) instead of "restoring" the ask's line onto whatever
  text now sits at that stale row — which once rewrote a buffer
  wholesale. The rhs's own edit stands (undo is yours); nothing is
  selected, the pending operator is cancelled.
`setup()` is idempotent: a fresh config from the defaults every call —
an option a previous `setup()` set is unset by this one when it does not
repeat it (only the wrap list carries over, a promise). And a foreign rhs
that merely MENTIONS gliter in its code (a user wrapper calling a gliter
object) was once misread as gliter's own mapping and refused — ownership
is decided by gliter's mapping descriptions now, not by the string
"gliter" appearing anywhere in the rhs.

## Examples

```c
foo("hello world", x);
```

- cursor on the `"` before `hello` — `vi"` selects `hello world`
- cursor after the closing `"` — `vi"` still selects `hello world`
  (nothing ahead, so it looked back)
- cursor on `,` — `vi"` selects `hello world` (the next pair ahead —
  what `in"` picks there; Vim's own object would select the text
  between the two strings instead)
- cursor on `hello` — `ci"` changes the string's inside
- `vin"` from anywhere left of the string — the same, explicitly forward
- cursor on `x` — `vi,` selects `x`; `va,` takes `, x,` along

```c
x = compute();
y = "a string, later";
```

- cursor anywhere on the `x = ...` line — `vi"` finds the string on the
  **next** line (lookahead crosses lines)

```lua
local keep = "me"
plain line, no quotes here
local drop = "far away"
```

- cursor on the middle line — `vi"` takes the **nearer** of the two
  strings (`"me"`, one line up, beats `"far away"` two lines down); at
  an equal distance the pair *before* the cursor wins

```text
see https://one.example first
plain prose, the cursor here
and https://two.example last
```

- `u` wrapped around various-textobjs' url, cursor on the middle line —
  `viu` takes the url *before* the cursor (`https://one.example`: both
  are one line away, and at a tie the one before wins — the quotes' own
  rule); `vinu` takes `https://two.example`, `vilu` the one above,
  explicitly; cursor *on* a url — `viu` takes that one

## Not ported

The `A` variants (their region is two pieces — quotes plus content minus
whitespace — which no single selection can be), pair objects (`()[]{}`,
`<>`: Vim's built-ins already work on and inside their delimiters),
argument objects (`iaa`), and tags. **Triple-quoted strings are not
detected** — ```` ``` ```` fences and `'''`/`"""` docstrings are just
runs of single quotes, the way Vim's own objects read them.
Separator objects do not seek (the nearest one on each side is the whole
idea); quote objects do.

## How the mappings are made

Every idiom was verified against real Neovim 0.10 and 0.12 before
shipping. The operator-pending side is an `<expr>` mapping that
computes the region and returns one of two strings: `'<Esc>'` — which
cancels the pending operator when there is nothing to select, exactly
like Vim's E348 — or `'<Plug>(gliter-textobj-N)'`, a plain per-object
mapping that performs the selection (cursor to the start, `normal! v`,
cursor to the end; folds open with `zv`). A dot-repeat replays the
`<Plug>` keys directly, which is why the plug **recomputes** the region
instead of trusting a stashed position. The Visual side is a plain Lua
mapping: force charwise, cursor to the start, `o` (swap corners),
cursor to the end — the selection is exactly the region whichever
corner the user started from, and for an empty region it is exactly
Vim's own inside-the-quotes selection. The wrapped objects' two sides
are plain mappings both — the selection press must run `:normal`, which
an `<expr>` mapping cannot — and the operator acts on the selection
the press leaves the moment the mapping returns.

## Options

```lua
require('gliter.textobj').setup {
  quotes = { '"', "'", '`' },      -- which quotes get objects
  separators = {                   -- targets.vim's default set
    ',', '.', ';', ':', '+', '-', '=', '~',
    '_', '*', '#', '/', '\\', '|', '&', '$',
  },
  seek = true,        -- work from on/around a pair, and look next/last
                      -- (off: only the pair around the cursor, no
                      -- in"/an"/il"/al" mappings, and no in<key>/il<key>/
                      -- ic<key> direction prefixes either)
  seek_lines = 200,   -- how far a quote seek and a wrapped object's
                      -- backward member and nearest step look, each
                      -- way. The forward member's reach is the rhs's
                      -- own; an unfound `ilu` costs about two asks a
                      -- line, and a press's asks are hard-capped at 512
                      -- whatever this says
  multiline_sep = 50, -- how far a separator object searches each way
  reclaim = true,     -- re-assert the keys when something maps over
                      -- them (mappings created later win in Vim, so
                      -- the keys are re-mapped on VimEnter and audited
                      -- as you edit; false = keep whoever mapped later)

  wrap = {},          -- foreign base keys whose i<key>/in<key>/il<key>
                      -- family setup builds on top of your own
                      -- { 'o', 'x' } mapping for the key — at `u` or
                      -- at `iu`.
}
```

or through gliter: `require('gliter').setup { textobj = true }`.

The mappings are operator-pending and Visual at once (`o` + `x`), so
`vi"`, `ci'`, `da\``, `yi#` all work. An object that finds nothing says
so — a miss never moves the cursor, and never inserts at it.

Requires Neovim 0.9+.
