import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/auth_service.dart';
import '../services/scan_service.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'patient_details_screen.dart';
import 'profile_screen.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    returnImage: false,
  );

  final ScanService _scanService = ScanService();
  final AuthService _auth = AuthService();
  final TextEditingController _manualInputController = TextEditingController();
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  int _currentIndex = 0;
  bool _isProcessing = false;
  bool _isOnline = true;
  String _responderName = '';
  String _responderUnit = '';

  @override
  void initState() {
    super.initState();
    _loadUserHeader();
    _initConnectivity();
  }

  Future<void> _initConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _updateConnectionStatus(results);
    } catch (_) {}
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(_updateConnectionStatus);
  }

  void _updateConnectionStatus(List<ConnectivityResult> results) {
    final online = results.any((r) => r != ConnectivityResult.none);
    if (mounted && _isOnline != online) {
      setState(() {
        _isOnline = online;
      });
    }
  }

  Future<void> _loadUserHeader() async {
    final name = await _auth.getResponderName();
    final unit = await _auth.getUnit();
    if (mounted) {
      setState(() {
        _responderName = name ?? 'Paramedic';
        _responderUnit = unit ?? 'Emergency Squad';
      });
    }
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _scannerController.dispose();
    _manualInputController.dispose();
    super.dispose();
  }

  Future<void> _handleBarcode(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final String? rawValue = barcodes.first.rawValue;
    if (rawValue == null || rawValue.isEmpty) return;

    await _processCode(rawValue);
  }

  Future<void> _processCode(String code) async {
    setState(() => _isProcessing = true);
    try {
      await _scannerController.stop();
    } catch (_) {}

    try {
      final data = await _scanService.fetchPatientDetails(code);
      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PatientDetailsScreen(data: data),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Triage Scan Error: $e'),
          backgroundColor: ResponderColors.accent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
        try {
          await _scannerController.start();
        } catch (_) {}
      }
    }
  }

  void _showManualInputDialog() {
    _manualInputController.text = 'PRAN-2973CAC1';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: ResponderColors.border),
        ),
        title: const Text(
          'Manual PRANA Lookup',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: ResponderColors.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter patient PRANA ID or paste raw QR payload (Offline compatible):',
              style: TextStyle(fontSize: 12, color: ResponderColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _manualInputController,
              decoration: const InputDecoration(
                hintText: 'e.g. PRAN-2973CAC1',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: ResponderColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              final text = _manualInputController.text.trim();
              Navigator.pop(ctx);
              if (text.isNotEmpty) {
                _processCode(text);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ResponderColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Lookup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_currentIndex == 1) {
      return Scaffold(
        body: const ParamedicProfileScreen(),
        bottomNavigationBar: _buildBottomNav(),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'PRANA Scanner',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ResponderColors.textPrimary),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: _isOnline ? ResponderColors.successLight : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _isOnline ? const Color(0xFFBBF7D0) : const Color(0xFFFECACA),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: _isOnline ? ResponderColors.success : ResponderColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _isOnline ? 'ONLINE' : 'OFFLINE',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: _isOnline ? const Color(0xFF166534) : ResponderColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Text(
              '$_responderName • $_responderUnit',
              style: const TextStyle(fontSize: 11, color: ResponderColors.primary, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on_outlined, color: ResponderColors.textPrimary),
            onPressed: () => _scannerController.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.flip_camera_ios_outlined, color: ResponderColors.textPrimary),
            onPressed: () => _scannerController.switchCamera(),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: ResponderColors.textSecondary),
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
      body: Stack(
        children: [
          MobileScanner(
            controller: _scannerController,
            onDetect: _handleBarcode,
            errorBuilder: (context, error) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.videocam_off_outlined, color: Colors.white70, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        'Camera unavailable (${error.errorCode.name}).\nUse Manual Lookup below.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Clean Minimal Reticle
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 2),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.only(topLeft: Radius.circular(20)),
                        border: Border(
                          top: BorderSide(color: ResponderColors.primary, width: 4),
                          left: BorderSide(color: ResponderColors.primary, width: 4),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.topRight,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.only(topRight: Radius.circular(20)),
                        border: Border(
                          top: BorderSide(color: ResponderColors.primary, width: 4),
                          right: BorderSide(color: ResponderColors.primary, width: 4),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(20)),
                        border: Border(
                          bottom: BorderSide(color: ResponderColors.primary, width: 4),
                          left: BorderSide(color: ResponderColors.primary, width: 4),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.only(bottomRight: Radius.circular(20)),
                        border: Border(
                          bottom: BorderSide(color: ResponderColors.primary, width: 4),
                          right: BorderSide(color: ResponderColors.primary, width: 4),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Bar Overlay
          Positioned(
            left: 20,
            right: 20,
            bottom: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ResponderColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: ResponderColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.qr_code_scanner_rounded, color: ResponderColors.primary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Scan Patient QR Code',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: ResponderColors.textPrimary,
                          ),
                        ),
                        Text(
                          _isOnline
                              ? 'Live sync active • 0s local fallback'
                              : 'Offline mode active • Local vault & QR payload',
                          style: TextStyle(
                            fontSize: 11,
                            color: _isOnline ? ResponderColors.primary : ResponderColors.accent,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Manual Lookup',
                    onPressed: _showManualInputDialog,
                    icon: const Icon(Icons.keyboard_outlined, color: ResponderColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),

          if (_isProcessing)
            Container(
              color: Colors.white.withValues(alpha: 0.9),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    CircularProgressIndicator(color: ResponderColors.primary, strokeWidth: 2.5),
                    SizedBox(height: 16),
                    Text(
                      'Reading Emergency Record...',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: ResponderColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: ResponderColors.border)),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() => _currentIndex = index);
        },
        backgroundColor: Colors.white,
        elevation: 0,
        selectedItemColor: ResponderColors.primary,
        unselectedItemColor: ResponderColors.textMuted,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner_outlined),
            activeIcon: Icon(Icons.qr_code_scanner_rounded),
            label: 'Scanner',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
