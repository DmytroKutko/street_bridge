import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Auth verification metadata returned by the `health` Edge Function.
class HealthAuthStatus extends Equatable {
  const HealthAuthStatus({
    required this.authenticated,
    required this.uid,
    required this.isAnonymous,
  });

  factory HealthAuthStatus.fromJson(Map<String, dynamic> json) {
    return HealthAuthStatus(
      authenticated: json['authenticated'] as bool? ?? false,
      uid: json['uid'] as String?,
      isAnonymous: json['isAnonymous'] as bool? ?? false,
    );
  }

  final bool authenticated;
  final String? uid;
  final bool isAnonymous;

  @override
  List<Object?> get props => [authenticated, uid, isAnonymous];
}

class HealthStatus extends Equatable {
  const HealthStatus({
    required this.status,
    required this.service,
    required this.message,
    required this.environment,
    required this.timestamp,
    this.auth,
  });

  factory HealthStatus.fromJson(Map<String, dynamic> json) {
    final rawAuth = json['auth'];
    return HealthStatus(
      status: json['status'] as String? ?? 'unknown',
      service: json['service'] as String? ?? 'unknown',
      message: json['message'] as String? ?? '',
      environment: json['environment'] as String? ?? 'unknown',
      timestamp: json['timestamp'] as String? ?? '',
      auth: rawAuth is Map<String, dynamic>
          ? HealthAuthStatus.fromJson(rawAuth)
          : null,
    );
  }

  final String status;
  final String service;
  final String message;
  final String environment;
  final String timestamp;
  final HealthAuthStatus? auth;

  @override
  List<Object?> get props => [
    status,
    service,
    message,
    environment,
    timestamp,
    auth,
  ];
}

typedef HealthCheckFetcher = Future<HealthStatus> Function();

/// Dev/prod smoke-check helper for verifying Supabase Edge Function & JWT auth.
class SupabaseHealthCheckService {
  const SupabaseHealthCheckService();

  Future<HealthStatus> fetchHealth() async {
    final response = await Supabase.instance.client.functions.invoke('health');
    final rawData = response.data;

    if (rawData is Map<String, dynamic>) {
      return HealthStatus.fromJson(rawData);
    }

    if (rawData is String && rawData.isNotEmpty) {
      final decoded = jsonDecode(rawData);
      if (decoded is Map<String, dynamic>) {
        return HealthStatus.fromJson(decoded);
      }
    }

    throw const FormatException(
      'Unexpected response payload from health endpoint.',
    );
  }
}
