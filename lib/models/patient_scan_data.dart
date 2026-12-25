import 'dart:convert';

class EmergencyContact {
  final String name;
  final String relationship;
  final String phone;
  final bool isPrimary;

  EmergencyContact({
    required this.name,
    required this.relationship,
    required this.phone,
    this.isPrimary = false,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'relationship': relationship,
        'phone': phone,
        'isPrimary': isPrimary,
      };

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    String phone = json['phone'] ?? json['phone_number'] ?? json['mobile'] ?? '';
    if (phone.isEmpty && json['encrypted_phone'] is String) {
      final enc = json['encrypted_phone'] as String;
      if (enc.startsWith('ENC:')) {
        try {
          phone = String.fromCharCodes(base64Decode(enc.substring(4)));
        } catch (_) {}
      }
    }

    return EmergencyContact(
      name: json['name'] ?? json['contact_name'] ?? 'Emergency Contact',
      relationship: json['relationship'] ?? json['relation'] ?? 'Next of kin',
      phone: phone,
      isPrimary: json['isPrimary'] == true || json['is_primary'] == true,
    );
  }
}

class PatientScanData {
  final String pranaId;
  final String fullName;
  final int age;
  final String gender;
  final String bloodGroup;
  final List<String> criticalAlerts;
  final List<String> currentMedications;
  final List<String> conditions;
  final List<String> devices;
  final List<String> surgeries;
  final List<String> vitals;
  final String emergencyContact;
  final List<EmergencyContact> contacts;
  final String source;
  final String scannedAt;
  final int version; // Incremental sync version or timestamp

  PatientScanData({
    required this.pranaId,
    required this.fullName,
    required this.age,
    required this.gender,
    required this.bloodGroup,
    required this.criticalAlerts,
    required this.currentMedications,
    required this.conditions,
    required this.devices,
    required this.surgeries,
    required this.vitals,
    required this.emergencyContact,
    this.contacts = const [],
    required this.source,
    required this.scannedAt,
    this.version = 1,
  });

  Map<String, dynamic> toJson() => {
        'pranaId': pranaId,
        'fullName': fullName,
        'age': age,
        'gender': gender,
        'bloodGroup': bloodGroup,
        'criticalAlerts': criticalAlerts,
        'currentMedications': currentMedications,
        'conditions': conditions,
        'devices': devices,
        'surgeries': surgeries,
        'vitals': vitals,
        'emergencyContact': emergencyContact,
        'contacts': contacts.map((c) => c.toJson()).toList(),
        'source': source,
        'scannedAt': scannedAt,
        'version': version,
      };

  factory PatientScanData.fromJson(Map<String, dynamic> json) {
    final rawContacts = json['contacts'] as List<dynamic>? ?? [];
    final parsedContacts = rawContacts
        .map((c) => EmergencyContact.fromJson(c as Map<String, dynamic>))
        .toList();

    return PatientScanData(
      pranaId: json['pranaId'] ?? 'UNKNOWN',
      fullName: json['fullName'] ?? 'Patient',
      age: json['age'] is int ? json['age'] : 0,
      gender: json['gender'] ?? 'Unspecified',
      bloodGroup: json['bloodGroup'] ?? 'N/A',
      criticalAlerts: List<String>.from(json['criticalAlerts'] ?? []),
      currentMedications: List<String>.from(json['currentMedications'] ?? []),
      conditions: List<String>.from(json['conditions'] ?? []),
      devices: List<String>.from(json['devices'] ?? []),
      surgeries: List<String>.from(json['surgeries'] ?? []),
      vitals: List<String>.from(json['vitals'] ?? []),
      emergencyContact: json['emergencyContact'] ?? 'Emergency Contact',
      contacts: parsedContacts,
      source: json['source'] ?? 'LOCAL VAULT',
      scannedAt: json['scannedAt'] ?? '',
      version: json['version'] is int ? json['version'] : 1,
    );
  }

  factory PatientScanData.fromApiResponse(Map<String, dynamic> json, {String? fallbackPid}) {
    final patient = json['patient'] as Map<String, dynamic>? ?? {};

    final allergiesList = (json['allergies'] as List<dynamic>? ?? []).map((a) {
      final m = a as Map<String, dynamic>;
      final name = m['allergen'] ?? m['allergy_name'] ?? m['name'] ?? 'Allergy';
      final sev = m['severity'] ?? m['reaction'] ?? 'Severe';
      return '$name ($sev)';
    }).toList();

    final medsList = (json['medications'] as List<dynamic>? ?? []).map((m) {
      final med = m as Map<String, dynamic>;
      final name = med['name'] ?? med['medication_name'] ?? 'Medication';
      final dose = med['dose'] ?? med['dosage'] ?? '';
      return '$name $dose'.trim();
    }).toList();

    final condsList = (json['conditions'] as List<dynamic>? ?? []).map((c) {
      final cond = c as Map<String, dynamic>;
      return (cond['name'] ?? cond['condition_name'] ?? cond['title'] ?? 'Condition').toString();
    }).toList();

    final devsList = (json['devices'] as List<dynamic>? ?? []).map((d) {
      final dev = d as Map<String, dynamic>;
      return (dev['name'] ?? dev['device_name'] ?? 'Device').toString();
    }).toList();

    final surgsList = (json['surgeries'] as List<dynamic>? ?? []).map((s) {
      final surg = s as Map<String, dynamic>;
      final name = surg['procedure'] ?? surg['surgery_name'] ?? surg['name'] ?? 'Procedure';
      final year = surg['year'] ?? surg['date'] ?? surg['surgery_date'];
      return year != null ? '$name ($year)' : name.toString();
    }).toList();

    final vitalsList = (json['vitals'] as List<dynamic>? ?? []).map((v) {
      final vit = v as Map<String, dynamic>;
      final label = vit['vital_type'] ?? vit['type'] ?? vit['name'] ?? 'Vital';
      final val = vit['value'] ?? vit['reading'] ?? '';
      final unit = vit['unit'] ?? '';
      return '$label: $val ${unit.isNotEmpty ? unit : ""}'.trim();
    }).toList();

    final rawContacts = json['contacts'] as List<dynamic>? ?? [];
    final List<EmergencyContact> contactList = [];
    String emergencyPhone = 'Emergency Relay Active';

    for (final item in rawContacts) {
      if (item is Map<String, dynamic>) {
        final ec = EmergencyContact.fromJson(item);
        contactList.add(ec);
      }
    }

    if (contactList.isNotEmpty) {
      final primary = contactList.firstWhere((c) => c.isPrimary, orElse: () => contactList.first);
      emergencyPhone = primary.phone.isNotEmpty
          ? '${primary.name} (${primary.relationship}) • ${primary.phone}'
          : '${primary.name} (${primary.relationship})';
    }

    return PatientScanData(
      pranaId: patient['prana_id']?.toString() ?? fallbackPid ?? 'UNKNOWN',
      fullName: patient['full_name']?.toString() ?? 'Emergency Patient',
      age: patient['age'] is int ? patient['age'] : (int.tryParse(patient['age']?.toString() ?? '0') ?? 0),
      gender: patient['gender']?.toString() ?? 'Unspecified',
      bloodGroup: patient['blood_group']?.toString() ?? 'N/A',
      criticalAlerts: allergiesList,
      currentMedications: medsList,
      conditions: condsList,
      devices: devsList,
      surgeries: surgsList,
      vitals: vitalsList,
      emergencyContact: emergencyPhone,
      contacts: contactList,
      source: 'PRANA CLOUD (SYNCED)',
      scannedAt: DateTime.now().toLocal().toString().substring(11, 19),
      version: DateTime.now().millisecondsSinceEpoch,
    );
  }

  factory PatientScanData.fromOfflinePayload(String pid) {
    return PatientScanData(
      pranaId: pid,
      fullName: 'Patient ($pid)',
      age: 0,
      gender: 'Unspecified',
      bloodGroup: 'Emergency Profile',
      criticalAlerts: ['Review clinical history immediately'],
      currentMedications: [],
      conditions: [],
      devices: [],
      surgeries: [],
      vitals: [],
      emergencyContact: '108 Ambulance Dispatch Relay • 108',
      contacts: [
        EmergencyContact(
          name: '108 Ambulance Dispatch Relay',
          relationship: 'National EMS Relay',
          phone: '108',
          isPrimary: true,
        ),
        EmergencyContact(
          name: 'Central Hospital Emergency Desk',
          relationship: 'Hospital EMS Desk',
          phone: '112',
          isPrimary: false,
        ),
      ],
      source: 'OFFLINE TACTICAL FALLBACK',
      scannedAt: DateTime.now().toLocal().toString().substring(11, 19),
      version: 0,
    );
  }
}
