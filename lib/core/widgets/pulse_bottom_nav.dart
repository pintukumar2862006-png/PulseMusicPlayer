import 'package:flutter/material.dart';

import '../theme/pulse_colors.dart';
import 'mini_player.dart';

/// The one Path shared by the painter and the clipper of the bottom bar.
/// A low raised hump: flat top, rounded shoulders, steep sides and
/// bottom corners that flare out into thin pointed tips.
Path pulseNavPath(double w, double h) {
  final Path path = Path();
  path.moveTo(0, h);
  path.cubicTo(.04 * w, .96 * h, .075 * w, .88 * h, .08 * w, .70 * h);
  path.lineTo(.095 * w, .40 * h);
  path.cubicTo(.105 * w, .14 * h, .125 * w, 0, .165 * w, 0);
  path.lineTo(.835 * w, 0);
  path.cubicTo(.875 * w, 0, .895 * w, .14 * h, .905 * w, .40 * h);
  path.lineTo(.92 * w, .70 * h);
  path.cubicTo(.925 * w, .88 * h, .96 * w, .96 * h, w, h);
  path.close();
  return path;
}

/// Fills the shape and draws the 2dp outline along the same Path.
class PulseNavPainter extends CustomPainter {
  const PulseNavPainter({required this.fill, required this.outline});

  final Color fill;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = pulseNavPath(size.width, size.height);
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant PulseNavPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.outline != outline;
}

/// Clips the navigation items to the same Path, so taps outside the shape
/// fall through to the page behind it.
class PulseNavClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => pulseNavPath(size.width, size.height);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _NavEntry {
  const _NavEntry(this.icon, this.activeIcon, this.label);

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

const List<_NavEntry> _entries = <_NavEntry>[
  _NavEntry(Icons.home_outlined, Icons.home_rounded, 'Home'),
  _NavEntry(Icons.library_music_outlined, Icons.library_music_rounded, 'Library'),
  _NavEntry(Icons.search_rounded, Icons.search_rounded, 'Search'),
  _NavEntry(Icons.settings_outlined, Icons.settings_rounded, 'Settings'),
];

/// Bottom navigation: the mini player above, the raised hump shape below.
/// Everything outside the shape stays transparent and tappable.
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

    final Color fill = c.isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
    final Color outline =
        c.isDark ? const Color(0xFFFFFFFF) : const Color(0xFF0D0D0F);
    final Color inactive =
        c.isDark ? const Color(0xFF85858A) : const Color(0xFF6B6B72);
    const Color active = Color(0xFFE0191E);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const MiniPlayer(),
        const SizedBox(height: 8),
        Padding(
          padding: EdgeInsets.only(left: 15, right: 15, bottom: bottomInset),
          child: SizedBox(
            height: 64,
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double w = constraints.maxWidth;
                return Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: PulseNavPainter(fill: fill, outline: outline),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: ClipPath(
                        clipper: PulseNavClipper(),
                        child: Stack(
                          children: <Widget>[
                            for (int i = 0; i < _entries.length; i++)
                              Positioned(
                                left: w * (0.14 + i * 0.24) - 34,
                                top: 0,
                                bottom: 0,
                                width: 68,
                                child: _NavItem(
                                  entry: _entries[i],
                                  selected: i == currentIndex,
                                  activeColor: active,
                                  inactiveColor: inactive,
                                  onTap: () => onSelected(i),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.entry,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  final _NavEntry entry;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = selected ? activeColor : inactiveColor;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(selected ? entry.activeIcon : entry.icon, size: 22, color: color),
          const SizedBox(height: 3),
          Text(
            entry.label,
            maxLines: 1,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 9.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
