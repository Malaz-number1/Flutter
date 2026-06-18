import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ChatbotPlusScreen extends StatefulWidget {
  const ChatbotPlusScreen({super.key});

  @override
  State<ChatbotPlusScreen> createState() => _ChatbotPlusScreenState();
}

class _ChatbotPlusScreenState extends State<ChatbotPlusScreen>
    with SingleTickerProviderStateMixin {
  static const Color _purple = Color(0xFF8A7AC8);
  static const Color _deepPurple = Color(0xFF7567BE);
  static const Color _pageBackground = Color(0xFFF8F8FF);
  static const Color _ink = Color(0xFF5D5A86);
  static const Color _muted = Color(0xFFA6A5BE);

  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _screenScale(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final widthScale = (screenSize.width / 393).clamp(0.88, 1.0).toDouble();
    final heightScale = (screenSize.height / 852).clamp(0.82, 1.0).toDouble();
    return widthScale < heightScale ? widthScale : heightScale;
  }

  @override
  Widget build(BuildContext context) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _pageBackground,
        body: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Column(
              children: [
                _buildHero(scale),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      scaled(14),
                      scaled(14),
                      scaled(14),
                      scaled(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildPlans(scale),
                        SizedBox(height: scaled(14)),
                        _buildRefundBanner(scale),
                        SizedBox(height: scaled(18)),
                        _buildSubscribeButton(scale),
                        SizedBox(height: scaled(10)),
                        Text(
                          'ربما لاحقا',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            color: _muted,
                            fontSize: scaled(12),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: scaled(18)),
                        _buildBenefits(scale),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHero(double scale) {
    double scaled(double value) => value * scale;
    final topPadding = MediaQuery.paddingOf(context).top;

    return Container(
      width: double.infinity,
      height: topPadding + scaled(150),
      padding: EdgeInsets.fromLTRB(
        scaled(18),
        topPadding + scaled(20),
        scaled(18),
        scaled(18),
      ),
      decoration: const BoxDecoration(color: _purple),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'اشترك في الخطة المميزة',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              color: Colors.white,
              fontSize: scaled(23),
              height: 1.2,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: scaled(10)),
          Text(
            'نصائح وتحليلات ذكية تساعدك تنمّي وعيك بلا حدود',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: scaled(12),
              height: 1.25,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: scaled(12)),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: scaled(14),
              vertical: scaled(7),
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(scaled(18)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: _deepPurple,
                  size: scaled(14),
                ),
                SizedBox(width: scaled(6)),
                Text(
                  'ج.م 99 شهريا فقط',
                  style: GoogleFonts.cairo(
                    color: _deepPurple,
                    fontSize: scaled(11),
                    height: 1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlans(double scale) {
    double scaled(double value) => value * scale;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'اختر خطتك',
          textAlign: TextAlign.right,
          style: GoogleFonts.cairo(
            color: _ink,
            fontSize: scaled(14),
            height: 1,
            fontWeight: FontWeight.w900,
          ),
        ),
        SizedBox(height: scaled(8)),
        SizedBox(
          height: scaled(160),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: _PlanCard(
                  title: 'عائلي',
                  price: '٢٩٩',
                  period: 'سنة',
                  subtitle: 'ج.م / شهر',
                  scale: scale,
                ),
              ),
              SizedBox(width: scaled(10)),
              Expanded(
                child: _PlanCard(
                  title: 'سنوي',
                  price: '١٩٩',
                  period: 'سنة',
                  subtitle: 'وفر ٣٤٪',
                  featured: true,
                  scale: scale,
                ),
              ),
              SizedBox(width: scaled(10)),
              Expanded(
                child: _PlanCard(
                  title: 'شهري',
                  price: '٢٩',
                  period: 'شهر',
                  subtitle: 'ج.م / شهر',
                  scale: scale,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRefundBanner(double scale) {
    double scaled(double value) => value * scale;

    return Container(
      height: scaled(44),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F7F2),
        borderRadius: BorderRadius.circular(scaled(9)),
        border: Border.all(color: const Color(0xFFBDEDE0)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.verified_user_outlined,
            color: const Color(0xFF63D7B8),
            size: scaled(18),
          ),
          SizedBox(width: scaled(8)),
          Text(
            'ضمان استرداد كامل خلال ٧ أيام',
            style: GoogleFonts.cairo(
              color: const Color(0xFF54C9AD),
              fontSize: scaled(12),
              height: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscribeButton(double scale) {
    double scaled(double value) => value * scale;

    return SizedBox(
      height: scaled(54),
      child: ElevatedButton(
        onPressed: () {
          debugPrint('Subscribe Now');
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: _purple,
          foregroundColor: Colors.white,
          elevation: 10,
          shadowColor: _purple.withValues(alpha: 0.28),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(scaled(6)),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'اشترك الآن',
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontSize: scaled(15),
                height: 1,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBenefits(double scale) {
    double scaled(double value) => value * scale;
    const benefits = [
      _BenefitData(
        icon: Icons.shield_outlined,
        iconColor: Color(0xFFFF8C98),
        iconBackground: Color(0xFFFFECEF),
        text: 'تركيز على الطوارئ الفورية',
      ),
      _BenefitData(
        icon: Icons.psychology_outlined,
        iconColor: Color(0xFF8D96FF),
        iconBackground: Color(0xFFEDEEFB),
        text: 'مساعد ذكاء اصطناعي متخصص',
      ),
      _BenefitData(
        icon: Icons.insert_chart_outlined_rounded,
        iconColor: Color(0xFF65C9F2),
        iconBackground: Color(0xFFE8F8FF),
        text: 'تقارير النشاط اليومية',
      ),
      _BenefitData(
        icon: Icons.groups_2_outlined,
        iconColor: Color(0xFFBDA6FF),
        iconBackground: Color(0xFFF2EDFF),
        text: 'إضافة حتى ٤ أطفال معا',
      ),
    ];

    return Container(
      padding: EdgeInsets.fromLTRB(
        scaled(18),
        scaled(18),
        scaled(18),
        scaled(8),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scaled(14)),
        boxShadow: [
          BoxShadow(
            color: const Color(0x128A7AC8),
            blurRadius: scaled(20),
            offset: Offset(0, scaled(10)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'ما الذي ستحصل عليه؟',
            textAlign: TextAlign.right,
            style: GoogleFonts.cairo(
              color: _ink,
              fontSize: scaled(16),
              height: 1.1,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: scaled(12)),
          for (var index = 0; index < benefits.length; index++) ...[
            _BenefitRow(data: benefits[index], scale: scale),
            if (index != benefits.length - 1)
              Divider(
                height: scaled(16),
                color: const Color(0xFFEDEEF7),
              ),
          ],
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.price,
    required this.period,
    required this.subtitle,
    required this.scale,
    this.featured = false,
  });

  final String title;
  final String price;
  final String period;
  final String subtitle;
  final double scale;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    double scaled(double value) => value * scale;

    return Container(
      height: featured ? scaled(156) : scaled(112),
      padding: EdgeInsets.symmetric(
        horizontal: scaled(10),
        vertical: scaled(12),
      ),
      decoration: BoxDecoration(
        color: featured ? const Color(0xFFE8E2F5) : Colors.white,
        borderRadius: BorderRadius.circular(scaled(13)),
        border: Border.all(
          color: featured ? const Color(0xFF806CFF) : const Color(0xFFE2E4F5),
          width: scaled(featured ? 2 : 1),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0x128A7AC8),
            blurRadius: scaled(18),
            offset: Offset(0, scaled(8)),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (featured) ...[
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: scaled(8),
                vertical: scaled(4),
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFFFD95A),
                borderRadius: BorderRadius.circular(scaled(10)),
              ),
              child: Text(
                'الأكثر شعبية',
                style: GoogleFonts.cairo(
                  color: const Color(0xFF7C6600),
                  fontSize: scaled(8),
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            SizedBox(height: scaled(9)),
          ],
          Text(
            title,
            style: GoogleFonts.cairo(
              color:
                  featured ? const Color(0xFF7E6EC4) : _ChatbotPlusColors.muted,
              fontSize: scaled(12),
              height: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: scaled(8)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                price,
                style: GoogleFonts.cairo(
                  color: const Color(0xFF615C87),
                  fontSize: scaled(featured ? 27 : 22),
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(width: scaled(3)),
              Padding(
                padding: EdgeInsets.only(bottom: scaled(4)),
                child: Text(
                  'ريال',
                  style: GoogleFonts.cairo(
                    color: const Color(0xFF9B9AB7),
                    fontSize: scaled(10),
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: scaled(8)),
          Text(
            period,
            style: GoogleFonts.cairo(
              color: const Color(0xFFB0AEC4),
              fontSize: scaled(9),
              height: 1,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: scaled(8)),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: scaled(8),
              vertical: scaled(4),
            ),
            decoration: BoxDecoration(
              color:
                  featured ? const Color(0xFFBDEDE0) : const Color(0xFFF4F5FF),
              borderRadius: BorderRadius.circular(scaled(9)),
            ),
            child: Text(
              subtitle,
              style: GoogleFonts.cairo(
                color: featured
                    ? const Color(0xFF45B89B)
                    : const Color(0xFF8F8DA8),
                fontSize: scaled(8),
                height: 1,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.data,
    required this.scale,
  });

  final _BenefitData data;
  final double scale;

  @override
  Widget build(BuildContext context) {
    double scaled(double value) => value * scale;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: scaled(6)),
      child: Row(
        children: [
          Container(
            width: scaled(30),
            height: scaled(30),
            decoration: BoxDecoration(
              color: data.iconBackground,
              borderRadius: BorderRadius.circular(scaled(8)),
            ),
            child: Icon(
              data.icon,
              color: data.iconColor,
              size: scaled(17),
            ),
          ),
          SizedBox(width: scaled(12)),
          Expanded(
            child: Text(
              data.text,
              textAlign: TextAlign.right,
              style: GoogleFonts.cairo(
                color: const Color(0xFF6F6B8E),
                fontSize: scaled(12.5),
                height: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitData {
  const _BenefitData({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.text,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String text;
}

class _ChatbotPlusColors {
  static const Color muted = Color(0xFFA6A5BE);
}
