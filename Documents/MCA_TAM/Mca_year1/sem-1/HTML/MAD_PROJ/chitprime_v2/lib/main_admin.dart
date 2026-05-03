// main_admin.dart — Admin entry point reusing the same Provider-based app.
// Simply launches the same ChitPrimeApp but lands on AdminLoginScreen directly.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'config/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/group_provider.dart';
import 'providers/sub_group_provider.dart';
import 'providers/chat_poll_providers.dart';
import 'screens/auth/admin_login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => GroupProvider()),
        ChangeNotifierProvider(create: (_) => SubGroupProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => PollProvider()),
      ],
      child: const ChitPrimeAdminApp(),
    ),
  );
}

class ChitPrimeAdminApp extends StatelessWidget {
  const ChitPrimeAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CHITPRIME Admin',
      theme: buildTheme(),
      debugShowCheckedModeBanner: false,
      home: const AdminLoginScreen(),
    );
  }
}
