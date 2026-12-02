// Renders the app shell and each screen in every Sakina theme (night,
// manuscript, layl), plus the now-playing view.
//
// With DESIGN_RENDER=1 (and run from the repo root) the frames are written to
// docs/design/*.png so the design can be looked at without a desktop build.
// Without it the same frames are still built and checked for layout errors.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:adhan/adhan.dart' show Prayer;
import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:deen_audio/core/audio/sleep_timer.dart';
import 'package:deen_audio/core/models/ayah.dart';
import 'package:deen_audio/core/models/ayah_timings.dart';
import 'package:deen_audio/core/models/bookmark.dart';
import 'package:deen_audio/core/models/playlist.dart';
import 'package:deen_audio/core/models/surah.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/core/sync/sync_service.dart';
import 'package:deen_audio/core/theme/app_theme.dart';
import 'package:deen_audio/features/account/data/account_state.dart';
import 'package:deen_audio/features/account/providers/account_providers.dart';
import 'package:deen_audio/features/downloads/providers/download_actions.dart';
import 'package:deen_audio/features/downloads/providers/download_providers.dart';
import 'package:deen_audio/features/library/data/library_scanner.dart';
import 'package:deen_audio/features/library/providers/library_providers.dart';
import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/features/prayer/data/alert_sounds.dart';
import 'package:deen_audio/features/prayer/data/prayer_alert_settings.dart';
import 'package:deen_audio/features/prayer/providers/athan_providers.dart';
import 'package:deen_audio/features/prayer/providers/athan_settings_providers.dart';
import 'package:deen_audio/features/prayer/providers/prayer_providers.dart';
import 'package:deen_audio/features/quran/data/quran_repository.dart';
import 'package:deen_audio/features/playlists/providers/playlist_providers.dart';
import 'package:deen_audio/features/quran/providers/bookmark_providers.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/quran/providers/quran_search_providers.dart';
import 'package:deen_audio/features/quran/ui/ayah_reader_header.dart';
import 'package:deen_audio/features/reading/data/reading_session_tracker.dart';
import 'package:deen_audio/features/reading/providers/reading_providers.dart';
import 'package:deen_audio/features/recitation/data/recitation_finder.dart';
import 'package:deen_audio/features/recitation/providers/hifz_controller.dart';
import 'package:deen_audio/features/recitation/providers/recitation_providers.dart';
import 'package:deen_audio/features/recitation/providers/reciter_providers.dart';
import 'package:deen_audio/features/settings/providers/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/rendering.dart';
import 'package:deen_audio/features/downloads/data/download_models.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/content_render_fixture.dart';
import 'support/downloads_screen_harness.dart';
import 'support/empty_settings_repository.dart';
import 'support/fake_hadith.dart';
import 'support/fake_quran_search.dart';
import 'support/preview_account.dart';
import 'support/reading_fixture.dart';

final _write = Platform.environment['DESIGN_RENDER'] == '1';

class _Scanner implements LibraryScanner {
  @override
  Future<String?> getLastFolder() async => '/home/u/HalalAudio';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Device implements DeviceSettingsRepository {
  @override
  Future<String?> read(String key) async => null;
  @override
  Future<void> write(String key, String value) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Fajr with the athan, Maghrib with a chime, sunrise off (the default).
class _Alerts extends PrayerAlertSettingsNotifier {
  _Alerts() : super(EmptySettingsRepository()) {
    state = const PrayerAlertSettings()
        .withMode(Prayer.fajr, AlertMode.athan)
        .withMode(Prayer.maghrib, AlertMode.chime)
        .copyWith(reminderMinutes: 10);
  }
}

class _Svc implements AudioPlayerService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Sleep extends SleepTimerController {
  _Sleep() : super(_Svc()) {
    state = SleepTimerState(endsAt: DateTime.utc(2030));
  }
}

class _Hifz extends HifzController {
  _Hifz(super.ref) {
    state = const HifzLoop(from: 3, to: 3, times: 5, completed: 1);
  }
}

/// The player bar with speed, sleep timer and a hifz loop all active.
final _playerExtras = <Override>[
  speedProvider.overrideWith((ref) => Stream.value(1.25)),
  sleepTimerProvider.overrideWith((ref) => _Sleep()),
  sleepTimeLeftProvider.overrideWith(
    (ref) => Stream.value(const Duration(minutes: 23, seconds: 14)),
  ),
  hifzControllerProvider.overrideWith((ref) => _Hifz(ref)),
];

class _QuranRepo implements QuranRepository {
  @override
  Future<void> saveLastRead(int surahNumber, int ayahNumber) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Loc extends LocationNotifier {
  _Loc() : super(EmptySettingsRepository()) {
    state = const LocationSettings(
      latitude: 51.0447,
      longitude: -114.0719,
      calculationMethod: 'northAmerica',
    );
  }
}

class _NoActions implements DownloadActions {
  @override
  dynamic noSuchMethod(Invocation invocation) async {}
}

Track _track(
  int i,
  String title,
  String artist,
  TrackType type, {
  bool fav = false,
  int? playedHoursAgo,
}) => Track()
  ..id = i
  ..title = title
  ..artist = artist
  ..type = type
  ..duration = 215000 + i * 17000
  ..isFavorite = fav
  ..trackKey = 'lib:$i.mp3'
  ..lastPlayed = playedHoursAgo == null
      ? null
      : _clock.toUtc().subtract(Duration(hours: playedHoursAgo))
  ..filePath = '/m/$i.mp3';

final _tracks = [
  _track(
    1,
    '1. Al-Faatiha',
    'Mishary Alafasy',
    TrackType.quran,
    fav: true,
    playedHoursAgo: 26,
  ),
  _track(
    2,
    '36. Yaseen',
    'Mishary Alafasy',
    TrackType.quran,
    playedHoursAgo: 2,
  ),
  _track(3, 'Morning adhkar', 'Library', TrackType.adhkar, playedHoursAgo: 9),
  _track(4, 'Tala al-Badru Alayna', 'Maher Zain', TrackType.nasheed, fav: true),
  _track(5, 'Rain on leaves', 'Ambience', TrackType.whiteNoise),
];

Surah _surah(int n, String ar, String en, String tr) => Surah()
  ..number = n
  ..name = ar
  ..englishName = en
  ..englishNameTranslation = tr
  ..numberOfAyahs = 7
  ..revelationType = 'Meccan';

const _fatiha = [
  'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
  'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ',
  'ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
  'مَـٰلِكِ يَوْمِ ٱلدِّينِ',
  'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
];
const _fatihaEn = [
  'In the name of Allah, the Entirely Merciful, the Especially Merciful.',
  '[All] praise is [due] to Allah, Lord of the worlds -',
  'The Entirely Merciful, the Especially Merciful,',
  'Sovereign of the Day of Recompense.',
  'It is You we worship and You we ask for help.',
];

List<Ayah> _ayahs() => [
  for (var i = 0; i < 5; i++)
    Ayah()
      ..surahNumber = 1
      ..ayahNumber = i + 1
      ..arabicText = _fatiha[i]
      ..translation = _fatihaEn[i],
];

final _clock = DateTime(2026, 11, 13, 16, 17);

Playlist _playlist(String id, String name, List<int> tracks) => Playlist()
  ..id = id
  ..name = name
  ..items = [
    for (final t in tracks) PlaylistItem(id: '$id-$t', trackKey: 'lib:$t.mp3'),
  ];

final _playlists = [
  _playlist('p1', 'Before Fajr', [1, 2, 3]),
  _playlist('p2', 'Long drive', [2, 4, 5]),
];

Bookmark _bookmark(int s, int a) => Bookmark()
  ..surahNumber = s
  ..ayahNumber = a
  ..savedAt = _clock.toUtc();

/// The reader's recitation state in a frame.
enum _Rec { ready, reciting, notDownloaded }

const _afasy = 'Mishari Rashid al-Afasy';

final _fatihaTrack = Track()
  ..id = 9
  ..title = '1. Al-Faatiha'
  ..artist = _afasy
  ..type = TrackType.quran
  ..surahNumber = '1'
  ..source = TrackSourceKind.downloaded
  ..trackKey = 'dl:qa-alafasy-001'
  ..filePath = '/store/audio/qa-alafasy/001.mp3';

List<Override> _recitation(_Rec rec) => [
  reciterChoicesProvider.overrideWithValue([
    'AbdulBaset AbdulSamad',
    _afasy,
    'Mahmoud Khaleel Al-Husary',
  ]),
  reciterAvailabilityProvider.overrideWithValue({
    _afasy: {1, 36},
  }),
  surahRecitationProvider.overrideWithValue(
    AsyncData(
      rec == _Rec.notDownloaded
          ? const SurahRecitation(
              reciter: 'AbdulBaset AbdulSamad',
              surahNumber: 1,
            )
          : SurahRecitation(
              reciter: _afasy,
              surahNumber: 1,
              queue: [_fatihaTrack],
              timingsPath: 'audio/qa-alafasy/001.mp3.timings.json',
              catalogFileId: 'qa-alafasy-001',
              offersTimings: true,
            ),
    ),
  ),
  surahTimingsProvider.overrideWith(
    (ref) => AyahTimings(
      surahNumber: 1,
      spans: [for (var a = 1; a <= 5; a++) AyahSpan(a, a * 5000, a * 5000)],
    ),
  ),
  recitationPlaybackProvider.overrideWithValue((
    loaded: rec == _Rec.reciting,
    playing: rec == _Rec.reciting,
  )),
  recitingAyahProvider.overrideWithValue(rec == _Rec.reciting ? 3 : null),
];

/// What the now-playing frames play: nothing special, the recited
/// Al-Faatiha, or a nasheed.
enum _Np { none, quran, nasheed }

MediaItem _media(_Rec rec, _Np np) => switch (np) {
  _Np.nasheed => MediaItem(
    id: '4',
    title: 'Tala al-Badru Alayna',
    artist: 'Maher Zain',
  ),
  _ when rec == _Rec.reciting || np == _Np.quran => MediaItem(
    id: '9',
    title: '1. Al-Faatiha',
    artist: _afasy,
  ),
  _ => MediaItem(id: '2', title: '36. Yaseen', artist: 'Mishary Alafasy'),
};
final _signedIn = AccountState(
  phase: AccountPhase.signedIn,
  serverUrl: 'https://sync.example.org',
  email: 'amina@example.org',
  syncStatus: SyncStatus.idle,
  lastSyncedAt: _clock.subtract(const Duration(minutes: 4)),
);

List<Override> _overrides({
  bool empty = false,
  _Rec rec = _Rec.ready,
  _Np np = _Np.none,
  bool athan = false,
  bool queued = false,
  ({int surah, int ayah}) lastRead = (surah: 1, ayah: 1),
  AccountState? account,
}) => [
  athanPlayingProvider.overrideWith((ref) => Stream.value(athan)),
  athanSourceProvider.overrideWith((ref) async => AthanSource.downloaded),
  deviceSettingsRepositoryProvider.overrideWithValue(_Device()),
  prayerAlertSettingsProvider.overrideWith((ref) => _Alerts()),
  ..._recitation(rec),
  accountControllerProvider.overrideWith(
    (ref) => PreviewAccountController(account ?? _signedIn),
  ),
  accountClockProvider.overrideWithValue(() => _clock),
  readingTrackerProvider.overrideWithValue(
    ReadingSessionTracker(
      sink: NoReadingSink(),
      now: () => _clock,
      newId: () => 'render',
      startTicker: false,
    ),
  ),
  readingStatsProvider.overrideWithValue(
    AsyncData(empty ? emptyReadingStats() : readingStatsFixture()),
  ),
  audioPlayerServiceProvider.overrideWithValue(_Svc()),
  libraryScannerProvider.overrideWithValue(_Scanner()),
  tracksStreamProvider.overrideWith(
    (ref) => Stream.value(empty ? <Track>[] : _tracks),
  ),
  playbackStateProvider.overrideWith(
    (ref) => Stream.value(
      PlaybackState(playing: true, processingState: AudioProcessingState.ready),
    ),
  ),
  currentTrackProvider.overrideWith((ref) => Stream.value(_media(rec, np))),
  positionProvider.overrideWith(
    (ref) => Stream.value(const Duration(seconds: 94)),
  ),
  durationProvider.overrideWith(
    (ref) => Stream.value(const Duration(minutes: 5, seconds: 49)),
  ),
  volumeProvider.overrideWith((ref) => Stream.value(0.7)),
  queueStateProvider.overrideWith(
    (ref) => Stream.value(
      queued
          ? QueueState(queue: _tracks, currentIndex: 1, shuffleEnabled: true)
          : QueueState(
              shuffleEnabled: true,
              queue: switch (np) {
                _Np.none => const [],
                _Np.quran => [_fatihaTrack],
                _Np.nasheed => [_tracks[3]],
              },
            ),
    ),
  ),
  lastReadProvider.overrideWith((ref) async => lastRead),
  bookmarksStreamProvider.overrideWith(
    (ref) =>
        Stream.value(empty ? <Bookmark>[] : [_bookmark(1, 2), _bookmark(1, 5)]),
  ),
  bookmarkEntriesProvider.overrideWith(
    (ref) => empty
        ? <BookmarkEntry>[]
        : [
            for (final n in [2, 5])
              (
                bookmark: _bookmark(1, n),
                ayah: _ayahs()[n - 1],
                surah: _surah(1, 'ٱلْفَاتِحَة', 'Al-Faatiha', 'The Opening'),
              ),
          ],
  ),
  playlistsProvider.overrideWith(
    (ref) => Stream.value(empty ? <Playlist>[] : _playlists),
  ),
  settingsRepositoryProvider.overrideWithValue(EmptySettingsRepository()),
  quranRepositoryProvider.overrideWithValue(_QuranRepo()),
  surahsProvider.overrideWith(
    (ref) => [
      _surah(1, 'ٱلْفَاتِحَة', 'Al-Faatiha', 'The Opening'),
      _surah(2, 'ٱلْبَقَرَة', 'Al-Baqarah', 'The Cow'),
      _surah(3, 'آل عمران', 'Aal-i-Imraan', 'The Family of Imraan'),
      _surah(36, 'يس', 'Ya-Seen', 'Ya Seen'),
    ],
  ),
  currentAyahsProvider.overrideWith((ref) => _ayahs()),
  bookmarkedAyahsProvider.overrideWith((ref) => <int>{2}),
  quranInitProvider.overrideWith((ref) async {}),
  quranSearchRepositoryProvider.overrideWithValue(FakeQuranSearchRepository()),
  ...contentRenderOverrides(empty: empty),
  clockProvider.overrideWithValue(() => _clock),
  locationSettingsProvider.overrideWith((ref) => _Loc()),
  catalogProvider.overrideWith((ref) async => fixtureCatalog),
  downloadItemsProvider.overrideWith(
    (ref) => Stream.value([
      downloadItem('test-reciter-001', DownloadStatus.done),
      downloadItem(
        'test-reciter-112',
        DownloadStatus.running,
        bytesDone: 4,
        bytesTotal: 10,
      ),
      downloadItem(
        'test-reciter-113',
        DownloadStatus.failed,
        error: 'Connection reset',
      ),
    ]),
  ),
  downloadsUsedBytesProvider.overrideWith((ref) async => 48 * 1024 * 1024),
  downloadActionsProvider.overrideWithValue(_NoActions()),
];

final _shot = GlobalKey();

final _themes = {
  'night': AppTheme.night,
  'manuscript': AppTheme.manuscript,
  'layl': AppTheme.layl,
};

Future<void> _render(
  WidgetTester tester,
  String name,
  String route, {
  required String theme,
  bool empty = false,
  _Rec rec = _Rec.ready,
  _Np np = _Np.none,
  bool athan = false,
  bool queued = false,
  ({int surah, int ayah}) lastRead = (surah: 1, ayah: 1),
  List<Override> extra = const [],
  AccountState? account,
  Future<void> Function()? after,
}) async {
  tester.view.physicalSize = const Size(1200, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final r = createAppRouter(initialLocation: route);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _shot,
      child: ProviderScope(
        overrides: [
          ..._overrides(
            empty: empty,
            rec: rec,
            np: np,
            athan: athan,
            queued: queued,
            lastRead: lastRead,
            account: account,
          ),
          ...extra,
        ],
        child: MaterialApp.router(
          routerConfig: r,
          theme: _themes[theme],
          debugShowCheckedModeBanner: false,
        ),
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  if (after != null) {
    await after();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  expect(tester.takeException(), isNull, reason: name);
  await _capture(tester, name, theme);
}

Future<void> _capture(WidgetTester tester, String name, String theme) async {
  expect(tester.takeException(), isNull, reason: name);
  if (!_write) return;
  await tester.runAsync(() async {
    final b =
        _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 1);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File(
      'docs/design/$name-$theme.png',
    ).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _loadFonts() async {
  // flutter test only loads fonts it is told about; the app's bundled
  // families are declared in pubspec.yaml but must be loaded explicitly.
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(rootBundle.load(f));
    }
    await l.load();
  }

  await load('Noto Serif', [
    'assets/fonts/noto/NotoSerif-Regular.ttf',
    'assets/fonts/noto/NotoSerif-Bold.ttf',
  ]);
  await load('Noto Sans', [
    'assets/fonts/noto/NotoSans-Regular.ttf',
    'assets/fonts/noto/NotoSans-Bold.ttf',
  ]);
  await load('Noto Naskh Arabic', [
    'assets/fonts/noto/NotoNaskhArabic-Regular.ttf',
  ]);
  await load('Amiri Quran', ['assets/fonts/AmiriQuran-Regular.ttf']);
  await load('MaterialIcons', ['fonts/MaterialIcons-Regular.otf']);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (_write) await _loadFonts();
  });

  for (final t in _themes.keys) {
    group('renders in $t', () {
      testWidgets(
        'library',
        (tester) async =>
            _render(tester, 'library', AppRoutes.library, theme: t),
      );
      testWidgets(
        'library empty',
        (tester) async => _render(
          tester,
          'library-empty',
          AppRoutes.library,
          theme: t,
          empty: true,
        ),
      );
      testWidgets(
        'library with the sidebar collapsed to its rail',
        (tester) async => _render(
          tester,
          'library-rail',
          AppRoutes.library,
          theme: t,
          after: () async {
            await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
            await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
            await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
          },
        ),
      );
      testWidgets(
        'quran',
        (tester) async => _render(tester, 'quran', AppRoutes.quran, theme: t),
      );
      for (final empty in [false, true])
        testWidgets(
          'quran progress${empty ? ' empty' : ''}',
          (tester) async => _render(
            tester,
            'quran-progress${empty ? '-empty' : ''}',
            AppRoutes.quran,
            theme: t,
            empty: empty,
            after: () async => tester.tap(find.text('Your reading')),
          ),
        );
      testWidgets(
        'quran while reciting',
        (tester) async => _render(
          tester,
          'quran-reciting',
          AppRoutes.quran,
          theme: t,
          rec: _Rec.reciting,
        ),
      );
      testWidgets('player extras and shortcuts', (tester) async {
        await _render(
          tester,
          'player-extras',
          AppRoutes.quran,
          theme: t,
          rec: _Rec.reciting,
          extra: _playerExtras,
        );
        // At 1200 px the running hifz loop collapses to an icon: the surah
        // name is shown in full, and with the real fonts (DESIGN_RENDER=1;
        // the default test font's glyphs are far wider) so is the reciting
        // label.
        for (final label in ['Al-Faatiha', if (_write) 'Reciting ayah 3']) {
          final text = find.descendant(
            of: find.byType(AyahReaderHeader),
            matching: find.text(label),
          );
          expect(
            tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
            isFalse,
            reason: label,
          );
        }
        expect(
          find.byTooltip('Repeating Ayah 3 · 2/5. Click to stop'),
          findsOneWidget,
        );
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.slash);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pumpAndSettle();
        expect(find.text('Keyboard shortcuts'), findsOneWidget);
        await _capture(tester, 'shortcuts', t);
      });
      testWidgets(
        'quran not downloaded',
        (tester) async => _render(
          tester,
          'quran-not-downloaded',
          AppRoutes.quran,
          theme: t,
          rec: _Rec.notDownloaded,
        ),
      );
      testWidgets(
        'adhkar',
        (tester) async => _render(tester, 'adhkar', AppRoutes.adhkar, theme: t),
      );
      testWidgets(
        'adhkar counted',
        (tester) async => _render(
          tester,
          'adhkar-counted',
          AppRoutes.adhkar,
          theme: t,
          after: () async {
            for (var i = 0; i < 33; i++) {
              await tester.tap(find.text('(سُبْحَانَ اللَّهِ وَبِحَمْدِهِ)'));
            }
          },
        ),
      );
      testWidgets(
        'hadith',
        (tester) async => _render(
          tester,
          'hadith',
          AppRoutes.hadith,
          theme: t,
          after: () async {
            Future<void> tap(String text) async {
              await tester.tap(find.text(text).first);
              for (var i = 0; i < 4; i++) {
                await tester.pump(const Duration(milliseconds: 100));
              }
            }

            await tap(fixtureCollection.title);
            await tap('Virtues and Manners');
            await tap(fixtureHadith.title!);
          },
        ),
      );
      testWidgets(
        'hadith empty',
        (tester) async => _render(
          tester,
          'hadith-empty',
          AppRoutes.hadith,
          theme: t,
          empty: true,
        ),
      );
      testWidgets(
        'downloads quran.com',
        (tester) async => _render(
          tester,
          'downloads-quran-com',
          AppRoutes.downloads,
          theme: t,
          after: () async => tester.tap(find.text('Quran.com')),
        ),
      );
      testWidgets(
        'prayer',
        (tester) async => _render(tester, 'prayer', AppRoutes.prayer, theme: t),
      );
      testWidgets(
        'prayer while the athan plays',
        (tester) async => _render(
          tester,
          'prayer-athan',
          AppRoutes.prayer,
          theme: t,
          athan: true,
        ),
      );
      testWidgets(
        'settings athan',
        (tester) async => _render(
          tester,
          'settings-athan',
          AppRoutes.settings,
          theme: t,
          after: () async {
            await Scrollable.ensureVisible(
              tester.element(find.text('ATHAN & REMINDERS')),
            );
          },
        ),
      );
      testWidgets(
        'downloads',
        (tester) async =>
            _render(tester, 'downloads', AppRoutes.downloads, theme: t),
      );
      testWidgets('menu and dialogs', (tester) async {
        await _render(
          tester,
          'downloads-menu',
          AppRoutes.downloads,
          theme: t,
          after: () async {
            await tester.tap(find.byIcon(Icons.more_horiz));
          },
        );
        await tester.tap(find.text('Delete downloads'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Delete downloads?'), findsOneWidget);
        await _capture(tester, 'downloads-confirm', t);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose surahs'));
        await tester.pumpAndSettle();
        await _capture(tester, 'downloads-surahs', t);
      });
      testWidgets('quran search', (tester) async {
        Future<void> settle() async {
          for (var i = 0; i < 4; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
        }

        await _render(
          tester,
          'search-empty',
          AppRoutes.quran,
          theme: t,
          after: () async {
            await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
            await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
            await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
          },
        );
        await tester.enterText(find.byType(TextField), 'merc');
        await settle();
        await _capture(tester, 'search-results', t);
        await tester.enterText(find.byType(TextField), 'zzqq');
        await settle();
        await _capture(tester, 'search-none', t);
        await tester.enterText(find.byType(TextField), 'merciful');
        await settle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await settle();
        await _capture(tester, 'search-jump', t);
        await tester.pump(const Duration(seconds: 4)); // highlight fades
      });
      for (final empty in [false, true])
        testWidgets(
          'home${empty ? ' empty' : ''}',
          (tester) async => _render(
            tester,
            'home${empty ? '-empty' : ''}',
            AppRoutes.home,
            theme: t,
            empty: empty,
            lastRead: (surah: 36, ayah: 5),
          ),
        );
      for (final empty in [false, true])
        testWidgets(
          'playlists${empty ? ' empty' : ''}',
          (tester) async => _render(
            tester,
            'playlists${empty ? '-empty' : ''}',
            AppRoutes.playlists,
            theme: t,
            empty: empty,
          ),
        );
      testWidgets(
        'library favourites',
        (tester) async => _render(
          tester,
          'library-favourites',
          AppRoutes.library,
          theme: t,
          after: () async => tester.tap(find.text('Favourites')),
        ),
      );
      testWidgets(
        'track menu',
        (tester) async => _render(
          tester,
          'library-menu',
          AppRoutes.library,
          theme: t,
          after: () async => tester.tapAt(
            tester.getCenter(find.text('Morning adhkar')),
            buttons: kSecondaryButton,
          ),
        ),
      );
      testWidgets(
        'queue panel',
        (tester) async => _render(
          tester,
          'queue',
          AppRoutes.library,
          theme: t,
          queued: true,
          after: () async => tester.tap(find.byTooltip('Queue')),
        ),
      );
      testWidgets(
        'quran bookmarks',
        (tester) async => _render(
          tester,
          'quran-bookmarks',
          AppRoutes.quran,
          theme: t,
          after: () async => tester.tap(find.text('Bookmarks')),
        ),
      );
      testWidgets(
        'now playing while reciting',
        (tester) async => _render(
          tester,
          'now-playing',
          AppRoutes.quran,
          theme: t,
          rec: _Rec.reciting,
          np: _Np.quran,
          after: () async => tester.tap(find.text('1. Al-Faatiha').last),
        ),
      );
      testWidgets(
        'now playing a nasheed',
        (tester) async => _render(
          tester,
          'now-playing-nasheed',
          AppRoutes.library,
          theme: t,
          np: _Np.nasheed,
          after: () async => tester.tap(find.text('Tala al-Badru Alayna').last),
        ),
      );
      testWidgets(
        'settings',
        (tester) async =>
            _render(tester, 'settings', AppRoutes.settings, theme: t),
      );
      // Settings → Account, scrolled into view: signed in, no server, and
      // the email-code sign-in dialog.
      Future<void> showAccount(WidgetTester tester) async {
        await tester.ensureVisible(find.text('ACCOUNT & SYNC'));
        await tester.pump(const Duration(milliseconds: 100));
      }

      testWidgets('settings account', (tester) async {
        await _render(
          tester,
          'settings-account',
          AppRoutes.settings,
          theme: t,
          after: () => showAccount(tester),
        );
      });
      testWidgets('settings account off', (tester) async {
        await _render(
          tester,
          'settings-account-off',
          AppRoutes.settings,
          theme: t,
          account: const AccountState(phase: AccountPhase.noServer),
          after: () => showAccount(tester),
        );
      });
      testWidgets('settings sign in', (tester) async {
        await _render(
          tester,
          'settings-signin',
          AppRoutes.settings,
          theme: t,
          account: const AccountState(
            phase: AccountPhase.signedOut,
            serverUrl: 'https://sync.example.org',
          ),
          after: () async {
            await showAccount(tester);
            await tester.tap(find.text('Sign in'));
          },
        );
      });
    });
  }
}
