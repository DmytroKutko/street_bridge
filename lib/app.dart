import 'dart:async';

import 'package:flutter/material.dart';
import 'package:street_bridge/core/auth/anonymous_auth_service.dart';
import 'package:street_bridge/core/config/app_flavor.dart';
import 'package:street_bridge/core/network/health_check_service.dart';
import 'package:street_bridge/core/widgets/smoke_status_sections.dart';

class StreetBridgeApp extends StatelessWidget {
  const StreetBridgeApp({
    required this.config,
    this.initialSession,
    this.initialAuthError,
    this.healthCheckFetcher,
    super.key,
  });

  final AppConfig config;
  final AnonymousSession? initialSession;
  final String? initialAuthError;
  final HealthCheckFetcher? healthCheckFetcher;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: config.flavor.displayName,
      debugShowCheckedModeBanner: config.flavor.isDev,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: _BackendSmokeHomePage(
        config: config,
        initialSession: initialSession,
        initialAuthError: initialAuthError,
        healthCheckFetcher: healthCheckFetcher,
      ),
    );
  }
}

/// Temporary starter screen used to verify Firebase Anonymous Auth and
/// Supabase Edge Function connectivity before Stage 7/8 UI work.
class _BackendSmokeHomePage extends StatefulWidget {
  const _BackendSmokeHomePage({
    required this.config,
    this.initialSession,
    this.initialAuthError,
    this.healthCheckFetcher,
  });

  final AppConfig config;
  final AnonymousSession? initialSession;
  final String? initialAuthError;
  final HealthCheckFetcher? healthCheckFetcher;

  @override
  State<_BackendSmokeHomePage> createState() => _BackendSmokeHomePageState();
}

class _BackendSmokeHomePageState extends State<_BackendSmokeHomePage> {
  bool _isLoading = false;
  HealthStatus? _healthStatus;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.healthCheckFetcher != null) {
      unawaited(_checkBackendHealth());
    }
  }

  Future<void> _checkBackendHealth() async {
    final fetcher = widget.healthCheckFetcher;
    if (fetcher == null) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await fetcher();
      if (!mounted) {
        return;
      }
      setState(() {
        _healthStatus = result;
        _isLoading = false;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = error.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(widget.config.flavor.displayName)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Street Bridge', style: textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text('Flavor: ${widget.config.flavor.name}'),
                if (widget.config.supabaseUrl.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('Backend: ${widget.config.supabaseUrl}'),
                ],
                const SizedBox(height: 20),
                SmokeAuthStatusSection(
                  session: widget.initialSession,
                  authError: widget.initialAuthError,
                ),
                const SizedBox(height: 20),
                SmokeBackendStatusSection(
                  hasFetcher: widget.healthCheckFetcher != null,
                  isLoading: _isLoading,
                  healthStatus: _healthStatus,
                  errorMessage: _errorMessage,
                ),
                if (widget.healthCheckFetcher != null) ...[
                  const SizedBox(height: 20),
                  Semantics(
                    identifier: 'smoke_check_connection_button',
                    button: true,
                    child: FilledButton(
                      key: const ValueKey('smoke_check_connection_button'),
                      onPressed: _isLoading ? null : _checkBackendHealth,
                      child: const Text('Check Connection'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
