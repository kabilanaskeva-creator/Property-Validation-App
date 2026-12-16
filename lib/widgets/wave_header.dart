import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Custom Organic Wave Clipper for the top hero headers
class HeaderWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    final waveDrop = 32.h.clamp(16.0, size.height * 0.35);
    final midDrop = 18.h.clamp(10.0, size.height * 0.25);
    final crestLift = 38.h.clamp(18.0, size.height * 0.4);
    final endDrop = 12.h.clamp(6.0, size.height * 0.2);

    path.lineTo(0, size.height - waveDrop);

    final firstControlPoint = Offset(size.width * 0.25, size.height);
    final firstEndPoint = Offset(size.width * 0.5, size.height - midDrop);
    path.quadraticBezierTo(
      firstControlPoint.dx,
      firstControlPoint.dy,
      firstEndPoint.dx,
      firstEndPoint.dy,
    );

    final secondControlPoint = Offset(size.width * 0.78, size.height - crestLift);
    final secondEndPoint = Offset(size.width, size.height - endDrop);
    path.quadraticBezierTo(
      secondControlPoint.dx,
      secondControlPoint.dy,
      secondEndPoint.dx,
      secondEndPoint.dy,
    );

    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

/// Organic Wave Header Container seamlessly continuing from AppHeader
class WaveHeader extends StatelessWidget {
  final double height;
  final Widget child;
  final bool scaleHeight;

  const WaveHeader({
    super.key,
    required this.height,
    required this.child,
    this.scaleHeight = true,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedHeight = scaleHeight ? height.h : height;
    return ClipPath(
      clipper: HeaderWaveClipper(),
      child: Container(
        constraints: BoxConstraints(minHeight: resolvedHeight),
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1E40AF), // Matches bottom of AppHeader seamlessly
              Color(0xFF2563EB), // Vibrant Accent Blue at wave curve
            ],
          ),
        ),
        child: child,
      ),
    );
  }
}
