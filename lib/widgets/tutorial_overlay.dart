import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';

/// Describes a single tutorial spotlight step.
class TutorialStep {
  final String titleKey; // translation key
  final String bodyKey; // translation key
  final Alignment spotlightAlignment; // anchor point on screen
  final double spotlightWidth;
  final double spotlightHeight;
  final double spotlightRadius;
  final Offset spotlightOffset; // pixel offset from the alignment anchor
  final Alignment tooltipAlignment; // bottomCenter → tooltip below, topCenter → above

  const TutorialStep({
    required this.titleKey,
    required this.bodyKey,
    required this.spotlightAlignment,
    this.spotlightWidth = 160,
    this.spotlightHeight = 80,
    this.spotlightRadius = 16,
    this.spotlightOffset = Offset.zero,
    required this.tooltipAlignment,
  });
}

class TutorialOverlay extends StatefulWidget {
  final VoidCallback onDone;
  const TutorialOverlay({super.key, required this.onDone});

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay>
    with SingleTickerProviderStateMixin {
  int _step = 0;
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  static const List<TutorialStep> _steps = [
    // Step 1 – Station swap card (search area)
    TutorialStep(
      titleKey: 'tut_search_title',
      bodyKey: 'tut_search_body',
      spotlightAlignment: Alignment.topCenter,
      spotlightWidth: 340,
      spotlightHeight: 130,
      spotlightRadius: 20,
      spotlightOffset: Offset(0, 290),
      tooltipAlignment: Alignment.bottomCenter,
    ),
    // Step 2 – Bottom nav: Live (index 1)
    TutorialStep(
      titleKey: 'tut_live_title',
      bodyKey: 'tut_live_body',
      spotlightAlignment: Alignment.bottomCenter,
      spotlightWidth: 70,
      spotlightHeight: 60,
      spotlightRadius: 12,
      spotlightOffset: Offset(-120, -10),
      tooltipAlignment: Alignment.topCenter,
    ),
    // Step 3 – Bottom nav: PNR (index 2)
    TutorialStep(
      titleKey: 'tut_pnr_title',
      bodyKey: 'tut_pnr_body',
      spotlightAlignment: Alignment.bottomCenter,
      spotlightWidth: 70,
      spotlightHeight: 60,
      spotlightRadius: 12,
      spotlightOffset: Offset(-40, -10),
      tooltipAlignment: Alignment.topCenter,
    ),
    // Step 4 – Bottom nav: Bookings/History (index 3)
    TutorialStep(
      titleKey: 'tut_history_title',
      bodyKey: 'tut_history_body',
      spotlightAlignment: Alignment.bottomCenter,
      spotlightWidth: 70,
      spotlightHeight: 60,
      spotlightRadius: 12,
      spotlightOffset: Offset(40, -10),
      tooltipAlignment: Alignment.topCenter,
    ),
    // Step 5 – Bottom nav: Profile (index 4)
    TutorialStep(
      titleKey: 'tut_profile_title',
      bodyKey: 'tut_profile_body',
      spotlightAlignment: Alignment.bottomCenter,
      spotlightWidth: 70,
      spotlightHeight: 60,
      spotlightRadius: 12,
      spotlightOffset: Offset(120, -10),
      tooltipAlignment: Alignment.topCenter,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeInOut);
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (_step < _steps.length - 1) {
      _animCtrl.reverse().then((_) {
        if (mounted) {
          setState(() => _step++);
          _animCtrl.forward();
        }
      });
    } else {
      _finish();
    }
  }

  void _prev() {
    if (_step > 0) {
      _animCtrl.reverse().then((_) {
        if (mounted) {
          setState(() => _step--);
          _animCtrl.forward();
        }
      });
    }
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tutorial_done', true);
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final step = _steps[_step];

    // Compute the center of the spotlight rect from alignment + pixel offset.
    final Offset alignCenter = Offset(
      step.spotlightAlignment.x * size.width / 2 + size.width / 2,
      step.spotlightAlignment.y * size.height / 2 + size.height / 2,
    );
    final Offset center = alignCenter + step.spotlightOffset;
    final Rect spotRect = Rect.fromCenter(
      center: center,
      width: step.spotlightWidth,
      height: step.spotlightHeight,
    );

    // Choose whether the tooltip card sits above or below the spotlight.
    final bool tooltipBelow =
        step.tooltipAlignment == Alignment.bottomCenter;
    final double tooltipTop = tooltipBelow
        ? spotRect.bottom + 20
        : spotRect.top - 200;

    return FadeTransition(
      opacity: _fadeAnim,
      child: Stack(
        children: [
          // ── Dark overlay with transparent spotlight cut-out ──
          CustomPaint(
            size: size,
            painter: _SpotlightPainter(spotRect, step.spotlightRadius),
          ),

          // ── Transparent tap-to-advance layer ──
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _next,
              child: const SizedBox.expand(),
            ),
          ),

          // ── Tooltip / callout card ──
          Positioned(
            left: 20,
            right: 20,
            top: tooltipTop.clamp(60.0, size.height - 240),
            child: Material(
              color: Colors.transparent,
              child: _buildTooltipCard(context, step),
            ),
          ),

          // ── Step progress dots ──
          Positioned(
            bottom: 100,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _steps.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: i == _step ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _step ? AppTheme.deepTeal : Colors.white38,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTooltipCard(BuildContext context, TutorialStep step) {
    final bool isLast = _step == _steps.length - 1;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Header row: step counter + skip button ──
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.deepTeal.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${_step + 1}/${_steps.length}',
                  style: TextStyle(
                    color: AppTheme.deepTeal,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _finish,
                child: Text(
                  'tut_skip'.tr(),
                  style: TextStyle(
                      color: Colors.grey.shade500, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Title ──
          Text(
            step.titleKey.tr(),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 8),

          // ── Body ──
          Text(
            step.bodyKey.tr(),
            style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
                height: 1.5),
          ),
          const SizedBox(height: 16),

          // ── Navigation buttons ──
          Row(
            children: [
              if (_step > 0)
                Expanded(
                  child: OutlinedButton(
                    onPressed: _prev,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppTheme.deepTeal),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding:
                          const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      'tut_prev'.tr(),
                      style: TextStyle(color: AppTheme.deepTeal),
                    ),
                  ),
                ),
              if (_step > 0) const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _next,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.deepTeal,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding:
                        const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(
                    isLast ? 'tut_done'.tr() : 'tut_next'.tr(),
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// CustomPainter that draws a semi-transparent black overlay with a
/// rounded-rectangle "cut-out" revealing the element underneath.
class _SpotlightPainter extends CustomPainter {
  final Rect spotRect;
  final double radius;

  _SpotlightPainter(this.spotRect, this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    // Dim overlay
    final overlayPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.75);
    final fullRect = Offset.zero & size;
    final rRect = RRect.fromRectAndRadius(
      spotRect.inflate(6),
      Radius.circular(radius + 6),
    );

    final path = Path.combine(
      PathOperation.difference,
      Path()..addRect(fullRect),
      Path()..addRRect(rRect),
    );
    canvas.drawPath(path, overlayPaint);

    // Teal highlight border around the cut-out
    final borderPaint = Paint()
      ..color = AppTheme.deepTeal.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawRRect(rRect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter old) =>
      old.spotRect != spotRect || old.radius != radius;
}
