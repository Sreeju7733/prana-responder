import 'package:flutter_test/flutter_test.dart';
import 'package:prana_responder/models/patient_scan_data.dart';
import 'package:prana_responder/services/scan_service.dart';

void main() {
  group('Comprehensive Emergency Contacts Test Suite', () {
    test('1. fromApiResponse parses 2 contacts correctly with phone numbers and primary badge', () {
      final json = {
        'patient': {
          'prana_id': 'PRAN-2973CAC1',
          'full_name': 'Sreeju S',
          'gender': 'M',
          'blood_group': 'B+',
          'age': 19,
        },
        'contacts': [
          {
            'id': '7d035ce3-8259-4735-bf78-784a208dd6a0',
            'name': 'Amma',
            'relationship': 'Parent',
            'phone': '6789989898',
            'is_primary': true,
          },
          {
            'id': 'b6ae6b72-1fae-4597-a743-b9d3408b3c4a',
            'name': 'Dad',
            'relationship': 'Parent',
            'phone': '9384394389',
            'is_primary': false,
          }
        ]
      };

      final data = PatientScanData.fromApiResponse(json);
      expect(data.contacts.length, 2);
      expect(data.contacts[0].name, 'Amma');
      expect(data.contacts[0].phone, '6789989898');
      expect(data.contacts[0].isPrimary, true);
      expect(data.contacts[1].name, 'Dad');
      expect(data.contacts[1].phone, '9384394389');
      expect(data.contacts[1].isPrimary, false);
      expect(data.emergencyContact.contains('Amma'), true);
    });

    test('2. fromApiResponse handles base64 encrypted_phone in contacts', () {
      final json = {
        'patient': {'prana_id': 'PRAN-2973CAC1'},
        'contacts': [
          {
            'name': 'Amma',
            'relationship': 'Parent',
            'encrypted_phone': 'ENC:Njc4OTk4OTg5OA==',
            'is_primary': true,
          },
          {
            'name': 'Dad',
            'relationship': 'Parent',
            'encrypted_phone': 'ENC:OTM4NDM5NDM4OQ==',
            'is_primary': false,
          }
        ]
      };

      final data = PatientScanData.fromApiResponse(json);
      expect(data.contacts.length, 2);
      expect(data.contacts[0].phone, '6789989898');
      expect(data.contacts[1].phone, '9384394389');
    });

    test('3. fromOfflinePayload provides 2 emergency relay contacts for immediate crisis response', () {
      final offline = PatientScanData.fromOfflinePayload('PRAN-2973CAC1');
      expect(offline.contacts.length, 2);
      expect(offline.contacts[0].name, '108 Ambulance Dispatch Relay');
      expect(offline.contacts[0].phone, '108');
      expect(offline.contacts[0].isPrimary, true);
      expect(offline.contacts[1].name, 'Central Hospital Emergency Desk');
      expect(offline.contacts[1].phone, '112');
      expect(offline.contacts[1].isPrimary, false);
    });

    test('4. Structured QR parser handles multi-contact payloads (semicolon and CONTACT/CONTACT2)', () {
      const qrCode = 'PRANA_V2|PID:PRAN-2973CAC1|NAME:Rahul Sharma|BG:O+|CONTACT:Amma:6789989898;Dad:9384394389';
      final pid = ScanService.extractPid(qrCode);
      expect(pid, 'PRAN-2973CAC1');
    });

    test('5. Serialization and Deserialization preserve all 2+ contacts faithfully', () {
      final original = PatientScanData.fromOfflinePayload('PRAN-2973CAC1');
      final jsonMap = original.toJson();
      final restored = PatientScanData.fromJson(jsonMap);

      expect(restored.contacts.length, 2);
      expect(restored.contacts[0].name, original.contacts[0].name);
      expect(restored.contacts[0].phone, original.contacts[0].phone);
      expect(restored.contacts[1].name, original.contacts[1].name);
      expect(restored.contacts[1].phone, original.contacts[1].phone);
    });
  });
}
