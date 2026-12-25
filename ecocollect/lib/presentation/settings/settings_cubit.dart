import 'dart:async';

import 'package:flutter/material.dart' hide MaterialType;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/data/data_change_bus.dart';
import '../../core/di.dart';
import '../../core/qr/material_type.dart';
import '../../data/datasources/local_data_source.dart';
import '../../data/models/material_rate.dart';
import '../../data/repositories/backup_repository.dart';
import '../../data/repositories/rates_repository.dart';

/// Ayarlar: görevli profil, puan oranları, tema ve yedek.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit() : super(const SettingsState()) {
    _sub = sl<DataChangeBus>().stream.listen((type) {
      if (type == DataChangeType.rates) {
        _loadRates();
      }
    });
    _load();
  }

  late final StreamSubscription<DataChangeType> _sub;

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }

  Future<void> _load() async {
    await _loadRates();
    if (isClosed) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    if (isClosed) {
      return;
    }
    final stored = prefs.getString(_themeModeKey);
    final mode = switch (stored) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    emit(state.copyWith(themeMode: mode));
  }

  Future<void> _loadRates() async {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        rates: sl<RatesRepository>()
            .all()
            .map((r) => MapEntry(r.materialType, r))
            .toList(growable: false),
      ),
    );
  }

  static const _themeModeKey = 'ecocollect_theme_mode';

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      _ => 'system',
    });
    emit(state.copyWith(themeMode: mode));
  }

  /// Oranı günceller; geçersiz (sonlu olmayan, ≤0 veya çok yüksek) değer
  /// için false döner.
  Future<bool> updateRate(MaterialType type, double pointsPerKg) async {
    if (!pointsPerKg.isFinite || pointsPerKg <= 0 || pointsPerKg > 100000) {
      return false;
    }
    try {
      await sl<RatesRepository>().updatePointsPerKg(type, pointsPerKg);
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> toggleRateActive(MaterialType type) async {
    final current = sl<RatesRepository>().isActiveOf(type);
    await sl<RatesRepository>().setActive(type, !current);
  }

  Future<void> resetRates() async {
    await sl<RatesRepository>().resetToDefaults();
  }

  /// JSON yedek dışa aktarım → dosya yolu döner.
  Future<String?> exportBackup() async {
    final file = await sl<BackupRepository>().exportToFile();
    return file.path;
  }

  /// Panodan/içeriğe yapıştırılan JSON → içe aktarım; kayıt sayısı döner.
  Future<int?> importBackup(String content) async {
    final imported = await sl<BackupRepository>().importFromString(content);
    sl<DataChangeBus>()
      ..notify(DataChangeType.collections)
      ..notify(DataChangeType.rates);
    return imported;
  }

  /// Tüm yerel veriyi sıfırlar (onay kullanıcıdan alınır).
  Future<void> resetAllData() async {
    await sl<LocalDataSource>().resetAll();
    sl<DataChangeBus>()
      ..notify(DataChangeType.collections)
      ..notify(DataChangeType.rates);
  }
}

class SettingsState {
  const SettingsState({
    this.rates = const [],
    this.themeMode = ThemeMode.system,
  });

  final List<MapEntry<MaterialType, MaterialRate>> rates;
  final ThemeMode themeMode;

  SettingsState copyWith({
    List<MapEntry<MaterialType, MaterialRate>>? rates,
    ThemeMode? themeMode,
  }) => SettingsState(
    rates: rates ?? this.rates,
    themeMode: themeMode ?? this.themeMode,
  );
}
