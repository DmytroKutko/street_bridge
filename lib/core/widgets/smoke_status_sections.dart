import 'package:flutter/material.dart';
import 'package:street_bridge/core/auth/anonymous_auth_service.dart';
import 'package:street_bridge/core/network/health_check_service.dart';

/// Displays Firebase Anonymous Auth status on the temporary smoke screen.
class SmokeAuthStatusSection extends StatelessWidget {
  const SmokeAuthStatusSection({
    required this.session,
    required this.authError,
    super.key,
  });

  final AnonymousSession? session;
  final String? authError;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final error = authError;
    if (error != null) {
      return Text(
        'Firebase Auth error: $error',
        textAlign: TextAlign.center,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      );
    }

    final activeSession = session;
    if (activeSession == null) {
      return const Text(
        'Firebase Auth is not configured. Run with --dart-define-from-file=.env.dev.',
        textAlign: TextAlign.center,
      );
    }

    if (!activeSession.isPlatformSupported) {
      return const Text(
        'Firebase Auth is skipped on this desktop platform.',
        textAlign: TextAlign.center,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Player: ${activeSession.displayName}',
          style: textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Firebase UID: ${activeSession.uid}',
          style: textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Displays Supabase Edge Function health and verified auth metadata.
class SmokeBackendStatusSection extends StatelessWidget {
  const SmokeBackendStatusSection({
    required this.hasFetcher,
    required this.isLoading,
    required this.healthStatus,
    required this.errorMessage,
    super.key,
  });

  final bool hasFetcher;
  final bool isLoading;
  final HealthStatus? healthStatus;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (!hasFetcher) {
      return const Text(
        'Supabase is not configured. Run with --dart-define-from-file=.env.dev to test backend connectivity.',
        textAlign: TextAlign.center,
      );
    }

    if (isLoading) {
      return const CircularProgressIndicator();
    }

    if (errorMessage != null) {
      return Text(
        'Connection error: $errorMessage',
        textAlign: TextAlign.center,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      );
    }

    final status = healthStatus;
    if (status == null) {
      return const Text('Waiting for backend check...');
    }

    final auth = status.auth;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          status.message,
          textAlign: TextAlign.center,
          style: textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text('Status: ${status.status} (${status.environment})'),
        if (auth != null) ...[
          const SizedBox(height: 4),
          Text(
            auth.authenticated
                ? 'Backend Auth: Verified (${auth.uid})'
                : 'Backend Auth: Publishable only',
            style: textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 4),
        Text('Timestamp: ${status.timestamp}', style: textTheme.bodySmall),
      ],
    );
  }
}
