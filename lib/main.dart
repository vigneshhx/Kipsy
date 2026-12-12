import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/database/app_database.dart';
import 'core/database/vault_repository.dart';
import 'core/services/metadata_service.dart';
import 'core/services/share_intent_service.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';

void main() {
  runApp(const KipsyApp());
}

class KipsyApp extends StatefulWidget {
  const KipsyApp({super.key});

  @override
  State<KipsyApp> createState() => _KipsyAppState();
}

class _KipsyAppState extends State<KipsyApp> {
  late final AppDatabase _database;
  late final GoRouter _router;
  late final MetadataService _metadataService;
  late final ShareIntentService _shareIntentService;

  @override
  void initState() {
    super.initState();
    _database = AppDatabase();
    final repository = VaultRepository(_database);
    _router = createAppRouter(vaultRepository: repository);
    _metadataService = MetadataService();
    _shareIntentService = ShareIntentService(
      vaultRepository: repository,
      metadataService: _metadataService,
    );
    unawaited(_shareIntentService.start());
  }

  @override
  void dispose() {
    unawaited(_disposeServices());
    super.dispose();
  }

  Future<void> _disposeServices() async {
    _router.dispose();
    await _shareIntentService.dispose();
    _metadataService.close();
    await _database.close();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Kipsy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.lightTheme,
      themeMode: ThemeMode.light,
      routerConfig: _router,
    );
  }
}
