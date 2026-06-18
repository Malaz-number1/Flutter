import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:malaz_app/screens/login_screen.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
import '../constants/app_images.dart';
import '../helpers/shared_prefs.dart';
import '../providers/auth_provider.dart';
import 'add_child_screen.dart';
import 'home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  static const Color _screenBackground = AppColors.registerScreenBackground;
  static const Color _surfaceColor = AppColors.registerSurface;
  static const Color _fieldBackground = AppColors.registerSoftField;
  static const Color _fieldBorderColor = AppColors.registerSoftBorder;
  static const Color _fieldHintColor = AppColors.registerMutedText;
  static const Color _iconColor = AppColors.registerIcon;
  static const Color _buttonColor = AppColors.splashButton;

  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isPasswordObscured = true;
  bool _isConfirmPasswordObscured = true;
  bool _acceptedTerms = false;
  int _currentStep = 0;
  String? _selectedParentGender;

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
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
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

  void _goToPasswordStep() {
    if (_profileFormKey.currentState!.validate()) {
      setState(() {
        _currentStep = 1;
      });
    }
  }

  Future<void> _handleRegister() async {
    if (!_passwordFormKey.currentState!.validate()) {
      return;
    }

    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'يجب الموافقة على شروط الاستخدام وسياسة الخصوصية',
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
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    final success = await authProvider.register(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      parentGender: _selectedParentGender ?? '',
      password: _passwordController.text,
      confirmPassword: _confirmPasswordController.text,
    );

    if (success && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const AddChildScreen()),
        (route) => false,
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authProvider.errorMessage ?? 'حدث خطأ أثناء التسجيل',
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
        _currentStep = 0;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم اختيار حساب Google. أكملي بيانات التسجيل.',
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
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: SizedBox(
                        width: cardWidth,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                              ),
                              decoration: BoxDecoration(
                                color: _screenBackground,
                                borderRadius: BorderRadius.circular(scaled(22)),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildHeader(scale),
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 260),
                                    switchInCurve: Curves.easeOutCubic,
                                    switchOutCurve: Curves.easeInCubic,
                                    child: _currentStep == 0
                                        ? _buildProfileStep(scale)
                                        : _buildPasswordStep(
                                            scale: scale,
                                            isLoading: authProvider.isLoading,
                                          ),
                                  ),
                                ],
                              ),
                            ),
                          ],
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
          padding: EdgeInsets.only(
            top: scaled(58),
            left: scaled(24),
            right: scaled(24),
            bottom: scaled(33),
          ),
          child: Column(
            children: [
              _buildTopIndicator(scale),
              SizedBox(height: scaled(32)),
              Text(
                'أنشأ حسابك',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: scaled(27),
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                  color: AppColors.registerTitle,
                ),
              ),
              SizedBox(height: scaled(5)),
              Text(
                'ابدأ رحلة الأمان مع عائلتك اليوم',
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

  Widget _buildProfileStep(double scale) {
    double scaled(double value) => value * scale;

    return _buildSurface(
      key: const ValueKey('profile-step'),
      scale: scale,
      child: Form(
        key: _profileFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildLabeledTextField(
              label: 'الاسم الكامل',
              controller: _nameController,
              hint: 'بسملة محمد',
              icon: Icons.person_outline_rounded,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'الاسم مطلوب';
                }
                return null;
              },
            ),
            SizedBox(height: scaled(14)),
            _buildLabeledTextField(
              label: 'البريد الإلكتروني',
              controller: _emailController,
              hint: 'basmala@gmail.com',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'البريد الإلكتروني مطلوب';
                }
                if (!RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$')
                    .hasMatch(value.trim())) {
                  return 'البريد الإلكتروني غير صحيح';
                }
                return null;
              },
            ),
            SizedBox(height: scaled(14)),
            _buildLabeledTextField(
              label: 'رقم الموبايل',
              controller: _phoneController,
              hint: '01299999999',
              icon: Icons.call_outlined,
              keyboardType: TextInputType.phone,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'رقم الموبايل مطلوب';
                }
                return null;
              },
            ),
            SizedBox(height: scaled(14)),
            _buildGenderSelector(),
            SizedBox(height: scaled(24)),
            _buildPrimaryButton(
              scale: scale,
              text: 'التالي',
              onTap: _goToPasswordStep,
            ),
            SizedBox(height: scaled(18)),
            _buildLoginLink(scale),
          ],
        ),
      ),
    );
  }

  Widget _buildPasswordStep({
    required double scale,
    required bool isLoading,
  }) {
    double scaled(double value) => value * scale;

    return _buildSurface(
      key: const ValueKey('password-step'),
      scale: scale,
      child: Form(
        key: _passwordFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildLabeledTextField(
              label: 'كلمة المرور',
              controller: _passwordController,
              hint: '****************',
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
                if (value.length < 6) {
                  return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
                }
                return null;
              },
            ),
            SizedBox(height: scaled(14)),
            _buildLabeledTextField(
              label: 'تأكيد كلمة المرور',
              controller: _confirmPasswordController,
              hint: '****************',
              icon: Icons.lock_outline_rounded,
              isPassword: true,
              obscureText: _isConfirmPasswordObscured,
              onTogglePasswordVisibility: () {
                setState(() {
                  _isConfirmPasswordObscured = !_isConfirmPasswordObscured;
                });
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'تأكيد كلمة المرور مطلوب';
                }
                if (value != _passwordController.text) {
                  return 'كلمة المرور غير متطابقة';
                }
                return null;
              },
            ),
            SizedBox(height: scaled(13)),
            _buildTermsCheckbox(scale),
            SizedBox(height: scaled(18)),
            _buildGoogleButton(scale),
            SizedBox(height: scaled(16)),
            _buildPrimaryButton(
              scale: scale,
              text: 'أنشأ حسابك',
              isLoading: isLoading,
              onTap: _handleRegister,
            ),
            SizedBox(height: scaled(14)),
            TextButton(
              onPressed: isLoading
                  ? null
                  : () {
                      setState(() {
                        _currentStep = 0;
                      });
                    },
              child: Text(
                'تعديل البيانات',
                style: GoogleFonts.cairo(
                  fontSize: scaled(12),
                  fontWeight: FontWeight.w800,
                  color: _buttonColor,
                ),
              ),
            ),
            _buildLoginLink(scale),
          ],
        ),
      ),
    );
  }

  Widget _buildSurface({
    required Key key,
    required double scale,
    required Widget child,
  }) {
    double scaled(double value) => value * scale;

    return Container(
      key: key,
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        scaled(24),
        scaled(25),
        scaled(24),
        scaled(24),
      ),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(scaled(20)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.08),
            blurRadius: scaled(22),
            offset: Offset(0, scaled(-8)),
          ),
        ],
      ),
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: child,
        ),
      ),
    );
  }

  Widget _buildTopIndicator(double scale) {
    double scaled(double value) => value * scale;

    Widget indicatorLine(bool isActive) {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: scaled(35),
        height: scaled(4),
        decoration: BoxDecoration(
          color: isActive ? _buttonColor : AppColors.registerIndicatorInactive,
          borderRadius: BorderRadius.circular(999),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        indicatorLine(_currentStep == 1),
        SizedBox(width: scaled(8)),
        indicatorLine(_currentStep == 0),
      ],
    );
  }

  Widget _buildPrimaryButton({
    required double scale,
    required String text,
    required VoidCallback onTap,
    IconData? icon,
    bool isLoading = false,
  }) {
    double scaled(double value) => value * scale;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(scaled(7)),
        onTap: isLoading ? null : onTap,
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
                : Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(
                            icon,
                            color: Colors.white,
                            size: scaled(18),
                          ),
                          SizedBox(width: scaled(10)),
                        ],
                        Text(
                          text,
                          style: GoogleFonts.cairo(
                            fontSize: scaled(15),
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildTermsCheckbox(double scale) {
    double scaled(double value) => value * scale;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: InkWell(
        borderRadius: BorderRadius.circular(scaled(6)),
        onTap: () {
          setState(() {
            _acceptedTerms = !_acceptedTerms;
          });
        },
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: scaled(16),
              height: scaled(16),
              decoration: BoxDecoration(
                color: _acceptedTerms
                    ? AppColors.registerSuccessSoft
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(scaled(4)),
                border: Border.all(
                  color: _acceptedTerms
                      ? AppColors.registerSuccess
                      : AppColors.registerSoftBorder,
                  width: scaled(1.1),
                ),
              ),
              child: _acceptedTerms
                  ? Icon(
                      Icons.check_rounded,
                      color: AppColors.registerSuccess,
                      size: scaled(12),
                    )
                  : null,
            ),
            SizedBox(width: scaled(8)),
            Expanded(
              child: Text(
                'أوافق على شروط الاستخدام وسياسة الخصوصية',
                style: GoogleFonts.cairo(
                  fontSize: scaled(11.5),
                  fontWeight: FontWeight.w700,
                  color: AppColors.registerMutedText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ignore: unused_element
  Widget _buildTermsRow(double scale) {
    double scaled(double value) => value * scale;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Row(
        children: [
          Container(
            width: scaled(16),
            height: scaled(16),
            decoration: BoxDecoration(
              color: AppColors.registerSuccessSoft,
              borderRadius: BorderRadius.circular(scaled(4)),
              border: Border.all(
                color: AppColors.registerSuccess,
                width: scaled(1.1),
              ),
            ),
            child: Icon(
              Icons.check_rounded,
              color: AppColors.registerSuccess,
              size: scaled(12),
            ),
          ),
          SizedBox(width: scaled(8)),
          Expanded(
            child: Text(
              'أوافق على شروط الاستخدام وسياسة الخصوصية',
              style: GoogleFonts.cairo(
                fontSize: scaled(11.5),
                fontWeight: FontWeight.w700,
                color: AppColors.registerMutedText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoogleButton(double scale) {
    double scaled(double value) => value * scale;

    return Container(
      height: scaled(42),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(scaled(7)),
        border: Border.all(
          color: const Color(0xFFD9DDF6),
          width: scaled(1.2),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(scaled(7)),
          onTap: _handleGoogleSignIn,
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
                'التسجيل عبر جوجل',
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

  Widget _buildLoginLink(double scale) {
    double scaled(double value) => value * scale;

    return GestureDetector(
      onTap: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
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
            const TextSpan(text: 'لديك حساب بالفعل؟ '),
            TextSpan(
              text: 'تسجيل الدخول',
              style: GoogleFonts.cairo(
                fontSize: scaled(12.5),
                color: _buttonColor,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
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

  Widget _buildGenderSelector() {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return FormField<String>(
      initialValue: _selectedParentGender,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'نوع ولي الأمر مطلوب';
        }
        return null;
      },
      builder: (field) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Padding(
              padding: EdgeInsets.only(right: scaled(4), bottom: scaled(5)),
              child: Text(
                'نوع ولي الأمر',
                textAlign: TextAlign.right,
                style: GoogleFonts.cairo(
                  fontSize: scaled(12),
                  fontWeight: FontWeight.w800,
                  color: AppColors.registerTitle,
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.all(scaled(4)),
              decoration: BoxDecoration(
                color: _fieldBackground,
                borderRadius: BorderRadius.circular(scaled(7)),
                border: Border.all(
                  color: field.hasError ? AppColors.error : _fieldBorderColor,
                  width: scaled(1.2),
                ),
              ),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Row(
                  children: [
                    Expanded(
                      child: _buildGenderOption(
                        label: 'ذكر',
                        value: 'Male',
                        field: field,
                      ),
                    ),
                    SizedBox(width: scaled(8)),
                    Expanded(
                      child: _buildGenderOption(
                        label: 'أنثى',
                        value: 'Female',
                        field: field,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (field.hasError) ...[
              SizedBox(height: scaled(5)),
              Padding(
                padding: EdgeInsets.only(right: scaled(14)),
                child: Text(
                  field.errorText!,
                  textAlign: TextAlign.right,
                  style: GoogleFonts.cairo(
                    fontSize: scaled(11),
                    color: AppColors.error,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildGenderOption({
    required String label,
    required String value,
    required FormFieldState<String> field,
  }) {
    final isSelected = _selectedParentGender == value;
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Material(
      color: isSelected ? _buttonColor : Colors.transparent,
      borderRadius: BorderRadius.circular(scaled(5)),
      child: InkWell(
        borderRadius: BorderRadius.circular(scaled(5)),
        onTap: () {
          setState(() {
            _selectedParentGender = value;
          });
          field.didChange(value);
        },
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: scaled(8)),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: scaled(12.5),
                fontWeight: FontWeight.w800,
                color: isSelected ? Colors.white : _fieldHintColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
