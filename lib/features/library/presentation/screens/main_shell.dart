import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paperwise_pdf_maker/core/services/native_bridge.dart';
import 'package:paperwise_pdf_maker/features/library/domain/entities/pdf_entity.dart';
import 'package:paperwise_pdf_maker/features/library/presentation/providers/library_provider.dart';
import 'package:paperwise_pdf_maker/features/library/presentation/screens/pdf_viewer_screen.dart';
import 'package:flutter/material.dart';
import 'package:paperwise_pdf_maker/core/theme/app_tokens.dart';
import 'package:paperwise_pdf_maker/features/library/presentation/screens/files_screen.dart';
import 'package:paperwise_pdf_maker/features/library/presentation/screens/home_screen.dart';
import 'package:paperwise_pdf_maker/features/library/presentation/screens/tools_screen.dart';
import 'package:paperwise_pdf_maker/features/scan/presentation/screens/scan_screen.dart';
import 'package:paperwise_pdf_maker/features/settings/presentation/screens/settings_screen.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    NativeBridge.channel.setMethodCallHandler((_) => _handleShared());
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleShared());
  }

  @override
  void dispose() {
    NativeBridge.channel.setMethodCallHandler(null);
    super.dispose();
  }

  Future<void> _handleShared() async {
    try {
      final items = await NativeBridge.channel
              .invokeListMethod<Map<dynamic, dynamic>>('takeShared') ??
          [];
      final images = <File>[];
      PdfEntity? lastPdf;
      for (final item in items) {
        final file = File(item['path'] as String);
        if (item['type'] == 'application/pdf') {
          final result = await ref
              .read(libraryProvider.notifier)
              .savePdfBytes(await file.readAsBytes(), item['name'] as String);
          result.fold((f) => throw Exception(f.message), (pdf) => lastPdf = pdf);
        } else {
          images.add(file);
        }
      }
      if (!mounted) return;
      final Widget? screen = images.isNotEmpty
          ? ScanScreen(initialImages: images)
          : lastPdf != null
              ? PdfViewerScreen(pdf: lastPdf!)
              : null;
      if (screen != null) {
        await Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => screen));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not open file: $e')));
      }
    }
  }

  Future<void> _openScan() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ScanScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _index,
          children: const [
            HomeScreen(embedded: true),
            ToolsScreen(),
            FilesScreen(),
            SettingsScreen(embedded: true),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index >= 2 ? _index + 1 : _index,
        onDestinationSelected: (value) {
          if (value == 2) {
            _openScan();
            return;
          }
          setState(() => _index = value > 2 ? value - 1 : value);
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Tools',
          ),
          NavigationDestination(
            icon: Container(
              width: AppTokens.navScanSize,
              height: AppTokens.navScanSize,
              decoration: BoxDecoration(
                color: scheme.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.document_scanner_outlined,
                color: scheme.onPrimary,
              ),
            ),
            label: 'Scan',
          ),
          const NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder_rounded),
            label: 'Files',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
