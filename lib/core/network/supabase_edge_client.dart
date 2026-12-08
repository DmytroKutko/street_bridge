import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:street_bridge/core/auth/anonymous_auth_service.dart';
import 'package:street_bridge/core/config/app_flavor.dart';
import 'package:street_bridge/core/error/exceptions.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Envelope returned by every Street Bridge Supabase Edge Function.
final class EdgeResponse {
  const EdgeResponse({required this.data, required this.serverTime});

  final Map<String, dynamic> data;
  final DateTime serverTime;
}

/// Authenticated HTTP client for Street Bridge Edge Functions
/// (`/functions/v1/{profiles,tables,game}/*`).
///
/// Attaches the verified Firebase ID token + Supabase publishable key,
/// parses `{ ok, data, error, current_player_view, server_time }`, tracks
/// server clock skew for pause countdowns, and throws typed [AppException]s.
abstract interface class SupabaseEdgeClient {
  /// Estimated offset `serverUtc - localUtc` updated on every HTTP reply.
  Duration get serverClockSkew;

  /// Current server-aligned UTC timestamp (`DateTime.now().toUtc() + skew`).
  DateTime get estimatedServerNow;

  Future<EdgeResponse> get(
    String functionPath, {
    Map<String, String>? queryParameters,
  });

  Future<EdgeResponse> post(String functionPath, {Map<String, dynamic>? body});

  Future<EdgeResponse> delete(String functionPath);
}

final class HttpSupabaseEdgeClient implements SupabaseEdgeClient {
  HttpSupabaseEdgeClient({
    required this._config,
    required this._authService,
    required this._talker,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  static const Duration _timeout = Duration(seconds: 15);

  final AppConfig _config;
  final AnonymousAuthService _authService;
  final Talker _talker;
  final http.Client _httpClient;

  Duration _clockSkew = Duration.zero;

  @override
  Duration get serverClockSkew => _clockSkew;

  @override
  DateTime get estimatedServerNow => DateTime.now().toUtc().add(_clockSkew);

  @override
  Future<EdgeResponse> get(
    String functionPath, {
    Map<String, String>? queryParameters,
  }) {
    return _send('GET', functionPath, queryParameters: queryParameters);
  }

  @override
  Future<EdgeResponse> post(String functionPath, {Map<String, dynamic>? body}) {
    return _send('POST', functionPath, body: body ?? const <String, dynamic>{});
  }

  @override
  Future<EdgeResponse> delete(String functionPath) {
    return _send('DELETE', functionPath);
  }

  Future<EdgeResponse> _send(
    String method,
    String functionPath, {
    Map<String, String>? queryParameters,
    Map<String, dynamic>? body,
    bool isTokenRetry = false,
  }) async {
    if (!_config.hasSupabaseConfig) {
      throw const NetworkException('Supabase backend URL is not configured.');
    }

    final token = await _authService.getIdToken(forceRefresh: isTokenRetry);
    if (token == null || token.isEmpty) {
      throw const AuthException(
        'Missing Firebase ID token. Please sign in again.',
        code: 'UNAUTHORIZED',
      );
    }

    final normalizedBase = _config.supabaseUrl.replaceAll(RegExp(r'/+$'), '');
    final normalizedPath = functionPath.startsWith('/')
        ? functionPath
        : '/$functionPath';
    final uri = Uri.parse('$normalizedBase/functions/v1$normalizedPath')
        .replace(queryParameters: queryParameters);

    final headers = <String, String>{
      'Authorization': 'Bearer $token',
      'apikey': _config.supabasePublishableKey,
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
    };

    http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) {
        request.body = jsonEncode(body);
      }
      final streamed = await _httpClient.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException catch (error) {
      throw NetworkException(
        'Request to $functionPath timed out.',
        cause: error,
      );
    } on Object catch (error) {
      throw NetworkException(
        'Network error calling $functionPath.',
        cause: error,
      );
    }

    // Retry once with a forced Firebase ID token refresh on HTTP 401.
    if (response.statusCode == 401 && !isTokenRetry) {
      return await _send(
        method,
        functionPath,
        queryParameters: queryParameters,
        body: body,
        isTokenRetry: true,
      );
    }

    return _parseEnvelope(response, functionPath);
  }

  EdgeResponse _parseEnvelope(http.Response response, String functionPath) {
    Map<String, dynamic> decoded;
    try {
      final raw = jsonDecode(response.body);
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Root JSON is not an object.');
      }
      decoded = raw;
    } on Object catch (error) {
      throw ServerException(
        'Invalid response from $functionPath (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
        code: 'INTERNAL_ERROR',
        cause: error,
      );
    }

    final serverTimeRaw = decoded['server_time'];
    final serverTime = serverTimeRaw is String
        ? DateTime.tryParse(serverTimeRaw)?.toUtc() ?? DateTime.now().toUtc()
        : DateTime.now().toUtc();
    _clockSkew = serverTime.difference(DateTime.now().toUtc());

    final isOk = decoded['ok'] == true;
    if (isOk && response.statusCode >= 200 && response.statusCode < 300) {
      final data = decoded['data'];
      if (data is Map<String, dynamic>) {
        return EdgeResponse(data: data, serverTime: serverTime);
      }
      return EdgeResponse(
        data: <String, dynamic>{'value': data},
        serverTime: serverTime,
      );
    }

    final errorObj = decoded['error'] as Map<String, dynamic>?;
    final code = errorObj?['code'] as String? ?? 'INTERNAL_ERROR';
    final message =
        errorObj?['message'] as String? ??
        'Request failed with status ${response.statusCode}.';
    final details = errorObj?['details'] as Map<String, dynamic>?;
    final currentPlayerView =
        decoded['current_player_view'] as Map<String, dynamic>?;

    _talker.warning(
      '[EdgeClient] $functionPath failed: HTTP ${response.statusCode} $code — $message',
    );

    if (code == 'UNAUTHORIZED' || response.statusCode == 401) {
      throw AuthException(message, code: code);
    }
    if (code == 'VERSION_CONFLICT') {
      throw VersionConflictException(
        message,
        currentPlayerViewJson: currentPlayerView,
      );
    }
    if (code == 'MATCH_PAUSED') {
      throw MatchPausedException(
        message,
        currentPlayerViewJson: currentPlayerView,
      );
    }
    if (response.statusCode == 422 || code.startsWith('RULE_')) {
      throw RuleException(message, code: code);
    }

    throw ServerException(
      message,
      statusCode: response.statusCode,
      code: code,
      details: details,
    );
  }
}
