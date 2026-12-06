import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HealthStatus extends Equatable {
  const HealthStatus({
    required this.status,
    required this.service,
    required this.message,
    required this.environment,
    required this.timestamp,
  });

  factory HealthStatus.fromJson(Map<String, dynamic> json) {
    return HealthStatus(
      status: json['status'] as String? ?? 'unknown',
      service: json['service'] as String? ?? 'unknown',
      message: json['message'] as String? ?? '',
      environment: json['environment'] as String? ?? 'unknown',
      timestamp: json['timestamp'] as String? ?? '',
    );
  }

  final String status;
  final String service;
  final String message;
  final String environment;
  final String timestamp;

  @override
  List<Object?> get props => [status, service, message, environment, timestamp];
}

typedef HealthCheckFetcher = Future<HealthStatus> Function();

/// Temporary dev smoke-check helper for verifying local/hosted Supabase Edge Function connectivity.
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
