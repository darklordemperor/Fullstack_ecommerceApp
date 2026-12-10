import 'dart:async';

import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('restores persisted theme and language', () async {
    final repository = _FakeAppSettingsRepository(
      initial: const AppSettingsState(
        themeMode: ThemeMode.dark,
        languageCode: 'th',
      ),
    );
    final container = ProviderContainer(
      overrides: [
        appSettingsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    container.read(appSettingsProvider);
    await pumpEventQueue();

    expect(container.read(appSettingsProvider).themeMode, ThemeMode.dark);
    expect(container.read(appSettingsProvider).languageCode, 'th');
  });

  test('persists theme and language changes', () async {
    final repository = _FakeAppSettingsRepository();
    final container = ProviderContainer(
      overrides: [
        appSettingsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    container.read(appSettingsProvider);
    await pumpEventQueue();
    await container.read(appSettingsProvider.notifier).toggleTheme();
    await container.read(appSettingsProvider.notifier).toggleLanguage();

    expect(repository.saved.themeMode, ThemeMode.dark);
    expect(repository.saved.languageCode, 'th');
  });

  test('late restore does not overwrite a newer user choice', () async {
    final load = Completer<AppSettingsState>();
    final repository = _FakeAppSettingsRepository(load: load.future);
    final container = ProviderContainer(
      overrides: [
        appSettingsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    container.read(appSettingsProvider);
    await container.read(appSettingsProvider.notifier).toggleTheme();
    load.complete(
      const AppSettingsState(
        languageCode: 'th',
      ),
    );
    await pumpEventQueue();

    expect(container.read(appSettingsProvider).themeMode, ThemeMode.dark);
    expect(container.read(appSettingsProvider).languageCode, 'en');
  });
}

class _FakeAppSettingsRepository implements AppSettingsRepository {
  _FakeAppSettingsRepository({
    this.initial = const AppSettingsState(),
    Future<AppSettingsState>? load,
  }) : loadResult = load;

  final AppSettingsState initial;
  final Future<AppSettingsState>? loadResult;
  AppSettingsState saved = const AppSettingsState();

  @override
  Future<AppSettingsState> load() async => loadResult ?? initial;

  @override
  Future<void> save(AppSettingsState settings) async {
    saved = settings;
  }
}
