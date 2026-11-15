import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'dart:async';
import '../models/live_status.dart';
import '../theme/app_theme.dart';
import 'ad_placeholder.dart';

class StatusTimeline extends StatefulWidget {
  final LiveStatus liveStatus;
  final String? tooltipText;

  const StatusTimeline({super.key, required this.liveStatus, this.tooltipText});

  @override
  State<StatusTimeline> createState() => StatusTimelineState();
}

class StatusTimelineState extends State<StatusTimeline> with TickerProviderStateMixin {
  final Set<String> _expandedSections = {};
  final GlobalKey _currentStationKey = GlobalKey();
  bool _showTooltip = false;


  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat(reverse: true);
    _glowAnimation = Tween<double>(begin: 0.1, end: 1.0).animate(CurvedAnimation(parent: _glowController, curve: Curves.easeInOut));
    _autoExpandCurrentSection();
    scrollToCurrent();
    
  }


  void scrollToCurrent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_currentStationKey.currentContext != null) {
        Scrollable.ensureVisible(
          _currentStationKey.currentContext!,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
          alignment: 0.3, 
        );
      }
    });
  }


  Color get _currentTrainColor {
    final route = widget.liveStatus.route;
    if (route.isEmpty) return AppTheme.statusConfirmed;
    final currentLoc = widget.liveStatus.currentLocation;
    int curIdx = route.indexWhere((s) => s.stationCode == currentLoc.stationCode);
    if (curIdx != -1) {
      int delay = route[curIdx].delayDeparture ?? route[curIdx].delayArrival ?? 0;
      if (delay > 60) return AppTheme.statusCancelled;
      if (delay > 30) return Colors.orange;
    }
    return AppTheme.statusConfirmed;
  }

  void showRefreshTooltip() {
    scrollToCurrent();
    if (mounted) setState(() => _showTooltip = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showTooltip = false);
    });
  }

  void _autoExpandCurrentSection() {
    // Find where the train is, and expand that section if it's an intermediate station
    final currentLoc = widget.liveStatus.currentLocation;
    if (currentLoc.stationCode.isEmpty) return;
    
    int currentIndex = widget.liveStatus.route.indexWhere((s) => s.stationCode == currentLoc.stationCode);
    if (currentIndex == -1) return;

    // Find the previous halt station
    for (int i = currentIndex; i >= 0; i--) {
      if (widget.liveStatus.route[i].isHalt) {
        if (i != currentIndex || currentLoc.status == 'departed') {
          // If the train is at an intermediate station, or has departed a halt station, expand it.
          _expandedSections.add(widget.liveStatus.route[i].stationCode);
        }
        break;
      }
    }
  }

  @override
  void didUpdateWidget(covariant StatusTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.liveStatus != widget.liveStatus) {
      _autoExpandCurrentSection();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Group stations
    final route = widget.liveStatus.route;
    if (route.isEmpty) return const SizedBox();

    List<Widget> rows = [];

    final diversion = widget.liveStatus.diversion;
    final divFromIdx = diversion == null ? -1 : route.indexWhere((s) => s.stationCode == diversion.fromCode);
    bool divNoticeAdded = false;

    // We will build groups: Halt, followed by its intermediates.
    for (int i = 0; i < route.length; i++) {
      final station = route[i];
      if (!station.isHalt) continue; // We handle intermediates inside the halt loop

      // Find intermediates after this halt
      List<RouteStation> intermediates = [];
      for (int j = i + 1; j < route.length; j++) {
        if (route[j].isHalt) break;
        intermediates.add(route[j]);
      }

      bool isLastHalt = (i + intermediates.length + 1) >= route.length;

      if (diversion != null && !divNoticeAdded && divFromIdx != -1 && i > divFromIdx) {
        divNoticeAdded = true;
        rows.add(_buildDiversionNotice(context, diversion));
      }

      // Add the Halt Row
      rows.add(_buildRow(context, station, isLast: isLastHalt && intermediates.isEmpty));

      // Add Intermediates
      if (intermediates.isNotEmpty) {
        bool isExpanded = _expandedSections.contains(station.stationCode);

        // Decide how much of the expander line is green based on where the train
        // really is (the parent halt being 'departed' only means the train is
        // somewhere AFTER it, not that it has crossed the whole hidden section).
        final cl = widget.liveStatus.currentLocation;
        final trainIdx = route.indexWhere((s) => s.stationCode == cl.stationCode);
        final nextHaltIdx = i + intermediates.length + 1;
        bool isExpanderPassed;
        double expanderFraction = 0.0;
        if (trainIdx == -1) {
          isExpanderPassed = station.status == 'departed' || station.status == 'passed';
        } else if (trainIdx >= nextHaltIdx) {
          isExpanderPassed = true;
        } else if (trainIdx < i) {
          isExpanderPassed = false;
        } else {
          isExpanderPassed = false;
          final p = cl.segmentProgress.clamp(0.0, 1.0);
          final departed = cl.status == 'departed' || cl.status == 'running';
          if (isExpanded) {
            // Expander sits right after the halt row; green only once the train
            // has moved past the halt row's lower half.
            if (trainIdx > i) {
              isExpanderPassed = true;
            } else if (departed && p > 0.5) {
              isExpanderPassed = true;
            }
          } else if (!(trainIdx == i && (!departed || p <= 0.5))) {
            // Collapsed: fill proportionally by distance travelled.
            final cur = route[trainIdx];
            final nxt = route[(trainIdx + 1).clamp(0, route.length - 1)];
            double pos = cur.distance.toDouble();
            if (departed) pos += (nxt.distance - cur.distance) * p;
            final span = (route[nextHaltIdx < route.length ? nextHaltIdx : route.length - 1].distance - station.distance).toDouble();
            if (span > 0) expanderFraction = ((pos - station.distance) / span).clamp(0.0, 1.0);
          }
        }
        
        // Add the Expander button
        rows.add(_buildExpander(context, station.stationCode, intermediates.length, isExpanded, isLast: isLastHalt && !isExpanded, isPassed: isExpanderPassed, greenFraction: expanderFraction));

        if (isExpanded) {
          for (int k = 0; k < intermediates.length; k++) {
            rows.add(_buildRow(context, intermediates[k], isLast: isLastHalt && k == intermediates.length - 1, isIntermediate: true));
          }
        }
      }
    }
    

    // Post-process rows to inject Banner Ad exactly 3 items after the current station's item.
    // Since we don't have a direct mapping, we will just inject it in the middle of the visible viewport.
    // Or, we can just inject it at the end of the list!
    // But wait, the user said 3 stations after live location.
    
    // Let's find the current station by index. We know trainIdx.
    // We can just add the banner ad right into the `rows` list dynamically based on trainIdx!
    
    // Let's add it securely:
    int targetVisualIndex = -1;
    int dataIndexToVisualIndex = 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows,
    );
  }

  Widget _buildExpander(BuildContext context, String parentHaltCode, int count, bool isExpanded, {required bool isLast, required bool isPassed, double greenFraction = 0.0, bool hasTrainInside = false, Color? trainColor}) {
    final theme = Theme.of(context);
    final border = AppTheme.borderColor(context);
    final lineColor = isPassed ? AppTheme.statusConfirmed : border;

    return InkWell(
      onTap: () {
        setState(() {
          if (isExpanded) {
            _expandedSections.remove(parentHaltCode);
          } else {
            _expandedSections.add(parentHaltCode);
          }
        });
      },
      child: IntrinsicHeight(
        child: Row(
          children: [
            const SizedBox(width: 64, child: Center(child: Text('', style: TextStyle(fontSize: 12)))),
            SizedBox(
              width: 30,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: 0,
                    bottom: isLast ? null : 0,
                    height: isLast ? 20 : null, // If last, line goes halfway
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        Container(width: 3, color: border),
                        if (isPassed || greenFraction > 0)
                          Positioned.fill(
                            child: FractionallySizedBox(
                              alignment: Alignment.topCenter,
                              heightFactor: isPassed ? 1.0 : greenFraction.clamp(0.0, 1.0),
                              child: GlowingLine(width: 3, animation: _glowAnimation, color: AppTheme.statusConfirmed),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  isExpanded ? 'hide_intermediate'.tr(args: [count.toString()]) : 'view_intermediate'.tr(args: [count.toString()]),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 64),
          ],
        ),
      ),
    );
  }

  bool _isOnDivertedPath(RouteStation station) {
    final d = widget.liveStatus.diversion;
    if (d == null) return false;
    return d.divertedCodes.contains(station.stationCode);
  }

  /// Marks where the train leaves its normal path and lists the scheduled
  /// stations it will not serve on this run.
  Widget _buildDiversionNotice(BuildContext context, Diversion diversion) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedColor(context);
    final orange = Colors.orange.shade800;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(width: 64),
          SizedBox(
            width: 30,
            child: Center(child: Container(width: 3, color: orange.withValues(alpha: 0.6))),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: orange.withValues(alpha: 0.1),
                border: Border.all(color: orange.withValues(alpha: 0.5)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.alt_route_rounded, size: 16, color: orange),
                      const SizedBox(width: 6),
                      Text('diversion_route_notice'.tr(), style: TextStyle(fontWeight: FontWeight.bold, color: orange)),
                    ],
                  ),
                  if (diversion.skipped.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('diversion_not_stopping'.tr(), style: TextStyle(fontSize: 11, color: muted)),
                    const SizedBox(height: 4),
                    for (final st in diversion.skipped)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '${st.name} (${st.code})',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ),
                  ],
                  if (diversion.toName.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('diversion_rejoins'.tr(args: ['${diversion.toName} (${diversion.toCode})']), style: TextStyle(fontSize: 11, color: muted)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 64),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, RouteStation station, {required bool isLast, bool isIntermediate = false}) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedColor(context);
    final border = AppTheme.borderColor(context);
    
    // Determine train presence
    final currentLoc = widget.liveStatus.currentLocation;
    bool hasTrain = currentLoc.stationCode == station.stationCode;
    Color trainColor = theme.colorScheme.primary;
    if (hasTrain) {
      int d = station.delayDeparture ?? station.delayArrival ?? 0;
      if (d >= 60) {
        trainColor = AppTheme.statusCancelled;
      } else if (d > 30) {
        trainColor = Colors.orange;
      } else {
        trainColor = AppTheme.statusConfirmed;
      }
    }
    bool trainArrived = hasTrain && (currentLoc.status == 'arrived' || currentLoc.status == 'at-station');
    bool trainDeparted = hasTrain && (currentLoc.status == 'departed' || currentLoc.status == 'running');
    
    // Find if this is the NEXT station
    int index = widget.liveStatus.route.indexWhere((s) => s.stationCode == station.stationCode);
    RouteStation? prevStation = index > 0 ? widget.liveStatus.route[index - 1] : null;
    bool isNextStation = prevStation?.stationCode == currentLoc.stationCode && (currentLoc.status == 'departed' || currentLoc.status == 'running');
    
    double progress = currentLoc.segmentProgress.clamp(0.0, 1.0);
    
    bool drawTrainHere = false;
    Alignment? trainAlignment;
    double? greenLineHeightFactor;
    
    if (trainArrived) {
      drawTrainHere = true;
      trainAlignment = Alignment.center;
      greenLineHeightFactor = 0.5;
    } else if (trainDeparted) {
      if (progress <= 0.5) {
        drawTrainHere = true;
        trainAlignment = Alignment(0.0, progress * 2.0);
        greenLineHeightFactor = 0.5 + progress;
      } else {
        drawTrainHere = false;
        greenLineHeightFactor = 1.0;
      }
    } else if (isNextStation) {
      if (progress > 0.5) {
        drawTrainHere = true;
        trainAlignment = Alignment(0.0, (progress - 1.0) * 2.0);
        greenLineHeightFactor = progress - 0.5;
      } else {
        drawTrainHere = false;
        greenLineHeightFactor = 0.0;
      }
    }
    
    // Status colors
    bool isPassed = !hasTrain && (station.status == 'arrived' || station.status == 'at-station' || station.status == 'departed' || station.status == 'passed');
    bool isCurrent = hasTrain;
    
    Color dotColor = isPassed ? AppTheme.statusConfirmed : AppTheme.statusNeutral;
    if (isCurrent) dotColor = AppTheme.statusConfirmed;
    final cancelled = station.isCancelled;
    if (cancelled) dotColor = AppTheme.statusCancelled;

    return Container(
      key: isCurrent ? _currentStationKey : null,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ARRIVAL TIME
          SizedBox(
            width: 64,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (station.actualArrival != null && station.actualArrival!.isNotEmpty)
                  Text(
                    _formatTime(station.actualArrival!),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: (station.delayArrival ?? 0) > 0 ? AppTheme.statusCancelled : AppTheme.statusConfirmed,
                    ),
                  ),
                if (station.scheduledArrival != null && station.scheduledArrival!.isNotEmpty && (station.delayArrival ?? 0) > 0)
                  Text(
                    _formatTime(station.scheduledArrival!),
                    style: TextStyle(fontSize: 11, color: muted, decoration: TextDecoration.lineThrough),
                  ),
              ],
            ),
          ),
          
          // TIMELINE LINE & DOT
          SizedBox(
            width: 30,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Base Line (Grey)
                Positioned(
                  top: 0,
                  bottom: isLast ? null : 0,
                  height: isLast ? 20 : null,
                  child: Container(width: 3, color: AppTheme.borderColor(context)),
                ),
                
                // Green Line (Glowing)
                if (isPassed || (greenLineHeightFactor != null && greenLineHeightFactor! > 0))
                  Positioned(
                    top: 0,
                    bottom: isLast ? null : 0,
                    height: isLast ? 20 : null,
                    child: isLast 
                        ? Align(alignment: Alignment.topCenter, child: Container(width: 3, height: 20 * (isPassed ? 1.0 : greenLineHeightFactor!), color: AppTheme.statusConfirmed))
                        : FractionallySizedBox(
                            alignment: Alignment.topCenter,
                            heightFactor: isPassed ? 1.0 : greenLineHeightFactor,
                            child: GlowingLine(
                              width: 3,
                              animation: _glowAnimation,
                              color: AppTheme.statusConfirmed,
                            ),
                          ),
                  ),

                // Dot
                Container(
                  width: isIntermediate ? 8 : 14,
                  height: isIntermediate ? 8 : 14,
                  decoration: BoxDecoration(
                    color: isPassed ? dotColor : theme.scaffoldBackgroundColor,
                    border: Border.all(color: dotColor, width: isIntermediate ? 2 : 3),
                    shape: BoxShape.circle,
                  ),
                ),
                
                // Train Icon (Overlay)
                if (drawTrainHere && trainAlignment != null)
                  Align(
                    alignment: trainAlignment!,
                    child: PulsingTrainIcon(color: _currentTrainColor),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // STATION DETAILS
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${station.stationName} (${station.stationCode})',
                        style: TextStyle(
                          fontWeight: isIntermediate ? FontWeight.normal : FontWeight.bold,
                          fontSize: isIntermediate ? 13 : 15,
                          color: cancelled ? AppTheme.statusCancelled : (isPassed ? theme.colorScheme.onSurface : muted),
                          decoration: cancelled ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      if (cancelled) ...[
                        const SizedBox(height: 2),
                        Text(
                          'station_cancelled'.tr(),
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.statusCancelled),
                        ),
                      ],
                      if (_isOnDivertedPath(station) && !isIntermediate) ...[
                        const SizedBox(height: 2),
                        Text(
                          'diversion_chip'.tr(),
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.orange.shade800),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text('${station.distance} ${'km'.tr()}', style: TextStyle(fontSize: 11, color: muted)),
                          if (station.platform != null && station.platform!.isNotEmpty && station.platform != '""') ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              decoration: BoxDecoration(color: border.withOpacity( 0.3), borderRadius: BorderRadius.circular(4)),
                              child: Text('pf_n'.tr(args: ['${station.platform}']), style: TextStyle(fontSize: 10, color: muted, fontWeight: FontWeight.bold)),
                            ),
                          ]
                        ],
                      ),
                    ],
                  ),
                  if (isCurrent && widget.tooltipText != null && _showTooltip)
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      child: Container(
                        margin: const EdgeInsets.only(top: 8, bottom: 8, right: 16),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: (widget.tooltipText?.startsWith('Arrived') == true) 
                            ? AppTheme.statusConfirmed 
                            : AppTheme.deepTeal,
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.tooltipText!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                            const SizedBox(height: 2),
                            Text('updated_just_now'.tr(), style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // DEPARTURE TIME
          SizedBox(
            width: 64,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (station.actualDeparture != null && station.actualDeparture!.isNotEmpty)
                  Text(
                    _formatTime(station.actualDeparture!),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: (station.delayDeparture ?? 0) > 0 ? AppTheme.statusCancelled : AppTheme.statusConfirmed,
                    ),
                  ),
                if (station.scheduledDeparture != null && station.scheduledDeparture!.isNotEmpty && (station.delayDeparture ?? 0) > 0)
                  Text(
                    _formatTime(station.scheduledDeparture!),
                    style: TextStyle(fontSize: 11, color: muted, decoration: TextDecoration.lineThrough),
                  ),
              ],
            ),
          ),
        ],
      ),
    ));
  }

  String _formatTime(String timeIso) {
    if (timeIso.isEmpty) return '';
    try {
      final dt = DateTime.parse(timeIso).toLocal();
      final h = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
      final m = dt.minute.toString().padLeft(2, '0');
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      return '$h:$m $ampm';
    } catch (_) {
      return timeIso;
    }
  }
}

class PulsingTrainIcon extends StatefulWidget {
  final Color color;
  const PulsingTrainIcon({super.key, required this.color});

  @override
  State<PulsingTrainIcon> createState() => _PulsingTrainIconState();
}

class _PulsingTrainIconState extends State<PulsingTrainIcon> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
    _animation = Tween<double>(begin: 0.5, end: 1.5).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }


  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            return Transform.scale(
              scale: _animation.value,
              child: Opacity(
                opacity: (1.0 - (_animation.value - 0.5)).clamp(0.0, 1.0),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color.withOpacity( 0.5)),
                ),
              ),
            );
          }
        ),
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: widget.color.withOpacity( 0.3), blurRadius: 4, spreadRadius: 2)],
          ),
          child: const Icon(Icons.train_rounded, color: Colors.white, size: 16),
        ),
      ],
    );
  }
}

class GlowingLine extends StatelessWidget {
  final double width;
  final Animation<double> animation;
  final Color color;

  const GlowingLine({
    super.key, 
    required this.width, 
    required this.animation,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Container(
          width: width,
          height: double.infinity,
          decoration: BoxDecoration(
            color: color,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity( animation.value * 0.7),
                blurRadius: 4.0 + 4.0 * animation.value,
                spreadRadius: 1.0 * animation.value,
              ),
            ],
          ),
        );
      },
    );
  }
}
