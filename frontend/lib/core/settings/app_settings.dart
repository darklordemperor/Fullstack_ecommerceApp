import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'app_settings.g.dart';

const _themeModeKey = 'app_theme_mode';
const _languageCodeKey = 'app_language_code';

class AppSettingsState {
  const AppSettingsState({
    this.themeMode = ThemeMode.light,
    this.languageCode = 'en',
  });

  final ThemeMode themeMode;
  final String languageCode;

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    String? languageCode,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      languageCode: languageCode ?? this.languageCode,
    );
  }
}

abstract interface class AppSettingsRepository {
  Future<AppSettingsState> load();

  Future<void> save(AppSettingsState settings);
}

class SharedPreferencesAppSettingsRepository implements AppSettingsRepository {
  @override
  Future<AppSettingsState> load() async {
    final preferences = await SharedPreferences.getInstance();
    final themeName = preferences.getString(_themeModeKey);
    final languageCode = preferences.getString(_languageCodeKey);
    return AppSettingsState(
      themeMode: themeName == ThemeMode.dark.name ? ThemeMode.dark : ThemeMode.light,
      languageCode: languageCode == 'th' ? 'th' : 'en',
    );
  }

  @override
  Future<void> save(AppSettingsState settings) async {
    final preferences = await SharedPreferences.getInstance();
    await Future.wait([
      preferences.setString(_themeModeKey, settings.themeMode.name),
      preferences.setString(_languageCodeKey, settings.languageCode),
    ]);
  }
}

@Riverpod(keepAlive: true)
AppSettingsRepository appSettingsRepository(
  Ref ref,
) {
  return SharedPreferencesAppSettingsRepository();
}

@Riverpod(keepAlive: true)
class AppSettings extends _$AppSettings {
  var _revision = 0;

  @override
  AppSettingsState build() {
    unawaited(_restore());
    return const AppSettingsState();
  }

  Future<void> _restore() async {
    final revision = _revision;
    try {
      final restored = await ref.read(appSettingsRepositoryProvider).load();
      if (revision != _revision) return;
      state = restored;
      AppLanguage.currentCode = restored.languageCode;
    } catch (_) {
      // Keep safe defaults when local preference storage is unavailable.
    }
  }

  Future<void> toggleTheme() async {
    _revision++;
    state = state.copyWith(
      themeMode: state.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
    );
    await _persist();
  }

  Future<void> toggleLanguage() async {
    _revision++;
    state = state.copyWith(
      languageCode: state.languageCode == 'en' ? 'th' : 'en',
    );
    AppLanguage.currentCode = state.languageCode;
    await _persist();
  }

  Future<void> _persist() async {
    try {
      await ref.read(appSettingsRepositoryProvider).save(state);
    } catch (_) {
      // The selected setting remains active for this session and can be saved
      // on the next change if storage becomes available again.
    }
  }
}

class AppLanguage {
  static String currentCode = 'en';
  static bool get isThai => currentCode == 'th';

  static String text(String en, String th) => isThai ? th : en;
}

String tr(WidgetRef ref, String en, String th) {
  return ref.watch(appSettingsProvider).languageCode == 'th' ? th : en;
}

bool isThai(WidgetRef ref) => ref.watch(appSettingsProvider).languageCode == 'th';

String moneyLocale(WidgetRef ref) => isThai(ref) ? 'th_TH' : 'en_US';

String categoryLabel(WidgetRef ref, String category) {
  final thai = switch (category) {
    'All' => 'ทั้งหมด',
    'Electronics' => 'อิเล็กทรอนิกส์',
    'Fashion' => 'แฟชั่น',
    'Food' => 'อาหาร',
    'Sports' => 'กีฬา',
    'Beauty' => 'ความงาม',
    _ => category,
  };
  return isThai(ref) ? thai : category;
}

String genderLabel(WidgetRef ref, String gender) {
  final thai = switch (gender) {
    'Female' => 'หญิง',
    'Male' => 'ชาย',
    'Other' => 'อื่น ๆ',
    _ => gender,
  };
  return isThai(ref) ? thai : gender;
}

String roleLabel(WidgetRef ref, String role) {
  final thai = switch (role) {
    'customer' => 'ผู้ซื้อ',
    'seller' => 'ผู้ขาย',
    'admin' => 'แอดมิน',
    _ => role,
  };
  return isThai(ref) ? thai : role;
}

String sellerStatusLabel(WidgetRef ref, String status) {
  final thai = switch (status) {
    'approved' => 'อนุมัติแล้ว',
    'pending' => 'รอตรวจสอบ',
    'none' => 'ไม่มี',
    _ => status,
  };
  return isThai(ref) ? thai : status;
}

String orderStatusLabel(WidgetRef ref, String status) {
  final labels = switch (status) {
    'pending_payment' => ('Awaiting payment', 'รอชำระเงิน'),
    'paid' => ('Paid', 'ชำระเงินแล้ว'),
    'processing' => ('Processing', 'กำลังเตรียมสินค้า'),
    'shipped' => ('Shipped', 'จัดส่งแล้ว'),
    'delivered' => ('Delivered', 'จัดส่งสำเร็จ'),
    'cancelled' => ('Cancelled', 'ยกเลิกแล้ว'),
    'refunded' => ('Refunded', 'คืนเงินแล้ว'),
    _ => (status.replaceAll('_', ' '), status.replaceAll('_', ' ')),
  };
  return isThai(ref) ? labels.$2 : labels.$1;
}

String paymentStatusLabel(WidgetRef ref, String status) {
  final labels = switch (status) {
    'pending' => ('Payment pending', 'รอการชำระเงิน'),
    'paid' => ('Payment confirmed', 'ยืนยันการชำระเงินแล้ว'),
    'failed' => ('Payment failed', 'การชำระเงินไม่สำเร็จ'),
    'cancelled' => ('Payment cancelled', 'ยกเลิกการชำระเงิน'),
    'refunded' => ('Payment refunded', 'คืนเงินแล้ว'),
    _ => (status.replaceAll('_', ' '), status.replaceAll('_', ' ')),
  };
  return isThai(ref) ? labels.$2 : labels.$1;
}
