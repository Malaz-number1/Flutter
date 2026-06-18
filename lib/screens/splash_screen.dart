import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:malaz_app/constants/app_colors.dart';
import 'package:malaz_app/constants/app_images.dart';
import 'package:malaz_app/helpers/shared_prefs.dart';
import 'package:malaz_app/providers/auth_provider.dart';
import 'package:malaz_app/services/api_service.dart';
import 'package:malaz_app/utils/user_error_messages.dart';
import 'package:malaz_app/screens/login_screen.dart';
import 'package:malaz_app/screens/home_screen.dart';
import 'package:malaz_app/screens/onboarding_screen_1.dart';
import 'package:provider/provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const double _designWidth = 393;
  static const double _designHeight = 852;
  static const double _logoSize = 260;
  static const double _buttonHeight = 40;

  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  String? _statusMessage;
  bool _canRetry = false;
  bool _isCheckingSession = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _controller.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (SharedPrefs.isLoggedIn) {
        _checkAndNavigate();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _screenScale(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final widthScale = (screenSize.width / _designWidth).clamp(0.82, 1.0);
    final heightScale = (screenSize.height / _designHeight).clamp(0.78, 1.0);
    return widthScale < heightScale ? widthScale : heightScale;
  }

  Future<void> _checkAndNavigate() async {
    if (_isCheckingSession) {
      return;
    }

    setState(() {
      _isCheckingSession = true;
      _statusMessage = null;
      _canRetry = false;
    });

    try {
      final hasRegistered = SharedPrefs.hasRegistered;
      final isLoggedIn = SharedPrefs.isLoggedIn;

      Widget nextScreen;

      if (!hasRegistered) {
        nextScreen = const OnboardingScreen1();
      } else if (!isLoggedIn) {
        nextScreen = const LoginScreen();
      } else {
        if (!mounted) {
          return;
        }

        final authProvider = context.read<AuthProvider>();
        final isTokenValid = await authProvider.validateStoredToken();

        if (!isTokenValid) {
          nextScreen = const LoginScreen();
        } else {
          nextScreen = const HomeScreen();
        }
      }

      if (!mounted) {
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => nextScreen),
      );
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _statusMessage = UserErrorMessages.fromApiException(error);
        _canRetry = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isCheckingSession = false;
        });
      }
    }
  }

  void _goToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: scaled(28)),
              child: Column(
                children: [
                  SizedBox(height: scaled(58)),
                  _buildSafetyBadge(scale),
                  const Spacer(flex: 2),
                  Image.asset(
                    AppImages.splashLogo,
                    width: scaled(_logoSize),
                    height: scaled(_logoSize),
                    fit: BoxFit.contain,
                  ),
                  SizedBox(height: scaled(6)),
                  Text(
                    'ملاذ',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      color: AppColors.splashButton,
                      fontSize: scaled(35),
                      height: 1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: scaled(2)),
                  Text(
                    'تطبيق الأمان الذكي لأطفالك',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      color: AppColors.registerTitle,
                      fontSize: scaled(18),
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(flex: 2),
                  if (_statusMessage == null)
                    _buildSplashActions(
                      primaryLabel: 'ابدأ الآن',
                      primaryTap: _isCheckingSession ? null : _checkAndNavigate,
                      scale: scale,
                    )
                  else
                    _buildStatusActions(scale),
                  SizedBox(height: scaled(92)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSafetyBadge(double scale) {
    double scaled(double value) => value * scale;

    return Container(
      height: scaled(21),
      padding: EdgeInsetsDirectional.only(
        start: scaled(13),
        end: scaled(8),
      ),
      decoration: BoxDecoration(
        color: AppColors.splashBadgeBackground,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'آمن ومحمي بالكامل',
            style: GoogleFonts.cairo(
              color: const Color(0xFF1DAA67),
              fontSize: scaled(12),
              height: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(width: scaled(7)),
          Icon(
            Icons.shield_outlined,
            color: AppColors.splashButton,
            size: scaled(19),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusActions(double scale) {
    double scaled(double value) => value * scale;

    return Column(
      children: [
        Text(
          _statusMessage!,
          textAlign: TextAlign.center,
          style: GoogleFonts.cairo(
            color: AppColors.registerTitle,
            fontSize: scaled(14),
            height: 1.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: scaled(16)),
        if (_canRetry)
          _buildPrimaryButton(
            label: 'إعادة المحاولة',
            onTap: _isCheckingSession ? null : _checkAndNavigate,
            scale: scale,
          ),
      ],
    );
  }

  Widget _buildSplashActions({
    required String primaryLabel,
    required VoidCallback? primaryTap,
    required double scale,
  }) {
    double scaled(double value) => value * scale;

    return Column(
      children: [
        _buildPrimaryButton(
          label: primaryLabel,
          onTap: primaryTap,
          scale: scale,
        ),
        SizedBox(height: scaled(9)),
        TextButton(
          onPressed: _goToLogin,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.splashButton,
            minimumSize: Size(scaled(160), scaled(28)),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            'تسجيل الدخول',
            style: GoogleFonts.cairo(
              fontSize: scaled(16),
              height: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required VoidCallback? onTap,
    required double scale,
  }) {
    double scaled(double value) => value * scale;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaled(5)),
        child: Ink(
          height: scaled(_buttonHeight),
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.splashButton,
            borderRadius: BorderRadius.circular(scaled(5)),
            boxShadow: [
              BoxShadow(
                color: AppColors.splashButton.withValues(alpha: 0.28),
                blurRadius: scaled(14),
                offset: Offset(0, scaled(8)),
              ),
            ],
          ),
          child: Center(
            child: _isCheckingSession
                ? SizedBox(
                    height: scaled(20),
                    width: scaled(20),
                    child: const CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.4,
                    ),
                  )
                : Text(
                    label,
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: scaled(15),
                      height: 1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
