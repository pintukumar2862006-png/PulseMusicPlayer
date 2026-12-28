import 'package:flutter/material.dart';

import '../theme/pulse_colors.dart';
import 'mini_player.dart';

class _NavEntry {
  const _NavEntry(this.icon, this.label);

  final IconData icon;
  final String label;
}

const List<_NavEntry> _entries = <_NavEntry>[
  _NavEntry(Icons.home_outlined, 'Home'),
  _NavEntry(Icons.library_music_outlined, 'Library'),
  _NavEntry(Icons.search_rounded, 'Search'),
  _NavEntry(Icons.settings_outlined, 'Settings'),
];

/// Floating pill bottom navigation.
/// Only the pill is filled; the rest of the bar area stays transparent and
/// lets taps through to the page behind it.
class PulseBottomNav extends StatelessWidget {
  const PulseBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final PulseColors c = context.colors;
    final double bottomInset = MediaQuery.of(context).padding.bottom;

    final Color barColor =
        c.isDark ? const Color(0xFF222222) : const Color(0xFFFFFFFF);
    final Color capsuleColor =
        c.isDark ? const Color(0xFF383838) : const Color(0xFFEEEEEE);
    final Color idleColor =
        c.isDark ? const Color(0xFFCFCFCF) : const Color(0xFF333333);
    final Color selectedColor =
        c.isDark ? const Color(0xFFFFFFFF) : const Color(0xFF111111);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const MiniPlayer(),
        const SizedBox(height: 8),
        Padding(
          padding: EdgeInsets.only(left: 16, right: 16, bottom: bottomInset + 10),
          child: Container(
            height: 68,
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: BorderRadius.circular(34),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(34),
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final double itemWidth = constraints.maxWidth / 4;
                  return Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutCubic,
                        left: itemWidth * currentIndex + 6,
                        top: 6,
                        width: itemWidth - 12,
                        height: 56,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: capsuleColor,
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                      ),
                      Row(
                        children: <Widget>[
                          for (int i = 0; i < _entries.length; i++)
                            Expanded(
                              child: _PillItem(
                                entry: _entries[i],
                                selected: i == currentIndex,
                                color: i == currentIndex
                                    ? selectedColor
                                    : idleColor,
                                onTap: () => onSelected(i),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PillItem extends StatelessWidget {
  const _PillItem({
    required this.entry,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final _NavEntry entry;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            height: 28,
            child: Center(child: Icon(entry.icon, size: 22, color: color)),
          ),
          const SizedBox(height: 2),
          Text(
            entry.label,
            maxLines: 1,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
