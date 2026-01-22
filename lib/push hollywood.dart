import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:appsflyer_sdk/appsflyer_sdk.dart'
    show AppsFlyerOptions, AppsflyerSdk;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show MethodCall, MethodChannel, SystemUiOverlayStyle;
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

// Если эти классы есть в main.dart – оставь импорт.
import 'main.dart' show MafiaHarbor, CaptainHarbor, BillHarbor;

// ============================================================================
// Hollywood инфраструктура и паттерны (бывший Gold инфраструктура)
// ============================================================================

class HollywoodReelLogger {
  const HollywoodReelLogger();

  void reelInfo(Object hollywoodMessage) =>
      debugPrint('[WheelLogger] $hollywoodMessage');

  void reelWarn(Object hollywoodMessage) =>
      debugPrint('[WheelLogger/WARN] $hollywoodMessage');

  void reelError(Object hollywoodMessage) =>
      debugPrint('[WheelLogger/ERR] $hollywoodMessage');
}

class HollywoodReelVault {
  static final HollywoodReelVault studioInstance =
  HollywoodReelVault._studioInternal();
  HollywoodReelVault._studioInternal();
  factory HollywoodReelVault() => studioInstance;

  final HollywoodReelLogger spotlightLogger = const HollywoodReelLogger();
}

// ============================================================================
// Константы (статистика/кеш) => hollywood‑переменные
// ============================================================================

const String hollywoodLoadedOnceKey = 'wheel_loaded_once';
const String hollywoodStatEndpoint = 'https://getgame.portalroullete.bar/stat';
const String hollywoodCachedFcmKey = 'wheel_cached_fcm';

// ============================================================================
// Утилиты: HollywoodReelKit (бывший JetGoldKit)
// ============================================================================

class HollywoodReelKit {
  static bool looksLikeBareMail(Uri spotlightUri) {
    final String reelScheme = spotlightUri.scheme;
    if (reelScheme.isNotEmpty) return false;
    final String reelRaw = spotlightUri.toString();
    return reelRaw.contains('@') && !reelRaw.contains(' ');
  }

  static Uri toMailto(Uri spotlightUri) {
    final String reelFull = spotlightUri.toString();
    final List<String> reelBits = reelFull.split('?');
    final String reelWho = reelBits.first;
    final Map<String, String> reelQuery = reelBits.length > 1
        ? Uri.splitQueryString(reelBits[1])
        : <String, String>{};
    return Uri(
      scheme: 'mailto',
      path: reelWho,
      queryParameters: reelQuery.isEmpty ? null : reelQuery,
    );
  }

  static Uri gmailize(Uri reelMailUri) {
    final Map<String, String> reelQp = reelMailUri.queryParameters;
    final Map<String, String> reelParams = <String, String>{
      'view': 'cm',
      'fs': '1',
      if (reelMailUri.path.isNotEmpty) 'to': reelMailUri.path,
      if ((reelQp['subject'] ?? '').isNotEmpty) 'su': reelQp['subject']!,
      if ((reelQp['body'] ?? '').isNotEmpty) 'body': reelQp['body']!,
      if ((reelQp['cc'] ?? '').isNotEmpty) 'cc': reelQp['cc']!,
      if ((reelQp['bcc'] ?? '').isNotEmpty) 'bcc': reelQp['bcc']!,
    };
    return Uri.https('mail.google.com', '/mail/', reelParams);
  }

  static String digitsOnly(String reelSource) =>
      reelSource.replaceAll(RegExp(r'[^0-9+]'), '');
}

// ============================================================================
// Сервис открытия ссылок: HollywoodLinkDirector (бывший JetGoldLinker)
// ============================================================================

class HollywoodLinkDirector {
  static Future<bool> open(Uri reelUri) async {
    try {
      if (await launchUrl(
        reelUri,
        mode: LaunchMode.inAppBrowserView,
      )) {
        return true;
      }
      return await launchUrl(
        reelUri,
        mode: LaunchMode.externalApplication,
      );
    } catch (reelError) {
      debugPrint('WheelLinker error: $reelError; url=$reelUri');
      try {
        return await launchUrl(
          reelUri,
          mode: LaunchMode.externalApplication,
        );
      } catch (_) {
        return false;
      }
    }
  }
}

// ============================================================================
// FCM Background Handler (бывший jetGoldFcmBackgroundHandler)
// ============================================================================

@pragma('vm:entry-point')
Future<void> hollywoodFcmBackgroundHandler(RemoteMessage reelMessage) async {
  debugPrint("Spin ID: ${reelMessage.messageId}");
  debugPrint("Spin Data: ${reelMessage.data}");
}

// ============================================================================
// HollywoodDeviceProfile: информация об устройстве
// ============================================================================

class HollywoodDeviceProfile {
  String? reelDeviceId;
  String? reelSessionId = 'wheel-one-off';
  String? reelPlatformKind;
  String? reelOsBuild;
  String? reelAppVersion;
  String? reelLocaleCode;
  String? reelTimezoneName;
  bool reelPushEnabled = true;

  Future<void> initializeProfile() async {
    final DeviceInfoPlugin reelInfoPlugin = DeviceInfoPlugin();

    if (Platform.isAndroid) {
      final AndroidDeviceInfo reelAndroidInfo =
      await reelInfoPlugin.androidInfo;
      reelDeviceId = reelAndroidInfo.id;
      reelPlatformKind = 'android';
      reelOsBuild = reelAndroidInfo.version.release;
    } else if (Platform.isIOS) {
      final IosDeviceInfo reelIosInfo = await reelInfoPlugin.iosInfo;
      reelDeviceId = reelIosInfo.identifierForVendor;
      reelPlatformKind = 'ios';
      reelOsBuild = reelIosInfo.systemVersion;
    }

    final PackageInfo reelPackageInfo = await PackageInfo.fromPlatform();
    reelAppVersion = reelPackageInfo.version;
    reelLocaleCode = Platform.localeName.split('_').first;
    reelTimezoneName = timezone.local.name;
    reelSessionId = 'wheel-${DateTime.now().millisecondsSinceEpoch}';
  }

  Map<String, dynamic> toMap({String? reelFcmToken}) => {
    'fcm_token': reelFcmToken ?? 'missing_token',
    'device_id': reelDeviceId ?? 'missing_id',
    'app_name': 'joiler',
    'instance_id': reelSessionId ?? 'missing_session',
    'platform': reelPlatformKind ?? 'missing_system',
    'os_version': reelOsBuild ?? 'missing_build',
    'app_version': reelAppVersion ?? 'missing_app',
    'language': reelLocaleCode ?? 'en',
    'timezone': reelTimezoneName ?? 'UTC',
    'push_enabled': reelPushEnabled,
  };
}

// ============================================================================
// AppsFlyer шпион: HollywoodReelSpy (бывший JetGoldSpy)
// ============================================================================

class HollywoodReelSpy {
  AppsFlyerOptions? spyOptions;
  AppsflyerSdk? spySdk;

  String spyAppsFlyerUid = '';
  String spyAppsFlyerData = '';

  void startSpy({VoidCallback? onUpdate}) {
    final AppsFlyerOptions spyOpts = AppsFlyerOptions(
      afDevKey: 'qsBLmy7dAXDQhowM8V3ca4',
      appId: '6756072063',
      showDebug: true,
      timeToWaitForATTUserAuthorization: 0,
    );

    spyOptions = spyOpts;
    spySdk = AppsflyerSdk(spyOpts);

    spySdk?.initSdk(
      registerConversionDataCallback: true,
      registerOnAppOpenAttributionCallback: true,
      registerOnDeepLinkingCallback: true,
    );

    spySdk?.startSDK(
      onSuccess: () =>
          HollywoodReelVault().spotlightLogger.reelInfo('WheelSpy started'),
      onError: (spyCode, spyMsg) => HollywoodReelVault()
          .spotlightLogger
          .reelError('WheelSpy error $spyCode: $spyMsg'),
    );

    spySdk?.onInstallConversionData((spyValue) {
      spyAppsFlyerData = spyValue.toString();
      onUpdate?.call();
    });

    spySdk?.getAppsFlyerUID().then((spyValue) {
      spyAppsFlyerUid = spyValue.toString();
      onUpdate?.call();
    });
  }
}

// ============================================================================
// Мост для FCM токена: HollywoodFcmBridge (бывший JetGoldFcmBridge)
// ============================================================================

class HollywoodFcmBridge {
  final HollywoodReelLogger reelLogger = const HollywoodReelLogger();
  String? reelToken;
  final List<void Function(String)> reelWaiters = <void Function(String)>[];

  String? get token => reelToken;

  HollywoodFcmBridge() {
    const MethodChannel('com.example.fcm/token')
        .setMethodCallHandler((MethodCall reelCall) async {
      if (reelCall.method == 'setToken') {
        final String reelTokenString = reelCall.arguments as String;
        if (reelTokenString.isNotEmpty) {
          _setToken(reelTokenString);
        }
      }
    });

    _restoreToken();
  }

  Future<void> _restoreToken() async {
    try {
      final SharedPreferences reelPrefs = await SharedPreferences.getInstance();
      final String? reelCached = reelPrefs.getString(hollywoodCachedFcmKey);
      if (reelCached != null && reelCached.isNotEmpty) {
        _setToken(reelCached, notify: false);
      }
    } catch (_) {}
  }

  Future<void> _persistToken(String reelNewToken) async {
    try {
      final SharedPreferences reelPrefs = await SharedPreferences.getInstance();
      await reelPrefs.setString(hollywoodCachedFcmKey, reelNewToken);
    } catch (_) {}
  }

  void _setToken(
      String reelNewToken, {
        bool notify = true,
      }) {
    reelToken = reelNewToken;
    _persistToken(reelNewToken);
    if (notify) {
      for (final void Function(String) reelCallback
      in List<void Function(String)>.from(reelWaiters)) {
        try {
          reelCallback(reelNewToken);
        } catch (reelErr) {
          reelLogger.reelWarn('fcm waiter error: $reelErr');
        }
      }
      reelWaiters.clear();
    }
  }

  Future<void> waitForToken(
      Function(String reelToken) onReelToken,
      ) async {
    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if ((reelToken ?? '').isNotEmpty) {
        onReelToken(reelToken!);
        return;
      }

      reelWaiters.add(onReelToken);
    } catch (reelErr) {
      reelLogger.reelError('wheelWaitToken error: $reelErr');
    }
  }
}

// ============================================================================
// Loader: HollywoodFilmLoader – движущаяся лента Holly W на чёрном фоне
// ============================================================================

class HollywoodFilmLoader extends StatefulWidget {
  const HollywoodFilmLoader({Key? key}) : super(key: key);

  @override
  State<HollywoodFilmLoader> createState() => _HollywoodFilmLoaderState();
}

class _HollywoodFilmLoaderState extends State<HollywoodFilmLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController filmController;

  @override
  void initState() {
    super.initState();
    filmController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
  }

  @override
  void dispose() {
    filmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Size canvasSize = MediaQuery.of(context).size;
    final double base = canvasSize.shortestSide * 0.75;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: AnimatedBuilder(
          animation: filmController,
          builder: (BuildContext ctx, Widget? child) {
            final double t = filmController.value;
            final double tiltY = sin(t * 2 * pi) * 0.45;
            final double tiltZ = -0.15 + sin(t * 2 * pi) * 0.05;
            final double glow = 0.6 + 0.4 * sin(t * 2 * pi);

            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0016)
                ..rotateY(tiltY)
                ..rotateZ(tiltZ),
              child: CustomPaint(
                size: Size(base * 1.8, base * 0.7),
                painter: HollywoodFilmStripPainter(
                  reelOffset: t,
                  glowFactor: glow,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class HollywoodFilmStripPainter extends CustomPainter {
  HollywoodFilmStripPainter({
    required this.reelOffset,
    required this.glowFactor,
  });

  final double reelOffset;
  final double glowFactor;

  @override
  void paint(Canvas reelCanvas, Size reelSize) {
    final double w = reelSize.width;
    final double h = reelSize.height;

    final Rect stripRect = Rect.fromLTWH(0, h * 0.15, w, h * 0.7);

    final Paint bodyPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        colors: <Color>[
          Color.lerp(const Color(0xFF111111), const Color(0xFF333333),
              glowFactor)!
              .withOpacity(0.98),
          const Color(0xFF000000),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(stripRect);

    final RRect stripRRect =
    RRect.fromRectAndRadius(stripRect, Radius.circular(h * 0.35));
    reelCanvas.drawRRect(stripRRect, bodyPaint);

    final Paint edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * 0.045
      ..shader = LinearGradient(
        colors: <Color>[
          const Color(0xFFFFD54F).withOpacity(0.85 * glowFactor),
          const Color(0xFFFFA000).withOpacity(0.95 * glowFactor),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(stripRect);

    reelCanvas.drawRRect(stripRRect, edgePaint);

    final Paint holePaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.black;

    final double holeSize = h * 0.12;
    final double topY = stripRect.top + h * 0.03;
    final double bottomY = stripRect.bottom - h * 0.03;
    final double step = holeSize * 1.6;
    final double startShift = -reelOffset * step * 12;

    reelCanvas.save();
    reelCanvas.clipRRect(stripRRect);

    for (double x = startShift; x < w + holeSize; x += step) {
      final Rect topHole = Rect.fromLTWH(
        x,
        topY,
        holeSize,
        holeSize * 0.6,
      );
      final Rect bottomHole = Rect.fromLTWH(
        x,
        bottomY - holeSize * 0.6,
        holeSize,
        holeSize * 0.6,
      );

      reelCanvas.drawRRect(
        RRect.fromRectAndRadius(
            topHole, Radius.circular(holeSize * 0.12)),
        holePaint,
      );
      reelCanvas.drawRRect(
        RRect.fromRectAndRadius(
            bottomHole, Radius.circular(holeSize * 0.12)),
        holePaint,
      );
    }

    reelCanvas.restore();

    final Paint glowPaint = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          const Color(0xFFFFECB3).withOpacity(0.85 * glowFactor),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(w * 0.45, stripRect.center.dy),
          radius: h * 1.2,
        ),
      )
      ..blendMode = BlendMode.plus;

    reelCanvas.drawRRect(stripRRect, glowPaint);

    final TextPainter hollyPainter = TextPainter(
      text: TextSpan(
        text: 'Holly',
        style: TextStyle(
          fontSize: h * 0.27,
          fontWeight: FontWeight.w800,
          color: const Color(0xFFFFF8E1),
          shadows: <Shadow>[
            Shadow(
              blurRadius: h * 0.09,
              color: Colors.black.withOpacity(0.95),
              offset: Offset(0, h * 0.025),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final TextPainter wPainter = TextPainter(
      text: TextSpan(
        text: 'W',
        style: TextStyle(
          fontSize: h * 0.32,
          fontWeight: FontWeight.w800,
          color: const Color(0xFFFFD54F),
          shadows: <Shadow>[
            Shadow(
              blurRadius: h * 0.09,
              color: Colors.black.withOpacity(0.95),
              offset: Offset(0, h * 0.025),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final double textX = stripRect.left + w * 0.16;
    final double textY = stripRect.center.dy - hollyPainter.height / 2;

    hollyPainter.paint(
      reelCanvas,
      Offset(textX, textY),
    );

    wPainter.paint(
      reelCanvas,
      Offset(
        textX + hollyPainter.width + h * 0.05,
        textY - h * 0.03,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant HollywoodFilmStripPainter oldDelegate) => true;
}

// ============================================================================
// Статистика (бывший jetGoldFinalUrl / jetGoldPostStat) => hollywood‑стиль
// ============================================================================

Future<String> hollywoodFinalUrl(
    String reelStartUrl, {
      int reelMaxHops = 10,
    }) async {
  final HttpClient reelClient = HttpClient();

  try {
    Uri reelCurrentUri = Uri.parse(reelStartUrl);

    for (int reelI = 0; reelI < reelMaxHops; reelI++) {
      final HttpClientRequest reelRequest =
      await reelClient.getUrl(reelCurrentUri);
      reelRequest.followRedirects = false;
      final HttpClientResponse reelResponse = await reelRequest.close();

      if (reelResponse.isRedirect) {
        final String? reelLoc =
        reelResponse.headers.value(HttpHeaders.locationHeader);
        if (reelLoc == null || reelLoc.isEmpty) break;

        final Uri reelNextUri = Uri.parse(reelLoc);
        reelCurrentUri =
        reelNextUri.hasScheme ? reelNextUri : reelCurrentUri.resolveUri(reelNextUri);
        continue;
      }

      return reelCurrentUri.toString();
    }

    return reelCurrentUri.toString();
  } catch (reelError) {
    debugPrint('wheelFinalUrl error: $reelError');
    return reelStartUrl;
  } finally {
    reelClient.close(force: true);
  }
}

Future<void> hollywoodPostStat({
  required String reelEvent,
  required int reelTimeStart,
  required String reelUrl,
  required int reelTimeFinish,
  required String reelAppSid,
  int? reelFirstPageTs,
}) async {
  try {
    final String resolvedUrl = await hollywoodFinalUrl(reelUrl);
    final Map<String, dynamic> payload = <String, dynamic>{
      'event': reelEvent,
      'timestart': reelTimeStart,
      'timefinsh': reelTimeFinish,
      'url': resolvedUrl,
      'appleID': '6755681349',
      'open_count': '$reelAppSid/$reelTimeStart',
    };

    debugPrint('wheelStat $payload');

    final http.Response response = await http.post(
      Uri.parse('$hollywoodStatEndpoint/$reelAppSid'),
      headers: <String, String>{
        'Content-Type': 'application/json',
      },
      body: jsonEncode(payload),
    );

    debugPrint('wheelStat resp=${response.statusCode} body=${response.body}');
  } catch (reelError) {
    debugPrint('wheelPostStat error: $reelError');
  }
}

// ============================================================================
// WebView-экран: HollywoodTableScreen (бывший JetGoldTableView)
// ============================================================================

class HollywoodTableScreen extends StatefulWidget with WidgetsBindingObserver {
  String startingUrl;
  HollywoodTableScreen(this.startingUrl, {super.key});

  @override
  State<HollywoodTableScreen> createState() =>
      _HollywoodTableScreenState(startingUrl);
}

class _HollywoodTableScreenState extends State<HollywoodTableScreen>
    with WidgetsBindingObserver {
  _HollywoodTableScreenState(this.currentUrl);

  final HollywoodReelVault studioVault = HollywoodReelVault();

  late InAppWebViewController webViewController;
  String? pushToken;
  final HollywoodDeviceProfile deviceProfile = HollywoodDeviceProfile();
  final HollywoodReelSpy reelSpy = HollywoodReelSpy();

  bool overlayBusy = false;
  String currentUrl;
  DateTime? lastPausedAt;

  bool loadedOnceSent = false;
  int? firstPageTimestamp;
  int startLoadTimestamp = 0;

  final Set<String> externalHosts = <String>{
    't.me',
    'telegram.me',
    'telegram.dog',
    'wa.me',
    'api.whatsapp.com',
    'chat.whatsapp.com',
    'bnl.com',
    'www.bnl.com',
    'facebook.com',
    'www.facebook.com',
    'm.facebook.com',
    'instagram.com',
    'www.instagram.com',
    'twitter.com',
    'www.twitter.com',
    'x.com',
    'www.x.com',
  };

  final Set<String> externalSchemes = <String>{
    'tg',
    'telegram',
    'whatsapp',
    'bnl',
    'fb-messenger',
    'sgnl',
    'tel',
    'mailto',
  };

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
    FirebaseMessaging.onBackgroundMessage(hollywoodFcmBackgroundHandler);

    firstPageTimestamp = DateTime.now().millisecondsSinceEpoch;

    _initPushAndGetToken();
    deviceProfile.initializeProfile();
    _wireForegroundPushHandlers();
    _bindPlatformNotificationTap();
    reelSpy.startSpy(onUpdate: () {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState reelState) {
    if (reelState == AppLifecycleState.paused) {
      lastPausedAt = DateTime.now();
    }
    if (reelState == AppLifecycleState.resumed) {
      if (Platform.isIOS && lastPausedAt != null) {
        final DateTime now = DateTime.now();
        final Duration drift = now.difference(lastPausedAt!);
        if (drift > const Duration(minutes: 25)) {
          _forceReloadToLobby();
        }
      }
      lastPausedAt = null;
    }
  }

  void _forceReloadToLobby() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!mounted) return;
      // Можно вернуть в MafiaHarbor / CaptainHarbor / BillHarbor, если нужно.
    });
  }

  // --------------------------------------------------------------------------
  // Push / FCM
  // --------------------------------------------------------------------------

  void _wireForegroundPushHandlers() {
    FirebaseMessaging.onMessage.listen((RemoteMessage reelMsg) {
      if (reelMsg.data['uri'] != null) {
        _navigateTo(reelMsg.data['uri'].toString());
      } else {
        _returnToCurrentUrl();
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage reelMsg) {
      if (reelMsg.data['uri'] != null) {
        _navigateTo(reelMsg.data['uri'].toString());
      } else {
        _returnToCurrentUrl();
      }
    });
  }

  void _navigateTo(String newUrl) async {
    await webViewController.loadUrl(
      urlRequest: URLRequest(url: WebUri(newUrl)),
    );
  }

  void _returnToCurrentUrl() async {
    Future<void>.delayed(const Duration(seconds: 3), () {
      webViewController.loadUrl(
        urlRequest: URLRequest(url: WebUri(currentUrl)),
      );
    });
  }

  Future<void> _initPushAndGetToken() async {
    final FirebaseMessaging fm = FirebaseMessaging.instance;
    await fm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    pushToken = await fm.getToken();
  }

  // --------------------------------------------------------------------------
  // Привязка канала: тап по уведомлению из native
  // --------------------------------------------------------------------------

  void _bindPlatformNotificationTap() {
    MethodChannel('com.example.fcm/notification')
        .setMethodCallHandler((MethodCall reelCall) async {
      if (reelCall.method == "onNotificationTap") {
        final Map<String, dynamic> reelPayload =
        Map<String, dynamic>.from(reelCall.arguments);
        debugPrint("URI from platform tap: ${reelPayload['uri']}");
        final String? reelUriString = reelPayload["uri"]?.toString();
        if (reelUriString != null && !reelUriString.contains("Нет URI")) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute<Widget>(
              builder: (BuildContext reelContext) =>
                  HollywoodTableScreen(reelUriString),
            ),
                (Route<dynamic> reelRoute) => false,
          );
        }
      }
    });
  }

  // --------------------------------------------------------------------------
  // UI
  // --------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    _bindPlatformNotificationTap();

    final bool isDark =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: <Widget>[
            InAppWebView(
              initialSettings: InAppWebViewSettings(
                javaScriptEnabled: true,
                disableDefaultErrorPage: true,
                mediaPlaybackRequiresUserGesture: false,
                allowsInlineMediaPlayback: true,
                allowsPictureInPictureMediaPlayback: true,
                useOnDownloadStart: true,
                javaScriptCanOpenWindowsAutomatically: true,
                useShouldOverrideUrlLoading: true,
                supportMultipleWindows: true,
              ),
              initialUrlRequest: URLRequest(
                url: WebUri(currentUrl),
              ),
              onWebViewCreated: (InAppWebViewController controller) {
                webViewController = controller;

                webViewController.addJavaScriptHandler(
                  handlerName: 'onServerResponse',
                  callback: (List<dynamic> args) {
                    studioVault.spotlightLogger.reelInfo("JS Args: $args");
                    try {
                      return args.reduce(
                              (dynamic prev, dynamic next) => prev + next);
                    } catch (_) {
                      return args.toString();
                    }
                  },
                );
              },
              onLoadStart: (
                  InAppWebViewController controller,
                  Uri? uri,
                  ) async {
                startLoadTimestamp = DateTime.now().millisecondsSinceEpoch;

                if (uri != null) {
                  if (HollywoodReelKit.looksLikeBareMail(uri)) {
                    try {
                      await controller.stopLoading();
                    } catch (_) {}
                    final Uri mailto = HollywoodReelKit.toMailto(uri);
                    await HollywoodLinkDirector.open(
                      HollywoodReelKit.gmailize(mailto),
                    );
                    return;
                  }

                  final String scheme = uri.scheme.toLowerCase();
                  if (scheme != 'http' && scheme != 'https') {
                    try {
                      await controller.stopLoading();
                    } catch (_) {}
                  }
                }
              },
              onLoadStop: (
                  InAppWebViewController controller,
                  Uri? uri,
                  ) async {
                await controller.evaluateJavascript(
                  source: "console.log('Hello from Roulette JS!');",
                );

                setState(() {
                  currentUrl = uri?.toString() ?? currentUrl;
                });

                Future<void>.delayed(const Duration(seconds: 20), () {
                  _sendLoadedOnce();
                });
              },
              shouldOverrideUrlLoading: (
                  InAppWebViewController controller,
                  NavigationAction nav,
                  ) async {
                final Uri? uri = nav.request.url;
                if (uri == null) {
                  return NavigationActionPolicy.ALLOW;
                }

                if (HollywoodReelKit.looksLikeBareMail(uri)) {
                  final Uri mailto = HollywoodReelKit.toMailto(uri);
                  await HollywoodLinkDirector.open(
                    HollywoodReelKit.gmailize(mailto),
                  );
                  return NavigationActionPolicy.CANCEL;
                }

                final String scheme = uri.scheme.toLowerCase();

                if (scheme == 'mailto') {
                  await HollywoodLinkDirector.open(
                    HollywoodReelKit.gmailize(uri),
                  );
                  return NavigationActionPolicy.CANCEL;
                }

                if (scheme == 'tel') {
                  await launchUrl(
                    uri,
                    mode: LaunchMode.externalApplication,
                  );
                  return NavigationActionPolicy.CANCEL;
                }

                final String host = uri.host.toLowerCase();
                final bool isSocial =
                    host.endsWith('facebook.com') ||
                        host.endsWith('instagram.com') ||
                        host.endsWith('twitter.com') ||
                        host.endsWith('x.com');

                if (isSocial) {
                  await HollywoodLinkDirector.open(uri);
                  return NavigationActionPolicy.CANCEL;
                }

                if (_isExternalDestination(uri)) {
                  final Uri mapped = _mapExternalToHttp(uri);
                  await HollywoodLinkDirector.open(mapped);
                  return NavigationActionPolicy.CANCEL;
                }

                if (scheme != 'http' && scheme != 'https') {
                  return NavigationActionPolicy.CANCEL;
                }

                return NavigationActionPolicy.ALLOW;
              },
              onCreateWindow: (
                  InAppWebViewController controller,
                  CreateWindowAction req,
                  ) async {
                final Uri? url = req.request.url;
                if (url == null) return false;

                if (HollywoodReelKit.looksLikeBareMail(url)) {
                  final Uri mail = HollywoodReelKit.toMailto(url);
                  await HollywoodLinkDirector.open(
                    HollywoodReelKit.gmailize(mail),
                  );
                  return false;
                }

                final String scheme = url.scheme.toLowerCase();

                if (scheme == 'mailto') {
                  await HollywoodLinkDirector.open(
                    HollywoodReelKit.gmailize(url),
                  );
                  return false;
                }

                if (scheme == 'tel') {
                  await launchUrl(
                    url,
                    mode: LaunchMode.externalApplication,
                  );
                  return false;
                }

                final String host = url.host.toLowerCase();
                final bool isSocial =
                    host.endsWith('facebook.com') ||
                        host.endsWith('instagram.com') ||
                        host.endsWith('twitter.com') ||
                        host.endsWith('x.com');

                if (isSocial) {
                  await HollywoodLinkDirector.open(url);
                  return false;
                }

                if (_isExternalDestination(url)) {
                  final Uri mapped = _mapExternalToHttp(url);
                  await HollywoodLinkDirector.open(mapped);
                  return false;
                }

                if (scheme == 'http' || scheme == 'https') {
                  controller.loadUrl(
                    urlRequest: URLRequest(url: WebUri(url.toString())),
                  );
                }

                return false;
              },
            ),
            if (overlayBusy)
              const Positioned.fill(
                child: ColoredBox(
                  color: Colors.black87,
                  child: Center(
                    child: HollywoodFilmLoader(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ========================================================================
  // Внешние “столы” (протоколы/мессенджеры/соцсети)
  // ========================================================================

  bool _isExternalDestination(Uri uri) {
    final String scheme = uri.scheme.toLowerCase();
    if (externalSchemes.contains(scheme)) {
      return true;
    }

    if (scheme == 'http' || scheme == 'https') {
      final String host = uri.host.toLowerCase();
      if (externalHosts.contains(host)) {
        return true;
      }
      if (host.endsWith('t.me')) return true;
      if (host.endsWith('wa.me')) return true;
      if (host.endsWith('m.me')) return true;
      if (host.endsWith('signal.me')) return true;
      if (host.endsWith('facebook.com')) return true;
      if (host.endsWith('instagram.com')) return true;
      if (host.endsWith('twitter.com')) return true;
      if (host.endsWith('x.com')) return true;
    }

    return false;
  }

  Uri _mapExternalToHttp(Uri uri) {
    final String scheme = uri.scheme.toLowerCase();

    if (scheme == 'tg' || scheme == 'telegram') {
      final Map<String, String> qp = uri.queryParameters;
      final String? domain = qp['domain'];
      if (domain != null && domain.isNotEmpty) {
        return Uri.https('t.me', '/$domain', <String, String>{
          if (qp['start'] != null) 'start': qp['start']!,
        });
      }
      final String path = uri.path.isNotEmpty ? uri.path : '';
      return Uri.https(
        't.me',
        '/$path',
        uri.queryParameters.isEmpty ? null : uri.queryParameters,
      );
    }

    if (scheme == 'whatsapp') {
      final Map<String, String> qp = uri.queryParameters;
      final String? phone = qp['phone'];
      final String? text = qp['text'];
      if (phone != null && phone.isNotEmpty) {
        return Uri.https(
          'wa.me',
          '/${HollywoodReelKit.digitsOnly(phone)}',
          <String, String>{
            if (text != null && text.isNotEmpty) 'text': text,
          },
        );
      }
      return Uri.https(
        'wa.me',
        '/',
        <String, String>{
          if (text != null && text.isNotEmpty) 'text': text,
        },
      );
    }

    if (scheme == 'bnl') {
      final String newPath = uri.path.isNotEmpty ? uri.path : '';
      return Uri.https(
        'bnl.com',
        '/$newPath',
        uri.queryParameters.isEmpty ? null : uri.queryParameters,
      );
    }

    return uri;
  }

  Future<void> _sendLoadedOnce() async {
    if (loadedOnceSent) {
      debugPrint('Wheel Loaded already sent, skip');
      return;
    }

    final int now = DateTime.now().millisecondsSinceEpoch;

    await hollywoodPostStat(
      reelEvent: 'Loaded',
      reelTimeStart: startLoadTimestamp,
      reelTimeFinish: now,
      reelUrl: currentUrl,
      reelAppSid: reelSpy.spyAppsFlyerUid,
      reelFirstPageTs: firstPageTimestamp,
    );

    loadedOnceSent = true;
  }
}