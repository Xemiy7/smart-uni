import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../utils/page_transitions.dart';
import '../screens/admin/admin_announcements_screen.dart';
import '../screens/admin/admin_broadcast_screen.dart';
import '../screens/admin/superadmin_management_screen.dart';
import '../screens/admin/admin_dashboard.dart';
import '../screens/admin/admin_transactions_screen.dart';
import '../screens/admin/admin_upload_screen.dart';
import '../screens/admin/admin_users_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/onboarding_screen.dart';
import '../screens/auth/pin_setup_screen.dart';
import '../screens/auth/registration_pending_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/auth/signup_success_screen.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/staff/choose_recipient_screen.dart';
import '../screens/staff/staff_dashboard.dart';
import '../screens/staff/staff_message_screen.dart';
import '../screens/student/announcements_screen.dart';
import '../screens/student/complete_student_profile_screen.dart';
import '../screens/student/change_password_screen.dart';
import '../screens/student/change_pin_screen.dart';
import '../screens/student/saved_files_screen.dart';
import '../screens/student/settings_screen.dart';
import '../screens/student/social_card_screen.dart';
import '../screens/student/social_friends_screen.dart';
import '../screens/student/social_scan_screen.dart';
import '../screens/student/terms_privacy_screen.dart';
import '../screens/student/theme_screen.dart';
import '../screens/student/upload_file_screen.dart';
import '../screens/student/department_search_screen.dart';
import '../screens/student/edit_profile_screen.dart';
import '../screens/student/feeding_menu_screen.dart';
import '../screens/student/feeding_receipts_screen.dart';
import '../screens/student/feeding_pin_screen.dart';
import '../screens/student/feeding_qr_screen.dart';
import '../screens/student/feeding_screen.dart';
import '../screens/student/payment_amount_screen.dart';
import '../screens/student/profile_screen.dart';
import '../screens/student/qr_scan_screen.dart';
import '../screens/student/set_amount_screen.dart';
import '../screens/student/student_dashboard.dart';
import '../screens/student/transfer_amount_screen.dart';
import '../screens/student/transfer_pin_screen.dart';
import '../screens/student/transfer_qr_screen.dart';
import '../screens/student/transfer_scan_screen.dart';
import '../screens/student/transaction_detail_screen.dart';
import '../screens/student/transaction_pin_screen.dart';
import '../screens/student/wallet_screen.dart';
import '../screens/vendor/vendor_scan_balance_screen.dart';
import '../screens/vendor/vendor_dashboard.dart';
import '../screens/vendor/vendor_qr_screen.dart';
import '../screens/vendor/vendor_set_price_screen.dart';
import '../screens/vendor/vendor_transaction_detail.dart';
import '../screens/vendor/vendor_wallet_screen.dart';

class AppRouter {
  AppRouter._();

  static Route<T> _tab<T>(Widget page, RouteSettings settings) =>
      AppPageTransitions.tabRoute(page, settings);

  static Route<T> _push<T>(Widget page, RouteSettings settings) =>
      AppPageTransitions.pushRoute(page, settings);

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppConstants.splash:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case AppConstants.onboarding:
        return MaterialPageRoute(builder: (_) => const OnboardingScreen());
      case AppConstants.login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case AppConstants.signup:
        return MaterialPageRoute(builder: (_) => const SignUpScreen());
      case AppConstants.signupSuccess:
        return MaterialPageRoute(builder: (_) => const SignUpSuccessScreen());
      case AppConstants.registrationPending:
        return MaterialPageRoute(
          builder: (_) => const RegistrationPendingScreen(),
        );
      case AppConstants.pinSetup:
        return MaterialPageRoute(builder: (_) => const PinSetupScreen());
      case AppConstants.studentDashboard:
        return _tab(const StudentDashboard(), settings);
      case AppConstants.studentFeeding:
        return _tab(const FeedingScreen(), settings);
      case AppConstants.paymentAmount:
        return MaterialPageRoute(
          builder: (_) => PaymentAmountScreen(
            arguments: _routeArgs(settings),
          ),
        );
      case AppConstants.studentWallet:
        return MaterialPageRoute(builder: (_) => const WalletScreen());
      case AppConstants.studentQrScan:
      case AppConstants.scanVerification:
        return MaterialPageRoute(builder: (_) => const QRScanScreen());
      case AppConstants.studentProfile:
        return _tab(const ProfileScreen(), settings);
      case AppConstants.studentAnnouncements:
        return _tab(const AnnouncementsScreen(), settings);
      case AppConstants.studentSetAmount:
        return MaterialPageRoute(builder: (_) => const SetAmountScreen());
      case AppConstants.studentFeedingReceipts:
        return MaterialPageRoute(builder: (_) => const FeedingReceiptsScreen());
      case AppConstants.studentFeedingPin:
        final args = _routeArgs(settings);
        return MaterialPageRoute(
          builder: (_) => FeedingPinScreen(
            vendorId: _vendorIdFromArgs(args),
            restaurantName:
                args['restaurantName']?.toString() ?? 'Restaurant',
            amount: double.tryParse(args['amount']?.toString() ?? '0') ?? 0,
          ),
        );
      case AppConstants.studentFeedingQr:
        final qrArgs = _routeArgs(settings);
        return MaterialPageRoute(
          builder: (_) => FeedingQrScreen(
            vendorName: qrArgs['vendorName']?.toString() ?? 'Restaurant',
            amount: double.tryParse(qrArgs['amount']?.toString() ?? '0') ?? 0,
            sessionId: qrArgs['sessionId']?.toString() ?? '',
            qrPayload: qrArgs['qrPayload']?.toString() ?? '',
            referenceNo: qrArgs['referenceNo']?.toString() ?? '',
          ),
        );
      case AppConstants.studentTransferAmount:
        final limitArgs = _routeArgs(settings);
        return MaterialPageRoute(
          builder: (_) => TransferAmountScreen(
            remainingToday:
                double.tryParse(limitArgs['remainingToday']?.toString() ?? '7000') ??
                    7000,
          ),
        );
      case AppConstants.studentTransferPin:
        final pinArgs = _routeArgs(settings);
        return MaterialPageRoute(
          builder: (_) => TransferPinScreen(
            amount: double.tryParse(pinArgs['amount']?.toString() ?? '0') ?? 0,
          ),
        );
      case AppConstants.studentTransferQr:
        final transferQrArgs = _routeArgs(settings);
        return MaterialPageRoute(
          builder: (_) => TransferQrScreen(
            amount:
                double.tryParse(transferQrArgs['amount']?.toString() ?? '0') ?? 0,
            sessionId: transferQrArgs['sessionId']?.toString() ?? '',
            qrPayload: transferQrArgs['qrPayload']?.toString() ?? '',
            referenceNo: transferQrArgs['referenceNo']?.toString() ?? '',
          ),
        );
      case AppConstants.studentTransferScan:
        return MaterialPageRoute(builder: (_) => const TransferScanScreen());
      case AppConstants.studentTransactionPin:
        return MaterialPageRoute(builder: (_) => const TransactionPinScreen());
      case AppConstants.studentTransactionDetail:
        final txnArgs = _routeArgs(settings);
        return MaterialPageRoute(
          builder: (_) => TransactionDetailScreen(transaction: txnArgs),
        );
      case AppConstants.departmentSearch:
        return MaterialPageRoute(
          builder: (_) => const DepartmentSearchScreen(),
        );
      case AppConstants.feedingMenu:
        return MaterialPageRoute(builder: (_) => const FeedingMenuScreen());
      case AppConstants.completeStudentProfile:
        return MaterialPageRoute(
          builder: (context) => CompleteStudentProfileScreen(
            initialProfile:
                (ModalRoute.of(context)?.settings.arguments as Map?)
                    ?.cast<String, dynamic>() ??
                {},
          ),
        );
      case AppConstants.editProfile:
        return MaterialPageRoute(
          builder: (context) => EditProfileScreen(
            profile:
                (ModalRoute.of(context)?.settings.arguments as Map?)
                    ?.cast<String, String>() ??
                {},
          ),
        );
      case AppConstants.settings:
        return _push(
          SettingsScreen(profile: _routeArgs(settings)),
          settings,
        );
      case AppConstants.termsPrivacy:
        return _push(const TermsPrivacyScreen(), settings);
      case AppConstants.themeSettings:
        return _push(const ThemeScreen(), settings);
      case AppConstants.changePassword:
        return _push(const ChangePasswordScreen(), settings);
      case AppConstants.changePin:
        return _push(const ChangePinScreen(), settings);
      case AppConstants.uploadFile:
        return _push(const UploadFileScreen(), settings);
      case AppConstants.savedFiles:
        return _push(const SavedFilesScreen(), settings);
      case AppConstants.socialCard:
        return _push(const SocialCardScreen(), settings);
      case AppConstants.socialScan:
        return _push(const SocialScanScreen(), settings);
      case AppConstants.socialFriends:
        return _push(const SocialFriendsScreen(), settings);
      case AppConstants.superadminManagement:
        return _push(const SuperadminManagementScreen(), settings);
      case AppConstants.vendorDashboard:
        return _tab(const VendorDashboard(), settings);
      case AppConstants.vendorScanBalance:
        return _tab(const VendorScanBalanceScreen(), settings);
      case AppConstants.vendorWallet:
        return MaterialPageRoute(builder: (_) => const VendorWalletScreen());
      case AppConstants.vendorQr:
        return MaterialPageRoute(builder: (_) => const VendorQRScreen());
      case AppConstants.vendorSetPrice:
        return MaterialPageRoute(builder: (_) => const VendorSetPriceScreen());
      case AppConstants.vendorTransactionDetail:
        return MaterialPageRoute(
          builder: (_) => VendorTransactionDetail(transaction: const {}),
        );

      case AppConstants.vendorProfile:
        return _tab(const ProfileScreen(), settings);
      case AppConstants.adminDashboard:
        return MaterialPageRoute(builder: (_) => const AdminDashboard());
      case AppConstants.adminUsers:
        return MaterialPageRoute(builder: (_) => const AdminUsersScreen());
      case AppConstants.adminAnnouncements:
        return MaterialPageRoute(
          builder: (_) => const AdminAnnouncementsScreen(),
        );
      case AppConstants.adminUpload:
        return MaterialPageRoute(builder: (_) => const AdminUploadScreen());
      case AppConstants.adminTransactions:
        return MaterialPageRoute(
          builder: (_) => const AdminTransactionsScreen(),
        );
      case AppConstants.adminBroadcast:
        return MaterialPageRoute(builder: (_) => const AdminBroadcastScreen());
      case AppConstants.adminProfile:
        return MaterialPageRoute(builder: (_) => const ProfileScreen());
      case AppConstants.staffDashboard:
        return _tab(const StaffDashboard(), settings);
      case AppConstants.staffMessages:
        return _push(const StaffMessageScreen(), settings);
      case AppConstants.chooseRecipient:
        return _tab(const ChooseRecipientScreen(), settings);
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Page Not Found')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('404 - Page not found'),
                  const SizedBox(height: 16),
                  Builder(
                    builder: (ctx) => ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Go Back'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    }
  }

  static Map<String, dynamic> _routeArgs(RouteSettings settings) {
    final raw = settings.arguments;
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return {};
  }

  static String _vendorIdFromArgs(Map<String, dynamic> args) {
    for (final key in ['vendorId', 'vendor_id', 'id']) {
      final value = args[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return '';
  }
}
