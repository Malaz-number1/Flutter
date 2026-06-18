import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
import '../constants/app_images.dart';
import '../helpers/shared_prefs.dart';
import '../providers/auth_provider.dart';
import 'home_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  static const Color _screenBackground = AppColors.registerScreenBackground;
  static const Color _surfaceColor = AppColors.registerSurface;
  static const Color _fieldBackground = AppColors.registerSurface;
  static const Color _fieldBorderColor = AppColors.registerSoftBorder;
  static const Color _fieldHintColor = AppColors.registerMutedText;
  static const Color _iconColor = AppColors.registerIcon;
  static const Color _buttonColor = AppColors.splashButton;

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isPasswordObscured = true;

  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _logoController;

  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<Offset> _logoSlideAnimation;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
    );

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _logoSlideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOutCubic),
    );

    _logoController.forward();
    Future.delayed(const Duration(milliseconds: 80), _fadeController.forward);
    Future.delayed(const Duration(milliseconds: 160), _slideController.forward);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _redirectIfLoggedIn();
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    _logoController.dispose();
    super.dispose();
  }

  double _screenScale(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final widthScale = (screenSize.width / 393).clamp(0.86, 1.0).toDouble();
    final heightScale = (screenSize.height / 852).clamp(0.8, 1.0).toDouble();
    return widthScale < heightScale ? widthScale : heightScale;
  }

  void _redirectIfLoggedIn() {
    if (!mounted || !SharedPrefs.isLoggedIn) {
      return;
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
      (route) => false,
    );
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    final success = await authProvider.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (success && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
        (route) => false,
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authProvider.errorMessage ?? 'حدث خطأ أثناء تسجيل الدخول',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  Future<void> _handleGoogleSignIn() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final selectedEmail = await authProvider.pickGoogleAccountEmail();

    if (!mounted) {
      return;
    }

    if (selectedEmail != null && selectedEmail.isNotEmpty) {
      setState(() {
        _emailController.text = selectedEmail;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم اختيار حساب Google. أكملي كلمة المرور ثم سجلي الدخول.',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      return;
    }

    if (authProvider.errorMessage == null) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          authProvider.errorMessage!,
          textAlign: TextAlign.center,
          style: GoogleFonts.cairo(),
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Scaffold(
      backgroundColor: _screenBackground,
      body: SafeArea(
        child: Consumer<AuthProvider>(
          builder: (context, authProvider, child) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = constraints.maxWidth < 520
                    ? constraints.maxWidth
                    : scaled(390);

                return SingleChildScrollView(
                  padding: EdgeInsets.zero,
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: Center(
                      child: SizedBox(
                        width: cardWidth,
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHeader(scale),
                              _buildFormSurface(
                                scale: scale,
                                isLoading: authProvider.isLoading,
                              ),
                              _buildFooter(scale),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(double scale) {
    double scaled(double value) => value * scale;

    return SlideTransition(
      position: _logoSlideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            scaled(24),
            scaled(58),
            scaled(24),
            scaled(32),
          ),
          child: Column(
            children: [
              Container(
                width: scaled(58),
                height: scaled(58),
                decoration: const BoxDecoration(
                  color: Color(0xFFE8EEFF),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  size: scaled(28),
                  color: _buttonColor,
                ),
              ),
              SizedBox(height: scaled(22)),
              Text(
                'أهلاً بك',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: scaled(28),
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                  color: AppColors.registerTitle,
                ),
              ),
              SizedBox(height: scaled(10)),
              Text(
                'سجل دخولك للمتابعة',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: scaled(12.5),
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: AppColors.registerMutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormSurface({
    required double scale,
    required bool isLoading,
  }) {
    double scaled(double value) => value * scale;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        scaled(24),
        scaled(31),
        scaled(24),
        scaled(52),
      ),
      decoration: const BoxDecoration(
        color: _surfaceColor,
      ),
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildLabeledTextField(
                label: 'اسم المستخدم',
                controller: _emailController,
                hint: 'بسملة محمد',
                icon: Icons.person_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'اسم المستخدم مطلوب';
                  }
                  return null;
                },
              ),
              SizedBox(height: scaled(19)),
              _buildLabeledTextField(
                label: 'كلمة المرور',
                controller: _passwordController,
                hint: '************',
                icon: Icons.lock_outline_rounded,
                isPassword: true,
                obscureText: _isPasswordObscured,
                onTogglePasswordVisibility: () {
                  setState(() {
                    _isPasswordObscured = !_isPasswordObscured;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'كلمة المرور مطلوبة';
                  }
                  return null;
                },
              ),
              SizedBox(height: scaled(14)),
              Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'استرجاع كلمة المرور - قريباً',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(),
                        ),
                        backgroundColor: AppColors.primary,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    );
                  },
                  child: Text(
                    'هل نسيت كلمة المرور؟',
                    style: GoogleFonts.cairo(
                      fontSize: scaled(12.5),
                      fontWeight: FontWeight.w800,
                      color: _buttonColor,
                    ),
                  ),
                ),
              ),
              SizedBox(height: scaled(24)),
              _buildLoginButton(
                scale: scale,
                isLoading: isLoading,
              ),
              SizedBox(height: scaled(28)),
              _buildDivider(scale),
              SizedBox(height: scaled(22)),
              _buildGoogleButton(scale, isLoading),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoginButton({
    required double scale,
    required bool isLoading,
  }) {
    double scaled(double value) => value * scale;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(scaled(7)),
        onTap: isLoading ? null : _handleLogin,
        child: Ink(
          height: scaled(48),
          decoration: BoxDecoration(
            color: _buttonColor,
            borderRadius: BorderRadius.circular(scaled(7)),
            boxShadow: [
              BoxShadow(
                color: _buttonColor.withValues(alpha: 0.24),
                blurRadius: scaled(16),
                offset: Offset(0, scaled(8)),
              ),
            ],
          ),
          child: Center(
            child: isLoading
                ? SizedBox(
                    height: scaled(22),
                    width: scaled(22),
                    child: const CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : Text(
                    'تسجيل الدخول',
                    style: GoogleFonts.cairo(
                      fontSize: scaled(15),
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildDivider(double scale) {
    double scaled(double value) => value * scale;

    return Row(
      children: [
        Expanded(
          child: Container(
            height: scaled(1),
            color: AppColors.registerSoftBorder,
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: scaled(14)),
          child: Text(
            'أو من خلال',
            style: GoogleFonts.cairo(
              fontSize: scaled(12),
              fontWeight: FontWeight.w700,
              color: AppColors.registerMutedText,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: scaled(1),
            color: AppColors.registerSoftBorder,
          ),
        ),
      ],
    );
  }

  Widget _buildGoogleButton(double scale, bool isLoading) {
    double scaled(double value) => value * scale;

    return Container(
      height: scaled(42),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(scaled(7)),
        border: Border.all(
          color: AppColors.registerSoftBorder,
          width: scaled(1.2),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(scaled(7)),
          onTap: isLoading ? null : _handleGoogleSignIn,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                AppImages.googleLogo,
                width: scaled(18),
                height: scaled(18),
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    Icons.g_mobiledata,
                    size: scaled(24),
                    color: AppColors.primary,
                  );
                },
              ),
              SizedBox(width: scaled(8)),
              Text(
                'المتابعة عبر جوجل',
                style: GoogleFonts.cairo(
                  fontSize: scaled(13),
                  fontWeight: FontWeight.w800,
                  color: AppColors.registerTitle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(double scale) {
    double scaled(double value) => value * scale;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        scaled(24),
        scaled(30),
        scaled(24),
        scaled(34),
      ),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(scaled(22)),
        ),
      ),
      child: GestureDetector(
        onTap: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const RegisterScreen()),
          );
        },
        child: RichText(
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          text: TextSpan(
            style: GoogleFonts.cairo(
              fontSize: scaled(12.5),
              color: const Color(0xFFB0AFC2),
              fontWeight: FontWeight.w700,
            ),
            children: [
              const TextSpan(text: 'ليس لديك حساب؟ '),
              TextSpan(
                text: 'إنشاء حساب',
                style: GoogleFonts.cairo(
                  fontSize: scaled(12.5),
                  color: _buttonColor,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabeledTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    bool isPassword = false,
    bool obscureText = false,
    VoidCallback? onTogglePasswordVisibility,
    String? Function(String?)? validator,
  }) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: EdgeInsets.only(right: scaled(4), bottom: scaled(5)),
          child: Text(
            label,
            textAlign: TextAlign.right,
            style: GoogleFonts.cairo(
              fontSize: scaled(12),
              fontWeight: FontWeight.w800,
              color: AppColors.registerTitle,
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: isPassword && obscureText,
          textAlign: TextAlign.right,
          textDirection: TextDirection.rtl,
          style: GoogleFonts.cairo(
            fontSize: scaled(12.5),
            fontWeight: FontWeight.w700,
            color: AppColors.registerTitle,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.cairo(
              fontSize: scaled(12.5),
              color: _fieldHintColor,
              fontWeight: FontWeight.w700,
            ),
            suffixIconConstraints: BoxConstraints(
              minWidth: scaled(40),
              minHeight: scaled(40),
            ),
            suffixIcon: Padding(
              padding: EdgeInsetsDirectional.only(
                end: scaled(12),
                start: scaled(4),
              ),
              child: Icon(
                icon,
                color: _iconColor,
                size: scaled(18),
              ),
            ),
            prefixIconConstraints: isPassword
                ? BoxConstraints(
                    minWidth: scaled(40),
                    minHeight: scaled(40),
                  )
                : null,
            prefixIcon: isPassword
                ? IconButton(
                    padding: EdgeInsetsDirectional.only(
                      start: scaled(8),
                      end: scaled(8),
                    ),
                    icon: Icon(
                      obscureText
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: _iconColor,
                      size: scaled(18),
                    ),
                    onPressed: onTogglePasswordVisibility,
                  )
                : null,
            filled: true,
            fillColor: _fieldBackground,
            contentPadding: EdgeInsets.symmetric(
              horizontal: scaled(14),
              vertical: scaled(10),
            ),
            border: _fieldBorder(scale, _fieldBorderColor),
            enabledBorder: _fieldBorder(scale, _fieldBorderColor),
            focusedBorder: _fieldBorder(scale, AppColors.primary, width: 1.4),
            errorBorder: _fieldBorder(scale, AppColors.error),
            focusedErrorBorder: _fieldBorder(scale, AppColors.error),
          ),
          validator: validator,
        ),
      ],
    );
  }

  OutlineInputBorder _fieldBorder(
    double scale,
    Color color, {
    double width = 1.2,
  }) {
    double scaled(double value) => value * scale;

    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(scaled(7)),
      borderSide: BorderSide(
        color: color,
        width: scaled(width),
      ),
    );
  }
}
