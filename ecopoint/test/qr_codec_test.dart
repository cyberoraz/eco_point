import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ecopoint/core/qr/material_type.dart';
import 'package:ecopoint/core/qr/qr_codec.dart';
import 'package:ecopoint/core/qr/qr_payload.dart';

/// Ortak örnek test verileri (EcoCollect ile aynıdır).
void main() {
  group('QrCodec — student payload', () {
    test('Geçerli öğrenci QR kodunu ayrıştırır', () {
      const raw =
          '{"version":1,"type":"student","studentId":"student-uuid-1",'
          '"name":"Elif Yılmaz","className":"5-A"}';
      final payload = QrCodec.decode(raw);
      expect(payload, isA<StudentQrPayload>());
      final student = payload as StudentQrPayload;
      expect(student.studentId, 'student-uuid-1');
      expect(student.name, 'Elif Yılmaz');
      expect(student.className, '5-A');
      expect(student.type, 'student');
    });

    test('Encode→Decode yuvarlanır (roundtrip)', () {
      final payload = StudentQrPayload(
        version: 1,
        studentId: 'abc-123',
        name: 'Test Öğrenci',
        className: '6-B',
      );
      final encoded = QrCodec.encodeStudent(payload);
      final decoded = QrCodec.decode(encoded) as StudentQrPayload;
      expect(decoded.studentId, 'abc-123');
      expect(decoded.name, 'Test Öğrenci');
    });

    test('Bozuk JSON reddedilir', () {
      expect(
        () => QrCodec.decode('rece{{ not json'),
        throwsA(isA<QrPayloadException>()),
      );
    });

    test('Boş içerik reddedilir', () {
      expect(() => QrCodec.decode(''), throwsA(isA<QrPayloadException>()));
    });

    test('Bilinmeyen sürüm reddedilir', () {
      const raw =
          '{"version":3,"type":"student","studentId":"x","name":"Y",'
          '"className":"1-A"}';
      final ex = _capture(() => QrCodec.decode(raw));
      expect(ex.message, contains('Näbelli QR wersiýasy'));
    });
  });

  group('QrCodec — collection_receipt payload', () {
    test('Geçerli teslimat QR kodunu ayrıştırır', () {
      final raw = QrCodec.encodeCollectionReceipt(
        CollectionReceiptQrPayload(
          version: 1,
          transactionId: 'tx-uuid-1',
          studentId: 'student-uuid-1',
          materialType: MaterialType.plastic,
          weightGrams: 2600,
          points: 260,
          createdAt: DateTime.utc(2026, 10, 23, 12),
        ),
      );
      final payload = QrCodec.decode(raw) as CollectionReceiptQrPayload;
      expect(payload.transactionId, 'tx-uuid-1');
      expect(payload.studentId, 'student-uuid-1');
      expect(payload.materialType, MaterialType.plastic);
      expect(payload.weightGrams, 2600);
      expect(payload.points, 260);
    });

    test('Ağırlık gram olarak tam sayı saklanır', () {
      final payload = QrCodec.decode(
        jsonEncode({
          'version': 1,
          'type': 'collection_receipt',
          'transactionId': 'tx-2',
          'studentId': 's-2',
          'materialType': 'paper',
          'weightGrams': 4800,
          'points': 384,
          'createdAt': '2026-10-23T10:00:00Z',
        }),
      ) as CollectionReceiptQrPayload;
      expect(payload.weightGrams, 4800);
      expect(payload.materialType, MaterialType.paper);
    });

    test('Negatif ağırlık reddedilir', () {
      final raw = QrCodec.encodeCollectionReceipt(
        CollectionReceiptQrPayload(
          version: 1,
          transactionId: 'tx-3',
          studentId: 's-3',
          materialType: MaterialType.metal,
          weightGrams: 100,
          points: 12,
          createdAt: DateTime.now(),
        ),
      );
      final broken = raw.replaceFirst('100', '-100');
      expect(
        () => QrCodec.decode(broken),
        throwsA(
          isA<QrPayloadException>().having(
            (e) => e.message,
            'message',
            contains('nola deň ýa-da otrisatel bolup bilmez'),
          ),
        ),
      );
    });

    test('Negatif puan reddedilir', () {
      final raw = QrCodec.encodeCollectionReceipt(
        CollectionReceiptQrPayload(
          version: 1,
          transactionId: 'tx-4',
          studentId: 's-4',
          materialType: MaterialType.glass,
          weightGrams: 200,
          points: 10,
          createdAt: DateTime.now(),
        ),
      );
      final broken = raw.replaceFirst('10,', '-10,');
      expect(
        () => QrCodec.decode(broken),
        throwsA(
          isA<QrPayloadException>().having(
            (e) => e.message,
            'message',
            contains('points otrisatel bolup bilmez'),
          ),
        ),
      );
    });

    test('Sıfır ağırlık reddedilir', () {
      final raw = QrCodec.encodeCollectionReceipt(
        CollectionReceiptQrPayload(
          version: 1,
          transactionId: 'tx-5',
          studentId: 's-5',
          materialType: MaterialType.cardboard,
          weightGrams: 500,
          points: 30,
          createdAt: DateTime.now(),
        ),
      );
      final broken = raw.replaceFirst('500', '0');
      expect(() => QrCodec.decode(broken), throwsA(isA<QrPayloadException>()));
    });

    test('Bilinmeyen type reddedilir (desteklenmeyen)', () {
      expect(
        () => QrCodec.decode('{"version":1,"type":"admin","id":"x"}'),
        throwsA(
          isA<QrPayloadException>().having(
            (e) => e.unsupported,
            'unsupported',
            isTrue,
          ),
        ),
      );
    });

    test('Bilinmeyen materialType reddedilir', () {
      expect(
        () => QrCodec.decode(
          '{"version":1,"type":"collection_receipt","transactionId":"t",'
          '"studentId":"s","materialType":"nuke","weightGrams":100,'
          '"points":5,"createdAt":"2026-10-23T10:00:00Z"}',
        ),
        throwsA(isA<QrPayloadException>()),
      );
    });

    test('Geçersiz tarih reddedilir', () {
      expect(
        () => QrCodec.decode(
          '{"version":1,"type":"collection_receipt","transactionId":"t",'
          '"studentId":"s","materialType":"paper","weightGrams":100,'
          '"points":5,"createdAt":"not-a-date"}',
        ),
        throwsA(isA<QrPayloadException>()),
      );
    });

    test('Aşırı uzun içerik reddedilir', () {
      final long = 'x' * (QrCodec.maxContentLength + 50);
      expect(() => QrCodec.decode(long), throwsA(isA<QrPayloadException>()));
    });

    test('Eksik zorunlu alan reddedilir', () {
      expect(
        () => QrCodec.decode(
          '{"version":1,"type":"collection_receipt","studentId":"s",'
          '"materialType":"paper","weightGrams":100,"points":5,'
          '"createdAt":"2026-10-23T10:00:00Z"}',
        ),
        throwsA(
          isA<QrPayloadException>().having(
            (e) => e.message,
            'message',
            contains('transactionId'),
          ),
        ),
      );
    });
  });

  group('QrCodec — çok kalemli otomat makbuzu (v2)', () {
    CollectionReceiptQrPayload multi({int points = 260}) {
      return CollectionReceiptQrPayload(
        version: 2,
        transactionId: 'tx-multi-1',
        studentId: '',
        materialType: MaterialType.plastic,
        weightGrams: 2200,
        points: points,
        createdAt: DateTime.utc(2026, 10, 23, 12),
        items: const [
          ReceiptLine(
            materialType: MaterialType.plastic,
            weightGrams: 1200,
            points: 120,
          ),
          ReceiptLine(
            materialType: MaterialType.paper,
            weightGrams: 1000,
            points: 80,
          ),
        ],
      );
    }

    test('Encode→Decode çok kalemli makbuz korunur', () {
      final encoded = QrCodec.encodeMultiItemReceipt(multi(points: 200));
      final decoded = QrCodec.decode(encoded) as CollectionReceiptQrPayload;
      expect(decoded.isMultiItem, isTrue);
      expect(decoded.version, 2);
      expect(decoded.items, hasLength(2));
      expect(decoded.items!.first.materialType, MaterialType.plastic);
      expect(decoded.items!.last.points, 80);
      expect(decoded.weightGrams, 2200);
      expect(decoded.points, 200);
      expect(decoded.studentId, isEmpty);
    });

    test('Toplam puan kalem toplamıyla eşleşmezse reddedilir', () {
      expect(
        () => QrCodec.encodeMultiItemReceipt(multi(points: 999)),
        throwsArgumentError,
      );
    });

    test('Bozuk v2 JSON reddedilir', () {
      expect(
        () => QrCodec.decode(
          '{"version":2,"type":"collection_receipt","transactionId":"t",'
          '"points":10,"createdAt":"2026-10-23T12:00:00Z","items":[]}',
        ),
        throwsA(isA<QrPayloadException>()),
      );
    });
  });
}

QrPayloadException _capture(Object Function() fn) {
  QrPayloadException? captured;
  try {
    fn();
  } on QrPayloadException catch (e) {
    captured = e;
  }
  expect(
    captured,
    isNotNull,
    reason: 'QrPayloadException bekleniyordu ama fırlamadı',
  );
  return captured!;
}
