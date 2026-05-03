import 'package:go_router/go_router.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/role_selection_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/otp_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/groups/screens/groups_screen.dart';
import '../../features/groups/screens/join_by_code_screen.dart';
import '../../features/groups/screens/group_detail_screen.dart';
import '../../features/payments/screens/payment_screen.dart';
import '../../features/payments/screens/payment_success_screen.dart';
import '../../features/auctions/screens/auction_screen.dart';
import '../../features/credit_score/screens/credit_score_screen.dart';
import '../../features/notifications/screens/notifications_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/profile/screens/edit_profile_screen.dart';
import '../../features/chat/screens/group_chat_screen.dart';
import '../../features/lottery/screens/lottery_screen.dart';
import '../../features/kyc/screens/kyc_screen.dart';
import '../../admin_features/admin_auth/providers/admin_auth_provider.dart';
import '../../admin_features/admin_auth/screens/admin_login_screen.dart';
import '../../admin_features/admin_dashboard/screens/admin_main_screen.dart';

class AppRoutes {
  static const roleSelection = '/role-selection';
  static const splash = '/';
  static const login = '/login';
  static const otp = '/otp';
  static const register = '/register';
  static const dashboard = '/dashboard';
  static const groups = '/groups';
  static const groupDetail = '/groups/:id';
  static const payment = '/payment/:groupId';
  static const paymentSuccess = '/payment-success';
  static const auction = '/auction/:groupId';
  static const winner = '/winner/:auctionId';
  static const creditScore = '/credit-score';
  static const notifications = '/notifications';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const chat = '/chat/:groupId';
  static const lottery = '/lottery/:groupId';
  static const joinByCode = '/join-code';
  static const kyc = '/kyc';
  static const adminLogin = '/admin/login';
  static const adminDashboard = '/admin/dashboard';

  static GoRouter userRouter(AuthProvider auth, AdminAuthProvider adminAuth) => GoRouter(
        initialLocation: splash,
        redirect: (context, state) {
          final userIsAuth = auth.isAuthenticated;
          final adminIsAuth = adminAuth.isAuthenticated;
          final loc = state.matchedLocation;

          // If admin is logged in, redirect to admin dashboard
          if (adminIsAuth && !loc.startsWith('/admin')) {
            return adminDashboard;
          }

          // If user is logged in and trying to access admin routes, redirect to user dashboard
          if (userIsAuth && adminIsAuth && loc.startsWith('/admin') && loc != adminDashboard) {
            return adminDashboard;
          }

          final isAuthRoute = loc == login || loc == otp || loc == register || loc == splash || loc == roleSelection;
          final isAdminRoute = loc.startsWith('/admin');

          // Handle user authentication
          if (!userIsAuth && !isAuthRoute && !isAdminRoute) return roleSelection;
          if (userIsAuth && (loc == login || loc == register || loc == splash || loc == roleSelection)) return dashboard;

          // Handle admin authentication
          if (isAdminRoute) {
            if (!adminIsAuth && loc != adminLogin) return adminLogin;
            if (adminIsAuth && loc == adminLogin) return adminDashboard;
          }

          return null;
        },
        routes: [
          GoRoute(path: splash, builder: (_, __) => const SplashScreen()),
          GoRoute(path: roleSelection, builder: (_, __) => const RoleSelectionScreen()),
          GoRoute(path: login, builder: (_, __) => const LoginScreen()),
          GoRoute(path: otp, builder: (_, s) => OtpScreen(phone: s.extra as String? ?? '')),
          GoRoute(path: register, builder: (_, __) => const RegisterScreen()),
          GoRoute(path: dashboard, builder: (_, __) => const DashboardScreen()),
          GoRoute(path: groups, builder: (_, __) => const GroupsScreen()),
          GoRoute(path: groupDetail, builder: (_, s) => GroupDetailScreen(groupId: s.pathParameters['id'] ?? '')),
          GoRoute(path: payment, builder: (_, s) => PaymentScreen(groupId: s.pathParameters['groupId'] ?? '')),
          GoRoute(path: paymentSuccess, builder: (_, s) => PaymentSuccessScreen(data: s.extra as Map<String, dynamic>?)),
          GoRoute(path: auction, builder: (_, s) => AuctionScreen(groupId: s.pathParameters['groupId'] ?? '')),
          GoRoute(path: creditScore, builder: (_, __) => const CreditScoreScreen()),
          GoRoute(path: notifications, builder: (_, __) => const NotificationsScreen()),
          GoRoute(path: profile, builder: (_, __) => const ProfileScreen()),
          GoRoute(path: editProfile, builder: (_, __) => const EditProfileScreen()),
          GoRoute(path: chat, builder: (_, s) => GroupChatScreen(groupId: s.pathParameters['groupId'] ?? '', groupName: s.extra as String? ?? 'Group Chat')),
          GoRoute(path: lottery, builder: (_, s) => LotteryScreen(groupId: s.pathParameters['groupId'] ?? '')),
          GoRoute(path: kyc, builder: (_, __) => const KycScreen()),
          GoRoute(path: joinByCode, builder: (_, __) => const JoinByCodeScreen()),
          // Admin routes
          GoRoute(path: adminLogin, builder: (_, __) => const AdminLoginScreen()),
          GoRoute(path: adminDashboard, builder: (_, __) => const AdminMainScreen()),
        ],
      );

  // Legacy method - kept for compatibility but not used
  static GoRouter adminRouter(AdminAuthProvider auth) => GoRouter(
        initialLocation: adminLogin,
        redirect: (context, state) {
          final isAuth = auth.isAuthenticated;
          if (!isAuth && state.matchedLocation != adminLogin) return adminLogin;
          if (isAuth && state.matchedLocation == adminLogin) return adminDashboard;
          return null;
        },
        routes: [
          GoRoute(path: adminLogin, builder: (_, __) => const AdminLoginScreen()),
          GoRoute(path: adminDashboard, builder: (_, __) => const AdminMainScreen()),
        ],
      );
}
