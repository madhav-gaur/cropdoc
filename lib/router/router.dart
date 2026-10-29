import 'package:cropdoc/router/routes.dart';
import 'package:cropdoc/screens/app.dart';
import 'package:cropdoc/screens/signin.dart';
import 'package:cropdoc/screens/splash.dart';
import 'package:cropdoc/screens/signup.dart';
import 'package:cropdoc/screens/otp_verification.dart';
import 'package:cropdoc/services/auth_service.dart';
import 'package:go_router/go_router.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  redirect: (context, state) {
    final path = state.uri.path;
    final isAuthenticated = AuthSession.isAuthenticated;

    // Do not redirect away from splash during app startup
    if (path == AppRoutes.splash) {
      return null;
    }

    final isAuthRoute =
        path == AppRoutes.signin ||
        path == AppRoutes.signup ||
        path == AppRoutes.otpVerification;
    if (!isAuthenticated && !isAuthRoute) return AppRoutes.signin;
    if (isAuthenticated && isAuthRoute) return AppRoutes.home;
    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(path: AppRoutes.home, builder: (context, state) => const App()),
    GoRoute(
      path: AppRoutes.signup,
      builder: (context, state) => const Signup(),
    ),
    GoRoute(
      path: AppRoutes.otpVerification,
      builder: (context, state) {
        final extra = state.extra;
        if (extra is RegistrationData) {
          return OtpVerification(
            email: extra.email,
            fullName: extra.fullName,
            password: extra.password,
          );
        } else if (extra is Map) {
          return OtpVerification(
            email: (extra['email'] ?? '').toString(),
            fullName: extra['fullName']?.toString(),
            password: extra['password']?.toString(),
          );
        } else if (extra is String) {
          return OtpVerification(email: extra);
        }
        return const OtpVerification();
      },
    ),
    GoRoute(
      path: AppRoutes.signin,
      builder: (context, state) => const SignIn(),
    ),
  ],
);
