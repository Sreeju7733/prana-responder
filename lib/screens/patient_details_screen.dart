import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/patient_scan_data.dart';
import '../theme/app_theme.dart';

class PatientDetailsScreen extends StatelessWidget {
  final PatientScanData data;

  const PatientDetailsScreen({super.key, required this.data});

  Future<void> _makePhoneCall(BuildContext context, String phoneNumber) async {
    final cleaned = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleaned.isEmpty) return;
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: cleaned,
    );
    try {
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      } else {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cannot initiate call to $phoneNumber'),
            backgroundColor: ResponderColors.accent,
          ),
        );
      }
    } catch (_) {}
  }

  Widget _buildEmergencyContactsList(BuildContext context) {
    if (data.contacts.isEmpty) {
      final phone = data.emergencyContact;
      final hasNumber = RegExp(r'\d{3,}').hasMatch(phone);

      return Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: hasNumber ? () => _makePhoneCall(context, phone) : null,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ResponderColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: ResponderColors.amberLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.call_rounded, color: ResponderColors.amber, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    data.emergencyContact,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: ResponderColors.textPrimary,
                    ),
                  ),
                ),
                if (hasNumber)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: ResponderColors.successLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'CALL',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: ResponderColors.success,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: data.contacts.map((contact) {
        final hasPhone = contact.phone.trim().isNotEmpty;

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: hasPhone ? () => _makePhoneCall(context, contact.phone) : null,
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: contact.isPrimary ? const Color(0xFFFDE68A) : ResponderColors.border,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: contact.isPrimary ? ResponderColors.amberLight : ResponderColors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.person_rounded,
                      color: contact.isPrimary ? ResponderColors.amber : ResponderColors.textSecondary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                contact.name,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: ResponderColors.textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (contact.isPrimary) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3C7),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'PRIMARY',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFB45309),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${contact.relationship} • ${hasPhone ? contact.phone : "No number"}',
                          style: TextStyle(
                            fontSize: 12,
                            color: hasPhone ? ResponderColors.primary : ResponderColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasPhone)
                    ElevatedButton.icon(
                      onPressed: () => _makePhoneCall(context, contact.phone),
                      icon: const Icon(Icons.call_rounded, size: 14),
                      label: const Text(
                        'CALL',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ResponderColors.successLight,
                        foregroundColor: ResponderColors.success,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(color: Color(0xFFBBF7D0)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVitalsGrid(List<String> vitals) {
    if (vitals.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ResponderColors.border),
        ),
        child: const Text(
          'No baseline vitals recorded',
          style: TextStyle(fontSize: 13, color: ResponderColors.textMuted, fontStyle: FontStyle.italic),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: vitals.map((v) {
        final parts = v.split(':');
        final label = parts[0].replaceAll('_', ' ').toUpperCase();
        final val = parts.length > 1 ? parts.sublist(1).join(':').trim() : '';

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE9D5FF)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF7E22CE),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                val,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: ResponderColors.textPrimary,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildListCard(List<String> items, Color accentColor, {String emptyText = 'None documented'}) {
    if (items.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ResponderColors.border),
        ),
        child: Text(
          emptyText,
          style: const TextStyle(fontSize: 13, color: ResponderColors.textMuted, fontStyle: FontStyle.italic),
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ResponderColors.border),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, _) => const Divider(color: ResponderColors.borderLight, height: 1),
        itemBuilder: (_, index) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: accentColor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    items[index],
                    style: const TextStyle(
                      fontSize: 13,
                      color: ResponderColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ResponderColors.background,
      appBar: AppBar(
        title: const Text('Patient Triage Data'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Verification Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: ResponderColors.successLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded, color: ResponderColors.success, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AUTHORIZED EMERGENCY ACCESS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: ResponderColors.success,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Text(
                          '${data.source} • ${data.scannedAt}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF166534),
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Patient Identity Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: ResponderColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.fullName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: ResponderColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${data.age > 0 ? "${data.age} Yrs" : "Age N/A"} • ${data.gender}',
                          style: const TextStyle(fontSize: 13, color: ResponderColors.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: ResponderColors.primaryLight,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFCCFBF1)),
                          ),
                          child: Text(
                            data.pranaId,
                            style: const TextStyle(
                              fontSize: 11,
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700,
                              color: ResponderColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Blood Group Highlight
                  Container(
                    constraints: const BoxConstraints(minWidth: 72, maxWidth: 110),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: ResponderColors.primaryLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFCCFBF1)),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'BLOOD',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: ResponderColors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            data.bloodGroup,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: ResponderColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Critical Alerts & Allergies (High Urgency)
            _buildSectionHeader('Critical Alerts & Allergies', Icons.warning_amber_rounded, ResponderColors.accent),
            _buildListCard(data.criticalAlerts, ResponderColors.accent, emptyText: 'No critical allergies recorded'),

            // Emergency Contacts & Relays (All Registered Contacts)
            _buildSectionHeader('Emergency Contacts & Relays', Icons.phone_forwarded_rounded, ResponderColors.amber),
            _buildEmergencyContactsList(context),

            // Active Medications
            _buildSectionHeader('Current Active Medications', Icons.medication_outlined, ResponderColors.primary),
            _buildListCard(data.currentMedications, ResponderColors.primary, emptyText: 'No active medications'),

            // Medical Conditions
            _buildSectionHeader('Chronic Medical Conditions', Icons.favorite_border_rounded, ResponderColors.success),
            _buildListCard(data.conditions, ResponderColors.success, emptyText: 'No chronic conditions listed'),

            // Implanted Devices
            _buildSectionHeader('Implanted Devices & Pacemakers', Icons.electrical_services_rounded, Colors.indigo),
            _buildListCard(data.devices, Colors.indigo, emptyText: 'No implants/devices'),

            // Surgeries
            _buildSectionHeader('Past Surgeries & Procedures', Icons.healing_outlined, Colors.deepOrange),
            _buildListCard(data.surgeries, Colors.deepOrange, emptyText: 'No past surgeries logged'),

            // Baseline Vitals
            _buildSectionHeader('Baseline / Recent Vitals', Icons.monitor_heart_outlined, Colors.purple),
            _buildVitalsGrid(data.vitals),

            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                label: const Text(
                  'Scan Next Patient',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ResponderColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
