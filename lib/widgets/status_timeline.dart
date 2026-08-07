import 'package:flutter/material.dart';
import '../models/live_status.dart';
import '../theme/app_theme.dart';

class StatusTimeline extends StatefulWidget {
  final LiveStatus liveStatus;
  final String? tooltipText;

  const StatusTimeline({super.key, required this.liveStatus, this.tooltipText});

  @override
  State<StatusTimeline> createState() => StatusTimelineState();
}

class StatusTimelineState extends State<StatusTimeline> {
  final Set<String> _expandedSections = {};
  final GlobalKey _currentStationKey = GlobalKey();
  bool _showTooltip = false;

  @override
  void initState() {
    super.initState();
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
    // Group stations
    final route = widget.liveStatus.route;
    if (route.isEmpty) return const SizedBox();

    List<Widget> rows = [];
    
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

      // Add the Halt Row
      rows.add(_buildRow(context, station, isLast: isLastHalt && intermediates.isEmpty));

      // Add Intermediates
      if (intermediates.isNotEmpty) {
        bool isExpanded = _expandedSections.contains(station.stationCode);
        bool isExpanderPassed = station.status == 'departed' || station.status == 'passed';
        
        // Add the Expander button
        rows.add(
          _buildExpander(
            context,
            station.stationCode,
            intermediates.length,
            isExpanded,
            isLast: isLastHalt && !isExpanded,
            isPassed: isExpanderPassed,
          )
        );

        if (isExpanded) {
          for (int k = 0; k < intermediates.length; k++) {
            rows.add(_buildRow(context, intermediates[k], isLast: isLastHalt && k == intermediates.length - 1, isIntermediate: true));
          }
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows,
    );
  }

  Widget _buildExpander(BuildContext context, String parentHaltCode, int count, bool isExpanded, {required bool isLast, required bool isPassed}) {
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
            const SizedBox(width: 60, child: Center(child: Text('', style: TextStyle(fontSize: 12)))),
            SizedBox(
              width: 30,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    top: 0,
                    bottom: isLast ? null : 0,
                    height: isLast ? 20 : null, // If last, line goes halfway
                    child: Container(width: 3, color: lineColor),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  isExpanded ? 'Hide $count intermediate stations' : 'View $count intermediate stations',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 60),
          ],
        ),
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
    bool trainArrived = hasTrain && currentLoc.status == 'arrived';
    bool trainDeparted = hasTrain && (currentLoc.status == 'departed' || currentLoc.status == 'running');
    
    // Status colors
    bool isPassed = station.status == 'arrived' || station.status == 'departed' || station.status == 'passed';
    bool isCurrent = hasTrain;
    
    Color dotColor = isPassed ? AppTheme.statusConfirmed : AppTheme.statusNeutral;
    if (isCurrent) dotColor = theme.colorScheme.primary;

    Color lineColor = isPassed || trainDeparted ? dotColor : border;

    return Container(
      key: isCurrent ? _currentStationKey : null,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ARRIVAL TIME
          SizedBox(
            width: 60,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (station.actualArrival != null && station.actualArrival!.isNotEmpty)
                  Text(
                    _formatTime(station.actualArrival!),
                    style: TextStyle(
                      fontSize: 13,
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
                // Top Half Line
                Positioned(
                  top: 0,
                  bottom: isLast ? null : 0,
                  child: Container(width: 3, color: lineColor),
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
                if (hasTrain)
                  Positioned(
                    top: trainArrived ? null : (trainDeparted ? 35 : 15),
                    child: PulsingTrainIcon(color: theme.colorScheme.primary),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // STATION DETAILS
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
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
                          color: isPassed ? theme.colorScheme.onSurface : muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text('${station.distance} km', style: TextStyle(fontSize: 11, color: muted)),
                          if (station.platform != null && station.platform!.isNotEmpty && station.platform != '""') ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              decoration: BoxDecoration(color: border.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(4)),
                              child: Text('PF ${station.platform}', style: TextStyle(fontSize: 10, color: muted, fontWeight: FontWeight.bold)),
                            ),
                          ]
                        ],
                      ),
                    ],
                  ),
                  if (isCurrent && widget.tooltipText != null)
                    Positioned(
                      left: -8, // Push left just enough to be near the icon, but not overlap it
                      child: IgnorePointer(
                        ignoring: !_showTooltip,
                        child: AnimatedOpacity(
                          opacity: _showTooltip ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeInOut,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppTheme.deepTeal,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(widget.tooltipText!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                                const SizedBox(height: 2),
                                Text('Updated just now', style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // DEPARTURE TIME
          SizedBox(
            width: 60,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (station.actualDeparture != null && station.actualDeparture!.isNotEmpty)
                  Text(
                    _formatTime(station.actualDeparture!),
                    style: TextStyle(
                      fontSize: 13,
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
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color.withValues(alpha: 0.5)),
                ),
              ),
            );
          }
        ),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: widget.color.withValues(alpha: 0.3), blurRadius: 4, spreadRadius: 2)],
          ),
          child: const Icon(Icons.train_rounded, color: Colors.white, size: 14),
        ),
      ],
    );
  }
}
