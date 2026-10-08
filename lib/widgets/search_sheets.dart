import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/search_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/station_field.dart';
import '../widgets/train_field.dart';
import '../widgets/premium_button.dart';
import '../widgets/premium_text_field.dart';
import '../screens/availability_result_screen.dart';
import '../screens/fare_result_screen.dart';

String _today() {
  final now = DateTime.now();
  return '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}';
}

const _classCodes = ['SL', '3A', '3E', '2A', '1A', 'CC', 'EC', '2S'];
const _quotaCodes = ['GN', 'TQ', 'LD', 'SS'];

void showAvailabilitySheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const _AvailabilitySheet(),
  );
}

void showFareSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const _FareSheet(),
  );
}

class _AvailabilitySheet extends StatefulWidget {
  const _AvailabilitySheet();

  @override
  State<_AvailabilitySheet> createState() => _AvailabilitySheetState();
}

class _AvailabilitySheetState extends State<_AvailabilitySheet> {
  String _trainNo = '';
  String _from = '';
  String _to = '';
  final _dateController = TextEditingController(text: _today());
  String _class = '3A';
  String _quota = 'GN';

  Future<void> _submit() async {
    if (_trainNo.length != 5 || _from.isEmpty || _to.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fill train number, from and to stations')));
      return;
    }
    FocusScope.of(context).unfocus();
    final data = await context.read<SearchProvider>().getAvailability(
          _trainNo,
          _from.toUpperCase(),
          _to.toUpperCase(),
          _dateController.text.trim().isEmpty ? _today() : _dateController.text.trim(),
          _class,
          _quota,
        );
    if (data != null && mounted) {
      Navigator.pop(context); // Close sheet
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => AvailabilityResultScreen(data: data)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return _BaseSheet(
      title: 'Seat Availability',
      icon: Icons.event_seat_rounded,
      children: [
        TrainField(label: 'Train Number', initialValue: _trainNo, onChanged: (v) => _trainNo = v),
        const SizedBox(height: 16),
        StationField(label: 'From Station', initialValue: _from, onChanged: (v) => _from = v),
        const SizedBox(height: 16),
        StationField(label: 'To Station', initialValue: _to, onChanged: (v) => _to = v),
        const SizedBox(height: 16),
        PremiumTextField(
          controller: _dateController,
          labelText: 'Date (DD-MM-YYYY)',
          prefixIcon: Icons.calendar_month_rounded,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _class,
                decoration: const InputDecoration(labelText: 'Class', prefixIcon: Icon(Icons.class_rounded)),
                items: _classCodes.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _class = v ?? _class),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _quota,
                decoration: const InputDecoration(labelText: 'Quota', prefixIcon: Icon(Icons.category_rounded)),
                items: _quotaCodes.map((q) => DropdownMenuItem(value: q, child: Text(q))).toList(),
                onChanged: (v) => setState(() => _quota = v ?? _quota),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Consumer<SearchProvider>(
          builder: (ctx, provider, child) => Column(
            children: [
              if (provider.error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: AppTheme.statusCancelled.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                  child: Text(provider.error!, style: const TextStyle(color: AppTheme.statusCancelled, fontWeight: FontWeight.w600)),
                ),
              SizedBox(
                width: double.infinity,
                child: PremiumButton(text: 'Check Availability', isLoading: provider.isLoading, icon: Icons.search_rounded, onPressed: _submit),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FareSheet extends StatefulWidget {
  const _FareSheet();

  @override
  State<_FareSheet> createState() => _FareSheetState();
}

class _FareSheetState extends State<_FareSheet> {
  String _trainNo = '';
  String _from = '';
  String _to = '';
  final _dateController = TextEditingController(text: _today());
  String _class = '3A';
  String _quota = 'GN';

  Future<void> _submit() async {
    if (_trainNo.length != 5 || _from.isEmpty || _to.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fill train number, from and to stations')));
      return;
    }
    FocusScope.of(context).unfocus();
    final data = await context.read<SearchProvider>().getFare(
          _trainNo,
          _from.toUpperCase(),
          _to.toUpperCase(),
          _dateController.text.trim().isEmpty ? _today() : _dateController.text.trim(),
          _class,
          _quota,
        );
    if (data != null && mounted) {
      Navigator.pop(context); // Close sheet
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => FareResultScreen(data: data)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return _BaseSheet(
      title: 'Fare Lookup',
      icon: Icons.payments_rounded,
      children: [
        TrainField(label: 'Train Number', initialValue: _trainNo, onChanged: (v) => _trainNo = v),
        const SizedBox(height: 16),
        StationField(label: 'From Station', initialValue: _from, onChanged: (v) => _from = v),
        const SizedBox(height: 16),
        StationField(label: 'To Station', initialValue: _to, onChanged: (v) => _to = v),
        const SizedBox(height: 16),
        PremiumTextField(
          controller: _dateController,
          labelText: 'Date (DD-MM-YYYY)',
          prefixIcon: Icons.calendar_month_rounded,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _class,
                decoration: const InputDecoration(labelText: 'Class', prefixIcon: Icon(Icons.class_rounded)),
                items: _classCodes.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _class = v ?? _class),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _quota,
                decoration: const InputDecoration(labelText: 'Quota', prefixIcon: Icon(Icons.category_rounded)),
                items: _quotaCodes.map((q) => DropdownMenuItem(value: q, child: Text(q))).toList(),
                onChanged: (v) => setState(() => _quota = v ?? _quota),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Consumer<SearchProvider>(
          builder: (ctx, provider, child) => Column(
            children: [
              if (provider.error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: AppTheme.statusCancelled.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                  child: Text(provider.error!, style: const TextStyle(color: AppTheme.statusCancelled, fontWeight: FontWeight.w600)),
                ),
              SizedBox(
                width: double.infinity,
                child: PremiumButton(text: 'Get Fare', isLoading: provider.isLoading, icon: Icons.payments_rounded, onPressed: _submit),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BaseSheet extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _BaseSheet({required this.title, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: theme.dividerColor, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary, size: 28),
                const SizedBox(width: 12),
                Text(title, style: theme.textTheme.headlineSmall),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                  color: AppTheme.mutedColor(context),
                )
              ],
            ),
            const SizedBox(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }
}
