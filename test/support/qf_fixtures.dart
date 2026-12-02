import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Recorded Quran Foundation API response shapes (field names and nesting as
/// the API returns them). The texts are placeholders: the developer terms
/// forbid putting Quran Foundation content in a public repository.
abstract final class QfFixtures {
  static Map<String, dynamic> token() => {
    'access_token': 'token-1',
    'token_type': 'bearer',
    'expires_in': 3600,
    'scope': 'content',
  };

  static Map<String, dynamic> translationsList() => {
    'translations': [
      {
        'id': 131,
        'name': 'Placeholder Translation',
        'author_name': 'Placeholder Author',
        'slug': 'placeholder-translation',
        'language_name': 'english',
        'translated_name': {'name': 'Placeholder', 'language_name': 'english'},
      },
    ],
  };

  static Map<String, dynamic> mutation(
    String type, {
    String group = 'translations',
    int resource = 131,
    int seq = 1,
    Object? key,
    Map<String, dynamic>? data,
    String? snapshot,
  }) => {
    'sequence': seq,
    'type': type,
    'resource_group': group,
    'resource_id': resource,
    'resource_content_id': resource,
    'record_type': key == null ? null : 'translation',
    'record_key': key,
    'data': data,
    'snapshot_url': snapshot,
    'unavailable_reason': null,
  };

  static Map<String, dynamic> page(
    List<Map<String, dynamic>> mutations, {
    String? next,
    String? token,
  }) => {
    'sync': {
      'mutations': mutations,
      'has_more': next != null,
      'next_page_url': next,
      'next_sync_token': token,
      'sync_until_sequence': 99,
    },
  };

  static Map<String, dynamic> translation(int id, String key, String text) => {
    'id': id,
    'resource_content_id': 131,
    'verse_key': key,
    'text': text,
    'foot_notes': <Object>[],
  };

  static Map<String, dynamic> tafsir(
    int id,
    String key,
    String from,
    String to,
    String text,
  ) => {
    'id': id,
    'resource_content_id': 169,
    'resource_id': 169,
    'verse_id': id,
    'verse_key': key,
    'group_verse_key_from': from,
    'group_verse_key_to': to,
    'group_verses_count': 2,
    'start_verse_id': 1,
    'end_verse_id': 2,
    'text': text,
  };

  static Map<String, dynamic> snapshot(
    String group,
    int id,
    List<Map<String, dynamic>> records,
  ) => {
    'resource_group': group,
    'resource_id': id,
    'resource_content_id': id,
    'schema_version': 1,
    'sync_sequence': 1,
    'records': records,
  };
}

/// A [MockClient] answering from [routes] (path+query → JSON body or
/// `(status, body)`), recording every request in [log].
MockClient qfMockClient(Map<String, Object> routes, List<http.Request> log) =>
    MockClient((req) async {
      log.add(req);
      final key = req.url.hasQuery
          ? '${req.url.path}?${req.url.query}'
          : req.url.path;
      final hit = routes[key];
      if (hit == null) return http.Response('{"message":"no route $key"}', 404);
      final (status, body) = hit is (int, Object) ? hit : (200, hit);
      return http.Response.bytes(utf8.encode(jsonEncode(body)), status);
    });
