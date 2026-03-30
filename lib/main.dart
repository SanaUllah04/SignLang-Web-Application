import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'firebase_options.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/verify_email_screen.dart';
import 'features/home/home_screen.dart';

// ✅ IMPORTANT: matches your file path: lib/lang/app_lang.dart
import 'lang/app_lang.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final AppLangController _langCtrl = AppLangController();

  @override
  Widget build(BuildContext context) {
    // Your existing theme can stay here (or replace with your full ThemeData)
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme.light(
        primary: Color(0xFFFF8C00),
        secondary: Color(0xFFFFA733),
      ),
    );

    // ✅ THIS WRAP is what fixes: "AppLangScope not found"
    return AppLangScope(
      controller: _langCtrl,
      child: Builder(
        builder: (context) {
          final ctrl = AppLangScope.of(context);

          return Directionality(
            textDirection: ctrl.direction,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              title: 'SignLang',
              theme: theme,
              home: const AuthGate(),
            ),
          );
        },
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        if (user == null) {
          return const LoginScreen();
        }

        if (!user.emailVerified) {
          return const VerifyEmailScreen();
        }

        return const HomeScreen();
      },
    );
  }
}