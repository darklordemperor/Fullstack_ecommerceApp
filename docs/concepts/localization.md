# How does a Thai product name display in English mode?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client behavior

A customer switches the interface language while product names remain multilingual.

```mermaid
flowchart TD
    A["Language and theme"] --> B["Text styles"]
    B --> C["Per-character fallback"]
```

## Follow the implementation

Settings persist the language and theme, while the theme supplies Inter and Noto Sans Thai fallback fonts.

[app_settings.dart · L38–48](../../frontend/lib/core/settings/app_settings.dart#L38-L48)

```dart
Future<void> toggleTheme() async {
  _revision++;
  state = state.copyWith(themeMode: state.themeMode == .dark ? .light : .dark);
  await _persist();
}

Future<void> toggleLanguage() async {
  _revision++;
  state = state.copyWith(languageCode: state.languageCode == 'en' ? 'th' : 'en');
  await _persist();
}
```

## Outcome and limits

Translations and character coverage solve separate problems. Widget tests use a test font. Large Thai text and a native keyboard still need device evidence.

[app_theme.dart · L49–59](../../frontend/lib/core/theme/app_theme.dart#L49-L59)

```dart
  useMaterial3: true,
  colorScheme: scheme,
  fontFamily: AppFonts.latin,
  fontFamilyFallback: AppFonts.fallback,
).textTheme;
return ThemeData(
  useMaterial3: true,
  fontFamily: AppFonts.latin,
  fontFamilyFallback: AppFonts.fallback,
  colorScheme: scheme,
  scaffoldBackgroundColor: background,
```

## Check it

Inspect AppFonts in the theme directory and compare the Thai and English resources in frontend/lib/l10n. Verify glyphs separately on a device.

[Read the local tests](../../frontend/test/app_settings_test.dart) for the scope of the assertions.

Related · [Does a green widget test demonstrate native checkout?](flutter-ci.md)

---

Previous · [How soon will a pending purchase update?](order-polling.md)

Next · [How does a seller see a different dashboard from an admin?](dashboard.md)
