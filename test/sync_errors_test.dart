import 'package:deen_audio/core/sync/supabase/supabase_errors.dart';
import 'package:deen_audio/core/sync/sync_remote.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  Object mapped(Object error) {
    try {
      throwSyncError(error, StackTrace.current, 'bookmarks');
    } catch (e) {
      return e;
    }
  }

  test('a row-level-security refusal is a SyncForbiddenException, not a '
      'generic error', () {
    final e = mapped(
      const PostgrestException(
        message:
            'new row violates row-level security policy '
            '(USING expression) for table "bookmarks"',
        code: '42501',
      ),
    );
    expect(e, isA<SyncForbiddenException>());
    expect('$e', contains('bookmarks'));
  });

  test('a 42501 about the JWT is still an auth error', () {
    final e = mapped(
      const PostgrestException(
        message: 'permission denied: JWT expired',
        code: '42501',
      ),
    );
    expect(e, isA<SyncAuthException>());
  });

  test('an HTTP 5xx from the gateway is a network error', () {
    final e = mapped(
      const PostgrestException(message: 'Bad Gateway', code: '502'),
    );
    expect(e, isA<SyncNetworkException>());
  });

  test('a natural-key clash is a conflict', () {
    final e = mapped(
      const PostgrestException(
        message: 'duplicate key value violates unique constraint',
        code: '23505',
      ),
    );
    expect(e, isA<SyncConflictException>());
  });
}
