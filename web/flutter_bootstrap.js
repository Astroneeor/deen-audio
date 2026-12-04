// Template for build/web/flutter_bootstrap.js: `flutter build web` fills in
// the two placeholders, then tool/build_web.sh pins the renderer folder and
// the main script to this build (the lines marked @@).
//
// No serviceWorkerSettings: Flutter's own worker is a stub that unregisters
// itself. Offline support is web/sw.js, registered by deen_web.js.
{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  config: {
    // The renderer is served from this site, never from a CDN.
    canvasKitBaseUrl: 'canvaskit/', // @@CANVASKIT@@
    // Flutter fetches a default font (Roboto) and, for characters no bundled
    // font has, extra Noto fonts from this base. Left alone that is
    // fonts.gstatic.com; here it is a folder of this site (web/fallback-fonts),
    // which holds the default font (Noto Sans cut down to Latin, written by
    // tool/subset_fonts.py) and nothing else, so no request ever leaves the
    // origin.
    fontFallbackBaseUrl: 'fallback-fonts/',
  },
});
