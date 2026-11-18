import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/pnr_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_placeholder.dart';
import '../widgets/premium_card.dart';
import '../widgets/premium_button.dart';
import '../widgets/premium_text_field.dart';
import 'pnr_result_screen.dart';

class BookingsScreen extends StatefulWidget {
  final String? initialPnr;

  const BookingsScreen({super.key, this.initialPnr});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  final TextEditingController _pnrController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialPnr != null && widget.initialPnr!.isNotEmpty) {
      _pnrController.text = widget.initialPnr!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkPnr(context, widget.initialPnr!));
    }
  }

  Future<void> _checkPnr(BuildContext context, String pnr) async {
    if (pnr.isEmpty || pnr.length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('pnr_invalid_snack'.tr())),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final data = await context.read<PnrProvider>().checkPnr(pnr);
    if (data != null && context.mounted) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => PnrResultScreen(data: data)));
    }
  }

  @override
  void dispose() {
    _pnrController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('pnr_status'.tr()),
        centerTitle: false,
        actions: [
          IconButton(icon: const Icon(Icons.history_rounded), onPressed: () => _showHistorySheet(context)),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PremiumCard(
              margin: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PremiumTextField(
                    controller: _pnrController,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    labelText: 'enter_pnr_number'.tr(),
                    hintText: 'ten_digit_pnr'.tr(),
                    prefixIcon: Icons.confirmation_number_rounded,
                    voiceDigits: true,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: Consumer<PnrProvider>(
                      builder: (context, provider, child) {
                        return PremiumButton(
                          onPressed: () => _checkPnr(context, _pnrController.text),
                          isLoading: provider.isLoading,
                          text: 'check_status'.tr(),
                          icon: Icons.search_rounded,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const AdPlaceholder(type: AdType.banner, height: 60),
            const SizedBox(height: 24),
            Consumer<PnrProvider>(
              builder: (context, provider, child) {
                if (provider.error != null) {
                  final msg = provider.error!;
                  final isOffline = msg.toLowerCase().contains('internet') ||
                      msg.toLowerCase().contains('wi-fi') ||
                      msg.contains('इंटरनेट');
                  return Container(
                    padding: const EdgeInsets.all(16),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.statusCancelled.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isOffline ? Icons.wifi_off_rounded : Icons.info_outline_rounded,
                          color: AppTheme.statusCancelled,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            msg,
                            style: const TextStyle(
                              color: AppTheme.statusCancelled,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showHistorySheet(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      backgroundColor: theme.cardColor,
      builder: (ctx) {
        return Consumer<PnrProvider>(
          builder: (context, provider, child) {
            final history = provider.history;
            return SafeArea(
              child: Container(
                padding: const EdgeInsets.all(24),
                height: 350,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('recent_searches'.tr(), style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 16),
                    if (history.isEmpty)
                      Expanded(child: Center(child: Text('no_recent_searches'.tr(), style: theme.textTheme.bodyMedium?.copyWith(color: AppTheme.mutedColor(context)))))
                    else
                      Expanded(
                        child: ListView.separated(
                          itemCount: history.length,
                          separatorBuilder: (_, _) => Divider(color: theme.dividerColor.withValues(alpha: 0.5)),
                          itemBuilder: (context, index) {
                            final pnr = history[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.tertiary.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.history_rounded, color: theme.colorScheme.primary, size: 20),
                              ),
                              title: Text(pnr, style: theme.textTheme.titleMedium),
                              trailing: Icon(Icons.chevron_right_rounded, color: AppTheme.mutedColor(context)),
                              onTap: () {
                                Navigator.pop(ctx);
                                _pnrController.text = pnr;
                                _checkPnr(context, pnr);
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
