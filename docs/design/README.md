# Sakina design language

Frames of each screen in all three themes, rendered by
`test/design_render_test.dart` without a desktop build:

    DESIGN_RENDER=1 flutter test test/design_render_test.dart

Files are `<screen>-<theme>.png` with theme `night`, `manuscript` or `layl`.
Frames named `phone-<screen>-<theme>.png` are the compact layout (under
600 px wide) at 390x844, as the web app shows it on a phone.
Data in the frames is fixture data. Tokens live in
`lib/core/theme/sakina_tokens.dart` (colours) and
`lib/core/theme/sakina_scale.dart` (spacing, type, motion; re-exported by
`sakina_tokens.dart`). Never hard-code a colour: read `context.sk`.

## Themes

| Theme | Mood | Ground | Accent | Decoration | Muted |
|---|---|---|---|---|---|
| night | dark teal, calm | midnight `#142D32` | malachite | brass | sage-grey |
| manuscript | light paper | sand `#E5DBC5` | deep malachite | brass (never as text) | slate |
| layl | night sky (pixel-night reference) | slate-navy `#131A25` | saffron `#EDA92C` | warm gold `#C9A84C` | sage `#A3AD95` |

Settings > Appearance chooses Follow system / Night / Manuscript / Layl.
Following the system uses night for dark and manuscript for light.

Layl takes its cues from two references the owner shared (kept out of git):
the saffron poster (near-black ground, one saturated accent used sparingly
but boldly, monumental calligraphy breaking the grid, tiny bold capitals for
metadata) and the pixel night sky (deep slate-navy, softly glowing Kufic,
sparse gold star specks, muted sage).

### Palette rules

- **One accent per theme.** `accentFill` is a fill behind `onAccent` text
  (primary buttons, the selected segment, play). `accentText` is the same
  hue as readable text or icon. In layl the accent is saffron: use it for
  one or two things per screen, not for decoration.
- **Brass is decoration.** `brass` draws rules, the current-item edge and the
  now-playing strip; `brassText` is the brass that can be read.
- `nowMark` marks what is playing or being recited.
- `alertText` is for errors and unavailable states only.
- `rule` is structural (cards, panel edges, inputs); `ruleSoft` is the quiet
  hairline between rows of a list and is the default `Divider` colour.
- `markWash` is the background of a marked row (the reciting ayah).
- **Contrast** (`test/sakina_contrast_test.dart`): every text token is at
  least 4.5:1 on `bg`, `surface`, `raised` and `markWash` in every theme;
  `focusRing` is at least 3:1 on the same grounds; `onAccent` is at least
  4.5:1 on `accentFill`. A new token or theme must pass the same test.
  The dimmed neighbouring ayahs on now playing are decorative (excluded from
  semantics) and are the one deliberate exception.

## Glow

`SakinaGlowText` / `sakinaGlow()` (`lib/shared/widgets/sakina_glow.dart`):
a halo made of two centred blurs (12 px and 30 px, no offset) in the
theme's `glow` colour. It is light, not a drop shadow.

- Only on focal Arabic: the ayah being recited (reader and now playing), the
  ayah reached from search (via `SakinaGlowScope`, while the jump marker is
  lit), and surah titles (reader header at strength 0.6, now-playing hero
  at 0.55).
- At most one strongly glowing element per view.
- Fades in and out over `SakinaShape.settle`. Shadows never change layout.

## Star specks

`StarSpecks` (`lib/shared/widgets/star_specks.dart`): a very sparse scatter
of 1-2 px specks and rare four-point twinkles in the theme's `speck` colour.
Positions come from a fixed seed (stable renders); one `CustomPainter`
inside a `RepaintBoundary`, repainted only when seed, colour or density
change.

- Only in the sidebar header, empty states (library, search hint and no
  results, a surah that failed to load) and now playing.
- Never behind reading text (ayah lists, adhkar, translations).
- Settings > Appearance > Star specks turns it off
  (`appearance.starSpecks`, provided to the tree by `SakinaTexture`).

## Type

- Families: Noto Serif (headings, names), Noto Sans (interface), Noto Naskh
  Arabic (interface Arabic). Quran and adhkar text: Amiri Quran, always
  `TextDirection.rtl`. All bundled, SIL OFL 1.1.
- Scale (`SakinaType`): 11 meta · 12 · 14 · 16 · 20 · 28 · 44. Steps of about
  1.25; avoid in-between sizes in new code.
- Headings at 28 and above are set tighter: line height 1.12, tracking
  -0.3, so a heading reads as one block. Interface body text uses line
  height 1.45 (was 1.5).
- **Metadata labels**: `SakinaLabel` / `context.metaLabel()`: 11 px bold
  capitals tracked 1.4, brass by default. Section heads, the reciter on now
  playing, ayah counters. Never for sentences. Screen readers get the words
  as written.

## Spacing, rules and shape

- 4 px base (`SakinaShape.space1..6` = 4, 8, 12, 16, 24, 32). Corners 2 px.
- Rules are 1 px; the 2 px brass edge marks the current place.

### Refinements in this round (and why)

- **Ayah rows**: the bookmark button is compact (32 px instead of a 48 px
  target row), the gap from the number badge to the Arabic is 8 px (was 12)
  and the separator is 16 px tall (was 20) in `ruleSoft`. The old rows had
  about 40 px of air above each ayah, which read as loose rather than calm.
- **Dividers**: list separators move from `rule` to the quieter `ruleSoft`.
  In manuscript the old rule (2.1:1 on sand) made each list look ruled like
  a ledger; structure (cards, inputs, panel edges) keeps `rule`.
- **Headings** tightened (above) for a crisper editorial block.
- **List tiles**: default vertical padding 2 px (was 4).
- **Section heads** in Settings and reading progress use `SakinaLabel`.

## Motion

One curve, `SakinaShape.ease` (`Cubic(0.2, 0, 0, 1)`); two durations:
`fade` 160 ms (hover, small state changes, closing) and `settle` 320 ms
(things arriving: the now-playing view, glow, the reciting ayah). Overlays
arrive with a fade plus a 1.5 % upward settle; nothing bounces.

## Now playing

Opened from the player bar's track info (click or Enter), it covers the
content area while the player bar stays usable. Esc, the close button or
navigating to another screen closes it. Composition, after the poster: a
narrow metadata column (capitals label, English name, meaning, reciter as a
label, a bottom label with surah number, revelation and ayah count), a
2 px brass strip, and the surah name as a monumental Amiri Quran hero that
starts left of the strip and crosses it. Below the hero: follow-along, the
recited ayah glowing with its neighbours dimmed, translation when shown.
Non-Quran tracks keep the composition: the title is the hero, the artist
the name, the track kind the label.

## Frames

- `quran-progress-*`, `quran-progress-empty-*`: reading progress pane.
- `quran-reciting-*`: the reader while a surah is recited (marked, glowing).
- `quran-not-downloaded-*`: prompt when the reciter's surah is missing.
- `search-*`: search panel states; `search-jump-*` shows the ayah reached.
- `now-playing-*`: now playing during a recitation with follow-along;
  `now-playing-nasheed-*`: the same view for a nasheed.
- `library-rail-*`: the sidebar collapsed to its 72 px icon rail (Ctrl+B),
  with the mini player above Settings; `settings-*` includes the Desktop
  section ("Keep running in tray").
`quran-reciting-*` shows the reader while a surah is recited with
follow-along (the recited ayah marked, the reciter picker and pause in the
header, the same recitation in the player bar); `quran-not-downloaded-*`
shows the inline prompt when the chosen reciter's surah is not downloaded.

`prayer-*` shows the next prayer with its countdown and each prayer's alert
bell (notify / chime / athan / off); `prayer-athan-*` is the same while the
athan plays, with "Stop athan". `settings-athan-*` is Settings → Athan &
Reminders (athan sound, reminder, resume after athan, quiet hours).
`home-*` is the landing screen: three "Continue" cards (listening, reading,
today's adhkar by time of day) and recently played; `home-empty-*` is a
fresh install. `playlists-*` / `playlists-empty-*` show the Playlists tab,
`queue-*` the queue panel (opened from the player bar), `library-menu-*` the
right-click track menu at the pointer, `library-favourites-*` the Favourites
filter, and `quran-bookmarks-*` the Bookmarks pane of the Quran screen.

`adhkar-*` shows Hisn al-Muslim's chapter panel (daily chapters first, then
all 132) with the open chapter's counters and the "وقف لله تعالى" credit;
`adhkar-counted-*` the same after 33 taps on a ×100 dhikr. `hadith-*` shows
a hadith opened from a category (Arabic, English, grade and takhrij,
explanation) with the HadeethEnc.com version line; `hadith-empty-*` the
screen before any collection is downloaded. `downloads-quran-com-*` shows
the Quran.com tab in a build made without Quran Foundation API access.
