import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/child_mode.dart';
import '../models/emergency_audio_alert_model.dart';
import '../providers/auth_provider.dart';
import '../providers/device_live_provider.dart';
import '../providers/child_provider.dart';
import '../providers/notification_provider.dart';
import '../widgets/main_bottom_nav.dart';
import 'chatbot_screen.dart';
import 'emergency_alert_details_screen.dart';
import 'home_screen.dart';
import 'safezone_screen.dart';
import 'setting_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({
    super.key,
    required this.child,
  });

  final ChildModel child;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  static const Color _pageBackground = Color(0xFFF4F5FB);
  static const Color _surface = Colors.white;
  static const Color _heading = Color(0xFF23233E);
  static const Color _muted = Color(0xFF9AA1B4);
  static const Color _purple = Color(0xFF8575C8);
  static const Color _red = Color(0xFFFF5061);
  static const Color _redSoft = Color(0xFFFFF1F3);
  static const Color _orange = Color(0xFFE58600);
  static const Color _orangeSoft = Color(0xFFFFFAE8);
  static const Color _green = Color(0xFF33BE74);
  static const Color _greenSoft = Color(0xFFEFFFF7);

  _ReportFilter _selectedFilter = _ReportFilter.emergency;
  String? _selectedAlertId;
  bool _hasFetchedOnce = false;

  double _screenScale(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final widthScale = (screenSize.width / 393).clamp(0.88, 1.0).toDouble();
    final heightScale = (screenSize.height / 852).clamp(0.82, 1.0).toDouble();
    return widthScale < heightScale ? widthScale : heightScale;
  }

  String get _childName {
    final name = _selectedChild.name.trim();
    return name.isEmpty ? 'سلمى' : name;
  }

  String get _deviceId {
    final deviceId = _selectedChild.deviceId.trim();
    return deviceId;
  }

  late ChildModel _selectedChild;

  @override
  void initState() {
    super.initState();
    _selectedChild = widget.child; // ✅ ابدأ بالطفل اللي اتبعت
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await context.read<NotificationsProvider>().fetchNotifications(
        childName: _selectedChild.name,
      );
      if (mounted) setState(() => _hasFetchedOnce = true);
    });
  }

  // ─── Convert NotificationModel → _ReportAlert ───────────────────────────

  /// Maps a NotificationModel (from provider/FCM) to a _ReportAlert for display.
  _ReportAlert _notificationToReportAlert(NotificationModel n) {
    final isEmergency = n.type == NotificationType.emergency;
    final isSos = n.icon == 'warning';           // SOS type
    final isEmergencyAudio = n.icon == 'mic';    // EMERGENCY_AUDIO type

    // Use real location data from API when available
    final locationName =
        n.locationName?.trim().isNotEmpty == true ? n.locationName! : '';
    final lat = n.latitude ?? 0.0;
    final lng = n.longitude ?? 0.0;

    // Human-readable description per notification type
    final description = isSos
        ? 'تم استلام نداء الطوارئ ورسالة صوتية من الجهاز - يرجى الرد فوراً'
        : isEmergencyAudio
            ? 'تم استلام تسجيل صوتي طارئ من الجهاز - يرجى الاستماع فوراً'
            : isEmergency
                ? 'تم استلام تنبيه طوارئ - يرجى المتابعة'
                : 'تنبيه يومي من النظام';

    // Build EmergencyAudioAlert so emergency cards are tappable
    EmergencyAudioAlert? emergencyAudio;
    if (isEmergency) {
      emergencyAudio = EmergencyAudioAlert(
        childName: _childName,
        deviceId: _deviceId,
        timestamp: n.createdAt,
        latitude: lat,
        longitude: lng,
        locationName: locationName,
        isSOSPressed: isSos,
        audioUrl: isEmergencyAudio ? (n.audioUrl ?? '') : '',
        audioFileName: n.audioFileName ?? '',
      );
    }

    return _ReportAlert(
      id: n.id,
      title: n.text,
      description: description,
      time: n.createdAt,
      locationName: locationName,
      kind: isEmergency ? _ReportAlertKind.emergency : _ReportAlertKind.daily,
      isSos: isSos,
      emergencyAudioAlert: emergencyAudio,
      // ✅ التعديل: بقينا نحلل النص نفسه (n.text) بدل ما نعتمد على
      // n.iconColor القادم من السيرفر (اللي بيرجع غالباً قيمة غير متوقعة)
      statusLabel: isEmergency ? null : _statusLabelFromText(n.text),
      statusTone: isEmergency ? null : _statusToneFromText(n.text),
    );
  }

  // ─── ✅ تعديل: تحديد الحالة (آمن / تحذير / خطر) من نص الإشعار ──────────
  //
  // بدل الاعتماد على n.iconColor (اللي بيوصل من السيرفر بقيمة غير دقيقة
  // لبعض أنواع الإشعارات)، بنحلل نص الإشعار نفسه (n.text) ونبحث عن كلمات
  // مفتاحية بتدل على درجة الخطورة. لو حابة تضيفي كلمات تانية مستقبلاً
  // (لو السيرفر بدأ يبعت نصوص جديدة)، زوّدي عليها هنا فقط.

  static const List<String> _dangerKeywords = [
    'خطيرة',
    'خطر',
    'مرتفع',
    'طوارئ',
  ];

  static const List<String> _warningKeywords = [
    'اقترب',
    'تحذير',
    'حدود',
    'غادر',
    'خرج',
  ];

  String _statusLabelFromText(String text) {
    final t = text.trim();

    if (_dangerKeywords.any((k) => t.contains(k))) {
      return 'خطر';
    }
    if (_warningKeywords.any((k) => t.contains(k))) {
      return 'تحذير';
    }
    return 'آمن';
  }

  _DailyStatusTone _statusToneFromText(String text) {
    final label = _statusLabelFromText(text);
    switch (label) {
      case 'خطر':
      case 'تحذير':
        return _DailyStatusTone.warning;
      default:
        return _DailyStatusTone.safe;
    }
  }

  // ─── Alerts list (provider-first, fallback to sample data) ───────────────
  List<_ReportAlert> _buildAlertsList(NotificationsProvider notifProvider) {
    if (notifProvider.isLoading) return const [];

    final providerAlerts = notifProvider.notifications
        .where((n) {
          if (n.childId == null) return false;
          return n.childId == _selectedChild.id; // ✅ بدل widget.child.id
        })
        .map(_notificationToReportAlert)
        .toList();

    // ✅ إضافة: ترتيب الإشعارات من الأحدث للأقدم (آخر إشعار وصل يظهر فوق)
    providerAlerts.sort((a, b) => b.time.compareTo(a.time));

    debugPrint('[ReportsScreen] providerAlerts built: ${providerAlerts.length}');

    if (providerAlerts.isNotEmpty) return providerAlerts;
    if (notifProvider.error == null && !_hasFetchedOnce) return const [];

    // ✅ إضافة: نرتب بيانات العينة (fallback) بنفس المنطق لو استخدمناها
    final sampleAlerts = List<_ReportAlert>.from(_sampleAlerts)
      ..sort((a, b) => b.time.compareTo(a.time));
    return sampleAlerts;
  }

  List<_ReportAlert> _visibleAlerts(List<_ReportAlert> allAlerts) {
    switch (_selectedFilter) {
      case _ReportFilter.all:
        return allAlerts;
      case _ReportFilter.emergency:
        return allAlerts
            .where((a) => a.kind == _ReportAlertKind.emergency)
            .toList(growable: false);
      case _ReportFilter.daily:
        return allAlerts
            .where((a) => a.kind == _ReportAlertKind.daily)
            .toList(growable: false);
      case _ReportFilter.today:
        final today = DateTime.now();
        return allAlerts
            .where(
              (a) =>
                  a.time.year == today.year &&
                  a.time.month == today.month &&
                  a.time.day == today.day,
            )
            .toList(growable: false);
    }
  }

  // ─── Stats derived from the selected child's alerts ──────────────────────
  //
  // ✅ تعديل: بقينا نحسب الحالة (آمن / خطر) من allAlerts (المفلترة بالطفل
  // المختار _selectedChild) بدل notifProvider.hasEmergencyNotifications
  // اللي كانت بترجع true لو فيه أي تنبيه طوارئ في الـ provider كله، حتى
  // لو خاص بطفل تاني غير المعروض حالياً.

  bool _hasEmergencyAlerts(List<_ReportAlert> allAlerts) {
    return allAlerts.any((a) => a.kind == _ReportAlertKind.emergency);
  }

  String _currentStatus(List<_ReportAlert> allAlerts) {
    return _hasEmergencyAlerts(allAlerts) ? 'خطر' : 'آمن';
  }

  Color _currentStatusColor(List<_ReportAlert> allAlerts) {
    return _hasEmergencyAlerts(allAlerts) ? _red : _green;
  }

  Color _currentStatusBg(List<_ReportAlert> allAlerts) {
    return _hasEmergencyAlerts(allAlerts) ? _redSoft : _greenSoft;
  }

  Color _currentStatusBorder(List<_ReportAlert> allAlerts) {
    return _hasEmergencyAlerts(allAlerts)
        ? const Color(0xFFFFCED5)
        : const Color(0xFFC8F4DF);
  }

  // ─── Section info derived from provider ──────────────────────────────────

  _ReportSectionInfo _buildSectionInfo(
    NotificationsProvider notifProvider,
    List<_ReportAlert> allAlerts,
  ) {
    final emergencyCount = allAlerts
        .where((a) => a.kind == _ReportAlertKind.emergency)
        .length;
    final dailyCount =
        allAlerts.where((a) => a.kind == _ReportAlertKind.daily).length;

    switch (_selectedFilter) {
      case _ReportFilter.emergency:
        return _ReportSectionInfo(
          title: 'تنبيهات الطوارئ',
          badgeText: '$emergencyCount جديد',
          accentColor: _red,
          badgeBackgroundColor: _redSoft,
          badgeTextColor: _red,
        );
      case _ReportFilter.daily:
        return _ReportSectionInfo(
          title: 'التنبيهات اليومية',
          badgeText: '$dailyCount تنبيهات',
          accentColor: const Color(0xFFFFC247),
          badgeBackgroundColor: const Color(0xFFFFF6D9),
          badgeTextColor: _orange,
        );
      case _ReportFilter.all:
        return _ReportSectionInfo(
          title: 'كل التنبيهات',
          badgeText: '${allAlerts.length} تنبيهات',
          accentColor: _purple,
          badgeBackgroundColor: const Color(0xFFEAFBFF),
          badgeTextColor: const Color(0xFF4861CF),
        );
      case _ReportFilter.today:
        return const _ReportSectionInfo(
          title: 'تنبيهات اليوم',
          badgeText: 'اليوم',
          accentColor: _purple,
          badgeBackgroundColor: Color(0xFFEAFBFF),
          badgeTextColor: Color(0xFF4861CF),
        );
    }
  }

  // ─── Navigation ──────────────────────────────────────────────────────────

  void _goHome() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
      (route) => false,
    );
  }

  void _openSettings() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const SettingScreen()),
    );
  }

  void _onBottomNavTap(int index) {
    if (index == MainBottomNav.reportsIndex) return;

    switch (index) {
      case MainBottomNav.homeIndex:
        _goHome();
        return;
      case MainBottomNav.mapIndex:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => SafeZonesScreen(child: widget.child),
          ),
        );
        return;
      case MainBottomNav.chatIndex:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ChatbotScreen(child: widget.child),
          ),
        );
        return;
      case MainBottomNav.settingsIndex:
        _openSettings();
        return;
    }
  }

  Future<void> _selectAndOpenAlert(_ReportAlert alert) async {
    final emergencyAudioAlert = alert.emergencyAudioAlert;
    if (emergencyAudioAlert == null) return;

    setState(() {
      _selectedAlertId = alert.id;
    });

    // Mark as read in provider
    if (mounted) {
      context.read<NotificationsProvider>().markAsRead(alert.id);
    }

    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            EmergencyAlertDetailsScreen(alert: emergencyAudioAlert),
      ),
    );
  }

  // ✅ إضافة: تعيين كل إشعارات الطفل المختار كمقروءة
  Future<void> _markAllAsRead() async {
    await context.read<NotificationsProvider>().markAllAsRead();
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم تعيين كل التنبيهات كمقروءة')),
    );
  }

  // ─── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final scale = _screenScale(context);
    final userName =
        context.watch<AuthProvider>().user?.name.trim().isNotEmpty == true
            ? context.watch<AuthProvider>().user!.name.trim()
            : 'مروة عبد الرحمن';

    // Watch NotificationsProvider for live updates (FCM + API)
    final notifProvider = context.watch<NotificationsProvider>();

    final allAlerts = _buildAlertsList(notifProvider);
    final visibleAlerts = _visibleAlerts(allAlerts);
    final sectionInfo = _buildSectionInfo(notifProvider, allAlerts);

    // ✅ إضافة: عدد الإشعارات الغير مقروءة الخاصة بالطفل المختار فقط
    final unreadCountForChild = notifProvider.notifications
        .where((n) => n.childId == _selectedChild.id && !n.isRead)
        .length;

    return Scaffold(
      backgroundColor: _pageBackground,
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _buildHeader(
                      scale: scale,
                      userName: userName,
                      unreadCount: unreadCountForChild,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        16 * scale,
                        14 * scale,
                        16 * scale,
                        12 * scale,
                      ),
                      child: Column(
                        children: [
                          _buildStatsRow(scale, notifProvider, allAlerts),
                          SizedBox(height: 16 * scale),
                          _buildFilters(scale),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _buildAlertsSectionHeader(
                      scale: scale,
                      sectionInfo: sectionInfo,
                    ),
                  ),

                  // Loading state
                  if (notifProvider.isLoading)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 48 * scale),
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                    )

                  // Error state
                  else if (notifProvider.error != null && allAlerts.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 48 * scale),
                        child: Center(
                          child: Text(
                            'تعذر تحميل التنبيهات',
                            style: GoogleFonts.cairo(
                              fontSize: 14 * scale,
                              color: _muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    )

                  // Empty state
                  else if (visibleAlerts.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 48 * scale),
                        child: Center(
                          child: Text(
                            'لا توجد تنبيهات',
                            style: GoogleFonts.cairo(
                              fontSize: 14 * scale,
                              color: _muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    )

                  // Alerts list
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        16 * scale,
                        12 * scale,
                        16 * scale,
                        20 * scale,
                      ),
                      sliver: SliverList.separated(
                        itemCount: visibleAlerts.length,
                        separatorBuilder: (_, __) =>
                            SizedBox(height: 14 * scale),
                        itemBuilder: (context, index) {
                          final alert = visibleAlerts[index];
                          if (alert.kind == _ReportAlertKind.daily) {
                            return _buildDailyAlertCard(
                              alert: alert,
                              scale: scale,
                            );
                          }
                          return _buildAlertCard(
                            alert: alert,
                            scale: scale,
                            isSelected: _selectedAlertId == alert.id,
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: MainBottomNav(
                currentIndex: MainBottomNav.reportsIndex,
                onTap: _onBottomNavTap,
                sizeScale: scale,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Sample data (fallback only) ─────────────────────────────────────────

  DateTime get _sampleToday {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  EmergencyAudioAlert _buildEmergencyAudioAlert({
    required String id,
    required DateTime time,
    required String locationName,
    required bool isSos,
  }) {
    return EmergencyAudioAlert(
      childName: _childName,
      deviceId: _deviceId,
      timestamp: time,
      latitude: 31.0444,
      longitude: 31.3847,
      locationName: locationName,
      isSOSPressed: isSos,
      audioUrl: '',
      audioFileName: '',
    );
  }

  List<_ReportAlert> get _sampleAlerts {
    final today = _sampleToday;
    final schoolTimeAlert =
        DateTime(today.year, today.month, today.day, 11, 45);
    final safeZoneAlert = DateTime(today.year, today.month, today.day, 10, 3);
    final sosAlertTime = DateTime(today.year, today.month, today.day, 10, 35);
    final dailyAlertTime = DateTime(today.year, today.month, today.day, 8, 30);
    final dailyWarningTime =
        DateTime(today.year, today.month, today.day, 10, 3);
    final dailySafeTime = DateTime(today.year, today.month, today.day, 10, 35);
    final dailySchoolEndTime =
        DateTime(today.year, today.month, today.day, 11, 45);
    final dailyHomeTime = DateTime(today.year, today.month, today.day, 14, 15);

    final sosAlert = _buildEmergencyAudioAlert(
      id: '20260514155821877_24762b38bd9443f68c589848199b00f0',
      time: sosAlertTime,
      locationName: 'المدرسة الدولية - الحدود الشمالية',
      isSos: true,
    );

    return <_ReportAlert>[
      _ReportAlert(
        id: 'school-end',
        title: 'اقترب موعد انتهاء اليوم الدراسي لـ $_childName',
        description: 'يرجى التوجه لاصطحابها في أقرب وقت ممكن',
        time: schoolTimeAlert,
        locationName: 'المدرسة الدولية - 10:03 ص',
        kind: _ReportAlertKind.emergency,
        emergencyAudioAlert: _buildEmergencyAudioAlert(
          id: 'school-end-alert',
          time: schoolTimeAlert,
          locationName: 'المدرسة الدولية - 10:03 ص',
          isSos: false,
        ),
      ),
      _ReportAlert(
        id: 'safe-zone',
        title: '$_childName تقترب من حدود منطقة الأمان',
        description: 'اقتربت $_childName من الحدود المخصصة للمنطقة الآمنة',
        time: safeZoneAlert,
        locationName: 'منطقة الأمان - الحدود الشمالية',
        kind: _ReportAlertKind.emergency,
        emergencyAudioAlert: _buildEmergencyAudioAlert(
          id: 'safe-zone-alert',
          time: safeZoneAlert,
          locationName: 'منطقة الأمان - الحدود الشمالية',
          isSos: false,
        ),
      ),
      _ReportAlert(
        id: 'sos',
        title: '$_childName ضغطت زر الطوارئ',
        description:
            'تم استلام نداء الطوارئ ورسالة صوتية من الجهاز - يرجى الرد فوراً',
        time: sosAlertTime,
        locationName: sosAlert.locationName,
        kind: _ReportAlertKind.emergency,
        isSos: true,
        emergencyAudioAlert: sosAlert,
      ),
      _ReportAlert(
        id: 'daily-arrival',
        title: '$_childName وصلت المدرسة بأمان',
        description: 'تم تأكيد وصولها داخل المنطقة الآمنة بنجاح',
        time: dailyAlertTime,
        locationName: 'المدرسة الدولية',
        kind: _ReportAlertKind.daily,
        statusLabel: 'آمن',
        statusTone: _DailyStatusTone.safe,
      ),
      _ReportAlert(
        id: 'daily-near-zone',
        title: '$_childName اقتربت من حدود المنطقة الآمنة',
        description: 'تحذير اقتراب من الحدود المخصصة للمنطقة',
        time: dailyWarningTime,
        locationName: 'منطقة الأمان',
        kind: _ReportAlertKind.daily,
        statusLabel: 'تحذير',
        statusTone: _DailyStatusTone.warning,
      ),
      _ReportAlert(
        id: 'daily-inside-zone',
        title: '$_childName الآن داخل منطقة أمان',
        description: 'عادت $_childName داخل الحدود الآمنة المحددة',
        time: dailySafeTime,
        locationName: 'منطقة الأمان',
        kind: _ReportAlertKind.daily,
        statusLabel: 'آمن',
        statusTone: _DailyStatusTone.safe,
      ),
      _ReportAlert(
        id: 'daily-school-end',
        title: 'اقترب موعد نهاية اليوم الدراسي لـ $_childName',
        description: 'يرجى التوجه لاصطحابها من المدرسة',
        time: dailySchoolEndTime,
        locationName: 'المدرسة الدولية',
        kind: _ReportAlertKind.daily,
        statusLabel: 'تنبيه',
        statusTone: _DailyStatusTone.notice,
      ),
      _ReportAlert(
        id: 'daily-home',
        title: '$_childName وصلت إلى المنزل',
        description: 'تم تسجيل وصولها إلى منطقة المنزل بأمان',
        time: dailyHomeTime,
        locationName: 'المنزل',
        kind: _ReportAlertKind.daily,
        statusLabel: 'آمن',
        statusTone: _DailyStatusTone.safe,
      ),
    ];
  }

  // ─── UI helpers ──────────────────────────────────────────────────────────
  Widget _buildHeader({
    required double scale,
    required String userName,
    required int unreadCount,
  }) {
    final children = context.read<ChildProvider>().children;

    return Container(
      color: _surface,
      padding: EdgeInsets.fromLTRB(
        16 * scale,
        (16 + MediaQuery.paddingOf(context).top) * scale,
        16 * scale,
        14 * scale,
      ),
      child: Column(
        children: [
          SizedBox(
            height: 58 * scale,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // ✅ Avatar قابل للضغط لاختيار طفل تاني
                Align(
                  alignment: Alignment.centerRight,
                  child: children.length > 1
                      ? GestureDetector(
                          onTap: () => _showChildPicker(children),
                          child: Stack(
                            children: [
                              _buildAvatar(scale),
                              Positioned(
                                bottom: 0,
                                left: 0,
                                child: Container(
                                  padding: EdgeInsets.all(2 * scale),
                                  decoration: const BoxDecoration(
                                    color: _purple,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.swap_horiz_rounded,
                                    size: 10 * scale,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : _buildAvatar(scale),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'التقارير اليومية',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 23 * scale,
                        height: 1.1,
                        fontWeight: FontWeight.w900,
                        color: _heading,
                      ),
                    ),
                    SizedBox(height: 7 * scale),
                    // ✅ اسم الطفل قابل للضغط
                    GestureDetector(
                      onTap: children.length > 1
                          ? () => _showChildPicker(children)
                          : null,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _childName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 11 * scale,
                              height: 1,
                              fontWeight: FontWeight.w700,
                              color: children.length > 1 ? _purple : _muted,
                            ),
                          ),
                          if (children.length > 1) ...[
                            SizedBox(width: 4 * scale),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 14 * scale,
                              color: _purple,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                // ✅ إضافة: زرار "تعيين الكل كمقروء" في الناحية الشمال الفاضية
                Align(
                  alignment: Alignment.centerLeft,
                  child: _buildMarkAllReadButton(
                    scale: scale,
                    unreadCount: unreadCount,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ✅ إضافة: زرار "تعيين الكل كمقروء" مع عداد صغير بعدد الإشعارات الغير مقروءة
  Widget _buildMarkAllReadButton({
    required double scale,
    required int unreadCount,
  }) {
    final hasUnread = unreadCount > 0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: hasUnread ? _markAllAsRead : null,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 40 * scale,
          height: 40 * scale,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: hasUnread
                ? _purple.withValues(alpha: 0.1)
                : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                Icons.done_all_rounded,
                size: 20 * scale,
                color: hasUnread ? _purple : _muted,
              ),
              if (hasUnread)
                Positioned(
                  top: -4 * scale,
                  right: -6 * scale,
                  child: Container(
                    constraints: BoxConstraints(minWidth: 16 * scale),
                    padding: EdgeInsets.symmetric(
                      horizontal: 4 * scale,
                      vertical: 1 * scale,
                    ),
                    decoration: BoxDecoration(
                      color: _red,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white, width: 1.4 * scale),
                    ),
                    child: Text(
                      unreadCount > 99 ? '99+' : '$unreadCount',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        fontSize: 8 * scale,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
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

  void _showChildPicker(List<ChildModel> children) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.7,
          child: Column(
            children: [
              const SizedBox(height: 16),

              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0DEED),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'اختر الطفل',
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: _heading,
                ),
              ),

              const SizedBox(height: 8),

              Expanded(
                child: ListView.builder(
                  itemCount: children.length,
                  itemBuilder: (context, index) {
                    final child = children[index];

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _purple,
                        child: Text(
                          child.name.characters.first,
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      title: Text(
                        child.name,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w700,
                          color: _heading,
                        ),
                      ),
                      trailing: _selectedChild.id == child.id
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: _purple,
                            )
                          : null,
                      onTap: () {
                        Navigator.pop(ctx);

                        if (_selectedChild.id == child.id) return;

                        setState(() {
                          _selectedChild = child;
                          _hasFetchedOnce = false;
                          _selectedAlertId = null;
                        });

                        context
                            .read<NotificationsProvider>()
                            .fetchNotifications(
                              childName: child.name,
                            );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(double scale) {
    return Container(
      width: 52 * scale,
      height: 52 * scale,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: _purple,
        shape: BoxShape.circle,
      ),
      child: Text(
        _childName.characters.first,
        style: GoogleFonts.cairo(
          fontSize: 18 * scale,
          height: 1,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildStatsRow(
    double scale,
    NotificationsProvider notifProvider,
    List<_ReportAlert> allAlerts,
  ) {
    final emergencyCount =
        allAlerts.where((a) => a.kind == _ReportAlertKind.emergency).length;
    final dailyCount =
        allAlerts.where((a) => a.kind == _ReportAlertKind.daily).length;

    final stats = <_ReportStat>[
      // ✅ تعديل: بقت الحالة بتُحسب من allAlerts (المفلترة بالطفل المختار)
      // مش من notifProvider.hasEmergencyNotifications
      _ReportStat(
        value: _currentStatus(allAlerts),
        label: 'الحالة الآن',
        valueColor: _currentStatusColor(allAlerts),
        backgroundColor: _currentStatusBg(allAlerts),
        borderColor: _currentStatusBorder(allAlerts),
      ),
      _ReportStat(
        value: '$dailyCount',
        label: 'تنبيه يومي',
        valueColor: _orange,
        backgroundColor: _orangeSoft,
        borderColor: const Color(0xFFF8DE9C),
      ),
      _ReportStat(
        value: '$emergencyCount',
        label: 'تنبيه طوارئ',
        valueColor: _red,
        backgroundColor: _redSoft,
        borderColor: const Color(0xFFFFCED5),
      ),
    ];

    return Row(
      children: stats
          .map(
            (stat) => Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4 * scale),
                child: _buildStatCard(stat: stat, scale: scale),
              ),
            ),
          )
          .toList(growable: false),
    );
  }

  Widget _buildStatCard({
    required _ReportStat stat,
    required double scale,
  }) {
    return Container(
      height: 64 * scale,
      padding: EdgeInsets.symmetric(
        horizontal: 8 * scale,
        vertical: 8 * scale,
      ),
      decoration: BoxDecoration(
        color: stat.backgroundColor,
        borderRadius: BorderRadius.circular(14 * scale),
        border: Border.all(color: stat.borderColor),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            stat.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              fontSize: stat.value == 'آمن' || stat.value == 'خطر'
                  ? 18 * scale
                  : 20 * scale,
              height: 1,
              fontWeight: FontWeight.w900,
              color: stat.valueColor,
            ),
          ),
          SizedBox(height: 9 * scale),
          Text(
            stat.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              fontSize: 10 * scale,
              height: 1,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF8F94AA),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(double scale) {
    return Row(
      children: [
        _buildFilterChip(
          label: 'الكل',
          scale: scale,
          selected: _selectedFilter == _ReportFilter.all,
          onTap: () => _setFilter(_ReportFilter.all),
        ),
        SizedBox(width: 12 * scale),
        _buildFilterChip(
          label: 'الطوارئ',
          scale: scale,
          selected: _selectedFilter == _ReportFilter.emergency,
          onTap: () => _setFilter(_ReportFilter.emergency),
        ),
        SizedBox(width: 12 * scale),
        _buildFilterChip(
          label: 'اليومية',
          scale: scale,
          selected: _selectedFilter == _ReportFilter.daily,
          onTap: () => _setFilter(_ReportFilter.daily),
        ),
        const Spacer(),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _setFilter(_ReportFilter.today),
            borderRadius: BorderRadius.circular(9 * scale),
            child: Ink(
              height: 34 * scale,
              padding: EdgeInsets.symmetric(horizontal: 11 * scale),
              decoration: BoxDecoration(
                color: _selectedFilter == _ReportFilter.today
                    ? const Color(0xFFEAFBFF)
                    : const Color(0xFFFAFAFF),
                borderRadius: BorderRadius.circular(9 * scale),
                border: Border.all(color: const Color(0xFFE4E3F0)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 14 * scale,
                    color: _selectedFilter == _ReportFilter.today
                        ? const Color(0xFF4861CF)
                        : const Color(0xFF8E95AA),
                  ),
                  SizedBox(width: 6 * scale),
                  Text(
                    'اليوم',
                    style: GoogleFonts.cairo(
                      fontSize: 10 * scale,
                      fontWeight: FontWeight.w700,
                      color: _selectedFilter == _ReportFilter.today
                          ? const Color(0xFF4861CF)
                          : const Color(0xFF8E95AA),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _setFilter(_ReportFilter filter) {
    setState(() {
      _selectedFilter = filter;
      _selectedAlertId = null;
    });
  }

  Widget _buildFilterChip({
    required String label,
    required double scale,
    bool selected = false,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8 * scale),
        child: Ink(
          height: 26 * scale,
          padding: EdgeInsets.symmetric(horizontal: 13 * scale),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFEAFBFF) : Colors.transparent,
            borderRadius: BorderRadius.circular(8 * scale),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 11 * scale,
                height: 1,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                color: selected
                    ? const Color(0xFF4861CF)
                    : const Color(0xFF8179A5),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAlertsSectionHeader({
    required double scale,
    required _ReportSectionInfo sectionInfo,
  }) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16 * scale,
        16 * scale,
        16 * scale,
        14 * scale,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFF1F3FA),
        border: Border(top: BorderSide(color: Color(0xFFE8EAF2))),
      ),
      child: Row(
        children: [
          Text(
            sectionInfo.title,
            style: GoogleFonts.cairo(
              fontSize: 15 * scale,
              height: 1,
              fontWeight: FontWeight.w900,
              color: _heading,
            ),
          ),
          const Spacer(),
          Row(
            mainAxisSize: MainAxisSize.min,
            textDirection: TextDirection.ltr,
            children: [
              Container(
                width: 2 * scale,
                height: 18 * scale,
                decoration: BoxDecoration(
                  color: sectionInfo.accentColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              SizedBox(width: 8 * scale),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 8 * scale,
                  vertical: 3 * scale,
                ),
                decoration: BoxDecoration(
                  color: sectionInfo.badgeBackgroundColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  sectionInfo.badgeText,
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.cairo(
                    fontSize: 9 * scale,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    color: sectionInfo.badgeTextColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDailyAlertCard({
    required _ReportAlert alert,
    required double scale,
  }) {
    final tone = alert.statusTone ?? _DailyStatusTone.safe;
    final toneColors = _dailyToneColors(tone);
    final textColumnWidth = 205 * scale;

    return Container(
      constraints: BoxConstraints(minHeight: 104 * scale),
      padding: EdgeInsets.fromLTRB(
        12 * scale,
        14 * scale,
        14 * scale,
        12 * scale,
      ),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(15 * scale),
        border: Border.all(color: toneColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: toneColors.shadowColor,
            blurRadius: 18 * scale,
            offset: Offset(0, 8 * scale),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            textDirection: TextDirection.ltr,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 33 * scale,
                height: 33 * scale,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: toneColors.iconBackgroundColor,
                  borderRadius: BorderRadius.circular(10 * scale),
                ),
                child: Icon(
                  Icons.shield_outlined,
                  size: 17 * scale,
                  color: toneColors.iconColor,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: textColumnWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alert.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.cairo(
                        fontSize: 13 * scale,
                        height: 1.35,
                        fontWeight: FontWeight.w900,
                        color: _heading,
                      ),
                    ),
                    SizedBox(height: 8 * scale),
                    Text(
                      alert.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.cairo(
                        fontSize: 10 * scale,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF858DA5),
                      ),
                    ),
                    SizedBox(height: 7 * scale),
                    Text(
                      _formatTime(alert.time),
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.cairo(
                        fontSize: 9 * scale,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF9DA5BA),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 10 * scale),
          Row(
            textDirection: TextDirection.ltr,
            children: [
              SizedBox(width: 33 * scale),
              const Spacer(),
              SizedBox(
                width: textColumnWidth,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 9 * scale,
                      vertical: 4 * scale,
                    ),
                    decoration: BoxDecoration(
                      color: toneColors.badgeBackgroundColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      alert.statusLabel ?? 'آمن',
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.cairo(
                        fontSize: 9 * scale,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        color: toneColors.badgeTextColor,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAlertCard({
    required _ReportAlert alert,
    required double scale,
    required bool isSelected,
  }) {
    final isEmergency = alert.kind == _ReportAlertKind.emergency;
    final markerColor = isEmergency ? _red : _green;
    final textColumnWidth = 205 * scale;
    final cardRadius = BorderRadius.circular(15 * scale);
    final cardShadow = [
      BoxShadow(
        color: isEmergency ? const Color(0x14FF5061) : const Color(0x1233BE74),
        blurRadius: 18 * scale,
        offset: Offset(0, 8 * scale),
      ),
    ];
    final cardBody = Container(
      constraints: BoxConstraints(
        minHeight: isSelected ? 118 * scale : 112 * scale,
      ),
      padding: EdgeInsets.fromLTRB(
        12 * scale,
        14 * scale,
        14 * scale,
        12 * scale,
      ),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: cardRadius,
        border: Border.all(
          color: isEmergency
              ? const Color(0xFFFFDCE2)
              : const Color(0xFFE4F4EC),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            textDirection: TextDirection.ltr,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: isSelected ? 12 * scale : 7 * scale,
                height: 7 * scale,
                margin: EdgeInsets.only(top: 7 * scale),
                decoration: BoxDecoration(
                  color: markerColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: textColumnWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alert.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.cairo(
                        fontSize: 13 * scale,
                        height: 1.35,
                        fontWeight: FontWeight.w900,
                        color: _heading,
                      ),
                    ),
                    SizedBox(height: 12 * scale),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        alert.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: GoogleFonts.cairo(
                          fontSize: 10 * scale,
                          height: 1.45,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF858DA5),
                        ),
                      ),
                    ),
                    SizedBox(height: 7 * scale),
                    Text(
                      _formatTime(alert.time),
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.cairo(
                        fontSize: 9 * scale,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF9DA5BA),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 13 * scale),
          if (isSelected)
            Row(
              textDirection: TextDirection.ltr,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 9 * scale,
                    vertical: 5 * scale,
                  ),
                  decoration: BoxDecoration(
                    color: _redSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'SOS',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: GoogleFonts.cairo(
                      fontSize: 8 * scale,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      color: _red,
                    ),
                  ),
                ),
                SizedBox(width: 8 * scale),
                Container(
                  width: 5 * scale,
                  height: 5 * scale,
                  decoration: const BoxDecoration(
                    color: _red,
                    shape: BoxShape.circle,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: textColumnWidth,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      alert.locationName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.cairo(
                        fontSize: 9 * scale,
                        height: 1,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF9DA5BA),
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            Row(
              textDirection: TextDirection.ltr,
              children: [
                Icon(
                  Icons.location_on_outlined,
                  color: markerColor,
                  size: 13 * scale,
                ),
                const Spacer(),
                SizedBox(
                  width: textColumnWidth,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      alert.locationName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.cairo(
                        fontSize: 9 * scale,
                        height: 1,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF9DA5BA),
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );

    final content = Container(
      decoration: BoxDecoration(
        borderRadius: cardRadius,
        boxShadow: cardShadow,
      ),
      child: ClipRRect(
        borderRadius: cardRadius,
        child: Stack(
          children: [
            cardBody,
            if (isSelected)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 3 * scale,
                  color: _red,
                ),
              ),
          ],
        ),
      ),
    );

    if (alert.emergencyAudioAlert == null) {
      return content;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _selectAndOpenAlert(alert),
        borderRadius: BorderRadius.circular(15 * scale),
        child: content,
      ),
    );
  }

  String _formatTime(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour < 12 ? 'ص' : 'م';
    return '$hour:$minute $period';
  }

  _DailyToneColors _dailyToneColors(_DailyStatusTone tone) {
    switch (tone) {
      case _DailyStatusTone.safe:
        return const _DailyToneColors(
          iconColor: _green,
          iconBackgroundColor: _greenSoft,
          badgeTextColor: _green,
          badgeBackgroundColor: _greenSoft,
          borderColor: Color(0xFFE7EDF5),
          shadowColor: Color(0x12000000),
        );
      case _DailyStatusTone.warning:
        return const _DailyToneColors(
          iconColor: _orange,
          iconBackgroundColor: _orangeSoft,
          badgeTextColor: _orange,
          badgeBackgroundColor: _orangeSoft,
          borderColor: Color(0xFFFFE8B7),
          shadowColor: Color(0x14E58600),
        );
      case _DailyStatusTone.notice:
        return const _DailyToneColors(
          iconColor: _orange,
          iconBackgroundColor: _orangeSoft,
          badgeTextColor: _orange,
          badgeBackgroundColor: _orangeSoft,
          borderColor: Color(0xFFE7EDF5),
          shadowColor: Color(0x12000000),
        );
    }
  }
}

// ─── Data classes ─────────────────────────────────────────────────────────────

class _ReportStat {
  const _ReportStat({
    required this.value,
    required this.label,
    required this.valueColor,
    required this.backgroundColor,
    required this.borderColor,
  });

  final String value;
  final String label;
  final Color valueColor;
  final Color backgroundColor;
  final Color borderColor;
}

class _ReportAlert {
  const _ReportAlert({
    required this.id,
    required this.title,
    required this.description,
    required this.time,
    required this.locationName,
    required this.kind,
    this.isSos = false,
    this.emergencyAudioAlert,
    this.statusLabel,
    this.statusTone,
  });

  final String id;
  final String title;
  final String description;
  final DateTime time;
  final String locationName;
  final _ReportAlertKind kind;
  final bool isSos;
  final EmergencyAudioAlert? emergencyAudioAlert;
  final String? statusLabel;
  final _DailyStatusTone? statusTone;
}

class _ReportSectionInfo {
  const _ReportSectionInfo({
    required this.title,
    required this.badgeText,
    required this.accentColor,
    required this.badgeBackgroundColor,
    required this.badgeTextColor,
  });

  final String title;
  final String badgeText;
  final Color accentColor;
  final Color badgeBackgroundColor;
  final Color badgeTextColor;
}

class _DailyToneColors {
  const _DailyToneColors({
    required this.iconColor,
    required this.iconBackgroundColor,
    required this.badgeTextColor,
    required this.badgeBackgroundColor,
    required this.borderColor,
    required this.shadowColor,
  });

  final Color iconColor;
  final Color iconBackgroundColor;
  final Color badgeTextColor;
  final Color badgeBackgroundColor;
  final Color borderColor;
  final Color shadowColor;
}

enum _ReportAlertKind { emergency, daily }

enum _ReportFilter { all, emergency, daily, today }

enum _DailyStatusTone { safe, warning, notice }