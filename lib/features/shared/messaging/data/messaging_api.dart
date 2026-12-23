import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';

typedef MessagingRequest =
    Future<http.Response> Function({
      required String method,
      required Uri uri,
      Object? body,
    });

class MessagingApi {
  MessagingApi({this.request});

  final MessagingRequest? request;

  Future<Map<String, dynamic>> getConversations({
    int page = 1,
    int perPage = 20,
    String? search,
    bool unreadOnly = false,
    bool archived = false,
  }) {
    return _send(
      'GET',
      _uri('/conversations', {
        'page': '$page',
        'per_page': '$perPage',
        ...?_optionalParameter('search', search),
        if (unreadOnly) 'unread_only': '1',
        if (archived) 'archived': '1',
      }),
    );
  }

  Future<Map<String, dynamic>> startConversation({
    int? listingId,
    int? visitId,
  }) {
    return _send('POST', _uri('/conversations'), {
      ...?_optionalIdParameter('listing_id', listingId),
      ...?_optionalIdParameter('visit_id', visitId),
    });
  }

  Future<Map<String, dynamic>> getConversation(String uuid) =>
      _send('GET', _uri('/conversations/${Uri.encodeComponent(uuid)}'));

  Future<Map<String, dynamic>> getMessages(
    String uuid, {
    int perPage = 30,
    int? beforeId,
    String? search,
  }) {
    final path =
        '/conversations/${Uri.encodeComponent(uuid)}/messages'
        '${search?.trim().isNotEmpty == true ? '/search' : ''}';
    return _send(
      'GET',
      _uri(path, {
        'per_page': '$perPage',
        ...?_optionalParameter('before_id', beforeId),
        ...?_optionalParameter('search', search),
      }),
    );
  }

  Future<Map<String, dynamic>> sendMessage(
    String uuid, {
    required String body,
    required String idempotencyKey,
    int? listingId,
    int? visitId,
  }) {
    return _send(
      'POST',
      _uri('/conversations/${Uri.encodeComponent(uuid)}/messages'),
      {
        'body': body,
        'idempotency_key': idempotencyKey,
        ...?_optionalIdParameter('listing_id', listingId),
        ...?_optionalIdParameter('visit_id', visitId),
      },
    );
  }

  Future<Map<String, dynamic>> markRead(String uuid) =>
      _send('POST', _uri('/conversations/${Uri.encodeComponent(uuid)}/read'));

  Future<Map<String, dynamic>> setArchived(
    String uuid, {
    required bool archived,
  }) => _send(
    'PATCH',
    _uri(
      '/conversations/${Uri.encodeComponent(uuid)}/${archived ? 'archive' : 'unarchive'}',
    ),
  );

  Future<Map<String, dynamic>> setMuted(String uuid, {required bool muted}) =>
      _send('PATCH', _uri('/conversations/${Uri.encodeComponent(uuid)}/mute'), {
        'is_muted': muted,
      });

  Future<Map<String, dynamic>> sendContactEmail(
    String uuid, {
    required String subject,
    required String body,
  }) => _send(
    'POST',
    _uri('/conversations/${Uri.encodeComponent(uuid)}/email'),
    {'subject': subject, 'body': body},
  );

  Uri _uri(String path, [Map<String, String> query = const {}]) {
    final base = Uri.parse(ApiConstants.baseUrl);
    var apiPath = base.path.replaceFirst(RegExp(r'/$'), '');
    if (!apiPath.endsWith('/v1')) apiPath = '$apiPath/v1';
    apiPath = '$apiPath$path';
    return base.replace(
      path: apiPath,
      queryParameters: query.isEmpty ? null : query,
    );
  }

  Future<Map<String, dynamic>> _send(
    String method,
    Uri uri, [
    Map<String, dynamic>? body,
  ]) async {
    final sendRequest = request;
    final response = sendRequest == null
        ? await ApiClient().sendAuthenticatedHttp(
            method: method,
            uri: uri,
            body: body,
          )
        : await sendRequest(method: method, uri: uri, body: body);
    final decoded = _decodeResponse(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message =
          decoded['message'] as String? ??
          'Une erreur est survenue pendant la communication.';
      throw MessagingApiException(
        message,
        statusCode: response.statusCode,
        errors: decoded['errors'] as Map<String, dynamic>?,
      );
    }
    if (decoded['success'] == false) {
      throw MessagingApiException(
        decoded['message'] as String? ?? 'La requête a échoué.',
      );
    }
    return decoded;
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // The status code is still surfaced below for non-JSON server errors.
    }
    throw MessagingApiException(
      'Réponse illisible du serveur.',
      statusCode: response.statusCode,
    );
  }
}

Map<String, String>? _optionalParameter(String key, Object? value) {
  if (value == null) return null;
  final normalized = value is String ? value.trim() : value.toString();
  return normalized.isEmpty ? null : {key: normalized};
}

Map<String, int>? _optionalIdParameter(String key, int? value) =>
    value == null ? null : {key: value};

class MessagingApiException implements Exception {
  const MessagingApiException(this.message, {this.statusCode, this.errors});

  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors;

  @override
  String toString() => message;
}
