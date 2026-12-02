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

`home-*` is the landing screen: three "Continue" cards (listening, reading,
today's adhkar by time of day) and recently played; `home-empty-*` is a
fresh install. `playlists-*` / `playlists-empty-*` show the Playlists tab,
`queue-*` the queue panel (opened from the player bar), `library-menu-*` the
right-click track menu at the pointer, `library-favourites-*` the Favourites
filter, and `quran-bookmarks-*` the Bookmarks pane of the Quran screen.
