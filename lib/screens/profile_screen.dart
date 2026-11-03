import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/scan_service.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';

class ParamedicProfileScreen extends StatefulWidget {
  const ParamedicProfileScreen({super.key});

  @override
  State<ParamedicProfileScreen> createState() => _ParamedicProfileScreenState();
}

class _ParamedicProfileScreenState extends State<ParamedicProfileScreen> {
  final AuthService _auth = AuthService();
  final ScanService _scanService = ScanService();

  String _name = 'Loading...';
  String _badgeId = '...';
  String _unit = '...';
  String _phone = '...';
  int _cachedCount = 0;
  bool _isLoading = true;
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final name = await _auth.getResponderName();
    final badge = await _auth.getResponderId();
    final unit = await _auth.getUnit();
    final phone = await _auth.getPhone();
    final count = await _scanService.getCachedRecordsCount();

    if (mounted) {
      setState(() {
        _name = (name != null && name.isNotEmpty) ? name : 'Chief Officer Vikram Rathore';
        _badgeId = (badge != null && badge.isNotEmpty) ? badge : 'PARAM-8822';
        _unit = (unit != null && unit.isNotEmpty) ? unit : 'Hospital Unit / Ambulance 04';
        _phone = (phone != null && phone.isNotEmpty) ? phone : '9899112233';
        _cachedCount = count;
        _isLoading = false;
      });
    }
  }

  Future<void> _handlePreDownloadSync() async {
    setState(() => _isSyncing = true);
    final result = await _scanService.syncRosterPatients();
    final count = (result['count'] as int?) ?? 0;
    final total = await _scanService.getCachedRecordsCount();

    if (!mounted) return;
    setState(() {
      _isSyncing = false;
      _cachedCount = total;
    });

    final message = count > 0
        ? 'Sync Complete: $count patient profile(s) synced to local vault!'
        : 'Up to Date: Local vault already has the latest patient records.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: ResponderColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ResponderColors.background,
      appBar: AppBar(
        title: const Text('Responder Profile'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded, color: ResponderColors.textSecondary, size: 20),
            onPressed: () async {
              final nav = Navigator.of(context);
              await _auth.logout();
              if (!mounted) return;
              nav.pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: ResponderColors.primary, strokeWidth: 2))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                children: [
                  // Profile Top Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: ResponderColors.border),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: ResponderColors.primaryLight,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFCCFBF1)),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.person_outline_rounded,
                              size: 32,
                              color: ResponderColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: ResponderColors.textPrimary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _unit,
                          style: const TextStyle(
                            fontSize: 13,
                            color: ResponderColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: ResponderColors.primaryLight,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFCCFBF1)),
                          ),
                          child: Text(
                            _badgeId,
                            style: const TextStyle(
                              fontSize: 12,
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700,
                              color: ResponderColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Detail Rows Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: ResponderColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CREDENTIAL DETAILS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            color: ResponderColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildInfoRow(Icons.phone_outlined, 'Registered Mobile', _phone),
                        const Divider(color: ResponderColors.borderLight, height: 22),
                        _buildInfoRow(Icons.badge_outlined, 'Responder Badge', _badgeId),
                        const Divider(color: ResponderColors.borderLight, height: 22),
                        _buildInfoRow(Icons.local_hospital_outlined, 'Facility Center', 'Max Super Speciality Saket'),
                        const Divider(color: ResponderColors.borderLight, height: 22),
                        _buildInfoRow(Icons.verified_user_outlined, 'Access Tier', 'Tier-3 (Emergency Full Access)'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Pre-Download Offline Data Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: ResponderColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'OFFLINE PRE-DOWNLOAD & DELTA SYNC',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                                color: ResponderColors.textMuted,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: ResponderColors.primaryLight,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '$_cachedCount Saved',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: ResponderColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Download latest patient profiles now. Once downloaded, scanning their QR works instantly with 0ms delay without needing any internet connection.',
                          style: TextStyle(fontSize: 12, color: ResponderColors.textSecondary, height: 1.4),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: ElevatedButton.icon(
                            onPressed: _isSyncing ? null : _handlePreDownloadSync,
                            icon: _isSyncing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : const Icon(Icons.cloud_download_outlined, size: 18),
                            label: Text(
                              _isSyncing ? 'Syncing updated records...' : 'Pre-Download / Sync Patient Vault',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ResponderColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Status Indicator Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: ResponderColors.successLight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.offline_bolt_outlined, color: ResponderColors.success, size: 20),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Offline Engine Active: Pre-downloaded files and QR barcodes decode instantly with zero cell reception.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF166534),
                              height: 1.35,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: ResponderColors.textMuted, size: 18),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: ResponderColors.textMuted, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(fontSize: 13, color: ResponderColors.textPrimary, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
