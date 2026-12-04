import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../account_gateway.dart';
import '../sync_remote.dart';

/// True for failures that mean "could not reach the server".
bool isNetworkError(Object e) =>
    e is SyncNetworkException ||
    e is SocketException ||
    e is TimeoutException ||
    e is HttpException ||
    e is http.ClientException ||
    e is AuthRetryableFetchException ||
    (e is PostgrestException && _isServerSide(e.code));

/// True for an HTTP 5xx status. Postgres error codes (SQLSTATE, five
/// characters such as 23505 or 42501) are also numeric but are answers from
/// a server that was reached, not network failures.
bool _isServerSide(String? code) {
  final status = code?.length == 3 ? int.tryParse(code!) : null;
  return status != null && status >= 500;
}

bool _isAuthError(PostgrestException e) =>
    e.code == '401' ||
    e.code == 'PGRST301' || // JWT expired / invalid
    e.code == 'PGRST302' ||
    e.code == '42501' && e.message.contains('JWT');

/// Maps a Supabase/HTTP failure during sync to the sync exceptions.
Never throwSyncError(Object e, StackTrace st, String table) {
  if (isNetworkError(e)) {
    Error.throwWithStackTrace(SyncNetworkException('$e'), st);
  }
  if (e is PostgrestException) {
    if (e.code == '23505') {
      Error.throwWithStackTrace(SyncConflictException(table), st);
    }
    if (_isAuthError(e)) {
      Error.throwWithStackTrace(SyncAuthException(e.message), st);
    }
    if (e.code == '42501') {
      // Row-level security: the row's id is another account's row.
      Error.throwWithStackTrace(SyncForbiddenException(table), st);
    }
  }
  if (e is AuthException) {
    Error.throwWithStackTrace(SyncAuthException(e.message), st);
  }
  Error.throwWithStackTrace(e, st);
}

/// Maps a sign-in / account failure to a message for the Account tile.
AccountException accountError(Object e) {
  if (isNetworkError(e)) {
    return const AccountException(
        'Could not reach your sync server. Check the address and your '
        'connection.');
  }
  if (e is AuthException) {
    final msg = e.message.toLowerCase();
    if (msg.contains('expired') || msg.contains('invalid')) {
      return const AccountException(
          'That code is wrong or has expired. Ask for a new one.');
    }
    if (e.statusCode == '429' || msg.contains('rate limit')) {
      return const AccountException(
          'Too many attempts. Wait a while and try again; if it keeps '
          'happening, try again in an hour.');
    }
    if (msg.contains('signups not allowed') || msg.contains('owner has added')) {
      return const AccountException(
          'This server only accepts accounts its owner has added. Ask them '
          'to add your email address.');
    }
    return AccountException(e.message);
  }
  if (e is PostgrestException) {
    if (e.code == '42P01' || e.code == 'PGRST205') {
      return const AccountException(
          'This server does not have the Deen Audio tables yet. Apply the '
          'migrations in supabase/migrations.');
    }
    return AccountException(e.message);
  }
  if (e is FormatException || e is ArgumentError) {
    return const AccountException('That server address is not valid.');
  }
  return AccountException('$e');
}
