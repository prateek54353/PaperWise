import 'package:flutter/material.dart';

import '../value_objects/compression_level.dart';

class SettingsEntity {
  final String defaultSaveFolder;
  final ThemeMode themeMode;
  final CompressionLevel compressionLevel;
  final bool useAmoledTheme;
  final bool enableTempCleanup;
  final Duration tempCleanupPeriod;

  const SettingsEntity({
    this.defaultSaveFolder = '',
    this.themeMode = ThemeMode.system,
    this.compressionLevel = CompressionLevel.medium,
    this.useAmoledTheme = false,
    this.enableTempCleanup = false,
    this.tempCleanupPeriod = const Duration(days: 30),
  });

  SettingsEntity copyWith({
    String? defaultSaveFolder,
    ThemeMode? themeMode,
    CompressionLevel? compressionLevel,
    bool? useAmoledTheme,
    bool? enableTempCleanup,
    Duration? tempCleanupPeriod,
  }) {
    return SettingsEntity(
      defaultSaveFolder: defaultSaveFolder ?? this.defaultSaveFolder,
      themeMode: themeMode ?? this.themeMode,
      compressionLevel: compressionLevel ?? this.compressionLevel,
      useAmoledTheme: useAmoledTheme ?? this.useAmoledTheme,
      enableTempCleanup: enableTempCleanup ?? this.enableTempCleanup,
      tempCleanupPeriod: tempCleanupPeriod ?? this.tempCleanupPeriod,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SettingsEntity &&
          runtimeType == other.runtimeType &&
          defaultSaveFolder == other.defaultSaveFolder &&
          themeMode == other.themeMode &&
          compressionLevel == other.compressionLevel &&
          useAmoledTheme == other.useAmoledTheme &&
          enableTempCleanup == other.enableTempCleanup &&
          tempCleanupPeriod == other.tempCleanupPeriod;

  @override
  int get hashCode => Object.hash(
    defaultSaveFolder,
    themeMode,
    compressionLevel,
    useAmoledTheme,
    enableTempCleanup,
    tempCleanupPeriod,
  );
}
