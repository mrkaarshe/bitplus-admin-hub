import 'package:get/get.dart';

import '../../app.dart';
import '../modules/authenticate/bindings/login_binding.dart';
import '../modules/authenticate/views/login_view.dart';
import '../modules/bit_checkout/bindings/bit_checkout_binding.dart';
import '../modules/bit_checkout/views/bit_checkout_view.dart';
import '../modules/bit_exchange/bindings/bit_exchange_binding.dart';
import '../modules/bit_exchange/views/bit_exchange_view.dart';
import '../modules/bit_notifcation/bindings/bit_notifcation_binding.dart';
import '../modules/bit_notifcation/views/bit_notifcation_view.dart';
import '../modules/bit_transaction/bindings/bit_transaction_binding.dart';
import '../modules/bit_transaction/views/bit_transaction_view.dart';
import '../modules/bottom_navigation/bindings/bottom_navigation_binding.dart';
import '../modules/dashboard/bindings/dashboard_binding.dart';
import '../modules/dashboard/views/dashboard_view.dart';
import '../modules/home/bindings/home_binding.dart';
import '../modules/home/views/home_view.dart';
import '../modules/profile/bindings/profile_binding.dart';
import '../modules/profile/views/profile_view.dart';
import '../modules/sign_up/bindings/sign_up_binding.dart';
import '../modules/sign_up/views/sign_up_view.dart';
import '../modules/splash/bindings/splash_binding.dart';
import '../modules/splash/views/splash_view.dart';
import '../modules/start_up_page/bindings/start_up_page_binding.dart';
import '../modules/start_up_page/views/start_up_page_view.dart';

part 'app_routes.dart';

class AppPages {
  AppPages._();

  static const INITIAL = Routes.SPLASH;

  static final routes = [
    GetPage(
      name: _Paths.HOME,
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: _Paths.APP,
      page: () => App(),
      binding: BottomNavigationBinding(),
    ),
    GetPage(
      name: _Paths.DASHBOARD,
      page: () => const DashboardView(),
      binding: DashboardBinding(),
    ),
    GetPage(
      name: _Paths.SPLASH,
      page: () => const SplashView(),
      binding: SplashBinding(),
    ),
    GetPage(
      name: _Paths.LOGIN,
      page: () => const LoginView(),
      binding: LoginBinding(),
    ),
    GetPage(
      name: _Paths.PROFILE,
      page: () => const ProfileView(),
      binding: ProfileBinding(),
    ),
    GetPage(
      name: _Paths.BIT_TRANSACTION,
      page: () => BitTransactionView(),
      binding: BitTransactionBinding(),
    ),
    GetPage(
      name: _Paths.BIT_EXCHANGE,
      page: () => BitExchangeView(),
      binding: BitExchangeBinding(),
    ),
    GetPage(
      name: _Paths.BIT_NOTIFCATION,
      page: () => const BitNotifcationView(),
      binding: BitNotifcationBinding(),
    ),
    GetPage(
      name: _Paths.BIT_CHECKOUT,
      page: () => const BitCheckoutView(),
      binding: BitCheckoutBinding(),
    ),
    GetPage(
      name: _Paths.SIGN_UP,
      page: () => const SignUpView(),
      binding: SignUpBinding(),
    ),
    GetPage(
      name: _Paths.START_UP_PAGE,
      page: () => const StartUpPageView(),
      binding: StartUpPageBinding(),
    ),
  ];
}
