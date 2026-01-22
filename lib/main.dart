import 'dart:async';
import 'dart:convert';
import 'dart:io'
    show Platform, HttpHeaders, HttpClient, HttpClientRequest, HttpClientResponse;
import 'dart:math' as math;
import 'dart:ui';

import 'package:appsflyer_sdk/appsflyer_sdk.dart' as appsflyer_core;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show MethodChannel, SystemChrome, SystemUiOverlayStyle, MethodCall;
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:hollyw/push%20hollywood.dart';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz_zone;

// BLoC
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import 'hollywood app.dart';


/// ============================================================================
/// Константы
/// ============================================================================

const String luckyLoadedOnceKey = 'loaded_once';
const String luckyStatEndpoint = 'https://src.hollywoodwin.store/stat';
const String luckyCachedFcmKey = 'cached_fcm';
const String luckyCachedDeepKey = 'cached_deep_push_uri';

/// !!! Новая константа для кеша статуса пушей
const String luckyPushEnabledKey = 'lucky_push_enabled';

/// ============================================================================
/// Hollywood Logger Service
/// ============================================================================

class HollywoodLogSpot {
  static final HollywoodLogSpot shared = HollywoodLogSpot._premiere();

  HollywoodLogSpot._premiere();

  factory HollywoodLogSpot() => shared;

  final Connectivity hollywoodSignalLine = Connectivity();

  void sceneInfo(Object hollywoodNote) => debugPrint('[I] $hollywoodNote');
  void sceneWarn(Object hollywoodNote) => debugPrint('[W] $hollywoodNote');
  void sceneError(Object hollywoodNote) => debugPrint('[E] $hollywoodNote');
}

/// ============================================================================
/// Network / Data
/// ============================================================================

class HollywoodNetStudio {
  final HollywoodLogSpot hollywoodLogger = HollywoodLogSpot();

  Future<bool> isOnline() async {
    final List<ConnectivityResult> hollywoodNet =
    await hollywoodLogger.hollywoodSignalLine.checkConnectivity();
    return hollywoodNet != ConnectivityResult.none;
  }

  Future<void> postJson(
      String hollywoodUrl,
      Map<String, dynamic> hollywoodData,
      ) async {
    try {
      await http.post(
        Uri.parse(hollywoodUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(hollywoodData),
      );
    } catch (hollywoodError) {
      hollywoodLogger.sceneError('postJson error: $hollywoodError');
    }
  }
}

/// ============================================================================
/// Device Profile
/// ============================================================================

class HollywoodDeviceDossier {
  String? hollywoodDeviceId;
  String? hollywoodSessionId = 'roulette-one-off';
  String? hollywoodPlatformName;
  String? hollywoodOsVersion;
  String? hollywoodAppVersion;
  String? hollywoodLanguageCode;
  String? hollywoodTimezoneName;

  bool hollywoodPushEnabled = true;

  Future<void> initialize() async {
    final DeviceInfoPlugin hollywoodInfoPlugin = DeviceInfoPlugin();

    if (Platform.isAndroid) {
      final AndroidDeviceInfo hollywoodAndroidInfo =
      await hollywoodInfoPlugin.androidInfo;
      hollywoodDeviceId = hollywoodAndroidInfo.id;
      hollywoodPlatformName = 'android';
      hollywoodOsVersion = hollywoodAndroidInfo.version.release;
    } else if (Platform.isIOS) {
      final IosDeviceInfo hollywoodIosInfo = await hollywoodInfoPlugin.iosInfo;
      hollywoodDeviceId = hollywoodIosInfo.identifierForVendor;
      hollywoodPlatformName = 'ios';
      hollywoodOsVersion = hollywoodIosInfo.systemVersion;
    }

    final PackageInfo hollywoodPackageInfo = await PackageInfo.fromPlatform();
    hollywoodAppVersion = hollywoodPackageInfo.version;
    hollywoodLanguageCode = Platform.localeName.split('_').first;
    hollywoodTimezoneName = tz_zone.local.name;
    hollywoodSessionId = 'roulette-${DateTime.now().millisecondsSinceEpoch}';

    try {
      final SharedPreferences hollywoodPrefs =
      await SharedPreferences.getInstance();
      if (hollywoodPrefs.containsKey(luckyPushEnabledKey)) {
        hollywoodPushEnabled =
            hollywoodPrefs.getBool(luckyPushEnabledKey) ?? true;
      }
    } catch (_) {}
  }

  Map<String, dynamic> toMap({String? luckyFcmToken}) => {
    'fcm_token': luckyFcmToken ?? 'missing_token',
    'device_id': hollywoodDeviceId ?? 'missing_id',
    'app_name': 'hollywoodwin',
    'instance_id': hollywoodSessionId ?? 'missing_session',
    'platform': hollywoodPlatformName ?? 'missing_system',
    'os_version': hollywoodOsVersion ?? 'missing_build',
    'app_version': hollywoodAppVersion ?? 'missing_app',
    'language': hollywoodLanguageCode ?? 'en',
    'timezone': hollywoodTimezoneName ?? 'UTC',
    'push_enabled': hollywoodPushEnabled,
  };
}

/// ============================================================================
/// AppsFlyer Analytics
/// ============================================================================

class HollywoodAnalyticsLens {
  appsflyer_core.AppsFlyerOptions? hollywoodOptions;
  appsflyer_core.AppsflyerSdk? hollywoodSdk;

  String hollywoodAppsFlyerUid = '';
  String hollywoodAppsFlyerData = '';

  void startTracking({VoidCallback? onHollywoodUpdate}) {
    final appsflyer_core.AppsFlyerOptions hollywoodConfig =
    appsflyer_core.AppsFlyerOptions(
      afDevKey: 'qsBLmy7dAXDQhowM8V3ca4',
      appId: '6758154054',
      showDebug: true,
      timeToWaitForATTUserAuthorization: 0,
    );

    hollywoodOptions = hollywoodConfig;
    hollywoodSdk = appsflyer_core.AppsflyerSdk(hollywoodConfig);

    hollywoodSdk?.initSdk(
      registerConversionDataCallback: true,
      registerOnAppOpenAttributionCallback: true,
      registerOnDeepLinkingCallback: true,
    );

    hollywoodSdk?.startSDK(
      onSuccess: () =>
          HollywoodLogSpot().sceneInfo('HollywoodAnalyticsLens started'),
      onError: (hollywoodCode, hollywoodMsg) =>
          HollywoodLogSpot().sceneError('Analytics error $hollywoodCode: $hollywoodMsg'),
    );

    hollywoodSdk?.onInstallConversionData((hollywoodValue) {
      hollywoodAppsFlyerData = hollywoodValue.toString();
      onHollywoodUpdate?.call();
    });

    hollywoodSdk?.getAppsFlyerUID().then((hollywoodValue) {
      hollywoodAppsFlyerUid = hollywoodValue.toString();
      onHollywoodUpdate?.call();
    });
  }
}

/// ============================================================================
/// Hollywood Loader — Animated Film Strip
/// ============================================================================

class HollywoodStripLoader extends StatefulWidget {
  const HollywoodStripLoader({Key? key}) : super(key: key);

  @override
  State<HollywoodStripLoader> createState() => _HollywoodStripLoaderState();
}

class _HollywoodStripLoaderState extends State<HollywoodStripLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController hollywoodReelController;

  @override
  void initState() {
    super.initState();
    hollywoodReelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();
  }

  @override
  void dispose() {
    hollywoodReelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext hollywoodContext) {
    final Size hollywoodFrame = MediaQuery.of(hollywoodContext).size;
    final double hollywoodBase =
        math.min(hollywoodFrame.width, hollywoodFrame.height) * 0.6;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: AnimatedBuilder(
          animation: hollywoodReelController,
          builder: (BuildContext hollywoodCanvas, Widget? hollywoodChild) {
            final double hollywoodProgress = hollywoodReelController.value;
            final double hollywoodTilt = (math.sin(hollywoodProgress * 2 * math.pi) * 0.3);
            final double hollywoodGlow = 0.6 + 0.4 * math.sin(hollywoodProgress * 2 * math.pi);

            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..rotateY(hollywoodTilt)
                ..rotateZ(-0.1),
              child: CustomPaint(
                size: Size(hollywoodBase * 1.6, hollywoodBase * 0.6),
                painter: HollywoodFilmStripPainter(
                  reelOffset: hollywoodProgress,
                  glowFactor: hollywoodGlow,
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
  void paint(Canvas hollywoodCanvas, Size hollywoodSize) {
    final double hollywoodW = hollywoodSize.width;
    final double hollywoodH = hollywoodSize.height;

    final Rect hollywoodBaseRect =
    Rect.fromLTWH(0, hollywoodH * 0.15, hollywoodW, hollywoodH * 0.7);

    final Paint hollywoodReelPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        colors: <Color>[
          Color.lerp(const Color(0xFF1A1A1A), const Color(0xFF3A3A3A),
              glowFactor)!
              .withOpacity(0.98),
          const Color(0xFF000000),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(hollywoodBaseRect);

    final RRect hollywoodStrip =
    RRect.fromRectAndRadius(hollywoodBaseRect, Radius.circular(hollywoodH * 0.3));
    hollywoodCanvas.drawRRect(hollywoodStrip, hollywoodReelPaint);

    final Paint hollywoodEdgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = hollywoodH * 0.04
      ..shader = LinearGradient(
        colors: <Color>[
          const Color(0xFFFFD54F).withOpacity(0.8 * glowFactor),
          const Color(0xFFFFA000).withOpacity(0.9 * glowFactor),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(hollywoodBaseRect);

    hollywoodCanvas.drawRRect(hollywoodStrip, hollywoodEdgePaint);

    final Paint hollywoodHolePaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.black;

    final double hollywoodHoleSize = hollywoodH * 0.12;
    final double hollywoodTopY = hollywoodBaseRect.top + hollywoodH * 0.03;
    final double hollywoodBottomY =
        hollywoodBaseRect.bottom - hollywoodH * 0.03;

    final double hollywoodStep = hollywoodHoleSize * 1.5;
    final double hollywoodStartShift = -reelOffset * hollywoodStep * 10;

    for (double x = hollywoodStartShift;
    x < hollywoodW + hollywoodHoleSize;
    x += hollywoodStep) {
      final Rect hollywoodTopHole = Rect.fromLTWH(
        x,
        hollywoodTopY,
        hollywoodHoleSize,
        hollywoodHoleSize * 0.6,
      );
      final Rect hollywoodBottomHole = Rect.fromLTWH(
        x,
        hollywoodBottomY - hollywoodHoleSize * 0.6,
        hollywoodHoleSize,
        hollywoodHoleSize * 0.6,
      );

      hollywoodCanvas.save();
      hollywoodCanvas.clipRRect(hollywoodStrip);
      hollywoodCanvas.drawRRect(
          RRect.fromRectAndRadius(
              hollywoodTopHole, Radius.circular(hollywoodHoleSize * 0.1)),
          hollywoodHolePaint);
      hollywoodCanvas.drawRRect(
          RRect.fromRectAndRadius(
              hollywoodBottomHole, Radius.circular(hollywoodHoleSize * 0.1)),
          hollywoodHolePaint);
      hollywoodCanvas.restore();
    }

    final Paint hollywoodGlowPaint = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          const Color(0xFFFFECB3).withOpacity(0.8 * glowFactor),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(hollywoodW * 0.4, hollywoodBaseRect.center.dy),
          radius: hollywoodH * 0.9,
        ),
      )
      ..blendMode = BlendMode.plus;

    hollywoodCanvas.drawRRect(hollywoodStrip, hollywoodGlowPaint);

    final TextPainter hollywoodTitlePainter = TextPainter(
      text: TextSpan(
        text: 'Holly',
        style: TextStyle(
          fontSize: hollywoodH * 0.25,
          fontWeight: FontWeight.w800,
          color: const Color(0xFFFFF8E1),
          shadows: <Shadow>[
            Shadow(
              blurRadius: hollywoodH * 0.08,
              color: Colors.black.withOpacity(0.9),
              offset: Offset(0, hollywoodH * 0.02),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final TextPainter hollywoodLetterPainter = TextPainter(
      text: TextSpan(
        text: 'W',
        style: TextStyle(
          fontSize: hollywoodH * 0.3,
          fontWeight: FontWeight.w800,
          color: const Color(0xFFFFD54F),
          shadows: <Shadow>[
            Shadow(
              blurRadius: hollywoodH * 0.08,
              color: Colors.black.withOpacity(0.9),
              offset: Offset(0, hollywoodH * 0.02),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final double hollywoodTitleX =
        hollywoodBaseRect.left + hollywoodW * 0.18;
    final double hollywoodTitleY =
        hollywoodBaseRect.center.dy - hollywoodTitlePainter.height / 2;

    hollywoodTitlePainter.paint(
      hollywoodCanvas,
      Offset(hollywoodTitleX, hollywoodTitleY),
    );

    hollywoodLetterPainter.paint(
      hollywoodCanvas,
      Offset(
        hollywoodTitleX + hollywoodTitlePainter.width + hollywoodH * 0.04,
        hollywoodTitleY - hollywoodH * 0.02,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant HollywoodFilmStripPainter oldDelegate) => true;
}

/// ============================================================================
/// BLoC: Hollywood App State (push + loader + deeplink)
/// ============================================================================

abstract class HollywoodEvent extends Equatable {
  const HollywoodEvent();

  @override
  List<Object?> get props => <Object?>[];
}

class HollywoodBootEvent extends HollywoodEvent {
  const HollywoodBootEvent(this.hollywoodToken);

  final String? hollywoodToken;

  @override
  List<Object?> get props => <Object?>[hollywoodToken];
}

class HollywoodPushPermissionUpdatedEvent extends HollywoodEvent {
  const HollywoodPushPermissionUpdatedEvent(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => <Object?>[enabled];
}

class HollywoodDeeplinkArrivedEvent extends HollywoodEvent {
  const HollywoodDeeplinkArrivedEvent(this.uri);

  final String uri;

  @override
  List<Object?> get props => <Object?>[uri];
}

class HollywoodState extends Equatable {
  const HollywoodState({
    required this.hollywoodPushEnabled,
    this.hollywoodDeeplink,
    this.hollywoodToken,
  });

  final bool hollywoodPushEnabled;
  final String? hollywoodDeeplink;
  final String? hollywoodToken;

  HollywoodState copyWith({
    bool? hollywoodPushEnabled,
    String? hollywoodDeeplink,
    String? hollywoodToken,
  }) =>
      HollywoodState(
        hollywoodPushEnabled:
        hollywoodPushEnabled ?? this.hollywoodPushEnabled,
        hollywoodDeeplink: hollywoodDeeplink ?? this.hollywoodDeeplink,
        hollywoodToken: hollywoodToken ?? this.hollywoodToken,
      );

  @override
  List<Object?> get props => <Object?>[
    hollywoodPushEnabled,
    hollywoodDeeplink,
    hollywoodToken,
  ];
}

class HollywoodBloc extends Bloc<HollywoodEvent, HollywoodState> {
  HollywoodBloc() : super(const HollywoodState(hollywoodPushEnabled: true)) {
    on<HollywoodBootEvent>(_onHollywoodBoot);
    on<HollywoodPushPermissionUpdatedEvent>(_onPushPermissionUpdated);
    on<HollywoodDeeplinkArrivedEvent>(_onDeeplinkArrived);
  }

  Future<void> _onHollywoodBoot(
      HollywoodBootEvent event,
      Emitter<HollywoodState> emit,
      ) async {
    emit(state.copyWith(hollywoodToken: event.hollywoodToken));
  }

  Future<void> _onPushPermissionUpdated(
      HollywoodPushPermissionUpdatedEvent event,
      Emitter<HollywoodState> emit,
      ) async {
    emit(state.copyWith(hollywoodPushEnabled: event.enabled));
  }

  Future<void> _onDeeplinkArrived(
      HollywoodDeeplinkArrivedEvent event,
      Emitter<HollywoodState> emit,
      ) async {
    emit(state.copyWith(hollywoodDeeplink: event.uri));
  }
}

/// ============================================================================
/// FCM background handler
/// ============================================================================

@pragma('vm:entry-point')
Future<void> luckyFcmBackgroundHandler(RemoteMessage luckyMessage) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  HollywoodLogSpot().sceneInfo('bg-fcm: ${luckyMessage.messageId}');
  HollywoodLogSpot().sceneInfo('bg-data: ${luckyMessage.data}');

  final dynamic hollywoodLink = luckyMessage.data['uri'];
  if (hollywoodLink != null) {
    try {
      final SharedPreferences hollywoodPrefs =
      await SharedPreferences.getInstance();
      await hollywoodPrefs.setString(luckyCachedDeepKey, hollywoodLink.toString());
    } catch (hollywoodError) {
      HollywoodLogSpot()
          .sceneError('bg-fcm save deep failed: $hollywoodError');
    }
  }
}

/// ============================================================================
/// FCM Bridge
/// ============================================================================

class HollywoodFcmBridge {
  final HollywoodLogSpot hollywoodLogger = HollywoodLogSpot();
  String? hollywoodToken;
  final List<void Function(String)> hollywoodTokenWaiters =
  <void Function(String)>[];

  String? get token => hollywoodToken;

  HollywoodFcmBridge() {
    const MethodChannel('com.example.fcm/token')
        .setMethodCallHandler((MethodCall hollywoodCall) async {
      if (hollywoodCall.method == 'setToken') {
        final String hollywoodTokenString = hollywoodCall.arguments as String;
        if (hollywoodTokenString.isNotEmpty) {
          _setToken(hollywoodTokenString);
        }
      }
    });

    _restoreToken();
  }

  Future<void> _restoreToken() async {
    try {
      final SharedPreferences hollywoodPrefs =
      await SharedPreferences.getInstance();
      final String? hollywoodCachedToken =
      hollywoodPrefs.getString(luckyCachedFcmKey);
      if (hollywoodCachedToken != null && hollywoodCachedToken.isNotEmpty) {
        _setToken(hollywoodCachedToken, notify: false);
      }
    } catch (_) {}
  }

  Future<void> _persistToken(String hollywoodNewToken) async {
    try {
      final SharedPreferences hollywoodPrefs =
      await SharedPreferences.getInstance();
      await hollywoodPrefs.setString(luckyCachedFcmKey, hollywoodNewToken);
    } catch (_) {}
  }

  void _setToken(
      String hollywoodNewToken, {
        bool notify = true,
      }) {
    hollywoodToken = hollywoodNewToken;
    _persistToken(hollywoodNewToken);
    if (notify) {
      for (final void Function(String) hollywoodCallback
      in List<void Function(String)>.from(hollywoodTokenWaiters)) {
        try {
          hollywoodCallback(hollywoodNewToken);
        } catch (hollywoodError) {
          hollywoodLogger.sceneWarn('fcm waiter error: $hollywoodError');
        }
      }
      hollywoodTokenWaiters.clear();
    }
  }

  Future<void> waitForToken(
      Function(String hollywoodTokenValue) onHollywoodToken,
      ) async {
    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if ((hollywoodToken ?? '').isNotEmpty) {
        onHollywoodToken(hollywoodToken!);
        return;
      }

      hollywoodTokenWaiters.add(onHollywoodToken);
    } catch (hollywoodError) {
      hollywoodLogger.sceneError('waitToken error: $hollywoodError');
    }
  }
}

/// ============================================================================
/// Splash / Hall
/// ============================================================================

class HollywoodLobby extends StatefulWidget {
  const HollywoodLobby({Key? key}) : super(key: key);

  @override
  State<HollywoodLobby> createState() => _HollywoodLobbyState();
}

class _HollywoodLobbyState extends State<HollywoodLobby> {
  final HollywoodFcmBridge hollywoodFcmBridge = HollywoodFcmBridge();
  bool hollywoodSceneSwitched = false;
  Timer? hollywoodFallbackTimer;

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.black,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ));

    hollywoodFcmBridge.waitForToken((String hollywoodTokenValue) {
      _rollToHarbor(hollywoodTokenValue);
    });

    hollywoodFallbackTimer = Timer(
      const Duration(seconds: 8),
          () => _rollToHarbor(''),
    );
  }

  void _rollToHarbor(String hollywoodSignal) {
    if (hollywoodSceneSwitched) return;
    hollywoodSceneSwitched = true;
    hollywoodFallbackTimer?.cancel();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute<Widget>(
        builder: (BuildContext hollywoodContext) =>
            HollywoodHarbor(hollywoodSignal: hollywoodSignal),
      ),
    );
  }

  @override
  void dispose() {
    hollywoodFallbackTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext hollywoodContext) {
    return const Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: HollywoodStripLoader(),
      ),
    );
  }
}

/// ============================================================================
/// ViewModel + Courier
/// ============================================================================

class HollywoodBosun {
  final HollywoodDeviceDossier hollywoodDeviceProfile;
  final HollywoodAnalyticsLens hollywoodAnalyticsLens;

  HollywoodBosun({
    required this.hollywoodDeviceProfile,
    required this.hollywoodAnalyticsLens,
  });

  Map<String, dynamic> hollywoodDeviceMap(String? hollywoodFcmToken) =>
      hollywoodDeviceProfile.toMap(luckyFcmToken: hollywoodFcmToken);

  Map<String, dynamic> hollywoodAppsFlyerPayload(
      String? hollywoodToken, {
        String? hollywoodDeepLink,
      }) =>
      {
        'content': {
          'af_data': hollywoodAnalyticsLens.hollywoodAppsFlyerData,
          'af_id': hollywoodAnalyticsLens.hollywoodAppsFlyerUid,
          'fb_app_name': 'hollywoodwin',
          'app_name': 'hollywoodwin',
          'deep': hollywoodDeepLink,
          'bundle_identifier': 'com.holl.wihollwil.hollyw',
          'app_version': '1.0.0',
          'apple_id': '6758154054',
          'fcm_token': hollywoodToken ?? 'no_token',
          'device_id': hollywoodDeviceProfile.hollywoodDeviceId ?? 'no_device',
          'instance_id':
          hollywoodDeviceProfile.hollywoodSessionId ?? 'no_instance',
          'platform':
          hollywoodDeviceProfile.hollywoodPlatformName ?? 'no_type',
          'os_version': hollywoodDeviceProfile.hollywoodOsVersion ?? 'no_os',
          'app_version':
          hollywoodDeviceProfile.hollywoodAppVersion ?? 'no_app',
          'language':
          hollywoodDeviceProfile.hollywoodLanguageCode ?? 'en',
          'timezone':
          hollywoodDeviceProfile.hollywoodTimezoneName ?? 'UTC',
          'push_enabled': hollywoodDeviceProfile.hollywoodPushEnabled,
          'useruid': hollywoodAnalyticsLens.hollywoodAppsFlyerUid,
        },
      };
}

class HollywoodCourier {
  final HollywoodBosun hollywoodBosun;
  final InAppWebViewController Function() getHollywoodWebViewController;

  HollywoodCourier({
    required this.hollywoodBosun,
    required this.getHollywoodWebViewController,
  });

  Future<void> putDeviceToLocalStorage(String? hollywoodToken) async {
    final Map<String, dynamic> hollywoodMap =
    hollywoodBosun.hollywoodDeviceMap(hollywoodToken);
    await getHollywoodWebViewController().evaluateJavascript(
      source:
      "localStorage.setItem('app_data', JSON.stringify(${jsonEncode(hollywoodMap)}));",
    );
  }

  Future<void> sendRawToPage(
      String? hollywoodToken, {
        String? hollywoodDeepLink,
      }) async {
    final Map<String, dynamic> hollywoodPayload =
    hollywoodBosun.hollywoodAppsFlyerPayload(
      hollywoodToken,
      hollywoodDeepLink: hollywoodDeepLink,
    );
    final String hollywoodJsonString = jsonEncode(hollywoodPayload);

    print('load stry$hollywoodJsonString');
    HollywoodLogSpot().sceneInfo('SendRawData: $hollywoodJsonString');

    await getHollywoodWebViewController().evaluateJavascript(
      source: 'sendRawData(${jsonEncode(hollywoodJsonString)});',
    );
  }
}

/// ============================================================================
/// Transitions / Stat
/// ============================================================================

Future<String> hollywoodResolveFinalUrl(
    String hollywoodStartUrl, {
      int hollywoodMaxHops = 10,
    }) async {
  final HttpClient hollywoodClient = HttpClient();

  try {
    Uri hollywoodCurrentUri = Uri.parse(hollywoodStartUrl);

    for (int hollywoodI = 0; hollywoodI < hollywoodMaxHops; hollywoodI++) {
      final HttpClientRequest hollywoodRequest =
      await hollywoodClient.getUrl(hollywoodCurrentUri);
      hollywoodRequest.followRedirects = false;
      final HttpClientResponse hollywoodResponse =
      await hollywoodRequest.close();

      if (hollywoodResponse.isRedirect) {
        final String? hollywoodLocationHeader =
        hollywoodResponse.headers.value(HttpHeaders.locationHeader);
        if (hollywoodLocationHeader == null || hollywoodLocationHeader.isEmpty) {
          break;
        }

        final Uri hollywoodNextUri = Uri.parse(hollywoodLocationHeader);
        hollywoodCurrentUri = hollywoodNextUri.hasScheme
            ? hollywoodNextUri
            : hollywoodCurrentUri.resolveUri(hollywoodNextUri);
        continue;
      }

      return hollywoodCurrentUri.toString();
    }

    return hollywoodCurrentUri.toString();
  } catch (hollywoodError) {
    debugPrint('hollywoodResolveFinalUrl error: $hollywoodError');
    return hollywoodStartUrl;
  } finally {
    hollywoodClient.close(force: true);
  }
}

Future<void> luckyPostStat({
  required String luckyEvent,
  required int luckyTimeStart,
  required String luckyUrl,
  required int luckyTimeFinish,
  required String luckyAppSid,
  int? luckyFirstPageLoadTs,
}) async {
  try {
    final String hollywoodResolvedUrl = await hollywoodResolveFinalUrl(luckyUrl);

    final Map<String, dynamic> hollywoodPayload = <String, dynamic>{
      'event': luckyEvent,
      'timestart': luckyTimeStart,
      'timefinsh': luckyTimeFinish,
      'url': hollywoodResolvedUrl,
      'appleID': '6758154054',
      'open_count': '$luckyAppSid/$luckyTimeStart',
    };

    debugPrint('luckyStat $hollywoodPayload');

    final http.Response hollywoodResponse = await http.post(
      Uri.parse('$luckyStatEndpoint/$luckyAppSid'),
      headers: <String, String>{
        'Content-Type': 'application/json',
      },
      body: jsonEncode(hollywoodPayload),
    );

    debugPrint(
        'luckyStat resp=${hollywoodResponse.statusCode} body=${hollywoodResponse.body}');
  } catch (hollywoodError) {
    debugPrint('luckyPostStat error: $hollywoodError');
  }
}

/// ============================================================================
/// Main WebView — Harbor
/// ============================================================================

class HollywoodHarbor extends StatefulWidget {
  final String? hollywoodSignal;

  const HollywoodHarbor({super.key, required this.hollywoodSignal});

  @override
  State<HollywoodHarbor> createState() => _HollywoodHarborState();
}

class _HollywoodHarborState extends State<HollywoodHarbor>
    with WidgetsBindingObserver {
  late InAppWebViewController hollywoodWebViewController;
  final String hollywoodHomeUrl = 'https://src.hollywoodwin.store/';

  int hollywoodWebViewKeyCounter = 0;
  DateTime? hollywoodSleepAt;
  bool hollywoodVeilVisible = false;
  double hollywoodWarmProgress = 0.0;
  late Timer hollywoodWarmTimer;
  final int hollywoodWarmSeconds = 6;
  bool hollywoodCoverVisible = true;

  bool hollywoodLoadedOnceSent = false;
  int? hollywoodFirstPageTimestamp;

  HollywoodCourier? hollywoodCourier;
  HollywoodBosun? hollywoodBosun;

  String hollywoodCurrentUrl = '';
  int hollywoodStartLoadTimestamp = 0;

  final HollywoodDeviceDossier hollywoodDeviceProfile =
  HollywoodDeviceDossier();
  final HollywoodAnalyticsLens hollywoodAnalyticsLens =
  HollywoodAnalyticsLens();
  bool hollywoodUseSafeArea = false;

  final Set<String> hollywoodSpecialSchemes = <String>{
    'tg',
    'telegram',
    'whatsapp',
    'viber',
    'skype',
    'fb-messenger',
    'sgnl',
    'tel',
    'mailto',
    'bnl',
  };

  final Set<String> hollywoodExternalHosts = <String>{
    't.me',
    'telegram.me',
    'telegram.dog',
    'wa.me',
    'api.whatsapp.com',
    'chat.whatsapp.com',
    'm.me',
    'signal.me',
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

  String? hollywoodDeepLinkFromPush;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    hollywoodFirstPageTimestamp = DateTime.now().millisecondsSinceEpoch;

    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          hollywoodCoverVisible = false;
        });
      }
    });

    Future<void>.delayed(const Duration(seconds: 7), () {
      if (!mounted) return;
      setState(() {
        hollywoodVeilVisible = true;
      });
    });

    _bootHarbor();
  }

  Future<void> _loadLoadedFlag() async {
    final SharedPreferences hollywoodPrefs =
    await SharedPreferences.getInstance();
    hollywoodLoadedOnceSent = hollywoodPrefs.getBool(luckyLoadedOnceKey) ?? false;
  }

  Future<void> _saveLoadedFlag() async {
    final SharedPreferences hollywoodPrefs =
    await SharedPreferences.getInstance();
    await hollywoodPrefs.setBool(luckyLoadedOnceKey, true);
    hollywoodLoadedOnceSent = true;
  }

  Future<void> _loadCachedDeep() async {
    try {
      final SharedPreferences hollywoodPrefs =
      await SharedPreferences.getInstance();
      final String? hollywoodCached = hollywoodPrefs.getString(luckyCachedDeepKey);
      if ((hollywoodCached ?? '').isNotEmpty) {
        hollywoodDeepLinkFromPush = hollywoodCached;
      }
    } catch (_) {}
  }

  Future<void> _saveCachedDeep(String hollywoodUri) async {
    try {
      final SharedPreferences hollywoodPrefs =
      await SharedPreferences.getInstance();
      await hollywoodPrefs.setString(luckyCachedDeepKey, hollywoodUri);
    } catch (_) {}
  }

  Future<void> sendLoadedOnce({
    required String luckyUrl,
    required int luckyTimestart,
  }) async {
    if (hollywoodLoadedOnceSent) {
      debugPrint('Loaded already sent, skip');
      return;
    }

    final int hollywoodNow = DateTime.now().millisecondsSinceEpoch;

    await luckyPostStat(
      luckyEvent: 'Loaded',
      luckyTimeStart: luckyTimestart,
      luckyTimeFinish: hollywoodNow,
      luckyUrl: luckyUrl,
      luckyAppSid: hollywoodAnalyticsLens.hollywoodAppsFlyerUid,
      luckyFirstPageLoadTs: hollywoodFirstPageTimestamp,
    );

    await _saveLoadedFlag();
  }

  void _bootHarbor() {
    _startWarmProgress();
    _wireFcmHandlers();
    hollywoodAnalyticsLens
        .startTracking(onHollywoodUpdate: () => setState(() {}));
    _bindNotificationTap();
    _prepareDeviceProfile();

    Future<void>.delayed(const Duration(seconds: 6), () async {
      await _pushDeviceInfo();
      await _pushAppsFlyerData();
    });
  }

  void _wireFcmHandlers() {
    FirebaseMessaging.onMessage.listen((RemoteMessage hollywoodMessage) async {
      final dynamic hollywoodLink = hollywoodMessage.data['uri'];
      if (hollywoodLink != null) {
        final String hollywoodUri = hollywoodLink.toString();
        hollywoodDeepLinkFromPush = hollywoodUri;
        await _saveCachedDeep(hollywoodUri);
        _navigateToUri(hollywoodUri);
      } else {
        _resetHomeAfterDelay();
      }
    });

    FirebaseMessaging.onMessageOpenedApp
        .listen((RemoteMessage hollywoodMessage) async {
      final dynamic hollywoodLink = hollywoodMessage.data['uri'];
      if (hollywoodLink != null) {
        final String hollywoodUri = hollywoodLink.toString();
        hollywoodDeepLinkFromPush = hollywoodUri;
        await _saveCachedDeep(hollywoodUri);
        _navigateToUri(hollywoodUri);
      } else {
        _resetHomeAfterDelay();
      }
    });
  }

  void _bindNotificationTap() {
    MethodChannel('com.example.fcm/notification')
        .setMethodCallHandler((MethodCall hollywoodCall) async {
      if (hollywoodCall.method == 'onNotificationTap') {
        final Map<String, dynamic> hollywoodPayload =
        Map<String, dynamic>.from(hollywoodCall.arguments);
        if (hollywoodPayload['uri'] != null &&
            !hollywoodPayload['uri'].toString().contains('Нет URI')) {
          final String hollywoodUri = hollywoodPayload['uri'].toString();
          hollywoodDeepLinkFromPush = hollywoodUri;
          await _saveCachedDeep(hollywoodUri);

          Navigator.pushReplacement<void, void>(
            context,
            MaterialPageRoute<void>(
              builder: (BuildContext hollywoodJetContext) =>
                  HollywoodTableScreen (hollywoodPayload['uri'].toString()),
            ),
          );
        }
      }
    });
  }

  Future<void> _prepareDeviceProfile() async {
    try {
      await hollywoodDeviceProfile.initialize();

      await _requestPushPermissionsAndUpdateProfile();

      await _loadLoadedFlag();
      await _loadCachedDeep();

      hollywoodBosun = HollywoodBosun(
        hollywoodDeviceProfile: hollywoodDeviceProfile,
        hollywoodAnalyticsLens: hollywoodAnalyticsLens,
      );

      hollywoodCourier = HollywoodCourier(
        hollywoodBosun: hollywoodBosun!,
        getHollywoodWebViewController: () => hollywoodWebViewController,
      );
    } catch (hollywoodError) {
      HollywoodLogSpot()
          .sceneError('prepareDeviceProfile fail: $hollywoodError');
    }
  }

  Future<void> _requestPushPermissionsAndUpdateProfile() async {
    final FirebaseMessaging hollywoodMessaging = FirebaseMessaging.instance;

    NotificationSettings hollywoodSettings =
    await hollywoodMessaging.getNotificationSettings();

    if (hollywoodSettings.authorizationStatus ==
        AuthorizationStatus.notDetermined) {
      hollywoodSettings = await hollywoodMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    final bool hollywoodEnabled = hollywoodSettings.authorizationStatus ==
        AuthorizationStatus.authorized ||
        hollywoodSettings.authorizationStatus ==
            AuthorizationStatus.provisional;

    hollywoodDeviceProfile.hollywoodPushEnabled = hollywoodEnabled;

    try {
      final SharedPreferences hollywoodPrefs =
      await SharedPreferences.getInstance();
      await hollywoodPrefs.setBool(luckyPushEnabledKey, hollywoodEnabled);
    } catch (_) {}

    HollywoodLogSpot().sceneInfo(
        'Push permission status: enabled=$hollywoodEnabled, status=${hollywoodSettings.authorizationStatus}');
  }

  void _navigateToUri(String hollywoodLink) async {
    try {
      await hollywoodWebViewController.loadUrl(
        urlRequest: URLRequest(url: WebUri(hollywoodLink)),
      );
    } catch (hollywoodError) {
      HollywoodLogSpot().sceneError('navigate error: $hollywoodError');
    }
  }

  void _resetHomeAfterDelay() {
    Future<void>.delayed(const Duration(seconds: 3), () {
      try {
        hollywoodWebViewController.loadUrl(
          urlRequest: URLRequest(url: WebUri(hollywoodHomeUrl)),
        );
      } catch (_) {}
    });
  }

  Future<void> _pushDeviceInfo() async {
    HollywoodLogSpot().sceneInfo('TOKEN ship ${widget.hollywoodSignal}');
    try {
      await hollywoodCourier?.putDeviceToLocalStorage(
        widget.hollywoodSignal,
      );
    } catch (hollywoodError) {
      HollywoodLogSpot().sceneError('pushDeviceInfo error: $hollywoodError');
    }
  }

  Future<void> _pushAppsFlyerData() async {
    try {
      await hollywoodCourier?.sendRawToPage(
        widget.hollywoodSignal,
        hollywoodDeepLink: hollywoodDeepLinkFromPush,
      );
    } catch (hollywoodError) {
      HollywoodLogSpot().sceneError('pushAppsFlyerData error: $hollywoodError');
    }
  }

  void _startWarmProgress() {
    int hollywoodTick = 0;
    hollywoodWarmProgress = 0.0;

    hollywoodWarmTimer =
        Timer.periodic(const Duration(milliseconds: 100), (Timer hollywoodT) {
          if (!mounted) return;

          setState(() {
            hollywoodTick++;
            hollywoodWarmProgress = hollywoodTick / (hollywoodWarmSeconds * 10);

            if (hollywoodWarmProgress >= 1.0) {
              hollywoodWarmProgress = 1.0;
              hollywoodWarmTimer.cancel();
            }
          });
        });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState hollywoodState) {
    if (hollywoodState == AppLifecycleState.paused) {
      hollywoodSleepAt = DateTime.now();
    }

    if (hollywoodState == AppLifecycleState.resumed) {
      if (Platform.isIOS && hollywoodSleepAt != null) {
        final DateTime hollywoodNow = DateTime.now();
        final Duration hollywoodDrift =
        hollywoodNow.difference(hollywoodSleepAt!);

        if (hollywoodDrift > const Duration(minutes: 25)) {
          _reboardHarbor();
        }
      }
      hollywoodSleepAt = null;
    }
  }

  void _reboardHarbor() {
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((Duration hollywoodDuration) {
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute<Widget>(
          builder: (BuildContext hollywoodContext) =>
              HollywoodHarbor(hollywoodSignal: widget.hollywoodSignal),
        ),
            (Route<dynamic> hollywoodRoute) => false,
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    hollywoodWarmTimer.cancel();
    super.dispose();
  }

  bool _isBareEmail(Uri hollywoodUri) {
    final String hollywoodScheme = hollywoodUri.scheme;
    if (hollywoodScheme.isNotEmpty) return false;
    final String hollywoodRaw = hollywoodUri.toString();
    return hollywoodRaw.contains('@') && !hollywoodRaw.contains(' ');
  }

  Uri _toMailto(Uri hollywoodUri) {
    final String hollywoodFull = hollywoodUri.toString();
    final List<String> hollywoodParts = hollywoodFull.split('?');
    final String hollywoodEmail = hollywoodParts.first;
    final Map<String, String> hollywoodQueryParams =
    hollywoodParts.length > 1
        ? Uri.splitQueryString(hollywoodParts[1])
        : <String, String>{};

    return Uri(
      scheme: 'mailto',
      path: hollywoodEmail,
      queryParameters:
      hollywoodQueryParams.isEmpty ? null : hollywoodQueryParams,
    );
  }

  bool _isPlatformLink(Uri hollywoodUri) {
    final String hollywoodScheme = hollywoodUri.scheme.toLowerCase();
    if (hollywoodSpecialSchemes.contains(hollywoodScheme)) {
      return true;
    }

    if (hollywoodScheme == 'http' || hollywoodScheme == 'https') {
      final String hollywoodHost = hollywoodUri.host.toLowerCase();

      if (hollywoodExternalHosts.contains(hollywoodHost)) {
        return true;
      }

      if (hollywoodHost.endsWith('t.me')) return true;
      if (hollywoodHost.endsWith('wa.me')) return true;
      if (hollywoodHost.endsWith('m.me')) return true;
      if (hollywoodHost.endsWith('signal.me')) return true;
      if (hollywoodHost.endsWith('facebook.com')) return true;
      if (hollywoodHost.endsWith('instagram.com')) return true;
      if (hollywoodHost.endsWith('twitter.com')) return true;
      if (hollywoodHost.endsWith('x.com')) return true;
    }

    return false;
  }

  String _digitsOnly(String hollywoodSource) =>
      hollywoodSource.replaceAll(RegExp(r'[^0-9+]'), '');

  Uri _httpizePlatformUri(Uri hollywoodUri) {
    final String hollywoodScheme = hollywoodUri.scheme.toLowerCase();

    if (hollywoodScheme == 'tg' || hollywoodScheme == 'telegram') {
      final Map<String, String> hollywoodQp = hollywoodUri.queryParameters;
      final String? hollywoodDomain = hollywoodQp['domain'];

      if (hollywoodDomain != null && hollywoodDomain.isNotEmpty) {
        return Uri.https(
          't.me',
          '/$hollywoodDomain',
          <String, String>{
            if (hollywoodQp['start'] != null) 'start': hollywoodQp['start']!,
          },
        );
      }

      final String hollywoodPath =
      hollywoodUri.path.isNotEmpty ? hollywoodUri.path : '';

      return Uri.https(
        't.me',
        '/$hollywoodPath',
        hollywoodUri.queryParameters.isEmpty
            ? null
            : hollywoodUri.queryParameters,
      );
    }

    if ((hollywoodScheme == 'http' || hollywoodScheme == 'https') &&
        hollywoodUri.host.toLowerCase().endsWith('t.me')) {
      return hollywoodUri;
    }

    if (hollywoodScheme == 'viber') {
      return hollywoodUri;
    }

    if (hollywoodScheme == 'whatsapp') {
      final Map<String, String> hollywoodQp = hollywoodUri.queryParameters;
      final String? hollywoodPhone = hollywoodQp['phone'];
      final String? hollywoodText = hollywoodQp['text'];

      if (hollywoodPhone != null && hollywoodPhone.isNotEmpty) {
        return Uri.https(
          'wa.me',
          '/${_digitsOnly(hollywoodPhone)}',
          <String, String>{
            if (hollywoodText != null && hollywoodText.isNotEmpty)
              'text': hollywoodText,
          },
        );
      }

      return Uri.https(
        'wa.me',
        '/',
        <String, String>{
          if (hollywoodText != null && hollywoodText.isNotEmpty)
            'text': hollywoodText,
        },
      );
    }

    if ((hollywoodScheme == 'http' || hollywoodScheme == 'https') &&
        (hollywoodUri.host.toLowerCase().endsWith('wa.me') ||
            hollywoodUri.host.toLowerCase().endsWith('whatsapp.com'))) {
      return hollywoodUri;
    }

    if (hollywoodScheme == 'skype') {
      return hollywoodUri;
    }

    if (hollywoodScheme == 'fb-messenger') {
      final String hollywoodPath = hollywoodUri.pathSegments.isNotEmpty
          ? hollywoodUri.pathSegments.join('/')
          : '';
      final Map<String, String> hollywoodQp = hollywoodUri.queryParameters;

      final String hollywoodId =
          hollywoodQp['id'] ?? hollywoodQp['user'] ?? hollywoodPath;

      if (hollywoodId.isNotEmpty) {
        return Uri.https(
          'm.me',
          '/$hollywoodId',
          hollywoodUri.queryParameters.isEmpty
              ? null
              : hollywoodUri.queryParameters,
        );
      }

      return Uri.https(
        'm.me',
        '/',
        hollywoodUri.queryParameters.isEmpty
            ? null
            : hollywoodUri.queryParameters,
      );
    }

    if (hollywoodScheme == 'sgnl') {
      final Map<String, String> hollywoodQp = hollywoodUri.queryParameters;
      final String? hollywoodPhone = hollywoodQp['phone'];
      final String? hollywoodUsername = hollywoodQp['username'];

      if (hollywoodPhone != null && hollywoodPhone.isNotEmpty) {
        return Uri.https(
          'signal.me',
          '/#p/${_digitsOnly(hollywoodPhone)}',
        );
      }

      if (hollywoodUsername != null && hollywoodUsername.isNotEmpty) {
        return Uri.https(
          'signal.me',
          '/#u/$hollywoodUsername',
        );
      }

      final String hollywoodPath = hollywoodUri.pathSegments.join('/');
      if (hollywoodPath.isNotEmpty) {
        return Uri.https(
          'signal.me',
          '/$hollywoodPath',
          hollywoodUri.queryParameters.isEmpty
              ? null
              : hollywoodUri.queryParameters,
        );
      }

      return hollywoodUri;
    }

    if (hollywoodScheme == 'tel') {
      return Uri.parse('tel:${_digitsOnly(hollywoodUri.path)}');
    }

    if (hollywoodScheme == 'mailto') {
      return hollywoodUri;
    }

    if (hollywoodScheme == 'bnl') {
      final String hollywoodNewPath =
      hollywoodUri.path.isNotEmpty ? hollywoodUri.path : '';
      return Uri.https(
        'bnl.com',
        '/$hollywoodNewPath',
        hollywoodUri.queryParameters.isEmpty
            ? null
            : hollywoodUri.queryParameters,
      );
    }

    return hollywoodUri;
  }

  Future<bool> _openMailWeb(Uri hollywoodMailto) async {
    final Uri hollywoodGmailUri = _gmailizeMailto(hollywoodMailto);
    return await _openWeb(hollywoodGmailUri);
  }

  Uri _gmailizeMailto(Uri hollywoodMailUri) {
    final Map<String, String> hollywoodQueryParams =
        hollywoodMailUri.queryParameters;

    final Map<String, String> hollywoodParams = <String, String>{
      'view': 'cm',
      'fs': '1',
      if (hollywoodMailUri.path.isNotEmpty) 'to': hollywoodMailUri.path,
      if ((hollywoodQueryParams['subject'] ?? '').isNotEmpty)
        'su': hollywoodQueryParams['subject']!,
      if ((hollywoodQueryParams['body'] ?? '').isNotEmpty)
        'body': hollywoodQueryParams['body']!,
      if ((hollywoodQueryParams['cc'] ?? '').isNotEmpty)
        'cc': hollywoodQueryParams['cc']!,
      if ((hollywoodQueryParams['bcc'] ?? '').isNotEmpty)
        'bcc': hollywoodQueryParams['bcc']!,
    };

    return Uri.https('mail.google.com', '/mail/', hollywoodParams);
  }

  Future<bool> _openWeb(Uri hollywoodUri) async {
    try {
      if (await launchUrl(
        hollywoodUri,
        mode: LaunchMode.inAppBrowserView,
      )) {
        return true;
      }

      return await launchUrl(
        hollywoodUri,
        mode: LaunchMode.externalApplication,
      );
    } catch (hollywoodError) {
      debugPrint('openInAppBrowser error: $hollywoodError; url=$hollywoodUri');
      try {
        return await launchUrl(
          hollywoodUri,
          mode: LaunchMode.externalApplication,
        );
      } catch (_) {
        return false;
      }
    }
  }

  Future<bool> _openExternal(Uri hollywoodUri) async {
    try {
      return await launchUrl(
        hollywoodUri,
        mode: LaunchMode.externalApplication,
      );
    } catch (hollywoodError) {
      debugPrint('openExternal error: $hollywoodError; url=$hollywoodUri');
      return false;
    }
  }

  @override
  Widget build(BuildContext hollywoodContext) {
    _bindNotificationTap();

    Widget hollywoodContent = Stack(
      children: <Widget>[
        if (hollywoodCoverVisible)
          const HollywoodStripLoader()
        else
          Container(
            color: Colors.black,
            child: Stack(
              children: <Widget>[
                InAppWebView(
                  key: ValueKey<int>(hollywoodWebViewKeyCounter),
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
                    transparentBackground: true,
                  ),
                  initialUrlRequest: URLRequest(
                    url: WebUri(hollywoodHomeUrl),
                  ),
                  onWebViewCreated:
                      (InAppWebViewController hollywoodController) {
                    hollywoodWebViewController = hollywoodController;

                    hollywoodBosun ??= HollywoodBosun(
                      hollywoodDeviceProfile: hollywoodDeviceProfile,
                      hollywoodAnalyticsLens: hollywoodAnalyticsLens,
                    );

                    hollywoodCourier ??= HollywoodCourier(
                      hollywoodBosun: hollywoodBosun!,
                      getHollywoodWebViewController: () =>
                      hollywoodWebViewController,
                    );

                    hollywoodWebViewController.addJavaScriptHandler(
                      handlerName: 'onServerResponse',
                      callback: (List<dynamic> hollywoodArgs) {
                        try {
                          if (hollywoodArgs.isNotEmpty &&
                              hollywoodArgs[0] is Map) {
                            final dynamic hollywoodRaw =
                            hollywoodArgs[0]['savedata'];
                            final String hollywoodSavedata =
                                hollywoodRaw?.toString() ?? '';

                            print("Server responseDD: $hollywoodSavedata");

                            if (hollywoodSavedata == "false") {
                              Navigator.pushReplacement<void, void>(
                                context,
                                MaterialPageRoute<void>(
                                  builder:
                                      (BuildContext hollywoodJetContext) =>
                                          HolywLite(),
                                ),
                              );
                            } else if (hollywoodSavedata == "true") {
                              // do nothing
                            }
                          }
                        } catch (_) {}

                        if (hollywoodArgs.isEmpty) {
                          return null;
                        }

                        try {
                          return hollywoodArgs.reduce(
                                (dynamic hollywoodCurrent,
                                dynamic hollywoodNext) =>
                            hollywoodCurrent + hollywoodNext,
                          );
                        } catch (_) {
                          return hollywoodArgs.first;
                        }
                      },
                    );
                  },
                  onLoadStart: (
                      InAppWebViewController hollywoodController,
                      Uri? hollywoodUri,
                      ) async {
                    setState(() {
                      hollywoodStartLoadTimestamp =
                          DateTime.now().millisecondsSinceEpoch;
                    });

                    final Uri? hollywoodViewUri = hollywoodUri;
                    if (hollywoodViewUri != null) {
                      if (_isBareEmail(hollywoodViewUri)) {
                        try {
                          await hollywoodController.stopLoading();
                        } catch (_) {}
                        final Uri hollywoodMailto =
                        _toMailto(hollywoodViewUri);
                        await _openMailWeb(hollywoodMailto);
                        return;
                      }

                      final String hollywoodScheme =
                      hollywoodViewUri.scheme.toLowerCase();
                      if (hollywoodScheme != 'http' &&
                          hollywoodScheme != 'https') {
                        try {
                          await hollywoodController.stopLoading();
                        } catch (_) {}
                      }
                    }
                  },
                  onLoadError: (
                      InAppWebViewController hollywoodController,
                      Uri? hollywoodUri,
                      int hollywoodCode,
                      String hollywoodMessage,
                      ) async {
                    final int hollywoodNow =
                        DateTime.now().millisecondsSinceEpoch;
                    final String hollywoodEvent =
                        'InAppWebViewError(code=$hollywoodCode, message=$hollywoodMessage)';

                    await luckyPostStat(
                      luckyEvent: hollywoodEvent,
                      luckyTimeStart: hollywoodNow,
                      luckyTimeFinish: hollywoodNow,
                      luckyUrl: hollywoodUri?.toString() ?? '',
                      luckyAppSid: hollywoodAnalyticsLens.hollywoodAppsFlyerUid,
                      luckyFirstPageLoadTs: hollywoodFirstPageTimestamp,
                    );
                  },
                  onReceivedError: (
                      InAppWebViewController hollywoodController,
                      WebResourceRequest hollywoodRequest,
                      WebResourceError hollywoodError,
                      ) async {
                    final int hollywoodNow =
                        DateTime.now().millisecondsSinceEpoch;
                    final String hollywoodDescription =
                    (hollywoodError.description ?? '').toString();
                    final String hollywoodEvent =
                        'WebResourceError(code=$hollywoodError, message=$hollywoodDescription)';

                    await luckyPostStat(
                      luckyEvent: hollywoodEvent,
                      luckyTimeStart: hollywoodNow,
                      luckyTimeFinish: hollywoodNow,
                      luckyUrl: hollywoodRequest.url?.toString() ?? '',
                      luckyAppSid: hollywoodAnalyticsLens.hollywoodAppsFlyerUid,
                      luckyFirstPageLoadTs: hollywoodFirstPageTimestamp,
                    );
                  },
                  onLoadStop: (
                      InAppWebViewController hollywoodController,
                      Uri? hollywoodUri,
                      ) async {
                    await _pushDeviceInfo();
                    await _pushAppsFlyerData();

                    setState(() {
                      hollywoodCurrentUrl = hollywoodUri.toString();
                    });

                    Future<void>.delayed(
                      const Duration(seconds: 20),
                          () {
                        sendLoadedOnce(
                          luckyUrl: hollywoodCurrentUrl.toString(),
                          luckyTimestart: hollywoodStartLoadTimestamp,
                        );
                      },
                    );
                  },
                  shouldOverrideUrlLoading: (
                      InAppWebViewController hollywoodController,
                      NavigationAction hollywoodAction,
                      ) async {
                    final Uri? hollywoodUri = hollywoodAction.request.url;
                    if (hollywoodUri == null) {
                      return NavigationActionPolicy.ALLOW;
                    }

                    if (_isBareEmail(hollywoodUri)) {
                      final Uri hollywoodMailto = _toMailto(hollywoodUri);
                      await _openMailWeb(hollywoodMailto);
                      return NavigationActionPolicy.CANCEL;
                    }

                    final String hollywoodScheme =
                    hollywoodUri.scheme.toLowerCase();

                    if (hollywoodScheme == 'mailto') {
                      await _openMailWeb(hollywoodUri);
                      return NavigationActionPolicy.CANCEL;
                    }

                    if (hollywoodScheme == 'tel') {
                      await launchUrl(
                        hollywoodUri,
                        mode: LaunchMode.externalApplication,
                      );
                      return NavigationActionPolicy.CANCEL;
                    }

                    final String hollywoodHost =
                    hollywoodUri.host.toLowerCase();
                    final bool hollywoodIsSocial =
                        hollywoodHost.endsWith('facebook.com') ||
                            hollywoodHost.endsWith('instagram.com') ||
                            hollywoodHost.endsWith('twitter.com') ||
                            hollywoodHost.endsWith('x.com');

                    if (hollywoodIsSocial) {
                      await _openExternal(hollywoodUri);
                      return NavigationActionPolicy.CANCEL;
                    }

                    if (_isPlatformLink(hollywoodUri)) {
                      final Uri hollywoodWebUri =
                      _httpizePlatformUri(hollywoodUri);
                      await _openExternal(hollywoodWebUri);
                      return NavigationActionPolicy.CANCEL;
                    }

                    if (hollywoodScheme != 'http' &&
                        hollywoodScheme != 'https') {
                      return NavigationActionPolicy.CANCEL;
                    }

                    return NavigationActionPolicy.ALLOW;
                  },
                  onCreateWindow: (
                      InAppWebViewController hollywoodController,
                      CreateWindowAction hollywoodRequest,
                      ) async {
                    final Uri? hollywoodUri = hollywoodRequest.request.url;
                    if (hollywoodUri == null) {
                      return false;
                    }

                    if (_isBareEmail(hollywoodUri)) {
                      final Uri hollywoodMailto = _toMailto(hollywoodUri);
                      await _openMailWeb(hollywoodMailto);
                      return false;
                    }

                    final String hollywoodScheme =
                    hollywoodUri.scheme.toLowerCase();

                    if (hollywoodScheme == 'mailto') {
                      await _openMailWeb(hollywoodUri);
                      return false;
                    }

                    if (hollywoodScheme == 'tel') {
                      await launchUrl(
                        hollywoodUri,
                        mode: LaunchMode.externalApplication,
                      );
                      return false;
                    }

                    final String hollywoodHost =
                    hollywoodUri.host.toLowerCase();
                    final bool hollywoodIsSocial =
                        hollywoodHost.endsWith('facebook.com') ||
                            hollywoodHost.endsWith('instagram.com') ||
                            hollywoodHost.endsWith('twitter.com') ||
                            hollywoodHost.endsWith('x.com');

                    if (hollywoodIsSocial) {
                      await _openExternal(hollywoodUri);
                      return false;
                    }

                    if (_isPlatformLink(hollywoodUri)) {
                      final Uri hollywoodWebUri =
                      _httpizePlatformUri(hollywoodUri);
                      await _openExternal(hollywoodWebUri);
                      return false;
                    }

                    if (hollywoodScheme == 'http' ||
                        hollywoodScheme == 'https') {
                      hollywoodController.loadUrl(
                        urlRequest: URLRequest(
                          url: WebUri(hollywoodUri.toString()),
                        ),
                      );
                    }

                    return false;
                  },
                  onDownloadStartRequest: (
                      InAppWebViewController hollywoodController,
                      DownloadStartRequest hollywoodReq,
                      ) async {
                    await _openExternal(hollywoodReq.url);
                  },
                ),
                Visibility(
                  visible: !hollywoodVeilVisible,
                  child: const HollywoodStripLoader(),
                ),
              ],
            ),
          ),
      ],
    );

    if (hollywoodUseSafeArea) {
      hollywoodContent = SafeArea(child: hollywoodContent);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: hollywoodContent,
      ),
    );
  }
}

/// ============================================================================
/// main()
/// ============================================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(luckyFcmBackgroundHandler);

  if (Platform.isAndroid) {
    await InAppWebViewController.setWebContentsDebuggingEnabled(true);
  }

  tz_data.initializeTimeZones();

  runApp(
    BlocProvider(
      create: (_) => HollywoodBloc(),
      child: const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: HollywoodLobby(),
      ),
    ),
  );
}