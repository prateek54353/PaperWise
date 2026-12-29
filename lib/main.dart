import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paperwise_pdf_maker/core/presentation/onboarding_screen.dart';
import 'package:paperwise_pdf_maker/core/services/trash_service.dart';
import 'package:paperwise_pdf_maker/core/theme/app_theme.dart';
import 'package:paperwise_pdf_maker/core/widgets/common_widgets.dart';
import 'package:paperwise_pdf_maker/features/library/data/services/pdf_thumbnail_service.dart';
import 'package:paperwise_pdf_maker/features/library/presentation/screens/main_shell.dart';
import 'package:paperwise_pdf_maker/features/settings/presentation/providers/settings_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const _AppContent();
  }
}

class _AppContent extends ConsumerStatefulWidget {
  const _AppContent();

  @override
  ConsumerState<_AppContent> createState() => _AppContentState();
}

class _AppContentState extends ConsumerState<_AppContent> {
  bool _shouldShowOnboarding = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Check for onboarding
    await _checkStatus();

    // Maintenance is best-effort and must not delay the first usable screen.
    unawaited(_runMaintenance());
  }

  Future<void> _runMaintenance() async {
    try {
      await TrashService.cleanupStaleEntries();
      await PdfThumbnailService().cleanupCache();
    } catch (error, stackTrace) {
      debugPrint('PaperWise maintenance failed: $error\n$stackTrace');
    }
  }

  Future<void> _checkStatus() async {
    final showOnboarding = await shouldShowOnboarding();
    
    if (mounted) {
      setState(() {
        _shouldShowOnboarding = showOnboarding;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsState = ref.watch(settingsProvider);

    if (settingsState.isLoading || _isLoading) {
      return const MaterialApp(
        title: 'Paperwise',
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: AppLoadingIndicator(message: 'Loading...'),
        ),
      );
    }

    final settings = settingsState.settings;

    return MaterialApp(
      title: 'Paperwise',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(settings.useAmoledTheme),
      darkTheme: AppTheme.darkTheme(settings.useAmoledTheme),
      themeMode: settings.themeMode,
      home: _buildHomeScreen(),
    );
  }

  Widget _buildHomeScreen() {
    if (_shouldShowOnboarding) {
      return const OnboardingScreen();
    }
    return const MainShell();
  }
}
