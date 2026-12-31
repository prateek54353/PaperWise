import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paperwise_pdf_maker/features/settings/data/datasources/shared_prefs_datasource.dart';
import 'package:paperwise_pdf_maker/features/settings/domain/entities/settings_entity.dart';
import 'package:paperwise_pdf_maker/features/settings/data/models/settings_model.dart';
import 'package:paperwise_pdf_maker/features/library/presentation/providers/library_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('default save directory persists and can be reset', () async {
    SharedPreferences.setMockInitialValues({});
    final source = SharedPrefsDataSource();
    final initial = (await source.loadSettings()).toEntity();
    expect(initial.defaultSaveFolder, isEmpty);
    await source.saveSettings(SettingsModel.fromEntity(
      initial.copyWith(defaultSaveFolder: 'Work/Reports'),
    ));
    final restored = (await source.loadSettings()).toEntity();
    expect(restored.defaultSaveFolder, 'Work/Reports');
    await source.saveSettings(SettingsModel.fromEntity(
      restored.copyWith(defaultSaveFolder: ''),
    ));
    expect((await source.loadSettings()).toEntity().defaultSaveFolder, isEmpty);
    expect(const SettingsEntity().defaultSaveFolder, isEmpty);
  });

  test('explicit library navigation takes precedence over the default', () {
    const state = LibraryState(defaultSaveFolder: 'Work/Reports');
    expect(state.saveFolderRelative, 'Work/Reports');
    expect(state.copyWith(currentFolderRelative: 'Personal').saveFolderRelative,
        'Personal');
    expect(state.copyWith(currentFolderRelative: '').saveFolderRelative, '');
    expect(
        state
            .copyWith(currentFolderRelative: 'Personal')
            .copyWith(clearCurrentFolder: true)
            .saveFolderRelative,
        'Work/Reports');
  });
}
