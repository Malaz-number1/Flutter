import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/child_mode.dart';
import '../providers/auth_provider.dart';
import '../providers/child_provider.dart';
import '../providers/notification_provider.dart';
import '../widgets/initial_avatar.dart';
import '../widgets/main_bottom_nav.dart';
import '../widgets/network_error_state.dart';
import 'add_child_screen.dart';
import 'chatbot_screen.dart';
import 'child_details_screen.dart';
import 'recommendations_screen.dart';
import 'reports_screen.dart';
import 'safezone_screen.dart';
import 'setting_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final AnimationController _headerController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _headerSlideAnimation;

  bool _isChildSelectorOpen = false;
  String? _selectedChildId;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _headerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );
    _headerSlideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.10),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _headerController,
        curve: Curves.easeOutCubic,
      ),
    );

    _headerController.forward();
    _fadeController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChildProvider>().fetchMyChildren();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _headerController.dispose();
    super.dispose();
  }

  double _screenScale(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final widthScale = (screenSize.width / 393).clamp(0.88, 1.0).toDouble();
    final heightScale = (screenSize.height / 852).clamp(0.82, 1.0).toDouble();
    return widthScale < heightScale ? widthScale : heightScale;
  }

  ChildModel? _resolveSelectedChild(List<ChildModel> children) {
    if (children.isEmpty) {
      return null;
    }

    if (_selectedChildId == null) {
      return children.first;
    }

    for (final child in children) {
      if (child.id == _selectedChildId) {
        return child;
      }
    }

    return children.first;
  }

  void _selectChild(ChildModel child) {
    setState(() {
      _selectedChildId = child.id;
      _isChildSelectorOpen = false;
    });
  }

  Future<void> _openAddChildScreen() async {
    setState(() {
      _isChildSelectorOpen = false;
    });

    final childWasAdded = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const AddChildScreen(canSkip: false),
      ),
    );

    if (!mounted) {
      return;
    }

    await context.read<ChildProvider>().fetchMyChildren();

    if (childWasAdded == true && mounted) {
      final children = context.read<ChildProvider>().children;
      if (children.isNotEmpty) {
        setState(() {
          _selectedChildId = children.last.id;
        });
      }
    }
  }

  void _showChildRequiredMessage(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: GoogleFonts.cairo(),
        ),
      ),
    );
  }

  void _openChildDetails(ChildModel? selectedChild) {
    if (selectedChild == null) {
      _showChildRequiredMessage('أضف طفلا أولا لعرض بياناته');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChildDetailsScreen(child: selectedChild),
      ),
    );
  }

  void _openChat(ChildModel? selectedChild, {bool replace = false}) {
    if (selectedChild == null) {
      _showChildRequiredMessage('أضف طفلا أولا لفتح المساعد الذكي');
      return;
    }

    final route = MaterialPageRoute(
      builder: (context) => ChatbotScreen(child: selectedChild),
    );
    if (replace) {
      Navigator.pushReplacement(context, route);
    } else {
      Navigator.push(context, route);
    }
  }

  void _openSafeZones(ChildModel? selectedChild, {bool replace = false}) {
    if (selectedChild == null) {
      _showChildRequiredMessage('أضف طفلا أولا لعرض المناطق الآمنة');
      return;
    }

    final route = MaterialPageRoute(
      builder: (context) => SafeZonesScreen(child: selectedChild),
    );
    if (replace) {
      Navigator.pushReplacement(context, route);
    } else {
      Navigator.push(context, route);
    }
  }

  void _openReports(ChildModel? selectedChild) {
    if (selectedChild == null) {
      _showChildRequiredMessage('أضف طفلا أولا لعرض التقارير');
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ReportsScreen(child: selectedChild),
      ),
    );
  }

  void _openRecommendations(ChildModel? selectedChild) {
    if (selectedChild == null) {
      _showChildRequiredMessage('أضف طفلا أولا لعرض التوصيات');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RecommendationsScreen(child: selectedChild),
      ),
    );
  }

  void _onBottomNavTap(int index, ChildModel? selectedChild) {
    switch (index) {
      case MainBottomNav.homeIndex:
        return;
      case MainBottomNav.mapIndex:
        _openSafeZones(selectedChild, replace: true);
        return;
      case MainBottomNav.reportsIndex:
        _openReports(selectedChild);
        return;
      case MainBottomNav.chatIndex:
        _openChat(selectedChild, replace: true);
        return;
      case MainBottomNav.settingsIndex:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const SettingScreen()),
        );
        return;
    }
  }

  List<PopupMenuEntry<String>> _buildChildMenuItems({
    required ChildProvider childProvider,
    required List<ChildModel> children,
    required ChildModel? selectedChild,
  }) {
    final selectableChildren = selectedChild == null
        ? children
        : children.where((child) => child.id != selectedChild.id).toList();

    if (childProvider.isLoading) {
      return <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          enabled: false,
          child: Text(
            'جار تحميل الأطفال...',
            textAlign: TextAlign.left,
            textDirection: TextDirection.ltr,
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D5A86),
            ),
          ),
        ),
      ];
    }

    if (children.isEmpty) {
      return <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          enabled: false,
          child: Text(
            childProvider.errorMessage ?? 'لا يوجد أطفال مضافون بعد',
            textAlign: TextAlign.left,
            textDirection: TextDirection.ltr,
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D5A86),
            ),
          ),
        ),
      ];
    }

    if (selectableChildren.isEmpty) {
      return <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          enabled: false,
          child: Text(
            'لا يوجد أطفال آخرون',
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF5D5A86),
            ),
          ),
        ),
      ];
    }

    return selectableChildren
        .map(
          (child) => PopupMenuItem<String>(
            value: child.id,
            child: Row(
              children: [
                const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 16,
                  color: Color(0xFF8E87CC),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Text(
                          child.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          textDirection: TextDirection.rtl,
                          style: GoogleFonts.cairo(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF342C69),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      InitialAvatar(
                        label: child.name,
                        radius: 15,
                        backgroundColor: const Color(0xFFB8D9FF),
                        foregroundColor: const Color(0xFF224D67),
                        role: AvatarRole.child,
                        childGender: child.gender,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FE),
      body: Consumer3<AuthProvider, ChildProvider, NotificationsProvider>(
        builder:
            (context, authProvider, childProvider, notificationsProvider, _) {
          final userName = authProvider.user?.name.trim();
          final resolvedUserName =
              userName == null || userName.isEmpty ? 'ولي الأمر' : userName;
          final parentGender = authProvider.user?.parentGender;
          final children = childProvider.children;
          final selectedChild = _resolveSelectedChild(children);
          return Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              children: [
                SlideTransition(
                  position: _headerSlideAnimation,
                  child: _buildHeader(
                    userName: resolvedUserName,
                    parentGender: parentGender,
                    unreadCount: notificationsProvider.unreadCount,
                    selectedChild: selectedChild,
                  ),
                ),
                Expanded(
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        scaled(14),
                        scaled(13),
                        scaled(14),
                        scaled(18),
                      ),
                      child: Column(
                        children: [
                          _buildTipCard(selectedChild),
                          SizedBox(height: scaled(10)),
                          _buildChildrenSection(
                            childProvider: childProvider,
                            children: children,
                            selectedChild: selectedChild,
                          ),
                          SizedBox(height: scaled(15)),
                          _buildQuickActions(selectedChild),
                        ],
                      ),
                    ),
                  ),
                ),
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: SafeArea(
                    top: false,
                    child: MainBottomNav(
                      currentIndex: MainBottomNav.homeIndex,
                      onTap: (index) => _onBottomNavTap(index, selectedChild),
                      sizeScale: scale,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader({
    required String userName,
    required String? parentGender,
    required int unreadCount,
    required ChildModel? selectedChild,
  }) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;
    final normalizedGender = parentGender?.trim().toLowerCase();
    final greetingRole =
        normalizedGender == 'female' || normalizedGender == 'أنثى'
            ? 'أستاذة'
            : 'أستاذ';

    final bellCircleSize = scaled(190);
    final bellButtonSize = scaled(38);
    final bellCircleLeft = scaled(-34);
    final bellCircleTop = topPadding - scaled(58);
    final bellButtonLeft =
        bellCircleLeft + (bellCircleSize - bellButtonSize) / 2;
    final bellButtonTop =
        bellCircleTop + (bellCircleSize - bellButtonSize) / 2;

    return Container(
      width: double.infinity,
      height: topPadding + scaled(130),
      decoration: const BoxDecoration(
        color: Color(0xFFF7F6FD),
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 9,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: bellCircleLeft,
            top: bellCircleTop,
            child: Container(
              width: bellCircleSize,
              height: bellCircleSize,
              decoration: const BoxDecoration(
                color: Color(0xFFE8E2F5),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: bellButtonLeft,
            top: bellButtonTop,
            child: GestureDetector(
              onTap: () => _openReports(selectedChild),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: bellButtonSize,
                    height: bellButtonSize,
                    decoration: BoxDecoration(
                      color: const Color(0xFF8A7AC8),
                      borderRadius: BorderRadius.circular(scaled(16)),
                    ),
                    child: Icon(
                      Icons.notifications_none_rounded,
                      color: Colors.white,
                      size: scaled(23),
                    ),
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      right: scaled(-2),
                      top: scaled(-2),
                      child: Container(
                        width: scaled(9),
                        height: scaled(9),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFF6E8F),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            right: scaled(17),
            left: scaled(70),
            top: topPadding + scaled(25),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'مرحبا بعودتك',
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.cairo(
                    fontSize: scaled(13),
                    height: 1.5,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFA895D8),
                  ),
                ),
                SizedBox(height: scaled(5)),
                Text(
                  '$greetingRole $userName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.cairo(
                    fontSize: scaled(22),
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF214D67),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipCard(ChildModel? selectedChild) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;
    final tipTarget = selectedChild?.name.trim().isNotEmpty == true
        ? selectedChild!.name
        : 'طفلك';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(scaled(14)),
        onTap: () => _openRecommendations(selectedChild),
        child: Ink(
          width: double.infinity,
          height: scaled(100),
          padding: EdgeInsets.symmetric(
            horizontal: scaled(15),
            vertical: scaled(14),
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFFF86FA6),
                Color(0xFFFF9A61),
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(scaled(14)),
            boxShadow: [
              BoxShadow(
                color: const Color(0x30FF8F8C),
                blurRadius: scaled(22),
                offset: Offset(0, scaled(11)),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                left: scaled(-52),
                top: scaled(-46),
                child: Container(
                  width: scaled(88),
                  height: scaled(88),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Row(
                textDirection: TextDirection.rtl,
                children: [
                  Container(
                    width: scaled(50),
                    height: scaled(50),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(scaled(15)),
                    ),
                    child: Icon(
                      Icons.lightbulb_outline_rounded,
                      color: const Color(0xFFFFF1A8),
                      size: scaled(27),
                    ),
                  ),
                  SizedBox(width: scaled(8)),
                  IntrinsicWidth(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'نصيحة اليوم',
                          textAlign: TextAlign.right,
                          textDirection: TextDirection.rtl,
                          style: GoogleFonts.cairo(
                            fontSize: scaled(10),
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: scaled(6)),
                        Text(
                          'لاحظنا زيادة في نشاط $tipTarget اليوم -\nاضغطي لمعرفة المزيد',
                          textAlign: TextAlign.right,
                          textDirection: TextDirection.rtl,
                          style: GoogleFonts.cairo(
                            fontSize: scaled(11.5),
                            height: 1.35,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  SizedBox(width: scaled(12)),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white70,
                    size: scaled(18),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChildrenSection({
    required ChildProvider childProvider,
    required List<ChildModel> children,
    required ChildModel? selectedChild,
  }) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        scaled(14),
        scaled(14),
        scaled(14),
        scaled(14),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scaled(14)),
        boxShadow: [
          BoxShadow(
            color: const Color(0x1A8D82D4),
            blurRadius: scaled(22),
            offset: Offset(0, scaled(10)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            textDirection: TextDirection.rtl,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                textDirection: TextDirection.rtl,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.groups_rounded,
                    color: const Color(0xFF375481),
                    size: scaled(27),
                  ),
                  SizedBox(width: scaled(7)),
                  Text(
                    'أطفالي',
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: GoogleFonts.cairo(
                      fontSize: scaled(17),
                      height: 1.1,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF342C69),
                    ),
                  ),
                ],
              ),
              PopupMenuButton<String>(
                enabled: !childProvider.isLoading,
                tooltip: '',
                color: Colors.white,
                elevation: 12,
                offset: const Offset(0, 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                onOpened: () {
                  setState(() {
                    _isChildSelectorOpen = true;
                  });
                },
                onCanceled: () {
                  setState(() {
                    _isChildSelectorOpen = false;
                  });
                },
                onSelected: (value) {
                  for (final child in children) {
                    if (child.id == value) {
                      _selectChild(child);
                      return;
                    }
                  }
                },
                itemBuilder: (_) => _buildChildMenuItems(
                  childProvider: childProvider,
                  children: children,
                  selectedChild: selectedChild,
                ),
                child: Icon(
                  _isChildSelectorOpen
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: const Color(0xFFA5A2D5),
                  size: scaled(22),
                ),
              ),
            ],
          ),
          SizedBox(height: scaled(6)),
          Text(
            'يمكنك الاطلاع على أطفالك من هنا',
            textAlign: TextAlign.left,
            textDirection: TextDirection.rtl,
            style: GoogleFonts.cairo(
              fontSize: scaled(12),
              height: 1.1,
              fontWeight: FontWeight.w500,
              color: const Color(0xFFAAA6CE),
            ),
          ),
          SizedBox(height: scaled(10)),
          if (childProvider.isLoading && children.isEmpty)
            _buildChildrenLoadingCard(scale)
          else if (childProvider.errorMessage != null && children.isEmpty)
            NetworkErrorState.inline(
              title: 'تعذر تحميل بيانات الطفل',
              onRetry: () {
                context.read<ChildProvider>().fetchMyChildren();
              },
            )
          else ...[
            if (childProvider.errorMessage != null) ...[
              const OfflineBanner(),
              SizedBox(height: scaled(12)),
            ],
           _buildSelectedChildCard(selectedChild),
          ],
          SizedBox(height: scaled(10)),
          GestureDetector(
            onTap: _openAddChildScreen,
            child: SizedBox(
              width: double.infinity,
              height: scaled(56),
              child: CustomPaint(
                painter: _DashedRoundedRectPainter(
                  color: const Color(0xFFA49BDD),
                  strokeWidth: scaled(1.5),
                  radius: scaled(10),
                ),
                child: Center(
                  child: Row(
                    textDirection: TextDirection.rtl,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_rounded,
                        color: const Color(0xFF8178C6),
                        size: scaled(22),
                      ),
                      SizedBox(width: scaled(8)),
                      Text(
                        'أضف طفل جديد',
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: GoogleFonts.cairo(
                          fontSize: scaled(14.5),
                          height: 1.1,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF8178C6),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedChildCard(ChildModel? selectedChild) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    if (selectedChild == null) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: scaled(12),
          vertical: scaled(10),
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFE9E6F8),
          borderRadius: BorderRadius.circular(scaled(8)),
        ),
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            Container(
              width: scaled(44),
              height: scaled(44),
              decoration: const BoxDecoration(
                color: Color(0xFFB8D9FF),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.child_care_rounded,
                color: const Color(0xFF224D67),
                size: scaled(26),
              ),
            ),
            SizedBox(width: scaled(10)),
            IntrinsicWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'لا يوجد طفل محدد',
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: GoogleFonts.cairo(
                      fontSize: scaled(15.5),
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF342C69),
                    ),
                  ),
                  SizedBox(height: scaled(4)),
                  Text(
                    'أضف طفلا لعرض بياناته من هنا',
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: GoogleFonts.cairo(
                      fontSize: scaled(12.5),
                      height: 1.1,
                      color: const Color(0xFF7E79B5),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(width: scaled(12)),
            Icon(
              Icons.arrow_forward_rounded,
              color: const Color(0xFFAAA2D9),
              size: scaled(18),
            ),
          ],
        ),
      );
    }

    return InkWell(
      onTap: () => _openChildDetails(selectedChild),
      borderRadius: BorderRadius.circular(scaled(8)),
      child: Container(
        width: double.infinity,
        height: scaled(72),
        padding: EdgeInsets.symmetric(horizontal: scaled(13)),
        decoration: BoxDecoration(
          color: const Color(0xFFE9E6F8),
          borderRadius: BorderRadius.circular(scaled(8)),
        ),
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            InitialAvatar(
              label: selectedChild.name,
              radius: scaled(21),
              backgroundColor: const Color(0xFF9FD1FF),
              foregroundColor: const Color(0xFF224D67),
              role: AvatarRole.child,
              childGender: selectedChild.gender,
            ),
            SizedBox(width: scaled(10)),
            Flexible(
              fit: FlexFit.loose,
              child: IntrinsicWidth(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      selectedChild.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.cairo(
                        fontSize: scaled(15),
                        height: 1.1,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF342C69),
                      ),
                    ),
                    SizedBox(height: scaled(5)),
                    Text(
                      'اضغط هنا لعرض بيانات ${selectedChild.name}',
                      maxLines: 2,
                      overflow: TextOverflow.visible,
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.cairo(
                        fontSize: scaled(11.5),
                        height: 1.1,
                        color: const Color(0xFF7E79B5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            SizedBox(width: scaled(12)),
            Icon(
              Icons.arrow_forward_rounded,
              color: const Color(0xFFAAA2D9),
              size: scaled(18),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChildrenCards(List<ChildModel> children) {
    if (children.isEmpty) {
      return _buildSelectedChildCard(null);
    }

    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Column(
      children: [
        for (var index = 0; index < children.length; index++) ...[
          _buildSelectedChildCard(children[index]),
          if (index != children.length - 1) SizedBox(height: scaled(8)),
        ],
      ],
    );
  }

  Widget _buildChildrenLoadingCard(double scale) {
    double scaled(double value) => value * scale;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: scaled(14),
        vertical: scaled(16),
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFE9E6F8),
        borderRadius: BorderRadius.circular(scaled(8)),
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: scaled(20),
            height: scaled(20),
            child: const CircularProgressIndicator(
              strokeWidth: 2.4,
              color: Color(0xFF8178C6),
            ),
          ),
          SizedBox(width: scaled(10)),
          Text(
            'جار تحميل بيانات الأطفال...',
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: GoogleFonts.cairo(
              fontSize: scaled(13),
              fontWeight: FontWeight.w700,
              color: const Color(0xFF756FB3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(ChildModel? selectedChild) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'إجراءات سريعة',
          textAlign: TextAlign.right,
          textDirection: TextDirection.rtl,
          style: GoogleFonts.cairo(
            fontSize: scaled(18),
            height: 1.15,
            fontWeight: FontWeight.w900,
            color: const Color(0xFF342C69),
          ),
        ),
        SizedBox(height: scaled(12)),
        Row(
          textDirection: TextDirection.rtl,
          children: [
            Expanded(
              child: _QuickActionCard(
                label: 'التقارير',
                icon: Icons.bar_chart_rounded,
                iconColor: const Color(0xFFFFA12B),
                iconBackgroundColor: const Color(0xFFFFF3DF),
                onTap: () => _openReports(selectedChild),
                scale: scale,
              ),
            ),
            SizedBox(width: scaled(10)),
            Expanded(
              child: _QuickActionCard(
                label: 'المناطق',
                icon: Icons.location_on_outlined,
                iconColor: const Color(0xFF58B976),
                iconBackgroundColor: const Color(0xFFEAF8EF),
                onTap: () => _openSafeZones(selectedChild),
                scale: scale,
              ),
            ),
            SizedBox(width: scaled(10)),
            Expanded(
              child: _QuickActionCard(
                label: 'شات',
                icon: Icons.chat_bubble_outline_rounded,
                iconColor: const Color(0xFF8E7CCB),
                iconBackgroundColor: const Color(0xFFF0ECFF),
                onTap: () => _openChat(selectedChild),
                scale: scale,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.label,
    required this.iconBackgroundColor,
    required this.iconColor,
    required this.icon,
    required this.onTap,
    required this.scale,
  });

  final String label;
  final Color iconBackgroundColor;
  final Color iconColor;
  final IconData icon;
  final VoidCallback onTap;
  final double scale;

  @override
  Widget build(BuildContext context) {
    double scaled(double value) => value * scale;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaled(12)),
        child: Ink(
          width: double.infinity,
          height: scaled(84),
          padding: EdgeInsets.symmetric(vertical: scaled(9)),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(scaled(12)),
            boxShadow: [
              BoxShadow(
                color: const Color(0x148A82D0),
                blurRadius: scaled(18),
                offset: Offset(0, scaled(8)),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: scaled(44),
                height: scaled(44),
                decoration: BoxDecoration(
                  color: iconBackgroundColor,
                  borderRadius: BorderRadius.circular(scaled(12)),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: scaled(20),
                ),
              ),
              SizedBox(height: scaled(8)),
              Text(
                label,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: GoogleFonts.cairo(
                  fontSize: scaled(11.5),
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF342C69),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  const _DashedRoundedRectPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  final Color color;
  final double strokeWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final adjustedRect = rect.deflate(strokeWidth / 2);
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          adjustedRect,
          Radius.circular(radius),
        ),
      );

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      const dashWidth = 8.0;
      const dashSpace = 6.0;

      while (distance < metric.length) {
        final nextDistance =
            (distance + dashWidth).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, nextDistance), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.radius != radius;
  }
}
