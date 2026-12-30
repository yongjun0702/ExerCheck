import 'package:flutter/material.dart';

import '../config/color.dart';
import '../config/policies.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen(
      {super.key, required this.signingIn, required this.onSignIn});
  final bool signingIn;
  final VoidCallback onSignIn;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _register = false;
  bool _terms = false;
  bool _privacy = false;

  Widget _button(String label, VoidCallback? onPressed) => FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: CheckBikeColor.mainBlue,
          minimumSize: const Size(double.infinity, 56),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          textStyle: const TextStyle(
              fontFamily: 'Pretendard',
              fontWeight: FontWeight.bold,
              fontSize: 19),
        ),
        onPressed: onPressed,
        child: Text(label),
      );

  Widget _choice(
      String title, String body, bool agreed, ValueChanged<bool> change) {
    return Row(children: [
      Expanded(
          child: InkWell(
        onTap: () => showDialog<void>(
          context: context,
          builder: (dialog) => AlertDialog(
            backgroundColor: Colors.white,
            insetPadding: const EdgeInsets.all(20),
            title: Text(title,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            content: SingleChildScrollView(
                child: Text(body, style: const TextStyle(height: 1.5))),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: const Text('확인'))
            ],
          ),
        ),
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(children: [
              Flexible(
                  child: Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w600))),
              const Icon(Icons.chevron_right, color: CheckBikeColor.grey),
            ])),
      )),
      const Text('동의'),
      Checkbox(
          value: agreed,
          semanticLabel: '$title 동의',
          activeColor: CheckBikeColor.mainBlue,
          onChanged:
              widget.signingIn ? null : (v) => setState(() => change(v!))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (!_register) {
      return Scaffold(
        backgroundColor: CheckBikeColor.background,
        body: SafeArea(
            child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 100, 20, 30),
                children: [
              const Text('여러분의\n운동 목표를\n도와드릴게요.',
                  style: TextStyle(
                      fontSize: 32, height: 1.3, fontWeight: FontWeight.w800)),
              const SizedBox(height: 60),
              for (final hint in const [
                '목표 설정 후 기록을 측정할 수 있어요.',
                '운동이 끝나면 종료 버튼을 눌러주세요.',
                '목표를 달성하면 캘린더에 나타나요.'
              ])
                Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20)),
                  child: Row(children: [
                    const Icon(Icons.info_outline,
                        color: CheckBikeColor.mainBlue, size: 23),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Text(hint,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600))),
                  ]),
                ),
              const SizedBox(height: 56),
              _button('시작하기', () => setState(() => _register = true)),
            ])),
      );
    }
    return Scaffold(
      backgroundColor: CheckBikeColor.background,
      appBar: AppBar(
        leading: BackButton(
            onPressed: () => setState(() {
                  _register = _terms = _privacy = false;
                })),
        centerTitle: true,
        backgroundColor: CheckBikeColor.background,
        title: const Text('회원가입',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
      ),
      body: SafeArea(
          child: LayoutBuilder(
              builder: (context, bounds) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: bounds.maxHeight),
                      child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 45, 20, 30),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('서비스 이용에는\n구글 계정이 필요해요.',
                                  style: TextStyle(
                                      fontSize: 26,
                                      height: 1.3,
                                      fontWeight: FontWeight.w800)),
                              Column(children: [
                                const SizedBox(height: 40),
                                Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      const Text('모두 동의',
                                          style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold)),
                                      Checkbox(
                                          value: _terms && _privacy,
                                          semanticLabel: '모두 동의',
                                          activeColor: CheckBikeColor.mainBlue,
                                          onChanged: widget.signingIn
                                              ? null
                                              : (v) => setState(() =>
                                                  _terms = _privacy = v!)),
                                    ]),
                                const Divider(),
                                _choice('서비스 이용약관', terms, _terms,
                                    (v) => _terms = v),
                                _choice('개인정보처리방침', privacy, _privacy,
                                    (v) => _privacy = v),
                                const SizedBox(height: 25),
                                _button(
                                    widget.signingIn ? '로그인 중' : '구글 계정으로 로그인',
                                    _terms && _privacy && !widget.signingIn
                                        ? widget.onSignIn
                                        : null),
                              ]),
                            ],
                          )),
                    ),
                  ))),
    );
  }
}
