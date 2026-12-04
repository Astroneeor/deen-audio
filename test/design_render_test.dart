// Renders the app shell and each screen in every Sakina theme (night,
// manuscript, layl), plus the now-playing view.
//
// With DESIGN_RENDER=1 (and run from the repo root) the frames are written to
// docs/design/*.png so the design can be looked at without a desktop build.
// Without it the same frames are still built and checked for layout errors.
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/core/network/quran_foundation/qf_config.dart';
import 'package:deen_audio/features/account/data/account_state.dart';
import 'package:deen_audio/features/quran/data/qf/qf_content_sync.dart';
import 'package:deen_audio/features/quran/providers/qf_providers.dart';
import 'package:deen_audio/features/quran/ui/ayah_reader_header.dart';
import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_render_harness.dart';
import 'support/fake_hadith.dart';
import 'support/phone_frames.dart';
import 'support/product_render.dart';

/// Quran.com content sync that is never asked to do anything.
class _NoSync implements QfContentSync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (writeFrames) await loadAppFonts();
  });

  for (final t in renderThemes.keys) {
    group('renders in $t', () {
      testWidgets(
        'library',
        (tester) async =>
            renderApp(tester, 'library', AppRoutes.library, theme: t),
      );
      testWidgets(
        'library empty',
        (tester) async => renderApp(
          tester,
          'library-empty',
          AppRoutes.library,
          theme: t,
          empty: true,
        ),
      );
      testWidgets(
        'library with the sidebar collapsed to its rail',
        (tester) async => renderApp(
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
        (tester) async => renderApp(tester, 'quran', AppRoutes.quran, theme: t),
      );
      for (final empty in [false, true])
        testWidgets(
          'quran progress${empty ? ' empty' : ''}',
          (tester) async => renderApp(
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
        (tester) async => renderApp(
          tester,
          'quran-reciting',
          AppRoutes.quran,
          theme: t,
          rec: RenderRec.reciting,
        ),
      );
      testWidgets('player extras and shortcuts', (tester) async {
        await renderApp(
          tester,
          'player-extras',
          AppRoutes.quran,
          theme: t,
          rec: RenderRec.reciting,
          extra: renderPlayerExtras,
        );
        // At 1200 px the running hifz loop collapses to an icon: the surah
        // name is shown in full, and with the real fonts (DESIGN_RENDER=1;
        // the default test font's glyphs are far wider) so is the reciting
        // label.
        for (final label in [
          'Al-Faatiha',
          if (writeFrames) 'Reciting ayah 3',
        ]) {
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
        await captureFrame(tester, 'shortcuts', t);
      });
      testWidgets(
        'quran not downloaded',
        (tester) async => renderApp(
          tester,
          'quran-not-downloaded',
          AppRoutes.quran,
          theme: t,
          rec: RenderRec.notDownloaded,
        ),
      );
      testWidgets(
        'adhkar',
        (tester) async =>
            renderApp(tester, 'adhkar', AppRoutes.adhkar, theme: t),
      );
      testWidgets(
        'adhkar counted',
        (tester) async => renderApp(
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
        (tester) async => renderApp(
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
        (tester) async => renderApp(
          tester,
          'hadith-empty',
          AppRoutes.hadith,
          theme: t,
          empty: true,
        ),
      );
      testWidgets(
        'downloads quran.com',
        (tester) async => renderApp(
          tester,
          'downloads-quran-com',
          AppRoutes.downloads,
          theme: t,
          // The shelf only exists in a build with Quran Foundation access.
          extra: [
            qfConfigProvider.overrideWithValue(
              QfConfig.from(proxyUrl: 'https://qf.example.org'),
            ),
            qfContentSyncProvider.overrideWithValue(_NoSync()),
          ],
          after: () async => tester.tap(find.text('Quran.com')),
        ),
      );
      testWidgets(
        'prayer',
        (tester) async =>
            renderApp(tester, 'prayer', AppRoutes.prayer, theme: t),
      );
      testWidgets(
        'prayer while the athan plays',
        (tester) async => renderApp(
          tester,
          'prayer-athan',
          AppRoutes.prayer,
          theme: t,
          athan: true,
        ),
      );
      testWidgets(
        'settings athan',
        (tester) async => renderApp(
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
            renderApp(tester, 'downloads', AppRoutes.downloads, theme: t),
      );
      testWidgets('menu and dialogs', (tester) async {
        await renderApp(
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
        await captureFrame(tester, 'downloads-confirm', t);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose surahs'));
        await tester.pumpAndSettle();
        await captureFrame(tester, 'downloads-surahs', t);
      });
      testWidgets('quran search', (tester) async {
        Future<void> settle() async {
          for (var i = 0; i < 4; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
        }

        await renderApp(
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
        await captureFrame(tester, 'search-results', t);
        await tester.enterText(find.byType(TextField), 'zzqq');
        await settle();
        await captureFrame(tester, 'search-none', t);
        await tester.enterText(find.byType(TextField), 'merciful');
        await settle();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await settle();
        await captureFrame(tester, 'search-jump', t);
        await tester.pump(const Duration(seconds: 4)); // highlight fades
      });
      for (final empty in [false, true])
        testWidgets(
          'home${empty ? ' empty' : ''}',
          (tester) async => renderApp(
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
          (tester) async => renderApp(
            tester,
            'playlists${empty ? '-empty' : ''}',
            AppRoutes.playlists,
            theme: t,
            empty: empty,
          ),
        );
      testWidgets(
        'library favourites',
        (tester) async => renderApp(
          tester,
          'library-favourites',
          AppRoutes.library,
          theme: t,
          after: () async => tester.tap(find.text('Favourites')),
        ),
      );
      testWidgets(
        'track menu',
        (tester) async => renderApp(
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
        (tester) async => renderApp(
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
        (tester) async => renderApp(
          tester,
          'quran-bookmarks',
          AppRoutes.quran,
          theme: t,
          after: () async => tester.tap(find.text('Bookmarks')),
        ),
      );
      testWidgets(
        'now playing while reciting',
        (tester) async => renderApp(
          tester,
          'now-playing',
          AppRoutes.quran,
          theme: t,
          rec: RenderRec.reciting,
          np: RenderNp.quran,
          after: () async => tester.tap(find.text('1. Al-Faatiha').last),
        ),
      );
      testWidgets(
        'now playing a nasheed',
        (tester) async => renderApp(
          tester,
          'now-playing-nasheed',
          AppRoutes.library,
          theme: t,
          np: RenderNp.nasheed,
          after: () async => tester.tap(find.text('Tala al-Badru Alayna').last),
        ),
      );
      testWidgets(
        'settings',
        (tester) async =>
            renderApp(tester, 'settings', AppRoutes.settings, theme: t),
      );
      // Settings → Account, scrolled into view: signed in, no server, and
      // the email-code sign-in dialog.
      Future<void> showAccount(WidgetTester tester) async {
        await tester.ensureVisible(find.text('ACCOUNT & SYNC'));
        await tester.pump(const Duration(milliseconds: 100));
      }

      testWidgets('settings account', (tester) async {
        await renderApp(
          tester,
          'settings-account',
          AppRoutes.settings,
          theme: t,
          after: () => showAccount(tester),
        );
      });
      testWidgets('settings account off', (tester) async {
        await renderApp(
          tester,
          'settings-account-off',
          AppRoutes.settings,
          theme: t,
          account: const AccountState(phase: AccountPhase.noServer),
          after: () => showAccount(tester),
        );
      });
      testWidgets('settings sign in', (tester) async {
        await renderApp(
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
      // The product round: a first launch, choosing a city, the sources.
      testWidgets(
        'home on a first launch',
        (tester) async => renderApp(
          tester,
          'home-first-run',
          AppRoutes.home,
          theme: t,
          empty: true,
          extra: [...renderNoCity, ...renderUpdate()],
        ),
      );
      testWidgets(
        'prayer, choosing a city',
        (tester) async => renderApp(
          tester,
          'prayer-city',
          AppRoutes.prayer,
          theme: t,
          extra: renderNoCity,
          after: () => searchCity(tester, 'port'),
        ),
      );
      testWidgets(
        'settings sources and licences',
        (tester) async => renderApp(
          tester,
          'settings-sources',
          AppRoutes.settings,
          theme: t,
          after: () => openSources(tester),
        ),
      );
      phoneFrames(t);
    });
  }
}
