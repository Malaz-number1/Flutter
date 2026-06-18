import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
import '../constants/app_images.dart';
import '../constants/app_strings.dart';
import '../models/child_mode.dart';
import '../providers/child_provider.dart';
import 'home_screen.dart';

class AddChildScreen extends StatefulWidget {
  final bool canSkip;

  const AddChildScreen({
    super.key,
    this.canSkip = true,
  });

  @override
  State<AddChildScreen> createState() => _AddChildScreenState();
}

class _AddChildScreenState extends State<AddChildScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _deviceIdController = TextEditingController();

  String _selectedGender = AppStrings.addChildGenderMale;
  ChildCondition? _selectedCondition;
  String? _selectedMonth;
  String? _selectedDay;
  String? _selectedYear;
  bool _showBirthDateError = false;
  bool _showConditionError = false;

  late final AnimationController _fadeController;
  late final AnimationController _slideController;
  late final AnimationController _logoController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _logoFadeAnimation;
  late final Animation<Offset> _logoSlideAnimation;

  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _logoFadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeIn),
    );
    _logoSlideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.22),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOutCubic),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
    );

    _logoController.forward();
    Future.delayed(const Duration(milliseconds: 140), _fadeController.forward);
    Future.delayed(
      const Duration(milliseconds: 180),
      _slideController.forward,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _deviceIdController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    _logoController.dispose();
    super.dispose();
  }

  double _screenScale(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final widthScale = (screenSize.width / 393).clamp(0.88, 1.0).toDouble();
    final heightScale = (screenSize.height / 852).clamp(0.82, 1.0).toDouble();
    return widthScale < heightScale ? widthScale : heightScale;
  }

  String? _getBirthDate() {
    if (_selectedYear != null &&
        _selectedMonth != null &&
        _selectedDay != null) {
      return '$_selectedYear-${_selectedMonth!.padLeft(2, '0')}-${_selectedDay!.padLeft(2, '0')}';
    }
    return null;
  }

  int _getGenderValue() {
    return _selectedGender == AppStrings.addChildGenderFemale ? 1 : 0;
  }

  List<String> get _yearOptions => List<String>.generate(
        80,
        (index) => (DateTime.now().year - index).toString(),
      );

  Future<void> _handleAddChild() async {
    final formIsValid = _formKey.currentState!.validate();
    final birthDate = _getBirthDate();
    final selectedCondition = _selectedCondition;

    setState(() {
      _showBirthDateError = birthDate == null;
      _showConditionError = selectedCondition == null;
    });

    if (!formIsValid || birthDate == null || selectedCondition == null) {
      return;
    }

    final childProvider = Provider.of<ChildProvider>(context, listen: false);
    final success = await childProvider.addChild(
      name: _nameController.text.trim(),
      birthDate: birthDate,
      gender: _getGenderValue(),
      deviceId: _deviceIdController.text.trim(),
      condition: selectedCondition,
    );

    if (success && mounted) {
      if (!widget.canSkip) {
        Navigator.pop(context, true);
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            childProvider.errorMessage ?? AppStrings.addChildError,
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Consumer<ChildProvider>(
            builder: (context, childProvider, _) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(0, scaled(12), 0, scaled(24)),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: scaled(360)),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildLogoHeader(),
                          _buildFormCard(childProvider),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildFormCard(ChildProvider childProvider) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Transform.translate(
          offset: Offset(0, -scaled(10)),
          child: Container(
            padding: EdgeInsets.fromLTRB(
              scaled(18),
              scaled(24),
              scaled(18),
              scaled(28),
            ),
            decoration: BoxDecoration(
              color: AppColors.registerSurface,
              borderRadius: BorderRadius.circular(scaled(24)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.registerTitle.withValues(alpha: 0.08),
                  blurRadius: scaled(24),
                  offset: Offset(0, scaled(12)),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTitle(),
                SizedBox(height: scaled(20)),
                _buildLabeledTextField(
                  label: AppStrings.addChildNameLabel,
                  controller: _nameController,
                  hint: 'محمود محمد',
                  icon: Icons.person_outline_rounded,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return AppStrings.childNameRequired;
                    }
                    return null;
                  },
                ),
                SizedBox(height: scaled(14)),
                _buildBirthDateSection(),
                SizedBox(height: scaled(14)),
                _buildGenderSection(),
                SizedBox(height: scaled(14)),
                _buildConditionSection(),
                SizedBox(height: scaled(14)),
                _buildLabeledTextField(
                  label: AppStrings.addChildDeviceLabel,
                  controller: _deviceIdController,
                  hint: 'الرقم التسلسلي للجهاز',
                  icon: Icons.watch_outlined,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return AppStrings.deviceIdRequired;
                    }
                    return null;
                  },
                ),
                SizedBox(height: scaled(24)),
                _buildPrimaryButton(childProvider),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoHeader() {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return FadeTransition(
      opacity: _logoFadeAnimation,
      child: SlideTransition(
        position: _logoSlideAnimation,
        child: SizedBox(
          height: scaled(210),
          child: Stack(
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.none,
            children: [
              Positioned(
                bottom: 0,
                child: ClipRRect(
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(scaled(22)),
                  ),
                  child: Container(
                    width: scaled(360),
                    height: scaled(210),
                    color: AppColors.scaffoldBackground,
                    child: Image.asset(
                      AppImages.addChildHero,
                      fit: BoxFit.contain,
                      alignment: Alignment.center,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Text(
        AppStrings.addChildTitle,
        textAlign: TextAlign.right,
        style: GoogleFonts.cairo(
          fontSize: scaled(20),
          fontWeight: FontWeight.w800,
          color: AppColors.registerTitle,
          height: 1.25,
        ),
      ),
    );
  }

  Widget _buildLabeledTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    IconData? icon,
    String? Function(String?)? validator,
  }) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionLabel(label),
            _buildShadowedField(
              child: TextFormField(
                controller: controller,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: GoogleFonts.cairo(
                  fontSize: scaled(12),
                  fontWeight: FontWeight.w600,
                  color: AppColors.registerTitle,
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: GoogleFonts.cairo(
                    fontSize: scaled(11.5),
                    color: AppColors.registerMutedText,
                  ),
                  suffixIcon: icon == null
                      ? null
                      : Icon(
                          icon,
                          color: AppColors.splashButton,
                          size: scaled(18),
                        ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: scaled(8),
                    vertical: scaled(8),
                  ),
                  errorStyle: GoogleFonts.cairo(fontSize: scaled(10.5)),
                ),
                validator: validator,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBirthDateSection() {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionLabel(AppStrings.addChildBirthDateLabel),
            Row(
              textDirection: TextDirection.rtl,
              children: [
                Expanded(
                  child: _buildBirthDropdown(
                    value: _selectedDay,
                    hint: 'يوم',
                    items: List<String>.generate(
                      31,
                      (index) => (index + 1).toString().padLeft(2, '0'),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _selectedDay = value;
                        _showBirthDateError = false;
                      });
                    },
                  ),
                ),
                SizedBox(width: scaled(8)),
                Expanded(
                  child: _buildBirthDropdown(
                    value: _selectedMonth,
                    hint: 'شهر',
                    items: List<String>.generate(
                      12,
                      (index) => (index + 1).toString().padLeft(2, '0'),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _selectedMonth = value;
                        _showBirthDateError = false;
                      });
                    },
                  ),
                ),
                SizedBox(width: scaled(8)),
                Expanded(
                  child: _buildBirthDropdown(
                    value: _selectedYear,
                    hint: 'سنة',
                    items: _yearOptions,
                    onChanged: (value) {
                      setState(() {
                        _selectedYear = value;
                        _showBirthDateError = false;
                      });
                    },
                  ),
                ),
              ],
            ),
            if (_showBirthDateError)
              Padding(
                padding: EdgeInsets.only(top: scaled(5), right: scaled(4)),
                child: Text(
                  AppStrings.birthDateRequired,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.cairo(
                    fontSize: scaled(11),
                    color: Colors.red[700],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBirthDropdown({
    required String? value,
    required String hint,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return _buildMainSettingsDateField(
      height: 36,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.splashButton,
            size: scaled(16),
          ),
          hint: Text(
            hint,
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontSize: scaled(10.5),
              fontWeight: FontWeight.w600,
              color: AppColors.registerMutedText,
            ),
          ),
          dropdownColor: Colors.white,
          style: GoogleFonts.cairo(
            fontSize: scaled(10.5),
            fontWeight: FontWeight.w700,
            color: AppColors.registerTitle,
          ),
          items: items
              .map(
                (item) => DropdownMenuItem<String>(
                  value: item,
                  child: Center(child: Text(item)),
                ),
              )
              .toList(growable: false),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildMainSettingsDateField({
    required Widget child,
    double height = 52,
  }) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Container(
      height: scaled(height),
      padding: EdgeInsets.symmetric(horizontal: scaled(6)),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(scaled(10)),
        border: Border.all(
          color: AppColors.registerSoftBorder,
          width: scaled(1),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.splashButton.withValues(alpha: 0.08),
            blurRadius: scaled(10),
            offset: Offset(0, scaled(4)),
          ),
        ],
      ),
      child: Center(child: child),
    );
  }

  Widget _buildGenderSection() {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionLabel('النوع'),
            Row(
              textDirection: TextDirection.rtl,
              children: [
                Expanded(
                  child: _buildChoiceOption(
                    label: AppStrings.addChildGenderMale,
                    icon: Icons.person_outline_rounded,
                    selected: _selectedGender == AppStrings.addChildGenderMale,
                    onTap: () {
                      setState(() {
                        _selectedGender = AppStrings.addChildGenderMale;
                      });
                    },
                  ),
                ),
                SizedBox(width: scaled(8)),
                Expanded(
                  child: _buildChoiceOption(
                    label: AppStrings.addChildGenderFemale,
                    icon: Icons.person_outline_rounded,
                    selected:
                        _selectedGender == AppStrings.addChildGenderFemale,
                    onTap: () {
                      setState(() {
                        _selectedGender = AppStrings.addChildGenderFemale;
                      });
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConditionSection() {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionLabel('الحالة الصحية للطفل'),
            Row(
              textDirection: TextDirection.rtl,
              children: [
                Expanded(
                  child: _buildConditionListOption(
                    label: 'طبيعي',
                    icon: Icons.favorite_border_rounded,
                    selected: _selectedCondition == ChildCondition.normal,
                    onTap: () {
                      setState(() {
                        _selectedCondition = ChildCondition.normal;
                        _showConditionError = false;
                      });
                    },
                  ),
                ),
                SizedBox(width: scaled(8)),
                Expanded(
                  child: _buildConditionListOption(
                    label: 'فرط حركة',
                    icon: Icons.bolt_rounded,
                    selected: _selectedCondition == ChildCondition.adhd,
                    onTap: () {
                      setState(() {
                        _selectedCondition = ChildCondition.adhd;
                        _showConditionError = false;
                      });
                    },
                  ),
                ),
                SizedBox(width: scaled(8)),
                Expanded(
                  child: _buildConditionListOption(
                    label: 'توحد',
                    icon: Icons.star_border_rounded,
                    selected: _selectedCondition == ChildCondition.autism,
                    onTap: () {
                      setState(() {
                        _selectedCondition = ChildCondition.autism;
                        _showConditionError = false;
                      });
                    },
                  ),
                ),
              ],
            ),
            if (_showConditionError)
              Padding(
                padding: EdgeInsets.only(top: scaled(6), right: scaled(4)),
                child: Text(
                  'الحالة الصحية مطلوبة',
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.cairo(
                    fontSize: scaled(11),
                    color: Colors.red[700],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildConditionListOption({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;
    final conditionAccentColor =
        selected ? AppColors.registerSuccess : AppColors.splashButton;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaled(8)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: scaled(8),
            vertical: scaled(9),
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.registerSuccess : Colors.white,
            borderRadius: BorderRadius.circular(scaled(8)),
            border: Border.all(
              color: selected
                  ? AppColors.registerSuccess
                  : AppColors.registerSoftBorder,
              width: scaled(1),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.registerSuccess.withValues(alpha: 0.24),
                      blurRadius: scaled(10),
                      offset: Offset(0, scaled(5)),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            textDirection: TextDirection.rtl,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    maxLines: 1,
                    style: GoogleFonts.cairo(
                      fontSize: scaled(11),
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : conditionAccentColor,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
              SizedBox(width: scaled(10)),
              Icon(
                icon,
                size: scaled(13),
                color: selected ? Colors.white : conditionAccentColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChoiceOption({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaled(8)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: scaled(38),
          decoration: BoxDecoration(
            color: selected ? AppColors.splashButton : Colors.white,
            borderRadius: BorderRadius.circular(scaled(8)),
            border: Border.all(
              color: selected
                  ? AppColors.splashButton
                  : AppColors.registerSoftBorder,
              width: scaled(1),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.splashButton.withValues(alpha: 0.30),
                      blurRadius: scaled(12),
                      offset: Offset(0, scaled(5)),
                    ),
                  ]
                : null,
          ),
          child: Row(
            textDirection: TextDirection.rtl,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: GoogleFonts.cairo(
                  fontSize: scaled(12),
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : AppColors.registerTitle,
                ),
              ),
              SizedBox(width: scaled(8)),
              Icon(
                icon,
                size: scaled(15),
                color: selected ? Colors.white : AppColors.splashButton,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryButton(ChildProvider childProvider) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Center(
          child: SizedBox(
            width: double.infinity,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.splashButton,
                borderRadius: BorderRadius.circular(scaled(8)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.splashButton.withValues(alpha: 0.30),
                    blurRadius: scaled(14),
                    offset: Offset(0, scaled(6)),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(scaled(8)),
                  onTap: childProvider.isLoading ? null : _handleAddChild,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: scaled(10)),
                    child: Center(
                      child: childProvider.isLoading
                          ? SizedBox(
                              height: scaled(24),
                              width: scaled(24),
                              child: const CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : Text(
                              'أضف طفلك',
                              style: GoogleFonts.cairo(
                                fontSize: scaled(13),
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Padding(
      padding: EdgeInsets.only(right: scaled(4), bottom: scaled(7)),
      child: Text(
        label,
        textAlign: TextAlign.right,
        textDirection: TextDirection.rtl,
        style: GoogleFonts.cairo(
          fontSize: scaled(11.5),
          fontWeight: FontWeight.w700,
          color: AppColors.registerTitle,
        ),
      ),
    );
  }

  Widget _buildShadowedField({
    required Widget child,
    double height = 52,
  }) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Container(
      height: scaled(height),
      padding: EdgeInsets.symmetric(horizontal: scaled(8)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scaled(10)),
        border: Border.all(
          color: AppColors.registerSoftBorder,
          width: scaled(1),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.splashButton.withValues(alpha: 0.08),
            blurRadius: scaled(10),
            offset: Offset(0, scaled(4)),
          ),
        ],
      ),
      child: Center(child: child),
    );
  }
}

class _BirthDatePickerDialog extends StatefulWidget {
  const _BirthDatePickerDialog({
    required this.initialDate,
    required this.firstYear,
    required this.lastYear,
    required this.monthLabels,
    required this.weekdayLabels,
  });

  final DateTime? initialDate;
  final int firstYear;
  final int lastYear;
  final List<String> monthLabels;
  final List<String> weekdayLabels;

  @override
  State<_BirthDatePickerDialog> createState() => _BirthDatePickerDialogState();
}

class _BirthDatePickerDialogState extends State<_BirthDatePickerDialog> {
  late DateTime _displayedMonth;
  late DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    final initialDate = widget.initialDate ?? DateTime.now();
    _displayedMonth = DateTime(initialDate.year, initialDate.month);
    _selectedDate = widget.initialDate;
  }

  List<int> get _yearItems => List<int>.generate(
        widget.lastYear - widget.firstYear + 1,
        (index) => widget.firstYear + index,
      );

  List<DateTime> get _calendarDays {
    final firstDayOfMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month,
      1,
    );
    final leadingDays = firstDayOfMonth.weekday % 7;
    final daysInMonth = DateUtils.getDaysInMonth(
      _displayedMonth.year,
      _displayedMonth.month,
    );
    final totalCells = leadingDays + daysInMonth <= 35 ? 35 : 42;
    final firstVisibleDay = firstDayOfMonth.subtract(
      Duration(days: leadingDays),
    );

    return List<DateTime>.generate(
      totalCells,
      (index) => DateTime(
        firstVisibleDay.year,
        firstVisibleDay.month,
        firstVisibleDay.day + index,
      ),
    );
  }

  void _changeMonth(int offset) {
    final candidate = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + offset,
    );

    if (candidate.year < widget.firstYear || candidate.year > widget.lastYear) {
      return;
    }

    setState(() {
      _displayedMonth = DateTime(candidate.year, candidate.month);
    });
  }

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = date;
      _displayedMonth = DateTime(date.year, date.month);
    });

    Navigator.of(context).pop(date);
  }

  double _screenScale(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final widthScale = (screenSize.width / 393).clamp(0.88, 1.0).toDouble();
    final heightScale = (screenSize.height / 852).clamp(0.82, 1.0).toDouble();
    return widthScale < heightScale ? widthScale : heightScale;
  }

  Widget _buildTopSelector<T>({
    required T value,
    required List<T> items,
    required String Function(T item) labelBuilder,
    required ValueChanged<T?> onChanged,
    double width = 84,
  }) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Container(
      width: scaled(width),
      height: scaled(38),
      padding: EdgeInsets.symmetric(horizontal: scaled(11)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scaled(11)),
        border: Border.all(
          color: const Color(0xFFD6D2D2),
          width: scaled(0.9),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: scaled(20),
            color: const Color(0xFF3C3C40),
          ),
          dropdownColor: Colors.white,
          style: GoogleFonts.cairo(
            fontSize: scaled(16),
            fontWeight: FontWeight.w600,
            color: const Color(0xFF303035),
          ),
          items: items
              .map(
                (item) => DropdownMenuItem<T>(
                  value: item,
                  child: Text(
                    labelBuilder(item),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      fontSize: scaled(16),
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF303035),
                    ),
                  ),
                ),
              )
              .toList(growable: false),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildNavButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(scaled(18)),
      child: SizedBox(
        width: scaled(34),
        height: scaled(34),
        child: Icon(
          icon,
          size: scaled(24),
          color: const Color(0xFF26262A),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;
    final dialogWidth = (MediaQuery.sizeOf(context).width - scaled(52))
        .clamp(scaled(302), scaled(338))
        .toDouble();

    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: dialogWidth,
        padding: EdgeInsets.fromLTRB(
          scaled(20),
          scaled(18),
          scaled(20),
          scaled(18),
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(scaled(20)),
          border: Border.all(
            color: const Color(0xFFD9D6D2),
            width: scaled(0.95),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0x12000000),
              blurRadius: scaled(26),
              offset: Offset(0, scaled(12)),
            ),
          ],
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _buildNavButton(
                    icon: Icons.chevron_left_rounded,
                    onTap: () => _changeMonth(-1),
                  ),
                  SizedBox(width: scaled(10)),
                  _buildTopSelector<int>(
                    value: _displayedMonth.month,
                    items: List<int>.generate(12, (index) => index + 1),
                    labelBuilder: (month) => widget.monthLabels[month - 1],
                    onChanged: (month) {
                      if (month == null) {
                        return;
                      }
                      setState(() {
                        _displayedMonth = DateTime(_displayedMonth.year, month);
                      });
                    },
                    width: 96,
                  ),
                  SizedBox(width: scaled(10)),
                  _buildTopSelector<int>(
                    value: _displayedMonth.year,
                    items: _yearItems,
                    labelBuilder: (year) => year.toString(),
                    onChanged: (year) {
                      if (year == null) {
                        return;
                      }
                      setState(() {
                        _displayedMonth = DateTime(year, _displayedMonth.month);
                      });
                    },
                    width: 84,
                  ),
                  const Spacer(),
                  _buildNavButton(
                    icon: Icons.chevron_right_rounded,
                    onTap: () => _changeMonth(1),
                  ),
                ],
              ),
              SizedBox(height: scaled(18)),
              Row(
                children: widget.weekdayLabels
                    .map(
                      (label) => Expanded(
                        child: Center(
                          child: Text(
                            label,
                            style: GoogleFonts.cairo(
                              fontSize: scaled(12),
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF8A8A90),
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
              SizedBox(height: scaled(12)),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _calendarDays.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: scaled(6),
                  crossAxisSpacing: scaled(6),
                  childAspectRatio: 1,
                ),
                itemBuilder: (context, index) {
                  final day = _calendarDays[index];
                  final isCurrentMonth = day.month == _displayedMonth.month;
                  final isSelected = _selectedDate != null &&
                      DateUtils.isSameDay(day, _selectedDate);

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _selectDate(day),
                      borderRadius: BorderRadius.circular(scaled(10)),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF3C3C3F)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(scaled(10)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${day.day}',
                          style: GoogleFonts.cairo(
                            fontSize: scaled(20),
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : isCurrentMonth
                                    ? const Color(0xFF36363B)
                                    : const Color(0xFFC8C8CD),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
