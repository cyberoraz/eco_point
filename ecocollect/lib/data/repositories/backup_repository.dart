import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/qr/material_type.dart';
import '../../core/utils/formatters.dart';
import '../datasources/local_data_source.dart';
import '../models/collection_record.dart';
import '../models/material_rate.dart';

/// Yerel verilerin basit JSON dışa/içe aktarımı.
///
/// Bozuk veya beklenen şemayla uyuşmayan dosyalar reddedilir. İçe
/// aktarımda tüm kayıtlar ve oranlar önce doğrulanır; hiçbir kutu
/// doğrulama tamamlanmadan değiştirilmez.
class BackupRepository {
  static const int _schemaVersion = 1;
  static const double _maxPointsPerKg = 100000;

  final LocalDataSource _ds;

  BackupRepository(this._ds);

  Map<String, dynamic> _buildDocument() => <String, dynamic>{
    'app': AppConstants.appName,
    'schemaVersion': _schemaVersion,
    'exportedAt': DateTime.now().toIso8601String(),
    'records': _ds.records().values.map(_recordToJson).toList(growable: false),
    'rates': _ds.rateBox().values.map(_rateToJson).toList(growable: false),
  };

  Future<File> exportToFile() async {
    final doc = _buildDocument();
    final dir = (await getApplicationDocumentsDirectory()).path;
    final now = DateTime.now();
    final stamp =
        '${Formatters.fileStamp(now)}_${now.millisecond.toString().padLeft(3, '0')}';
    var file = File('$dir/${AppConstants.backupFileNamePrefix}$stamp.json');
    // Aynı milisaniyede iki dışa aktarım olursa öncekinin üzerine yazma.
    var suffix = 1;
    while (await file.exists()) {
      file = File(
        '$dir/${AppConstants.backupFileNamePrefix}${stamp}_$suffix.json',
      );
      suffix++;
    }
    return file.writeAsString(const JsonEncoder.withIndent('  ').convert(doc));
  }

  String exportAsString() {
    return const JsonEncoder.withIndent('  ').convert(_buildDocument());
  }

  /// İçe aktarım: 'merge' — mevcut kayıtlarla çakışmayan şemaya uygun
  /// kayıtları ekler; şemaya uymayanlar yok sayılır. [replace] true ise
  /// doğrulama tamamlandıktan sonra kayıt kutusu temizlenip yeniden yazılır.
  /// Dönüş: gerçekten eklenen kayıt sayısı.
  Future<int> importFromString(
    String content, {
    bool replace = false,
  }) async {
    dynamic decoded;
    try {
      decoded = const JsonDecoder().convert(content);
    } on FormatException {
      throw const FormatException('Yedek dosyası geçerli JSON değil.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Yedek dosya şeması hatalı.');
    }
    if (decoded['records'] is! List) {
      throw const FormatException('Yedek dosyada records bulunamadı.');
    }
    final schemaVersion = decoded['schemaVersion'];
    if (schemaVersion is! int ||
        schemaVersion < 1 ||
        schemaVersion > _schemaVersion) {
      throw const FormatException('Desteklenmeyen yedek şema sürümü.');
    }

    // 1) Önce doğrula: geçerli kayıt ve oranları topla, hiçbir şey yazma.
    final parsedRecords = <CollectionRecord>[];
    final seenIds = <String>{};
    for (final item in decoded['records'] as List) {
      if (item is! Map<String, dynamic>) {
        continue;
      }
      final record = _recordFromJson(item);
      if (record == null) {
        continue;
      }
      if (!seenIds.add(record.transactionId)) {
        continue;
      }
      parsedRecords.add(record);
    }

    final parsedRates = <MaterialRate>[];
    final seenMaterials = <MaterialType>{};
    final rawRates = decoded['rates'];
    if (rawRates is List) {
      for (final item in rawRates) {
        if (item is! Map<String, dynamic>) {
          continue;
        }
        final rate = _rateFromJson(item);
        if (rate == null || !seenMaterials.add(rate.materialType)) {
          continue;
        }
        parsedRates.add(rate);
      }
    }

    // 2) Doğrulama tamam; şimdi atomik sayılabilecek yazım aşaması.
    final box = _ds.records();
    if (replace) {
      await box.clear();
    }

    var imported = 0;
    for (final record in parsedRecords) {
      if (!replace && box.containsKey(record.transactionId)) {
        continue; // Mevcut kaydın üzerine yazma, sayma.
      }
      await box.put(record.transactionId, record);
      imported++;
    }

    for (final rate in parsedRates) {
      await _ds.rateBox().put(rate.materialType.id, rate);
    }
    return imported;
  }

  Map<String, dynamic> _recordToJson(CollectionRecord r) => {
    'transactionId': r.transactionId,
    'studentId': r.studentId,
    'studentName': r.studentName,
    'className': r.className,
    'materialType': r.materialType.id,
    'weightGrams': r.weightGrams,
    'points': r.points,
    'collectorId': r.collectorId,
    'createdAt': r.createdAt.toIso8601String(),
  };

  CollectionRecord? _recordFromJson(Map<String, dynamic> j) {
    final materialId = j['materialType'];
    try {
      final transactionId = j['transactionId'] as String;
      final studentId = j['studentId'] as String;
      if (transactionId.isEmpty || studentId.isEmpty) {
        return null;
      }
      final record = CollectionRecord(
        transactionId: transactionId,
        studentId: studentId,
        studentName: (j['studentName'] as String?) ?? '',
        className: (j['className'] as String?) ?? '',
        materialType: MaterialType.fromId(materialId as String),
        weightGrams: (j['weightGrams'] as num).toInt(),
        points: (j['points'] as num).toInt(),
        collectorId: (j['collectorId'] as String?) ?? '',
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
      if (record.weightGrams <= 0 || record.points < 0) {
        return null;
      }
      return record;
    } on Object {
      return null;
    }
  }

  Map<String, dynamic> _rateToJson(MaterialRate r) => {
    'materialType': r.materialType.id,
    'pointsPerKg': r.pointsPerKg,
    'isActive': r.isActive,
  };

  MaterialRate? _rateFromJson(Map<String, dynamic> j) {
    try {
      final pointsPerKg = (j['pointsPerKg'] as num).toDouble();
      if (!pointsPerKg.isFinite ||
          pointsPerKg <= 0 ||
          pointsPerKg > _maxPointsPerKg) {
        return null;
      }
      return MaterialRate(
        materialType: MaterialType.fromId(j['materialType'] as String),
        pointsPerKg: pointsPerKg,
        isActive: (j['isActive'] as bool?) ?? true,
      );
    } on Object {
      return null;
    }
  }
}
