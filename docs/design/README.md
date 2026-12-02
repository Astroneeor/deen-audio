# Sakina theme renders

Frames of each screen in both themes (night = dark, manuscript = light),
rendered by `test/design_render_test.dart` without a desktop build:

    DESIGN_RENDER=1 flutter test test/design_render_test.dart

Data in the frames is fixture data. Fonts: Noto Serif (headings), Noto Sans
(interface), Noto Naskh Arabic (interface Arabic), all SIL OFL 1.1, bundled in
`assets/fonts/noto/` with `OFL.txt`. Quran and adhkar text stay in Amiri Quran.
Tokens: `lib/core/theme/sakina_tokens.dart`.

`quran-progress-*` and `quran-progress-empty-*` show the reading progress
pane ("Your reading", opened from the top of the Quran screen's surah panel)
with fixture statistics and before any reading has been recorded.

`quran-reciting-*` shows the reader while a surah is recited with
follow-along (the recited ayah marked, the reciter picker and pause in the
header, the same recitation in the player bar); `quran-not-downloaded-*`
shows the inline prompt when the chosen reciter's surah is not downloaded.

`adhkar-*` shows Hisn al-Muslim's chapter panel (daily chapters first, then
all 132) with the open chapter's counters and the "وقف لله تعالى" credit;
`adhkar-counted-*` the same after 33 taps on a ×100 dhikr. `hadith-*` shows
a hadith opened from a category (Arabic, English, grade and takhrij,
explanation) with the HadeethEnc.com version line; `hadith-empty-*` the
screen before any collection is downloaded. `downloads-quran-com-*` shows
the Quran.com tab in a build made without Quran Foundation API access.
