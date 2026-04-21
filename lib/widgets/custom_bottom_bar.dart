import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class CustomBottomBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final bool hasActiveStay;

  const CustomBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.hasActiveStay = false,
  });

  void _handleTap(int index) {
    HapticFeedback.selectionClick();
    onTap(index);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final List<_NavItemData> items = [
      _NavItemData(
        icon: Icons.explore_outlined,
        activeIcon: Icons.explore,
        label: 'Discover',
      ),
      if (hasActiveStay)
        _NavItemData(
          icon: Icons.hotel_outlined,
          activeIcon: Icons.hotel,
          label: 'My Hotel',
          accentColor: const Color(0xFF059669),
        ),
      _NavItemData(
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long,
        label: 'My Orders',
      ),
      _NavItemData(
        icon: Icons.person_outline,
        activeIcon: Icons.person,
        label: 'Profile',
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? AppTheme.borderDark : const Color(0xFFE5E7EB),
            width: 0.5,
          ),
        ),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
                BoxShadow(
                  color: AppTheme.primaryDark.withValues(alpha: 0.05),
                  blurRadius: 1,
                  offset: const Offset(0, 0),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(items.length, (i) {
              final item = items[i];
              return _buildNavItem(
                context: context,
                index: i,
                icon: item.icon,
                activeIcon: item.activeIcon,
                label: item.label,
                isDark: isDark,
                accentColor: item.accentColor,
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isDark,
    Color? accentColor,
  }) {
    final isSelected = currentIndex == index;

    final selectedColor =
        accentColor ??
        (isDark ? AppTheme.primaryDark : const Color(0xFF1A2B5F));
    final unselectedColor = isDark
        ? AppTheme.textMediumEmphasisDark
        : const Color(0xFF6B7280);

    return Expanded(
      child: GestureDetector(
        onTap: () => _handleTap(index),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon with glow effect in dark mode when selected
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(4),
                decoration: isSelected && isDark
                    ? BoxDecoration(
                        color: selectedColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      )
                    : null,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    isSelected ? activeIcon : icon,
                    key: ValueKey(isSelected),
                    size: 22,
                    color: isSelected ? selectedColor : unselectedColor,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                  color: isSelected ? selectedColor : unselectedColor,
                  letterSpacing: 0.2,
                ),
                child: Text(label),
              ),
              const SizedBox(height: 2),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                height: 3,
                width: isSelected ? 20 : 0,
                decoration: BoxDecoration(
                  color: selectedColor,
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: isSelected && isDark
                      ? [
                          BoxShadow(
                            color: selectedColor.withValues(alpha: 0.5),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final Color? accentColor;

  _NavItemData({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.accentColor,
  });
}
