# Sakina theme renders

Frames of each screen in both themes (night = dark, manuscript = light),
rendered by `test/design_render_test.dart` without a desktop build:

    DESIGN_RENDER=1 flutter test test/design_render_test.dart

Data in the frames is fixture data. Fonts: Noto Serif (headings), Noto Sans
(interface), Noto Naskh Arabic (interface Arabic), all SIL OFL 1.1, bundled in
`assets/fonts/noto/` with `OFL.txt`. Quran and adhkar text stay in Amiri Quran.
Tokens: `lib/core/theme/sakina_tokens.dart`.
