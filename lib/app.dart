import 'package:flutter/material.dart';
import 'package:street_bridge/core/config/app_flavor.dart';

class StreetBridgeApp extends StatelessWidget {
  const StreetBridgeApp({
    required this.config,
    super.key,
  });

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: config.flavor.displayName,
      debugShowCheckedModeBanner: config.flavor.isDev,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: _BootstrapPlaceholderPage(config: config),
    );
  }
}

class _BootstrapPlaceholderPage extends StatelessWidget {
  const _BootstrapPlaceholderPage({required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(config.flavor.displayName),
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Street Bridge',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text('Flavor: ${config.flavor.name}'),
          ],
        ),
      ),
    );
  }
}
