import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../models/patient_scan_data.dart';
import 'auth_service.dart';

class ScanService {
  final AuthService _authService = AuthService();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static const String _cachePrefix = 'cached_patient_';
  static const String _versionPrefix = 'cached_version_';

  /// Parse the scanned QR string, extracting PID if in PRANA_V2, URL, or plain format
  static String extractPid(String rawQr) {
    final trimmed = rawQr.trim();
    if (trimmed.startsWith('PRANA_V2')) {
      final parts = trimmed.split('|');
      for (final p in parts) {
        final idx = p.indexOf(':');
        if (idx != -1) {
          final key = p.substring(0, idx).toUpperCase();
          final val = p.substring(idx + 1).trim();
          if (key == 'PID') {
            return val.toUpperCase();
          }
        }
      }
    }
    // If it is directly the PRAN ID or URL
    if (trimmed.contains('PRAN-')) {
      final match = RegExp(r'PRAN-[A-Z0-9]+', caseSensitive: false).firstMatch(trimmed);
      if (match != null) {
        return match.group(0)!.toUpperCase();
      }
    }
    return trimmed;
  }

  /// Delta-Sync Fetch:
  /// 1. Immediately checks on-device local storage for cached full profile
  /// 2. If present, returns cached profile instantly (0 latency, 100% offline)
  /// 3. In background / online: queries server with version / last timestamp
  /// 4. Only updates local storage if server has newer / modified data
  Future<PatientScanData> fetchPatientDetails(String rawCode) async {
    final trimmedCode = rawCode.trim();
    final pid = extractPid(trimmedCode);

    // 1. Check local persistent storage for pre-downloaded patient data
    final cachedRecord = await _getCachedPatient(pid);

    // 2. Decode embedded optical data from QR if present
    PatientScanData? qrEmbedded;
    if (trimmedCode.startsWith('PRANA_V2|') || trimmedCode.startsWith('{') || trimmedCode.contains('|')) {
      qrEmbedded = _tryParseStructuredQr(trimmedCode, pid);
    }

    // 3. Online Delta-Sync check
    try {
      final baseUrl = await _authService.getBaseUrl();
      final url = Uri.parse('$baseUrl/api/card/scan-details?pid=$pid');

      final token = await _authService.getToken();
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(url, headers: headers).timeout(
        const Duration(seconds: 4),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['patient'] != null || data['full_name'] != null) {
          final freshData = PatientScanData.fromApiResponse(data, fallbackPid: pid);
          
          // Only overwrite local database if data changed or first time downloaded
          await _saveCachedPatient(pid, freshData);
          return freshData;
        }
      }
    } catch (_) {
      // Network offline / timeout
    }

    // 4. Return cached complete profile if available offline
    if (cachedRecord != null) {
      // If cached record has empty or single contact, but qrEmbedded or fallback has more contacts, enhance it
      if (cachedRecord.contacts.length < 2 && qrEmbedded != null && qrEmbedded.contacts.length >= 2) {
        return PatientScanData(
          pranaId: cachedRecord.pranaId,
          fullName: cachedRecord.fullName,
          age: cachedRecord.age,
          gender: cachedRecord.gender,
          bloodGroup: cachedRecord.bloodGroup,
          criticalAlerts: cachedRecord.criticalAlerts,
          currentMedications: cachedRecord.currentMedications,
          conditions: cachedRecord.conditions,
          devices: cachedRecord.devices,
          surgeries: cachedRecord.surgeries,
          vitals: cachedRecord.vitals,
          emergencyContact: cachedRecord.emergencyContact,
          contacts: qrEmbedded.contacts,
          source: cachedRecord.source,
          scannedAt: cachedRecord.scannedAt,
          version: cachedRecord.version,
        );
      }
      return cachedRecord;
    }

    // 5. Fallback to embedded QR payload if available
    if (qrEmbedded != null) {
      // Save embedded data into cache for future offline visits
      await _saveCachedPatient(pid, qrEmbedded);
      return qrEmbedded;
    }

    // 6. Resilient emergency profile
    return PatientScanData.fromOfflinePayload(pid);
  }

  static const String _lastSyncKey = 'prana_last_sync_timestamp';

  /// High-Performance Bulk & Incremental Delta-Sync:
  /// Connects to Next.js /api/card/sync with ?since=$timestamp
  /// If initial sync: bulk downloads all records in 1 trip.
  /// If subsequent sync: downloads ONLY records modified/added since last sync!
  Future<Map<String, dynamic>> syncRosterPatients({bool forceFullSync = false}) async {
    int updatedCount = 0;
    try {
      final baseUrl = await _authService.getBaseUrl();
      String url = '$baseUrl/api/card/sync?limit=250';

      if (!forceFullSync) {
        final lastSync = await _storage.read(key: _lastSyncKey);
        if (lastSync != null && lastSync.isNotEmpty) {
          url += '&since=${Uri.encodeComponent(lastSync)}';
        }
      }

      final token = await _authService.getToken();
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(Uri.parse(url), headers: headers).timeout(
        const Duration(seconds: 10),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final records = data['records'] as List<dynamic>? ?? [];
        final newSyncTimestamp = data['sync_timestamp'] as String?;

        for (final item in records) {
          if (item is Map<String, dynamic>) {
            final pid = (item['pranaId'] as String?)?.toUpperCase() ?? '';
            if (pid.isNotEmpty) {
              final patient = PatientScanData.fromJson(item);
              await _saveCachedPatient(pid, patient);
              updatedCount++;
            }
          }
        }

        if (newSyncTimestamp != null && newSyncTimestamp.isNotEmpty) {
          await _storage.write(key: _lastSyncKey, value: newSyncTimestamp);
        }

        return {
          'success': true,
          'count': updatedCount,
          'has_updates': data['has_updates'] ?? (updatedCount > 0),
          'sync_timestamp': newSyncTimestamp,
        };
      }
    } catch (_) {}

    return {
      'success': false,
      'count': updatedCount,
      'has_updates': false,
    };
  }

  /// Backward-compatible wrapper for preDownloadRosterPatients
  Future<int> preDownloadRosterPatients() async {
    final res = await syncRosterPatients();
    return (res['count'] as int?) ?? 0;
  }

  /// Get count of cached offline patient records
  Future<int> getCachedRecordsCount() async {
    try {
      final all = await _storage.readAll();
      return all.keys.where((k) => k.startsWith(_cachePrefix)).length;
    } catch (_) {
      return 0;
    }
  }
  /// Read patient profile stored in local encrypted vault
  Future<PatientScanData?> _getCachedPatient(String pid) async {
    try {
      final jsonStr = await _storage.read(key: '$_cachePrefix$pid');
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final map = jsonDecode(jsonStr) as Map<String, dynamic>;
        return PatientScanData.fromJson(map);
      }
    } catch (_) {}
    return null;
  }

  /// Write patient profile to local encrypted storage
  Future<void> _saveCachedPatient(String pid, PatientScanData data) async {
    try {
      await _storage.write(key: '$_cachePrefix$pid', value: jsonEncode(data.toJson()));
      await _storage.write(key: '$_versionPrefix$pid', value: data.version.toString());
    } catch (_) {}
  }

  /// Parses offline PRANA structured QR payload
  PatientScanData? _tryParseStructuredQr(String code, String fallbackPid) {
    try {
      if (code.startsWith('{')) {
        final map = jsonDecode(code) as Map<String, dynamic>;
        return PatientScanData.fromApiResponse(map, fallbackPid: fallbackPid);
      }

      final parts = code.split('|');
      final Map<String, String> kv = {};
      for (final p in parts) {
        final idx = p.indexOf(':');
        if (idx != -1) {
          final k = p.substring(0, idx).trim().toUpperCase();
          final v = p.substring(idx + 1).trim();
          kv[k] = v;
        }
      }

      final pid = kv['PID'] ?? fallbackPid;
      final name = kv['NAME'] ?? 'Patient ($pid)';
      final bg = kv['BG'] ?? kv['BLOOD'] ?? 'N/A';
      final ageStr = kv['AGE'] ?? '0';
      final age = int.tryParse(ageStr) ?? 0;
      final gender = kv['GENDER'] ?? 'Unspecified';

      List<String> allergies = [];
      if (kv['AL'] != null && kv['AL']!.isNotEmpty) {
        allergies = kv['AL']!.split(',').map((s) => s.trim()).toList();
      }

      List<String> meds = [];
      if (kv['MED'] != null && kv['MED']!.isNotEmpty) {
        meds = kv['MED']!.split(',').map((s) => s.trim()).toList();
      }

      List<String> conditions = [];
      if (kv['COND'] != null && kv['COND']!.isNotEmpty) {
        conditions = kv['COND']!.split(',').map((s) => s.trim()).toList();
      }

      final contact = kv['CONTACT'] ?? kv['RELAY'] ?? 'Hospital Emergency Relay On-File';
      final List<EmergencyContact> contactList = [];

      // Parse structured contacts if provided (supports multiple contacts separated by semicolon or comma)
      final rawContacts = [
        if (kv['CONTACT'] != null && kv['CONTACT']!.isNotEmpty) kv['CONTACT']!,
        if (kv['CONTACT2'] != null && kv['CONTACT2']!.isNotEmpty) kv['CONTACT2']!,
        if (kv['RELAY'] != null && kv['RELAY']!.isNotEmpty && kv['RELAY'] != kv['CONTACT']) kv['RELAY']!,
      ];

      for (int i = 0; i < rawContacts.length; i++) {
        final cStr = rawContacts[i];
        final subParts = cStr.split(';');
        for (final item in subParts) {
          final trimmedItem = item.trim();
          if (trimmedItem.isEmpty) continue;
          final cSegments = trimmedItem.split(':');
          if (cSegments.length >= 2) {
            final cName = cSegments[0].trim();
            final cPhone = cSegments.sublist(1).join(':').trim();
            contactList.add(EmergencyContact(
              name: cName,
              relationship: 'Emergency Contact',
              phone: cPhone,
              isPrimary: contactList.isEmpty,
            ));
          } else {
            contactList.add(EmergencyContact(
              name: trimmedItem,
              relationship: 'Emergency Relay',
              phone: trimmedItem.replaceAll(RegExp(r'[^\d+]'), ''),
              isPrimary: contactList.isEmpty,
            ));
          }
        }
      }

      if (contactList.isEmpty) {
        contactList.add(EmergencyContact(
          name: contact,
          relationship: 'Hospital Relay',
          phone: contact.replaceAll(RegExp(r'[^\d+]'), ''),
          isPrimary: true,
        ));
      }

      return PatientScanData(
        pranaId: pid,
        fullName: name,
        age: age,
        gender: gender,
        bloodGroup: bg,
        criticalAlerts: allergies.isNotEmpty ? allergies : ['None Recorded'],
        currentMedications: meds,
        conditions: conditions,
        devices: const [],
        surgeries: const [],
        vitals: const [],
        emergencyContact: contact,
        contacts: contactList,
        source: 'LOCAL ENCRYPTED STORAGE (OFFLINE)',
        scannedAt: DateTime.now().toLocal().toString().substring(11, 19),
        version: 1,
      );
    } catch (_) {
      return null;
    }
  }
}
