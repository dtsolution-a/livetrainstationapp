import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

enum AdType { banner, native, interstitial }

class AdPlaceholder extends StatefulWidget {
  final AdType type;
  final double height;

  const AdPlaceholder({
    super.key,
    required this.type,
    this.height = 100,
  });

  @override
  State<AdPlaceholder> createState() => _AdPlaceholderState();
}

class _AdPlaceholderState extends State<AdPlaceholder> {
  BannerAd? _bannerAd;
  NativeAd? _nativeAd;
  AdWidget? _adWidget;
  bool _isLoaded = false;

  static String? _cachedBannerId;
  static String? _cachedNativeId;
  static bool _isLoadingConfig = false;

  String get _bannerAdUnitId {
    if (kReleaseMode) {
      return _cachedBannerId ?? 'ca-app-pub-6004247106835102/6810231133';
    }
    return Platform.isAndroid 
        ? 'ca-app-pub-3940256099942544/6300978111' 
        : 'ca-app-pub-3940256099942544/2934735716';
  }

  String get _nativeAdUnitId {
    if (kReleaseMode) {
      return _cachedNativeId ?? 'ca-app-pub-6004247106835102/8561529568';
    }
    return Platform.isAndroid 
        ? 'ca-app-pub-3940256099942544/2247696110' 
        : 'ca-app-pub-3940256099942544/3986624511';
  }

  @override
  void initState() {
    super.initState();
    _initAd();
  }

  Future<void> _initAd() async {
    if (kReleaseMode && _cachedBannerId == null && !_isLoadingConfig) {
      _isLoadingConfig = true;
      try {
        final api = context.read<ApiService>();
        final config = await api.getAdsConfig();
        final platform = Platform.isAndroid ? 'android' : 'ios';
        if (config[platform] != null) {
          _cachedBannerId = config[platform]['banner_id'];
          _cachedNativeId = config[platform]['native_id'];
        }
      } catch (e) {
        debugPrint('Failed to load ads config: $e');
      }
      _isLoadingConfig = false;
    }
    
    while (_isLoadingConfig) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    
    if (mounted) {
      _loadAd();
    }
  }

  void _loadAd() {
    if (widget.type == AdType.native) {
      _nativeAd = NativeAd(
        adUnitId: _nativeAdUnitId,
        request: const AdRequest(),
        nativeTemplateStyle: NativeTemplateStyle(
          templateType: widget.height >= 250 ? TemplateType.medium : TemplateType.small,
          mainBackgroundColor: Colors.white,
          // Removed custom font sizes so it fits perfectly inside the bounds
          callToActionTextStyle: NativeTemplateTextStyle(
            textColor: Colors.white,
            backgroundColor: Colors.blue,
            style: NativeTemplateFontStyle.bold,
          ),
          primaryTextStyle: NativeTemplateTextStyle(
            textColor: Colors.black,
            style: NativeTemplateFontStyle.bold,
          ),
          secondaryTextStyle: NativeTemplateTextStyle(
            textColor: Colors.black54,
            style: NativeTemplateFontStyle.normal,
          ),
          tertiaryTextStyle: NativeTemplateTextStyle(
            textColor: Colors.black54,
            style: NativeTemplateFontStyle.normal,
          ),
        ),
        listener: NativeAdListener(
          onAdLoaded: (ad) {
            debugPrint('$ad loaded.');
            setState(() {
              _adWidget = AdWidget(ad: _nativeAd!);
              _isLoaded = true;
            });
          },
          onAdFailedToLoad: (ad, err) {
            debugPrint('NativeAd failed to load: $err');
            ad.dispose();
          },
        ),
      )..load();
      return;
    }

    // Select an appropriate size based on the placeholder height/type
    AdSize size = AdSize.banner;
    if (widget.height >= 250) {
      size = AdSize.mediumRectangle;
    } else if (widget.height >= 100) {
      size = AdSize.largeBanner;
    }

    _bannerAd = BannerAd(
      adUnitId: _bannerAdUnitId,
      request: const AdRequest(),
      size: size,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          debugPrint('$ad loaded.');
          setState(() {
            _adWidget = AdWidget(ad: _bannerAd!);
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, err) {
          debugPrint('BannerAd failed to load: $err');
          ad.dispose();
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _nativeAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoaded) {
      if (widget.type == AdType.native && _nativeAd != null) {
        return Container(
          alignment: Alignment.center,
          width: double.infinity,
          height: widget.height,
          color: Theme.of(context).scaffoldBackgroundColor,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: _adWidget,
          ),
        );
      } else if (_bannerAd != null) {
        return Container(
          alignment: Alignment.center,
          width: _bannerAd!.size.width.toDouble(),
          height: _bannerAd!.size.height.toDouble(),
          margin: const EdgeInsets.symmetric(vertical: 8.0),
          child: _adWidget,
        );
      }
    }

    // Fallback if ad is loading or failed
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bgColor = isDark ? Colors.grey[800]! : Colors.grey[300]!;
    final Color textColor = isDark ? Colors.white70 : Colors.black54;

    return Container(
      width: double.infinity,
      height: widget.height < 50 ? 50 : widget.height,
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
            SizedBox(
              height: 24, 
              width: 24, 
              child: CircularProgressIndicator(strokeWidth: 2, color: textColor),
            ),
            const SizedBox(height: 8),
            Text(
              'Loading Ad...',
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
