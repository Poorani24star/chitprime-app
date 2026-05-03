import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart'; // ignore: uri_does_not_exist
import 'core/theme/app_theme.dart';
import 'core/constants/app_routes.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/group_repository.dart';
import 'data/repositories/payment_repository.dart';
import 'data/repositories/auction_repository.dart';
import 'data/repositories/notification_repository.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/dashboard/providers/dashboard_provider.dart';
import 'features/groups/providers/group_provider.dart';
import 'features/payments/providers/payment_provider.dart';
import 'features/auctions/providers/auction_provider.dart';
import 'features/credit_score/providers/credit_score_provider.dart';
import 'features/notifications/providers/notification_provider.dart';
import 'features/profile/providers/profile_provider.dart';
import 'features/chat/providers/chat_provider.dart';
import 'features/lottery/providers/lottery_provider.dart';
import 'features/kyc/providers/kyc_provider.dart';
import 'admin_features/admin_auth/providers/admin_auth_provider.dart';
import 'admin_features/admin_dashboard/providers/admin_dashboard_provider.dart';
import 'admin_features/fraud_detection/providers/fraud_provider.dart';
import 'admin_features/group_management/providers/group_management_provider.dart';
import 'admin_features/transactions/providers/transaction_provider.dart';
import 'admin_features/reports/providers/reports_provider.dart';
import 'admin_features/settings/providers/settings_provider.dart';
import 'admin_features/user_management/providers/user_management_provider.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  runApp(const ChitPrimeApp());
}

class ChitPrimeApp extends StatelessWidget {
  const ChitPrimeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Repositories
        Provider(create: (_) => AuthRepository()),
        Provider(create: (_) => GroupRepository()),
        Provider(create: (_) => PaymentRepository()),
        Provider(create: (_) => AuctionRepository()),
        Provider(create: (_) => NotificationRepository()),
        // Member providers
        ChangeNotifierProvider(create: (ctx) => AuthProvider(ctx.read<AuthRepository>())),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (ctx) => GroupProvider(ctx.read<GroupRepository>())),
        ChangeNotifierProvider(create: (ctx) => PaymentProvider(ctx.read<PaymentRepository>())),
        ChangeNotifierProvider(create: (ctx) => AuctionProvider(ctx.read<AuctionRepository>())),
        ChangeNotifierProvider(create: (_) => CreditScoreProvider()),
        ChangeNotifierProvider(create: (ctx) => NotificationProvider(ctx.read<NotificationRepository>())),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => LotteryProvider()),
        ChangeNotifierProvider(create: (_) => KycProvider()),
        // Admin providers
        ChangeNotifierProvider(create: (_) => AdminAuthProvider(AuthRepository())),
        ChangeNotifierProvider(create: (_) => AdminDashboardProvider()),
        ChangeNotifierProvider(create: (_) => FraudProvider()),
        ChangeNotifierProvider(create: (_) => GroupManagementProvider()),
        ChangeNotifierProvider(create: (_) => TransactionProvider(PaymentRepository())),
        ChangeNotifierProvider(create: (_) => ReportsProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => UserManagementProvider()),
      ],
      child: Consumer2<AuthProvider, AdminAuthProvider>(
        builder: (context, auth, adminAuth, _) {
          return MaterialApp.router(
            title: 'CHITPRIME',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            routerConfig: AppRoutes.userRouter(auth, adminAuth),
          );
        },
      ),
    );
  }
}
