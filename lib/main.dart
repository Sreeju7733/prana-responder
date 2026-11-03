import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/login_screen.dart';
import 'screens/scanner_screen.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Minimal clean status and navigation bar
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  final auth = AuthService();
  final loggedIn = await auth.isLoggedIn();

  runApp(PranaResponderApp(startLoggedIn: loggedIn));
}

class PranaResponderApp extends StatelessWidget {
  final bool startLoggedIn;
  const PranaResponderApp({super.key, required this.startLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PRANA Responder',
      debugShowCheckedModeBanner: false,
      theme: ResponderTheme.lightTheme,
      home: startLoggedIn ? const ScannerScreen() : const LoginScreen(),
    );
  }
}
