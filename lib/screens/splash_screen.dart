import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import 'home_screen.dart';
import 'onboarding_screen.dart';
import '../services/api_service.dart';
import '../services/app_update_service.dart';
import '../services/deep_link_service.dart';
import '../models/app_update_info.dart';
import '../widgets/update_alert_dialog.dart';
import '../main.dart' as import_main;

class SplashScreen extends StatefulWidget {
  final bool startOnboarded;

  const SplashScreen({super.key, required this.startOnboarded});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
      ),
    );

    _controller.forward();
    _initAppAndNavigate();
  }

  Future<void> _initAppAndNavigate() async {
    final api = context.read<ApiService>();
    final splashDelay = Future.delayed(const Duration(milliseconds: 2200));

    // Check for updates in the background during splash animation
    PackageInfo? packageInfo;
    AppUpdateInfo? updateInfo;
    try {
      packageInfo = await PackageInfo.fromPlatform();
      updateInfo = await AppUpdateService.instance.checkForUpdate(api);
    } catch (_) {}

    await splashDelay;
    if (!mounted) return;

    if (updateInfo != null) {
      // If there is an update, show the Update Alert Dialog
      UpdateAlertDialog.show(
        context: context,
        updateInfo: updateInfo,
        currentVersion: packageInfo?.version ?? '1.0.0',
        onDismiss: () => _proceedToNextScreen(),
      );
    } else {
      _proceedToNextScreen();
    }
  }

  void _proceedToNextScreen() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (context, animation, secondaryAnimation) => FadeTransition(
          opacity: animation,
          child: widget.startOnboarded
              ? const HomeScreen()
              : OnboardingScreen(onDone: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const HomeScreen()),
                  );
                  DeepLinkService.instance.markReady();
                }),
        ),
      ),
    );

    // Process any alarm that triggered the app launch
    import_main.handleNotificationPayload(import_main.pendingAlarmPayload);
    import_main.pendingAlarmPayload = null;

    // A shared tracking link that launched the app opens on top of Home.
    // (A first-time user sees onboarding first; its onDone releases the link.)
    if (widget.startOnboarded) DeepLinkService.instance.markReady();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // Background color: Use primary color in light mode, dark background in dark mode
    final backgroundColor = isDark ? theme.scaffoldBackgroundColor : theme.colorScheme.primary;
    final textColor = Colors.white;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return FadeTransition(
              opacity: _fadeAnimation,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // New rounded app logo
                    Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 24,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(30),
                        child: Image.asset(
                          'assets/images/app_icon.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'app_title'.tr(),
                      style: GoogleFonts.bricolageGrotesque(
                        color: textColor,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'splash_tagline'.tr(),
                      style: GoogleFonts.nunito(
                        color: textColor.withValues(alpha: 0.8),
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
