import 'package:flutter/material.dart';

/// Widget pemutar animasi maskot beranda transparan (native Animated WebP dengan Alpha Channel murni)
class MascotVideoWidget extends StatelessWidget {
  final double size;

  const MascotVideoWidget({
    super.key,
    this.size = 90,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'mascot/beranda.webp',
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => Image.asset(
          'mascot/sample_frame.png',
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Center(
            child: Text('🌱', style: TextStyle(fontSize: 36)),
          ),
        ),
      ),
    );
  }
}
