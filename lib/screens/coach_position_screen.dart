import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/api_service.dart';
import '../theme/app_theme.dart';

class CoachPositionScreen extends StatefulWidget {
  final String trainNumber;

  const CoachPositionScreen({super.key, required this.trainNumber});

  @override
  State<CoachPositionScreen> createState() => _CoachPositionScreenState();
}

class _CoachPositionScreenState extends State<CoachPositionScreen> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _coachData;
  int? _selectedCoachIndex;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      final apiService = context.read<ApiService>();
      final data = await apiService.getCoachPosition(widget.trainNumber);
      setState(() {
        _coachData = data;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'err_generic'.tr();
        _isLoading = false;
      });
    }
  }

  Color _getCoachColor(String type) {
    type = type.toLowerCase();
    if (type == 'loco' || type == 'eng') return Colors.red.shade600;
    if (type.contains('ac') || type.contains('1a') || type.contains('2a') || type.contains('3a') || type.contains('cc')) {
      return Colors.red.shade700; // LHB AC coaches are usually red
    }
    if (type.contains('sl') || type.contains('sleeper') || type.contains('3e')) return Colors.blue.shade800; // ICF sleeper / LHB 3E
    if (type.contains('gen') || type.contains('gs')) return Colors.blue.shade600;
    return Colors.grey.shade700;
  }

  bool _hasYellowStripe(String type) {
    type = type.toLowerCase();
    return type.contains('gen') || type.contains('gs');
  }

  void _showCoachDetailsBottomSheet(Map<String, dynamic> coach) {
    setState(() {
      _selectedCoachIndex = coach['position'] as int?;
    });
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildBottomSheetContent(coach),
    ).whenComplete(() {
      setState(() {
        _selectedCoachIndex = null;
      });
    });
  }

  Widget _buildBottomSheetContent(Map<String, dynamic> coach) {
    final theme = Theme.of(context);
    final code = coach['code']?.toString() ?? '';
    final className = coach['className']?.toString() ?? 'coach_default'.tr();
    final type = coach['classType']?.toString() ?? '';
    final totalBerths = coach['totalBerths'] as int? ?? 0;
    final hasSeats = coach['hasSeats'] == true;
    final color = _getCoachColor(type);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.dividerColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    code,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      className,
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    if (hasSeats && totalBerths > 0)
                      Text(
                        'berths_available'.tr(args: ['$totalBerths']),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppTheme.mutedColor(context),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (hasSeats && totalBerths > 0) ...[
            Text('seat_layout'.tr(), style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            _buildSeatLayoutMock(theme, totalBerths, type),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildSeatLayoutMock(ThemeData theme, int berths, String type) {
    // Just a visual representation based on berths
    int rows = (berths / 8).ceil(); // Assuming standard 8 berths per compartment (Sleeper/3A)
    if (rows > 10) rows = 10; // limit for UI
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: List.generate(rows, (index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    _seatWidget(theme, 'L'),
                    const SizedBox(width: 4),
                    _seatWidget(theme, 'M'),
                    const SizedBox(width: 4),
                    _seatWidget(theme, 'U'),
                  ],
                ),
                Container(width: 30, height: 2, color: theme.dividerColor), // aisle
                Row(
                  children: [
                    _seatWidget(theme, 'SL'),
                    const SizedBox(width: 4),
                    _seatWidget(theme, 'SU'),
                  ],
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _seatWidget(ThemeData theme, String label) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('coach_position'.tr()),
            Text('train_n'.tr(args: [widget.trainNumber]), style: theme.textTheme.bodySmall),
          ],
        ),
      ),
      body: _buildBody(theme),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(_error!, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _error = null;
                });
                _fetchData();
              },
              child: Text('retry'.tr()),
            ),
          ],
        ),
      );
    }

    if (_coachData == null) {
      return Center(child: Text('no_coach_data'.tr()));
    }

    List<dynamic> rake = _coachData!['rake'] as List<dynamic>? ?? [];
    
    if (rake.isEmpty && _coachData!['coachPosition'] != null) {
      final posStr = _coachData!['coachPosition'].toString();
      final parts = posStr.split('-');
      for (int i = 0; i < parts.length; i++) {
        final code = parts[i].trim();
        if (code.isEmpty) continue;
        
        String type = '';
        if (code == 'ENG') type = 'LOCO';
        else if (code.startsWith('B') && code.length > 1) type = '3A';
        else if (code.startsWith('A') && code.length > 1) type = '2A';
        else if (code.startsWith('H') && code.length > 1) type = '1A';
        else if (code.startsWith('M') && code.length > 1) type = '3E';
        else if (code.startsWith('S') && !code.startsWith('SLR') && code.length > 1) type = 'SL';
        else if (code.startsWith('C') && code.length > 1) type = 'CC';
        else if (code.startsWith('E') && code.length > 1 && code != 'ENG') type = 'EC';
        else if (code.startsWith('D') && code.length > 1) type = '2S';
        else if (code == 'UR' || code == 'GS' || code == 'GEN') type = 'UR';
        else if (code == 'PC') type = 'PC';
        else if (code == 'SLR' || code == 'LPR' || code == 'VP' || code == 'EOG') type = code;
        else type = code;
        
        final layoutInfo = _coachData!['layouts'] != null ? _coachData!['layouts'][type] : null;
        final totalBerths = layoutInfo?['totalBerths'] ?? 0;
        final hasSeats = layoutInfo?['hasSeats'] ?? (totalBerths > 0);

        rake.add({
          'code': code,
          'classType': type,
          'position': i + 1,
          'totalBerths': totalBerths,
          'hasSeats': hasSeats,
        });
      }
    }

    final totalCoaches = rake.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.dividerColor),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('total_coaches'.tr(), style: theme.textTheme.labelMedium?.copyWith(color: AppTheme.mutedColor(context))),
                    const SizedBox(height: 4),
                    Text('$totalCoaches', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  ],
                ),
                Icon(Icons.train_rounded, size: 32, color: theme.colorScheme.primary),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('train_composition'.tr(), style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text('tap_coach_hint'.tr(), style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.mutedColor(context))),
          const SizedBox(height: 16),
          // Interactive Train Map
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 32),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
            ),
            child: _buildTrainCoaches(theme, rake),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildTrainCoaches(ThemeData theme, List<dynamic> rake) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: rake.map((coachData) {
          final c = coachData as Map<String, dynamic>;
          final code = c['code']?.toString() ?? '?';
          final type = c['classType']?.toString() ?? '';
          final position = c['position'] as int?;
          final color = _getCoachColor(type);
          final isEngine = type.toLowerCase() == 'loco' || type.toLowerCase() == 'eng';
          final hasYellowStripe = _hasYellowStripe(type);
          final isSelected = _selectedCoachIndex == position;
          
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => _showCoachDetailsBottomSheet(c),
                child: AnimatedScale(
                  scale: isSelected ? 1.05 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: EdgeInsets.only(bottom: isSelected ? 8 : 0),
                    decoration: isSelected ? BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.5),
                          blurRadius: 12,
                          spreadRadius: 2,
                        )
                      ]
                    ) : null,
                    child: _buildDetailedCoach(code, color, isEngine, hasYellowStripe),
                  ),
                ),
              ),
              if (position != rake.length)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14.0),
                  child: Container(
                    width: 12,
                    height: 4,
                    color: Colors.grey.shade800,
                  ),
                ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDetailedCoach(String code, Color color, bool isEngine, bool hasYellowStripe) {
    final double coachWidth = isEngine ? 100 : 90;
    final double coachHeight = 55;
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // The main body
        Container(
          width: coachWidth,
          height: coachHeight,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(isEngine ? 20 : 6),
              topRight: const Radius.circular(6),
              bottomLeft: const Radius.circular(2),
              bottomRight: const Radius.circular(2),
            ),
            border: Border.all(color: Colors.black45, width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 4,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Roof shading
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 8,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.3),
                        Colors.transparent,
                      ],
                    ),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(isEngine ? 18 : 4),
                      topRight: const Radius.circular(4),
                    ),
                  ),
                ),
              ),
              // Unreserved yellow stripe
              if (hasYellowStripe)
                Positioned(
                  top: 10,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 3,
                    color: Colors.yellowAccent,
                  ),
                ),
              if (hasYellowStripe)
                Positioned(
                  bottom: 16,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 3,
                    color: Colors.yellowAccent,
                  ),
                ),
              // Doors & Windows
              if (!isEngine) ...[
                // Left Door
                Positioned(
                  bottom: 2,
                  left: 4,
                  child: _buildDoor(),
                ),
                // Windows
                Positioned(
                  top: 16,
                  left: 18,
                  right: 18,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(
                      4,
                      (i) => Container(
                        width: 10,
                        height: 14,
                        decoration: BoxDecoration(
                          color: Colors.black87, // tinted glass
                          borderRadius: BorderRadius.circular(2),
                          border: Border.all(color: Colors.white24, width: 0.5),
                        ),
                      ),
                    ),
                  ),
                ),
                // Right Door
                Positioned(
                  bottom: 2,
                  right: 4,
                  child: _buildDoor(),
                ),
              ],
              if (isEngine) ...[
                // Engine windshield
                Positioned(
                  top: 12,
                  left: 8,
                  child: Container(
                    width: 14,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(8),
                        bottomLeft: Radius.circular(2),
                        topRight: Radius.circular(2),
                        bottomRight: Radius.circular(2),
                      ),
                      border: Border.all(color: Colors.white24),
                    ),
                  ),
                ),
                // Engine louvers
                Positioned(
                  top: 20,
                  right: 12,
                  child: Row(
                    children: List.generate(3, (i) => 
                      Container(
                        width: 6,
                        height: 16,
                        margin: const EdgeInsets.only(left: 4),
                        color: Colors.black38,
                      )
                    ),
                  ),
                )
              ],
              // Code Text
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.black45,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: Text(
                      code,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Wheels and undercarriage
        SizedBox(
          width: coachWidth,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              // Undercarriage dark block
              Container(
                width: coachWidth - 16,
                height: 6,
                color: Colors.grey.shade900,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildBogie(),
                  if (isEngine) const SizedBox(width: 10),
                  _buildBogie(),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDoor() {
    return Container(
      width: 10,
      height: 24,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black45),
        borderRadius: BorderRadius.circular(1),
      ),
      child: Stack(
        children: [
          // Door window
          Positioned(
            top: 2,
            left: 2,
            right: 2,
            height: 8,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
          // Handle
          Positioned(
            top: 12,
            left: 1,
            child: Container(width: 2, height: 4, color: Colors.black),
          )
        ],
      ),
    );
  }

  Widget _buildBogie() {
    return Container(
      width: 26,
      height: 14,
      margin: const EdgeInsets.only(top: 2),
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildWheel(),
          _buildWheel(),
        ],
      ),
    );
  }

  Widget _buildWheel() {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: Colors.black,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey.shade500, width: 1.5),
      ),
      child: Center(
        child: Container(
          width: 3,
          height: 3,
          decoration: const BoxDecoration(
            color: Colors.white70,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
