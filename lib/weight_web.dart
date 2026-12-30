// Standalone entrypoint for the retained 2024 Flutter Web shell.
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:web/web.dart' as web;

import 'data/user_records.dart';
import 'widget/weight_chart.dart';

void _close() {
  final from = Uri.tryParse(web.document.referrer);
  if (from != null &&
      from.hasAuthority &&
      from.origin == Uri.base.origin &&
      web.window.history.length > 1) {
    web.window.history.back();
  } else {
    web.window.location.replace('/');
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MaterialApp(
    title: '몸무게 변화 그래프',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
        fontFamily: 'Pretendard', colorSchemeSeed: const Color(0xff608ef9)),
    home: const _Account(),
  ));
}

class _Account extends StatefulWidget {
  const _Account();
  @override
  State<_Account> createState() => _AccountState();
}

class _AccountState extends State<_Account> {
  late Stream<User?> _account = _connect();
  Future<void> _backAfterSignOut() async {
    Navigator.of(context).popUntil((route) => route.isFirst);
    _close();
  }

  Stream<User?> _connect() async* {
    // Firebase Auth persistence is keyed by the web application's API key
    // and app name. Share both with the retained same-origin entrypoint.
    final response = await http
        .get(Uri.base.resolve('/weights/web-config.json'))
        .timeout(const Duration(seconds: 12));
    final config = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200 ||
        config['projectId'] != 'checkbike-331c8') {
      throw StateError('Firebase 설정이 일치하지 않습니다.');
    }
    await Firebase.initializeApp(
        options: FirebaseOptions(
      projectId: config['projectId'],
      appId: config['appId'],
      apiKey: config['apiKey'],
      authDomain: config['authDomain'],
      messagingSenderId: config['messagingSenderId'],
    ));
    await for (final user in FirebaseAuth.instance.authStateChanges()) {
      if (user == null && mounted) {
        await _backAfterSignOut();
      }
      yield user;
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
      stream: _account,
      builder: (context, state) {
        if (state.hasError) {
          return Scaffold(
              appBar: AppBar(leading: const BackButton(onPressed: _close)),
              body: Center(
                  child: TextButton(
                      onPressed: () => setState(() => _account = _connect()),
                      child: const Text('연결하지 못했어요. 다시 시도'))));
        }
        final uid = state.data?.uid;
        if (uid == null) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final records = UserRecords(uid, FirebaseFirestore.instance);
        return ColoredBox(
            color: const Color(0xfff3f4f6),
            child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: WeightScreen(
                    key: ValueKey(uid),
                    back: _close,
                    loadLatest: records.latestWeights,
                    save: records.saveWeight,
                    remove: records.deleteWeight,
                  )),
            ));
      });
}
