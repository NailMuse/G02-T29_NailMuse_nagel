import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/services/auth_service.dart';
import 'screens/owner_shell_screen.dart';
import 'providers/app_provider.dart';

import 'features/service_catalogue/providers/catalogue_provider.dart';
import 'features/booking/providers/booking_provider.dart';
import 'features/availability/providers/availability_provider.dart';
import 'features/design_preferences/providers/design_preferences_provider.dart';
import 'services/ai_service.dart';
import 'services/gemini_ai_service.dart';

// Lets the "Back to Owner" button move to another screen from anywhere.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<String?> _initializeFirebase() async {
  try {
    if (Firebase.apps.isEmpty) {
      debugPrint('[main] Calling Firebase.initializeApp...');
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 15));
    }
    // Require an active internet connection instead of caching/queueing offline.
    if (!kIsWeb) {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: false,
      );
    }
    debugPrint('[main] Firebase initialized successfully.');
    return null;
  } on FirebaseException catch (e) {
    if (e.code == 'duplicate-app') {
      debugPrint('[main] Firebase default app already initialized.');
      if (!kIsWeb) {
        try {
          FirebaseFirestore.instance.settings = const Settings(
            persistenceEnabled: false,
          );
        } catch (_) {}
      }
      return null;
    }
    debugPrint('[main] FirebaseException: ${e.code} - ${e.message}');
    return '${e.code}: ${e.message ?? 'Unknown Firebase error'}';
  } on TimeoutException {
    debugPrint('[main] Firebase.initializeApp timed out after 15s.');
    return 'Firebase initialization timed out. Check your internet connection or if a browser extension is blocking gstatic.com.';
  } catch (e, stack) {
    debugPrint('[main] Unexpected Firebase init error: $e\n$stack');
    return e.toString();
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Surface any startup or async errors in Console instead of failing silently.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('[FlutterError] ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('[PlatformError] $error\n$stack');
    return false;
  };

  debugPrint('[main] Starting Firebase initialization...');
  final initError = await _initializeFirebase();

  debugPrint('[main] Calling runApp...');
  if (initError != null) {
    runApp(_StartupErrorApp(initialError: initError));
    return;
  }

  runApp(const NagelApp());
}

class _StartupErrorApp extends StatefulWidget {
  final String initialError;

  const _StartupErrorApp({required this.initialError});

  @override
  State<_StartupErrorApp> createState() => _StartupErrorAppState();
}

class _StartupErrorAppState extends State<_StartupErrorApp> {
  late String _error = widget.initialError;
  bool _retrying = false;
  bool _ready = false;

  Future<void> _retry() async {
    setState(() => _retrying = true);
    final error = await _initializeFirebase();
    if (!mounted) return;
    setState(() {
      _retrying = false;
      if (error == null) {
        _ready = true;
      } else {
        _error = error;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) {
      return const NagelApp();
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_off, size: 48, color: Color(0xFF5B0015)),
                const SizedBox(height: 16),
                const Text(
                  'Could not start NailMuse',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  _error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFC62828)),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF5B0015),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _retrying ? null : _retry,
                  child: Text(_retrying ? 'Retrying...' : 'Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NagelApp extends StatelessWidget {
  const NagelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppProvider>(create: (_) => AppProvider()),
        ChangeNotifierProvider<CatalogueProvider>(
          create: (context) => CatalogueProvider(context.read<AppProvider>()),
        ),
        ChangeNotifierProvider<BookingProvider>(
          create: (_) => BookingProvider(),
        ),
        ChangeNotifierProvider<AvailabilityProvider>(
          create: (_) => AvailabilityProvider(),
        ),
        ChangeNotifierProvider<DesignPreferencesProvider>(
          create: (_) => DesignPreferencesProvider(),
        ),
        // The AI (FR-09). Tests can replace it with FakeAiService.
        Provider<AiService>(create: (_) => GeminiAiService()),
      ],
      child: MaterialApp(
        title: 'Nagel: Nail Business Management System',
        navigatorKey: navigatorKey,
        // Brand theme: Night Bordeaux, Cool Horizon, Ivory Mist, Lora and Poppins.
        theme: AppTheme.light,
        // While the owner views the customer screens, show a "Back to Owner" button.
        builder: (context, child) {
          return Stack(
            children: [
              child ?? const SizedBox.shrink(),
              ValueListenableBuilder<bool>(
                valueListenable: AuthService.ownerPreview,
                builder: (context, preview, _) {
                  if (!preview) return const SizedBox.shrink();
                  return Positioned(
                    left: 8,
                    top: 8,
                    child: SafeArea(
                      child: Material(
                        color: const Color(0xFF80AEE8),
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () {
                            AuthService.ownerPreview.value = false;
                            navigatorKey.currentState?.pushAndRemoveUntil(
                              MaterialPageRoute(
                                builder: (_) => const OwnerShellScreen(),
                              ),
                              (route) => false,
                            );
                          },
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.arrow_back,
                                  size: 16,
                                  color: Color(0xFF5B0015),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Back to Owner',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF5B0015),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          );
        },
        home: const LoginScreen(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}