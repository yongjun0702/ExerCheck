import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'config/color.dart';
import 'data/user_records.dart';
import 'firebase_options.dart';
import 'widget/tab_widget.dart';
import 'screen/welcome_screen.dart';

late Size ratio;

Future<FirebaseOptions> _options() async {
  final configured = DefaultFirebaseOptions.currentPlatform;
  if (!kIsWeb || configured.apiKey.isNotEmpty) return configured;
  // The distributed source omits the Web SDK config. Use the project's
  // Firebase Hosting configuration, never a user ID or an admin credential.
  const project = 'checkbike-331c8';
  const webApp = '1:984725875220:web:5eae17068de95945659501';
  const apiKey = String.fromEnvironment('FIREBASE_WEB_API_KEY');
  if (apiKey.isNotEmpty) {
    return const FirebaseOptions(
      apiKey: apiKey,
      appId: webApp,
      messagingSenderId: '984725875220',
      projectId: project,
      authDomain: '$project.firebaseapp.com',
    );
  }
  final uri = Uri.base.resolve('/__/firebase/init.json');
  final response = await http.get(uri).timeout(const Duration(seconds: 10));
  final data = jsonDecode(response.body) as Map<String, dynamic>;
  if (response.statusCode != 200 || data['projectId'] != project) {
    throw StateError('Firebase 설정을 확인해 주세요.');
  }
  return FirebaseOptions(
    apiKey: data['apiKey'],
    appId: data['appId'] ?? webApp,
    messagingSenderId: data['messagingSenderId'],
    projectId: project,
    authDomain: data['authDomain'],
    storageBucket: data['storageBucket'],
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  tz.initializeTimeZones();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    ratio = Size((size.width / 412).clamp(0.78, 1.1),
        (size.height / 892).clamp(0.84, 1.05));
    return MaterialApp(
      theme: ThemeData(
        fontFamily: 'Pretendard',
        colorSchemeSeed: CheckBikeColor.mainBlue,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
      ),
      debugShowCheckedModeBanner: false,
      home: const _AccountGate(),
      builder: (context, child) => ColoredBox(
          color: CheckBikeColor.background,
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                        boldText: false, textScaler: TextScaler.noScaling),
                    child: child!,
                  )))),
    );
  }
}

class _AccountGate extends StatefulWidget {
  const _AccountGate();

  @override
  State<_AccountGate> createState() => _AccountGateState();
}

class _AccountGateState extends State<_AccountGate> {
  late Stream<User?> _account = _initialize();
  bool _signingIn = false;

  Stream<User?> _initialize() async* {
    await Firebase.initializeApp(options: await _options());
    yield* FirebaseAuth.instance.authStateChanges();
  }

  Future<void> _signIn() async {
    setState(() => _signingIn = true);
    try {
      final provider = GoogleAuthProvider();
      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        await FirebaseAuth.instance.signInWithProvider(provider);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('로그인하지 못했어요. 다시 시도해 주세요.')),
        );
      }
    } finally {
      if (mounted) setState(() => _signingIn = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _account,
      builder: (context, snapshot) {
        final uid = snapshot.data?.uid;
        if (uid != null) {
          // Remove every account-specific route (including history dialogs)
          // when another tab signs out or switches accounts.
          final nav = GlobalObjectKey<NavigatorState>(snapshot.data!);
          return NavigatorPopHandler<Object?>(
            onPopWithResult: (value) => nav.currentState?.pop(value),
            child: Navigator(
              key: nav,
              onGenerateRoute: (_) => MaterialPageRoute(
                builder: (_) => RootTab(
                    records: UserRecords(uid, FirebaseFirestore.instance)),
              ),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return Scaffold(
              body: Center(
                  child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Firebase 설정과 네트워크를 확인해 주세요.'),
              OutlinedButton(
                onPressed: () => setState(() => _account = _initialize()),
                child: const Text('다시 시도'),
              ),
            ],
          )));
        }
        return WelcomeScreen(signingIn: _signingIn, onSignIn: _signIn);
      },
    );
  }
}
