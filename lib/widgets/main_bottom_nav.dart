import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class MainBottomNav extends StatelessWidget {
  static const int homeIndex = 0;
  static const int mapIndex = 1;
  static const int reportsIndex = 2;
  static const int chatIndex = 3;
  static const int settingsIndex = 4;

  const MainBottomNav({
    super.key,
    required this.onTap,
    this.currentIndex,
    this.sizeScale = 1,
  });

  final ValueChanged<int> onTap;
  final int? currentIndex;
  final double sizeScale;

  @override
  Widget build(BuildContext context) {
    double scaled(double value) => value * sizeScale;

    const navItems = <_MainNavItem>[
      _MainNavItem(
        targetIndex: homeIndex,
        icon: Icons.home_outlined,
        label: 'الرئيسية',
      ),
      _MainNavItem(
        targetIndex: mapIndex,
        icon: Icons.location_on_outlined,
        label: 'المناطق',
      ),
      _MainNavItem(
        targetIndex: chatIndex,
        icon: Icons.chat_bubble_outline_rounded,
        label: 'شات',
      ),
      _MainNavItem(
        targetIndex: reportsIndex,
        icon: Icons.auto_graph_rounded,
        label: 'التقارير',
      ),
      _MainNavItem(
        targetIndex: settingsIndex,
        icon: Icons.settings_outlined,
        label: 'الإعدادات',
      ),
    ];

    return Container(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.fromLTRB(
        scaled(7),
        scaled(7),
        scaled(7),
        scaled(5),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: const Color(0x148A82D0),
            blurRadius: scaled(18),
            offset: Offset(0, -scaled(6)),
          ),
        ],
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: navItems.map((navItem) {
          final isActive = currentIndex == navItem.targetIndex;

          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap(navItem.targetIndex),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: scaled(48),
                    height: scaled(48),
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color(0xFF8E7CCB)
                          : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      navItem.icon,
                      size: scaled(isActive ? 22 : 20),
                      color: isActive ? Colors.white : const Color(0xFF6D69A9),
                    ),
                  ),
                  SizedBox(height: scaled(2)),
                  Text(
                    navItem.label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: GoogleFonts.cairo(
                      fontSize: scaled(14),
                      height: 1.1,
                      fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                      color: const Color(0xFF6D69A9),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }
}

class _MainNavItem {
  const _MainNavItem({
    required this.targetIndex,
    required this.icon,
    required this.label,
  });

  final int targetIndex;
  final IconData icon;
  final String label;
}
