import 'package:flutter/material.dart';
import 'package:oops/constants/app_colors.dart';

class DoodleDecorations extends StatelessWidget {
  const DoodleDecorations({super.key});

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color doodleColor = isDark ? Colors.white.withAlpha(30) : AppColors.black.withAlpha(30);

    return IgnorePointer(
      child: Stack(
        children: [
          _pos(30, null, 10, null, '✦', 20, doodleColor),
          _pos(60, 15, null, null, '✧', 16, doodleColor),
          _pos(200, null, 8, null, '♥', 14, isDark ? AppColors.lime.withAlpha(40) : AppColors.pastelPink),
        ],
      ),
    );
  }

  Widget _pos(double? t, double? r, double? l, double? b, String char, double size, Color color) {
    return Positioned(top: t, right: r, left: l, bottom: b, child: _Float(child: Text(char, style: TextStyle(fontSize: size, color: color))));
  }
}

class _Float extends StatefulWidget {
  final Widget child;
  const _Float({required this.child});
  @override
  State<_Float> createState() => _FloatState();
}

class _FloatState extends State<_Float> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(duration: const Duration(seconds: 3), vsync: this)..repeat(reverse: true);
  }
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => SlideTransition(position: Tween<Offset>(begin: Offset.zero, end: const Offset(0, -0.2)).animate(_c), child: widget.child);
}