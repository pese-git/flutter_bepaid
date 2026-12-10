import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../models/checkout.dart';

/// Builds [BrowserInfo] required by 3-D Secure from the Flutter context.
///
/// Port of `Context.getBrowserInfo()` from the Android SDK. The native
/// SDK reads the WebView user agent; pass [userAgent] from
/// `WebViewController.getUserAgent()` when available, otherwise a
/// generic mobile browser UA is used.
BrowserInfo browserInfoFromContext(
  BuildContext context, {
  String? userAgent,
}) {
  final view = View.of(context);
  final size = view.physicalSize;
  final locale = ui.PlatformDispatcher.instance.locale;
  final now = DateTime.now();
  return BrowserInfo(
    acceptHeader: 'application/json, text/plain, */*',
    screenWidth: size.width.round(),
    screenHeight: size.height.round(),
    screenColorDepth: 24,
    windowWidth: size.width.round(),
    windowHeight: size.height.round(),
    language: locale.languageCode,
    // Matches the native SDK (Context.getBrowserInfo).
    javaEnabled: true,
    userAgent: userAgent ??
        'Mozilla/5.0 (Linux; Android 10; Mobile) AppleWebKit/537.36 '
            '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
    timeZone: now.timeZoneOffset.inMinutes,
    timeZoneName: now.timeZoneName,
  );
}
