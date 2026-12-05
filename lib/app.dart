import 'dart:async';

import 'package:flutter/material.dart';
import 'package:street_bridge/core/config/app_flavor.dart';
import 'package:street_bridge/core/network/health_check_service.dart';

class StreetBridgeApp extends StatelessWidget {
  const StreetBridgeApp({
    required this.config,
    this.healthCheckFetcher,
    super.key,
  });

  final AppConfig config;
  final HealthCheckFetcher? healthCheckFetcher;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: config.flavor.displayName,
      debugShowCheckedModeBanner: config.flavor.isDev,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: _DevSmokeHomePage(
        config: config,
        healthCheckFetcher: healthCheckFetcher,
      ),
    );
  }
}

/// Temporary starter screen used to verify client-to-Supabase connectivity.
class _DevSmokeHomePage extends StatefulWidget {
  const _DevSmokeHomePage({
    required this.config,
    this.healthCheckFetcher,
  });

  final AppConfig config;
  final HealthCheckFetcher? healthCheckFetcher;

  @override
  State<_DevSmokeHomePage> createState() => _DevSmokeHomePageState();
}

class _DevSmokeHomePageState extends State<_DevSmokeHomePage> {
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
      appBar: AppBar(
        title: Text(widget.config.flavor.displayName),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Street Bridge',
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text('Flavor: ${widget.config.flavor.name}'),
                if (widget.config.supabaseUrl.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('Backend: ${widget.config.supabaseUrl}'),
                ],
                const SizedBox(height: 24),
                _buildStatusSection(textTheme),
                if (widget.healthCheckFetcher != null) ...[
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _isLoading ? null : _checkBackendHealth,
                    child: const Text('Check Connection'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusSection(TextTheme textTheme) {
    if (widget.healthCheckFetcher == null) {
      return const Text(
        'Supabase is not configured. Run with --dart-define-from-file=.env.dev to test backend connectivity.',
        textAlign: TextAlign.center,
      );
    }

    if (_isLoading) {
      return const CircularProgressIndicator();
    }

    if (_errorMessage != null) {
      return Text(
        'Connection error: $_errorMessage',
        textAlign: TextAlign.center,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      );
    }

    final status = _healthStatus;
    if (status == null) {
      return const Text('Waiting for backend check...');
    }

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
        const SizedBox(height: 4),
        Text(
          'Timestamp: ${status.timestamp}',
          style: textTheme.bodySmall,
        ),
      ],
    );
  }
}
