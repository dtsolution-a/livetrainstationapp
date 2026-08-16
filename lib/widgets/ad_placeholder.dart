import 'package:flutter/material.dart';

enum AdType { banner, native, interstitial }

class AdPlaceholder extends StatelessWidget {
  final AdType type;
  final double height;

  const AdPlaceholder({
    super.key,
    required this.type,
    this.height = 100,
  });

  @override
  Widget build(BuildContext context) {
    // This widget simulates an ad placement.
    // In production, this will be replaced with Google Mobile Ads widgets.
    
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bgColor = isDark ? Colors.grey[800]! : Colors.grey[300]!;
    final Color textColor = isDark ? Colors.white70 : Colors.black54;

    return Container(
      width: double.infinity,
      height: height < 80 ? 80 : height,
      margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.5)),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.ad_units, color: textColor, size: 24),
            const SizedBox(height: 8),
            Text(
              'Advertisement\n(${type.name.toUpperCase()})',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: textColor,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
