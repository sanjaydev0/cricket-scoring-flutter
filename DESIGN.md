---
name: CricScore
description: Offline gully-cricket umpire scorer — a daylight-first instrument with two faces: a cool blue-grey paper day and a pure-black night, one deep blue accent, real type weights, and depth drawn as a solid edge.
---

# Design System: CricScore

## 0. How to read this

This document names **roles**, not raw hex values in screens. Every role is a
real field on `DesignTokens` or `EventTokens` in `lib/core/theme/app_tokens.dart`,
registered as a `ThemeExtension` on both `UmpireTheme.light()` and
`UmpireTheme.dark()`, and read as `context.tokens.<role>` /
`context.events.<role>.fill`. Spacing and radii are `context.spacing.*`
(`AppSpacing`). The seven style presets and ten score fonts live in
`lib/theme.dart`.

The rule that follows: **if a screen needs a colour that is not a role, add the
role** (both light and dark values, in `app_tokens.dart`) — never write
`Color(0x…)` in a screen. `lib/screens` has a raw-colour budget of 10 and sits
at 7 (press overlays and celebration tints only); `tool/check-master.sh` fails
the release if it grows. Raw hex is legal only in `theme.dart` (preset registry)
and `app_tokens.dart` (role definitions).

**The Two Faces Rule.** The app has one system and two faces. Day is a cool
blue-grey paper instrument: white cards on a `#EEF2F7` canvas, cool charcoal
ink, one deep blue accent. Night is the same instrument after dark: a pure
`#000000` canvas, panels one shade above it, white at solid ink steps, and the
same blue lifted until it clears 7:1 on black. Nothing is designed twice. A role
either flips value or keeps it, and a screen never knows which face it is on.

## 1. Core mandate: an instrument, in direct sunlight

CricScore is held one-handed at a boundary rope, at noon, by someone who is also
watching a cricket ball. That is the whole brief. Every rule below is downstream
of it, and **the sunlight mandate outranks both references this system was
drawn from**: a soft, low-contrast surface that looks expensive on a desktop
monitor is unreadable at 10,000 lux, so where a reference asks for softness the
answer here is a solid colour, a solid edge or a written word.

Three consequences:

1. **Contrast is a hard floor, not a taste.** Body ink is at least 4.5:1 on its
   own fill; a 12px badge numeral at least 3:1; nothing load-bearing is ever
   below 2.9:1. Those numbers are why several roles exist at all.
2. **State is never colour alone.** A locked row says why, a chip says `ON`, a
   selected row carries a filled mark. Colour is the second signal, never the
   only one.
3. **Depth is drawn, never simulated.** A shadow is the first thing sunlight
   erases and the first thing a mid-range GPU pays for. This app draws edges.

The app is 100% offline: no network layer, no runtime font fetch, no CDN asset,
no live room. Every font and sound is bundled.

## 2. Colour roles

### Structure

| Role | Means | Day | Night |
|---|---|---|---|
| `scaffoldBg` | the canvas behind cards | `#EEF2F7` | `#000000` |
| `surface` | card, sheet and control fill | `#FFFFFF` | `#161517` |
| `surfaceTint` | tinted panel, raised group, inset block | `#F6F8FB` | `#1F1E21` |
| `primaryFill` | the "chosen / go" plate: primary buttons, header bands, inverted cards | `#101A26` | `#FFFFFF` |
| `onPrimaryFill` | ink on `primaryFill` | white | `#0A0A0A` |
| `onSurface` | primary body ink: names, titles, values | `#111822` | `#FFFFFF` |
| `ink90` | a heading just under `onSurface`: table headers, sheet titles | `#2A3441` | `#E6E6E6` |
| `ink70` | secondary ink: subtitles, reasons, captions. Also `mutedInk` | `#526580` | `#B3B3B3` |
| `ink40` | faint marks only: inactive glyphs, placeholder dashes | `#8A99AD` | `#6E6E6E` |
| `surfaceOutline` | 1.5px structural frame on a card, tile or outline button | `#16202C` | `#4D4D4D` |
| `borderRow` | 1px rule between rows of one table or list, 100% opacity | `#DCE2EA` | `#2A2A2D` |
| `lockedFill` | solid fill behind a locked or disabled row or key | `#E7ECF3` | `#24242A` |
| `lockedInk` | ink on `lockedFill` — always full contrast | `#111822` | `#E8E8EC` |
| `accent` | selection, active navigation, links, focus rings | `#0A57D0` | `#4C9AFF` |
| `onAccent` | ink on `accent` | white | `#0A0A0A` |
| `accentWash` | solid fill behind a selected row that must not become a plate | `#E5F0FF` | `#10233F` |

**The Ink Ladder Rule.** Three ink steps, each a solid colour, each defined for
both faces: `onSurface` → `ink90` → `ink70` → `ink40`. `mutedInk` is not a
fourth value; it aliases `ink70`, so there is exactly one ladder to retune. Step
down the ladder to reduce emphasis. Never multiply an ink by an alpha to get the
next step — a 45%-alpha name is a smudge at 10,000 lux, and `ink40` at 2.9:1 is
already at the faint limit.

**The One Accent Rule.** There is one accent. It marks *where you are* and *what
is active*: the selected tab, the focused field, a link, an "on" toggle. It is
never a page wash, never a card fill, never a cricket event, and never the
"go" plate — that stays `primaryFill`, because a black plate in day and a white
plate at night is what makes the primary action feel decisive rather than
decorative. Adding a second accent colour is how a system starts to look bought
rather than designed.

**The Plate Rule.** A saturated or inverted surface is a **plate**, not a tint:
`primaryFill` with `onPrimaryFill`, or an event fill with its own ink. If a
surface needs to be a shade of another surface, it uses `surfaceTint` (one step,
opaque). There is no third step and no alpha wash.

### Derived figures

| Role | Means |
|---|---|
| `statGoodInk` | a positive derived figure as text — wickets in a bowling row, an active club/profile, a completed XI slot |
| `statGoodFill` | the fill when such a figure must sit on a surface |
| `statWarnInk` | an advisory figure as text — economy, a result line |

Bright green and bright amber are **never** bare text on paper: `#22C55E` is
2.2:1 on white and `#F59E0B` is 2.1:1, both unreadable outdoors. Use
`statGoodInk` / `statWarnInk`, or a `statGoodFill` plate carrying `statGoodInk`.

### Cricket events

`EventTokens` holds one `EventRole(fill, ink)` per event, because the contrast is
the point: the fill and the numeral ink travel together. These carry meaning and
nothing else:

| Role | Event | Fill | Ink |
|---|---|---|---|
| `eventWicket` | wickets, `W+n` run-out badges | `#DC143C` | white (5.0:1) |
| `eventSix` | a six | `#EC008C` | white (4.3:1) |
| `eventFour` | a four | `#15803D` | white (5.0:1) |
| `eventNoBall` | no-balls, `NB ARMED` | `#7B2CBF` | white (7.1:1) |
| `eventWide` | wides, armed wide key | `#FFBA08` | black (12.3:1) |
| `eventBye` | byes and leg-byes | `#00B4D8` | black (8.5:1) |
| `eventDot` | a dot ball | `#131316` | white |
| `eventRun1` / `eventRun2` / `eventRun3` | 1 / 2 / 3 runs, by cyan depth | light → deep cyan | black / black / white |
| `eventOther` | a badge with no event meaning | `#334155` | white |

Event fills are theme-blind on purpose: a wicket is crimson in daylight and
crimson at night. Only the surrounding chrome flips.

**The Badge Contrast Rule.** A 12px w900 badge numeral needs **≥3:1** against its
fill (WCAG AA-large). Four of the six event fills sit between 4.3:1 and 5.0:1
with white ink — that passes, but it is *not* 7:1, and no amount of "harmonising"
will make crimson reach 7:1 while still reading as crimson. The one genuine trap
is bye cyan: `#00B4D8` is 2.46:1 against white, which is why `eventBye` carries
black ink. Never reassign an event ink without redoing that arithmetic.

**The Event Colour Rule.** If a colour from that list appears anywhere that is
not a ball event, its badge or its celebration tint, the design is wrong.

### Team identity

Team A is blue, Team B is red (`MatchStore.teamAColor` / `teamBColor`), always
rendered as a solid dot, a solid header band, or a solid plate. A team colour is
never a 5%-alpha page wash, and never the accent — the accent is the app
speaking, a team colour is the match speaking.

## 3. Typography

**Chrome face: Inter**, bundled OFL at five real weights (400 / 500 / 600 / 700 /
800). This is the single biggest lift in the whole system: before it, every
chrome weight above 700 was synthesised faux-bold, which is why headings read
blobby and fought the numerals. Inter is metric-compatible with the platform
grotesque, so nothing reflows, and it is the face the reference look is drawn in.

**Statement face: Alfa Slab One** (`Ultra Slab` in `ScoreFonts`), bundled. Used
for **one line per screen at most** — a result headline, a match-over statement —
through `StatementText`. It is the honest open stand-in for the heavy display
serif of the reference: a slab, not a Didone, so it reads as sports print rather
than as luxury goods. Never body copy. Never a numeral that changes while it is
on screen.

**Score face: the user's chosen preset** — ten bundled OFL families exposed
through `ScoreFonts` (Stadium Sans, Condensed Punch, Block Heavy, Mono Ledger,
Tech Board, Tall Ticket, Ultra Slab, Wide Circuit, Broadcast, Narrow Board).
Each is a single file, single weight: `w900` on a score face is synthesised and
that is accepted, because a score numeral is one glyph pair at 68px where a
heavier stroke reads as louder, not as blobbier.

### Hierarchy

- **Statement** — `StatementText`, 30–34px, line-height 1.12, slab face, one
  line (two at 320dp). Result and match-over headlines only.
- **Display score** — `w900`, 68px, line-height 1.0, letter-spacing −1.5,
  tabular figures, the chosen face. Never below 52px, never wrapped, never
  animated in size.
- **Headline** — `w800`, 15–20px, +0.2 tracking, uppercase: sheet titles,
  empty-state headlines, screen titles.
- **Title** — `w700`, 15px, −0.2 tracking: a person's name in a row, a team
  name, a card title.
- **Body** — `w500`, 13.5–15px; row subtitles and reasons at 12px `w600` in
  `ink70`.
- **Micro-label** — `w700`, 10–11px, +1.4 tracking, uppercase: stat captions,
  table column headers, `OV` / `CRR` / `ECON` / `MATCHES`, keypad subtitles.

### Named rules

**The One Numeral Rule.** `FontFeature.tabularFigures()` on every number that can
change while it is on screen, so a live score, over count or economy never
jitters.

**The Smaller-Than-Content Ban.** A section heading is never smaller or lighter
than the rows it introduces. Group labels are uppercase `w800` with tracking and
a 1.5px rule, or a filled colour band — never an 11px grey line above 14px bold
names.

**The Not-Everything-Is-Bold Rule.** `w800` belongs to headlines and
micro-labels; names are `w700`, body is `w500`, subtitles are `w600`. A screen
where every string is heavy has no hierarchy at all — and now that the weights
are real, the difference between 600 and 800 is visible rather than faked, so
the ladder is worth using precisely.

**The Tracking Rule.** Uppercase is tracked; lowercase is not. A micro-label at
10–11px carries +1.4; a 15px headline carries +0.2; a 15px title carries −0.2.
Inter is tighter than the platform grotesque, so a headline set with old positive
tracking now reads loose.

### Iconography

Uniform 2px-stroke outline glyphs (Material outlined set, already tree-shaken).
Never mix a filled decorative icon with a thin outline icon in one toolbar.

- `16dp` — inline status glyphs (lock on a locked row, check in a filled slot).
- `20dp` — button and row affordance icons.
- `22–24dp` — app bar actions, inside a 48dp target.
- An icon beside text is optically centred to cap height with a fixed 8dp gap.

## 4. Layout

Portrait, one-handed. Content is a single column centred in `ResponsiveCenter`
(560dp, 640dp on scoring and scorecard) so a tablet or the Linux desktop preview
shows the same phone-shaped column instead of a stretched grid.

**The Single-Column-Of-Content Rule.** Reading order is one column, top to
bottom. That is not a ban on a 2-up arrangement of *controls*: two stepper tiles,
two rule columns or two XI columns may sit side by side, and should, when the
alternative is a scroll. Side-by-side content must stack under 360dp rather than
crush a name or a 44dp target.

- Spacing scale: `context.spacing` — 4 / 8 / 16 / 24 / 32. Hand-tuned 6 and 10
  gaps are allowed inside a row; page padding is 12dp on dense live screens,
  16dp on home/history, 20dp inside sheets.
- Cards stack with 10dp between them. Rows inside a card run edge to edge,
  separated by a 1px `borderRow`, with 14dp horizontal padding.
- The keypad is a fixed 3-column grid at 1.5 aspect ratio; keys are 72dp tall so
  a thumb can hit them without looking, at the bottom of the screen.
- The over strip is a fixed **246dp** window showing exactly six balls — never a
  half-peeking seventh — with the over summary scaling beside it.
- Long text never forces a layout change: names ellipsize first, figures use
  `FittedBox`. The innings switcher pill is the exception: it is one short
  phrase, so it scales as a whole rather than cutting a team name to "BL…".

## 5. Elevation and depth

Depth is **luminance-led, frame-led and edge-led**, never shadow-led. Soft
shadows vanish in direct sunlight and cost GPU overdraw for nothing.

- **`elevation: 0` everywhere**, including `cardTheme`, `AppBar`, dialogs, sheets
  and snackbars. Material's elevation 2 draws a shadow *and* a surface tint; it
  is not a semantic label, it is a visual effect, and this app does not ship it.
- **The Edge Rule.** A raised control sits on a **3dp solid edge**: the face
  drawn over a band of `tokens.edgeOf(face)`, which mixes the face toward
  `edgeShade` (a mid-grey, `#7C8794` day / `#8A8A8E` night) by `edgeMix` (0.40 /
  0.46). The result is opaque by construction — an edge built from an alpha would
  show whatever is behind it and disappear outdoors.
  - `RaisedPlate` is the only implementation. It wraps the keypad key and the
    solid `RectBtn` (primary and danger). An outline button is a drawn edge, not
    a physical key, so it stays flat — giving it a bevel would contradict its own
    metaphor.
  - The edge mixes *away* from its face in both directions, which is why the
    shade is a mid-grey and not black: a white plate at night needs a darker
    edge, a black plate in day needs a lighter one, and one role serves both.
  - The plate lives **inside** the control's fixed box (the keypad's 72dp cell,
    the button's 52dp minimum), so a bevel never reflows a grid.
- **Frame hierarchy:** outer card or control frame `1.5px` `surfaceOutline` at
  100% opacity; tinted panel `1px` `borderRow`; internal row divider `1px`
  `borderRow` at 100% opacity; a hairline drawn *inside* a saturated fill follows
  that fill's ink, never `borderRow`.
- Day separates by luminance *and* frame: a white card on `#EEF2F7` is visible,
  but a 1.5px cool frame is what survives noon. The soft voice is `RectCard(soft:
  true)` — `surfaceTint` fill, 1px hairline — for a secondary group inside a
  screen that already has frames. A whole screen of hairline panels fails the
  sunlight mandate, and that is a design error, not a taste.
- Night separates by luminance alone: `#161517` panels on `#000000` with a
  `#2A2A2D` rule read as a stack of plates without a single frame.
- Sheets float by a 70%-black scrim and position, not by blur or translucency.
  There is no glassmorphism and no tonal ladder beyond scaffold → tint → surface
  → inverted plate.

## 6. Shapes

Rectangular and decisive.

- **Controls, buttons, inputs, slots:** 8px (`radiusSm`).
- **Bento tiles, chips and the innings band:** 12px (`radiusMd`); slabs and
  keys are 8px, below.
- **Cards, sheets and sheet sections:** 18px (`radiusLg`).
- **Keypad:** the preset's own radius, 6–14px, so an arcade preset can read as
  CRT or cabinet hardware.
- **Full circles:** only 36dp ball badges, team dots and initials avatars.

Nothing else is a pill — not names, not tabs, not filters, not toggles. A person
is a row. The rounded, pill-shaped control of the reference look is the one thing
that does not travel: a pill is a soft promise, and this app is a hard
instrument. Rounded corners here are 8–18px, never 999.

## 7. Components

### Buttons — `RectBtn`

- **Shape:** 8px rectangle, min 64×52, 12/16 padding, single-line label.
- **Primary:** `primaryFill` plate, `onPrimaryFill` w800 text, raised on a 3dp
  edge. In day this is a black plate; at night it is a white plate — the same
  "this is the action" signal in both faces.
- **Secondary:** `surface` fill with a **1.5px `surfaceOutline` border** and
  `onSurface` text — an outline, not a tint, and not raised.
- **Danger:** `error` fill, `onPrimaryFill` text, raised. Exactly one meaning:
  this destroys something.
- **Press:** feedback lands on pointer-down with an immediate solid state change
  plus `HapticFeedback.selectionClick()` — never a slow ripple that washes out
  in sun.
- **Disabled:** `lockedFill` fill, `lockedInk` text, no edge, and the reason in
  words in the label ("XI full (11)", "just bowled"). Never an opacity.

### Bento tiles and rule chips

- **Tile:** `surface` fill, 1.5px `surfaceOutline`, `radiusMd`, 12dp padding,
  10px `w700` tracked `ink70` label above the control. Two tiles may sit side by
  side. Inside a `soft` panel a tile drops to `surface` fill and a 1px rule.
- **Stepper:** a wheel inside a `BentoTile`. Two 44dp rect keys (`radiusSm`,
  `surfaceContainerHighest`, a 20px glyph) flank a `w900` 28px `tabularFigures`
  value. A key at its bound is `lockedFill`/`lockedInk` with no tap, so a dead
  key is still legible. The value itself is a drag surface: vertical travel of
  18dp is one step, so a single pull crosses several, and the stepper mirrors
  the live value locally because a parent cannot rebuild between steps. The
  keys repeat at 110ms on long-press and stop at the bound. Never a circular
  `IconButton`: a pastel circle next to a hard frame reads as stock Material.
- **Rule chip:** two-state, min height 48dp, 8px radius. **Active** = solid
  `primaryFill` with `onPrimaryFill`. **Inactive** = `surface` with a 1.5px
  `surfaceOutline` and `onSurface` ink. A tap toggles between the two legal
  values (`+0`/`+1`, `ON`/`OFF`, `ONE`/`NONE`) — never cycling through a third.
  The chip always writes its state out beside the label, and may carry one hint
  line under the label explaining the rule; the hint never replaces the state.
  A setting that outlives the match carries a `PHONE` micro-tag so it is not
  mistaken for a match rule. `RuleChipRow` stretches a row of chips to equal
  height, so setup and the mid-match sheet cannot drift into two shapes.

### Choice slabs — `ChoiceSlab`

The selector for a value that is not a person and not a rule:

- **Shape:** 8px rect (`radiusSm`), min 44dp tall, 12/8 padding, single line
  with ellipsis. `expand` fills its grid cell and centres the label.
- **Selected:** `primaryFill` + `onPrimaryFill` ink, `Semantics.selected`.
- **Unselected:** `surface` + 1.5px `surfaceOutline`, `onSurface` ink.
- Optional 12dp swatch dot (style presets only) and optional sample face for a
  score font, so a picker shows the thing it picks.
- Two sit 2-up for a pair of answers (batting hand); a `Wrap` holds a longer
  set (bowling, role) and wraps between slabs rather than truncating them.

**The law:** a slab picks a value, a row picks a person, a chip states a rule.
Stock `ChoiceChip`, `SegmentedButton` and `DropdownButton` are banned in the
screen layer — a pill is a soft promise, and this app is a hard instrument.

### Cards and containers — `RectCard`

One widget, two voices, one inverted plate:

- **Framed (default):** `surface` fill, 18px corner, 1.5px `surfaceOutline`,
  zero shadow. This is the structure of a screen.
- **Panel (`soft: true`):** `surfaceTint` fill, 1px `borderRow`, zero shadow.
  For a secondary group that should not compete with the frames around it.
- **Inverted:** `primaryFill` + `onPrimaryFill`, border drawn in its own fill so
  the plate has no frame at all. Reserved for the live "act now" strip: the
  innings-break countdown, the match-over countdown, the result statement. The
  card flips the default ink inside itself, so an uncoloured `Text` or `Icon`
  inherits `onPrimaryFill` instead of disappearing into the plate.

### Inputs and fields

`surface` fill, 8px radius, 1.5px `surfaceOutline`, **2px `accent`** when
focused. Every field carries a **persistent** `labelText` or a standalone heading
immediately above it — a placeholder is never the only label, because it vanishes
the moment the user types. Sheet fields add `viewInsets.bottom` padding so the
keyboard never covers the field or its confirm button.

### Name rows — `PlayerRow` / `DetailRow`

- `PlayerRow` 48dp min, `DetailRow` 54dp min: name left in w700, subtitle
  beneath in w600 `ink70`, the value or affordance right.
- **Selected** = the row keeps its `surface` and gains a 4dp solid spine on the
  left — `primaryFill`, or the caller's team colour in a squad picker — plus a
  filled radio in the same ink. Never a plate, never inverted ink: a column of
  dark slabs reads as an event and buries the name. A tint alone is not a
  selection either.
- **Locked/disabled** = solid `lockedFill`, `lockedInk`, and a lock glyph (or the
  caller's `trailing`). The subtitle carries the reason. Locked wins over
  selected: the spine stays, the fill and ink go locked.
- Divider: 1px solid `borderRow`, full opacity, bottom edge only.
- A person is a row. Never a chip, never a pill. A picker states its choice on
  the right as a radio (`◉` picked, `○` available). A list blocked by a cap
  hides what cannot be picked and states the cap once (`XI FULL · 6 OF 6`)
  rather than dimming a column of names; a row blocked for any other reason says
  why in words. A two-up slab grid is allowed **only** for a short roster where
  every name still fits on one line — never at the cost of a truncated name.
- **Hierarchy:** a list of people leads with the ones who actually play
  (`playerAppearances`, then name). Selection is never a sort key: a tap must
  not reorder the list under the thumb. A picked block may pin above the rest
  (opaque `surface`, 1.5px bottom rule, no shadow) while it fits the viewport.
- **`AssignTeamBtn`** is the one key that moves a person: 44dp rect,
  `radiusSm`, solid team fill with white w900 10.5px ink, label from
  `teamTag()` (`+BLUE`, `+RED`, `BOTH`). Disabled = `lockedFill` +
  `lockedInk` + a 1.5px `surfaceOutline`, never a faded team colour. It is the
  `+TEAM` key in the bench pool and the same key in the squad draft.

### Navigation

AppBar: flat, `scaffoldBg` background, elevation 0, no surface tint, uppercase
`w800` 15px title, 22dp icon actions each in a 48dp target with a tooltip. One
compact `RuleChip` may sit in the actions as a mode switch (`TRACK STATS
ON/OFF`) when the mode changes what the screen contains — it states its state in
words, so it is not an icon action. Tabs are underlined text (`UnderlineTabs`):
the open one carries the `accent` on both its label and its 2.5px rule, the rest
sit at `ink70`, and nothing moves when selection changes.

**Tabbed workspaces.** A long form splits into one tab per stage, never more than
two: `1. FORMAT & RULES`, `2. SQUADS (n/cap)`. The strip sits directly under the
AppBar and is absent when the second stage cannot exist (tracking off). A tab
that appears or disappears never discards what was entered in it. The footer CTA
advances the stage (`NEXT: PICK SQUADS`) and only the last stage starts the
work; a validation failure on an earlier stage sends the user back to it rather
than failing silently.

Page transitions are intentionally **instant** so route changes never animate
against a live scoreboard, celebration or strip glide. Sheets settle in 280ms
ease-out, collapsing to 120ms when reduced motion is requested.

### Toggles — `RectToggle`

A rectangular track and a rectangular knob; the M3 switch is a pill and pills are
banned. **On** = `accent` track with an `onAccent` knob. **Off** = `lockedFill`
track with a `lockedInk` knob and a 1.5px `surfaceOutline` frame, because a
`lockedFill` track on a white row is a 1.1:1 difference and reads as a knob
floating on nothing. The knob's position and `Semantics.toggled` carry
the state; the colour is the second signal. A settings row whose trailing control
is a toggle is tappable along its whole width.

### Scoreboard (signature)

The hero tile is the product. Solid preset fill, four hairline registration
crosses in the corners, team dot + uppercase team name in a 20px chip, then the
68px runs/wickets pair, a hairline, then a three-up stat row (OVERS / CRR /
EXTRAS). Tapping swaps the stat row for the chase line (TARGET / NEED n OFF n ·
RRR) for four seconds, in place, with no layout shift outside the card.

The hero is the one surface that ignores both faces: it belongs to the preset the
player chose. It is the reason no other screen may read a `StylePreset`.

For assistive technology the whole tile is **one** semantic node announcing team,
score, overs, run rate, free-hit state and chase requirement, with a hint that
the tile can be double-tapped.

### Ball badges (signature)

36dp circles, solid fill from `context.events`, numeral in the role's own ink,
**no borders, no glow, no scale, no corner markers** — all six balls in an over
look structurally identical so the *colour* carries the meaning. Ordered by
impact: wicket crimson > six magenta > four green > no-ball purple > wide amber >
bye cyan > dot carbon > runs by cyan depth.

### Tables (scorecard, bowling figures, squad lists)

- **One header band per table**, `primaryFill` fill with `onPrimaryFill` w800
  11px uppercase labels. Batting and bowling tables in the same sheet use the
  same band, so the sheet reads as one grid.
- **Numeric columns are right-aligned, tabular, and one width set across both
  tables** — `34 / 34 / 34 / 34 / 50` for `R B 4s 6s SR` and `O M R W ECON`.
  A figure that does not align with the figure above it is a bug.
- Undefined figures render `—`, never `0`.

**The scorecard is a printed card, not a squad list.** On `screen.scorecard`:

- The **team band is the innings switcher and states that innings' score
  once** — no separate two-team header, no second pill row repeating the same
  figures. Selected = solid team-colour fill with white ink and a white dot;
  unselected = transparent with a 1.5dp `surfaceOutline`. An innings that has
  not started is a `lockedFill` / `lockedInk` slab reading `yet to bat`, and it
  is not tappable.
- **Only participants get a row.** A batter appears once `position > 0`; a
  bowler once `balls > 0 || wickets > 0`. The rest of the XI is one wrapped
  `Yet to bat: …` line below the total, never a dimmed row — the same rule the
  SUMMARY tab follows.
- `Extras` carries its breakdown (`(8w, 1nb)`) inline, then a **Total row**
  behind a `borderRow` hairline: `74/6 (7.2) · CRR 10.09`.
- **Fall of wickets** is one wrapped `11-1 · 37-2 · …` line in tabular `ink70`,
  derived from the ball sequence. When the derivation disagrees with the
  players' cards — a retired-out falls a team wicket but records no ball — the
  block is omitted, never guessed.
- The card renders **flat on every host** (live, innings break, result, archive):
  bands and hairline-separated blocks, never a `RectCard` inside a `RectCard`.

## 8. Sheet contracts

`sheet.settings` (mid-match config) — bento, not a form:

1. Two stepper tiles: `OVERS`, `PLAYERS / SIDE`.
2. A rule-chip strip: `DOUBLE`, `WIDE`, `NO-BALL`, `FREE HIT`, `LAST MAN`.
3. Both XIs as side-by-side columns, each with a solid team-colour header band
   and `n/cap`; locked members show a lock at full contrast.
4. One shared bench pool with a search field, `＋ NEW`, and one-tap `+TEAM`
   assignment; `BOTH` appears only when double-side is `ONE`.
5. `DECLARE WINNER` (two team keys) and `ABANDON MATCH` at the bottom, always
   visible. Rule edits stay pending behind an `UNSAVED` badge and a save prompt
   on every exit path — including the ✕, CANCEL and system back. Squad ticks
   commit immediately (each is its own undo snapshot).

`sheet.addplayer` (new player) — one field, three slabs, one key:

1. A `Name` field (persistent label, keyboard inset padded), autofocused.
2. `Batting`: a two-up `ChoiceSlab` pair — right-hand / left-hand. The pair is
   the whole answer, so neither option is hidden behind a picker.
3. `Bowling`: one `Wrap` of `ChoiceSlab`s, one per available style.
4. `Role`: a second `Wrap` of `ChoiceSlab`s.
5. One full-width `ADD PLAYER` key. A blank name is an inline field error; a
   name already in the club closes this sheet and opens the clash sheet — that
   player offered for `RENAME THAT PLAYER` / `DELETE THAT PLAYER` — rather than
   refusing with nothing to do about it.

The club roster and the setup squad picker both open this sheet, so a player
created mid-draft is a real club player.

`sheet.openers` (innings start) — three answers, one list:

1. Header band in the batting side's team colour: `OPENERS + BOWLER`, the team,
   `n/3`, and the ✕.
2. Three slots (`STRIKER`, `NON-STRIKER`, `BOWLER`) at 56dp, 8px corners, 6dp
   gutter. The active slot is a `primaryFill` slab with `onPrimaryFill` ink; a
   filled inactive slot is `surface` with a 1.5px `surfaceOutline` and a
   `statGoodInk` check; an empty slot writes `TAP TO PICK` in `ink70`, so no
   state is colour-only. No cricket-event colour here — the bowler slot is
   structural, not a wicket.
3. One search field, then one name list (`PlayerRow`, names only — no role or
   style tags). The pool is the batting XI for the two batter slots and the
   bowling XI for the bowler, minus every assigned name.
4. Sticky footer: `CLEAR ALL` and the primary key, which reads `PICK ALL THREE`
   on a `lockedFill` slab until all three are in, then `START INNINGS`.
   Committing pushes ONE undo snapshot for the three, not three snapshots.

Assigned names leave the pool entirely: a picked player appears in its slot and
nowhere else — never twice, never as a locked row. The slots are the only
picker: tapping a filled slot takes the answer back and makes that role active,
and a pick auto-advances to the next empty slot and clears the search.

The sheet is offered by itself before the first ball of each innings. Once all
three are set and before ball one, the over strip's `0r • 0w ›` tail becomes an
`EDIT` key (`scoring.strip.edit`) that reopens it; after the first ball the tail
is the overs tap-through again and mid-innings changes stay in PLAYERS. The key
never appears beside the blue `SET BATTERS + BOWLER TO START` card.

`sheet.playerstats` (active matchup) — one aligned grid: batter rows with
`R | B | 4s | 6s`, bowler rows with `O | M | R | W`, the striker marked with a
filled badge, partnership strip below, then two equal-width actions
(`SWAP ENDS`, `CHANGE BOWLER`) and `FULL SCORECARD`.

`sheet.runout.*` — the shape depends on tracking, because the questions do.

- **Tracking ON:** two sheets. Sheet 1 asks runs completed (`W`, `W+1`,
  `W+2` — **no `W+3`**), who was dismissed, and which end; it records nothing.
  Sheet 2 names the next batter and commits the ball atomically with him.
- **Tracking OFF:** one sheet, one tap. `W+0`, `W+1`, `W+2` as `PillBtn` keys (a 12px rect, despite the name) beside
  `MORE ›`, which swaps the set for `W+3`, `W+4`, `W+5` and a `LESS ‹` back.
  Tapping a pill records the ball and closes. There is no XI to name and the
  store discards the end, so asking either question would be asking for an
  answer that is thrown away. A swap, never a longer list: four pills and the
  same sheet height in both states.

A back gesture from any of these records nothing.

## 9. Motion

Layout-frozen by rule. Celebrations may only use `Transform`, `Opacity`,
`ShaderMask`, `TextStyle` colour/shadow, or `Positioned` overlays — nothing may
change a layout size. Runs and wickets numerals animate independently, never the
score tile.

Outdoor heat is a performance constraint: no `BackdropFilter`, no continuous
shadow animation, no infinite ticker. Compositor-only effects keep the phone from
throttling peak brightness.

The over strip glides 900ms on a forward rollover and never fades on undo. Honour
`MediaQuery.disableAnimationsOf` everywhere. Battery Saver forces celebrations
`off`; it never dims a glare-first visual.

Motion tokens live in `Motion`: press 150ms, overlays 300ms ease-out,
celebrations 700ms, strip glide 200 + 80ms per ball, capped at 900ms. A raised
plate does **not** animate on press — the fill darkens instantly, which is the
only press feedback that survives sunlight.

## 10. Accessibility

- Every interactive target is at least 48dp; every icon-only control has a
  `tooltip`, which is also its screen-reader label. The one exception is a
  paired stepper key inside a two-up tile, which is 44dp — the width it would
  cost would break the value's `w900` numeral.
- One coherent screen-reader sentence per scoreboard, not a pile of bare
  numerals.
- Never encode state in colour alone: a chip says `ON`, a locked row says why, a
  badge carries its numeral.
- `FittedBox(fit: BoxFit.scaleDown)` around any fixed-size text block so a 2×
  system text size shrinks instead of overflowing.
- Contrast floors, per face: body ink ≥ 4.5:1 on its fill; micro-labels and
  badge numerals ≥ 3:1; `accent` ≥ 4.5:1 on `surface` in both faces
  (`#0A57D0` is 6.4:1 on white, `#4C9AFF` is 7.4:1 on black).
- The night face is pure black, so an OLED phone does not glow in a dark room —
  but night is not a licence to drop contrast. The floors above hold in both
  faces, and `ink40` is the only role allowed below them, for marks that carry no
  meaning.

## 11. Do and Don't

### Do

- **Do** read every colour through `context.tokens` / `context.events` /
  `context.colors` and every gap through `context.spacing`.
- **Do** let the cool canvas and the white card do the separating in day, and the
  panel-on-black stack do it at night.
- **Do** step down the ink ladder — `onSurface` → `ink90` → `ink70` → `ink40` —
  when something needs to recede.
- **Do** reserve `w800` for headlines and micro-labels, `w700` for titles and
  `w600` for subtitles; the weights are real now, so use them.
- **Do** express selection as a solid `primaryFill` plate with `onPrimaryFill`
  text at w700+.
- **Do** express locked/disabled as `lockedFill` + `lockedInk` + a lock glyph and
  a written reason.
- **Do** use `statGoodInk` / `statWarnInk` for derived figures.
- **Do** raise a key or a solid button on a `RaisedPlate` edge, and leave outline
  buttons flat.
- **Do** keep names as rows and controls as 8px rectangles; circles only for
  badges, dots and avatars.
- **Do** align numeric columns across every table in a sheet.
- **Do** let control pairs sit 2-up and stack them under 360dp.
- **Do** confirm every destructive action, and name what is *not* deleted.
- **Do** keep celebrations inside Transform/Opacity/ShaderMask/text colour and
  honour reduced motion.
- **Do** check a new colour on both faces before adding it; a role that only
  works in day is half a role.

### Don't

- **Don't** write `Color(0x…)` in `lib/screens`, or add a role-less colour.
- **Don't** dim text with opacity — not 0.45, not 0.4, not 0.3. Step the ladder.
- **Don't** draw a structural border thinner than 1.5px or a row rule at partial
  alpha.
- **Don't** put bright green or bright amber as bare text on a surface.
- **Don't** introduce a pastel, a low-alpha tint state, or grey-on-grey body
  copy: that is the Sunlight Rule failing.
- **Don't** use crimson, magenta, green, amber, purple or cyan for anything that
  is not a cricket event.
- **Don't** use the accent for a page wash, a card fill, a header band or the
  primary plate. It marks selection and focus, nothing else.
- **Don't** add a second accent colour, or recolour the accent per screen.
- **Don't** put a drop shadow, a blur or a glow on anything. Depth is an edge.
- **Don't** use a pill, a 999 radius, or a stadium-shaped control.
- **Don't** ship `elevation: 2` "for semantics" — it draws a shadow and a tint.
- **Don't** set body copy in the statement slab, or use it for a numeral.
- **Don't** make every string `w800` uppercase; that is not hierarchy.
- **Don't** add a page transition, hero animation or layout-size change to
  anything that moves on a live score.
- **Don't** hide a destructive action behind a collapsed trigger, or let a swipe
  dismiss a sheet with unsaved edits.
- **Don't** use a hint as a label, or hide the only explanation of a format in a
  placeholder that disappears while typing.
- **Don't** add a style preset, celebration or score font without wiring it into
  `StylePreset.presets` / `MatchStore.celebIds` / `ScoreFonts.ids` and the
  settings sheet in the same change.
- **Don't** read `StylePreset` outside `scoreboard.dart`, the keypad and the two
  style swatches (`StylePreset.ids` / `StylePreset.of`).
- **Don't** add a network call, a live-room viewer, a runtime font fetch or a CDN
  asset.

## 12. Enforcement

`tool/check-master.sh` (runs inside `tool/release.sh`) is the gate, not a
suggestion. It fails on:

- `APP.md` missing, over 1000 words, or its `Version:` disagreeing with
  `pubspec.yaml`;
- a role named in this document that is missing from `app_tokens.dart` — the
  list includes `ink90`, `ink70`, `ink40`, `surfaceTint`, `accent`, `onAccent`,
  `accentWash`, `edgeShade` and `edgeMix`, so a renamed role breaks the release
  before it can break a screen;
- raw `Color(0x` in `lib/screens/home.dart` or `break_result.dart`;
- `lib/screens` raw-colour count above its baseline (10, currently 7);
- text dimming via `withValues(alpha: 0.4x)` / `0.45`;
- bare `#22C55E` / `#F59E0B` as a colour in `lib/screens`;
- stock Material chrome (`Card(`, `ListTile(`, `SwitchListTile(`, `ExpansionTile(`,
  `FilledButton(`, `ElevatedButton(`, `OutlinedButton(`, `TextButton(`,
  `ChoiceChip(`, `FilterChip(`, `SegmentedButton(`, `DropdownButton(`,
  `DropdownButtonFormField(`) in the screen layer — `scoreboard.dart` and
  `scoring.dart` are allowlisted because the hero tile and the keypad are the
  arcade surface, and `widgets.dart` is the kit itself;
- `StylePreset` read anywhere but `scoreboard.dart`, the keypad, and the
  `StylePreset.of` / `StylePreset.ids` swatches in `home.dart` and `sheets.dart`;
- a `design-system/` directory reappearing;
- a retired claim still standing in `APP.md`, `DESIGN.md`,
  `docs/ui-inventory.html`, `.impeccable/design.json` or `tool/release.sh` —
  an old third rule value, the segmented innings switcher, live rooms —
  because the inventory is read as the spec. `W+n` run-out badges are legal
  and are not matched.

`tool/check-ux.sh` enforces single-line labels (`overflow: ellipsis`) so no
button wraps. `tool/ui-inventory.sh` verifies that every `file:line` reference in
`docs/ui-inventory.html` still resolves; the inventory is the component ID index
(`sheet.settings`, `scoring.keypad.grid`, `widget.playerrow`) you paste back when
requesting a change.

`.impeccable/design.json` is this document's machine-readable sidecar and carries
the same role list. Change one, change both.
