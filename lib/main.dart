
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fingerprint',
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

/// Escucha el estado de sesión y muestra Dashboard o Login.
/// Mantiene la sesión iniciada entre reinicios de la app.
class AuthGate extends StatelessWidget {
  /// Inyectable para test; en producción usa la instancia real.
  final FirebaseAuth? auth;

  const AuthGate({super.key, this.auth});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: (auth ?? FirebaseAuth.instance).authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          return const DashboardScreen();
        }

        return LoginScreen(auth: auth);
      },
    );
  }
}
