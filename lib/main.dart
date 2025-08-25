import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'dart:math';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/material.dart';
import 'dart:math';
import 'package:flutter_tts/flutter_tts.dart';

void main() => runApp(const AttimuitehoiApp());

class AttimuitehoiApp extends StatelessWidget {
  const AttimuitehoiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'あっちむいてほい',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const GamePage(),
    );
  }
}

class _EyeOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black;
    // left eye
    final left = Rect.fromCenter(center: Offset(size.width * 0.28, size.height * 0.34), width: 18, height: 8);
    final right = Rect.fromCenter(center: Offset(size.width * 0.72, size.height * 0.34), width: 18, height: 8);
    canvas.drawRRect(RRect.fromRectAndRadius(left, const Radius.circular(6)), paint);
    canvas.drawRRect(RRect.fromRectAndRadius(right, const Radius.circular(6)), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

enum Janken { gu, choki, pa }
enum Direction { left, right }

class GameLogic extends ChangeNotifier {
  final _rand = Random();
  Janken? playerHand;
  Janken? cpuHand;
  Direction? playerDir;
  Direction? cpuDir;
  String status = 'じゃんけんを選んでください';
  final FlutterTts tts = FlutterTts();

  GameLogic() {
    tts.setLanguage('ja-JP');
    tts.setSpeechRate(0.5);
  }

  Future<void> speak(String text) async {
    try {
      await tts.stop();
      await tts.speak(text);
    } catch (_) {}
  }

  void playJanken(Janken pick) {
    playerHand = pick;
    cpuHand = Janken.values[_rand.nextInt(3)];
    status = 'あっち向いてほいへ！ 指差す方を選んでください';
    speak('${_labelJanken(playerHand!)}、${_labelJanken(cpuHand!)}。あっち向いてほい！');
    notifyListeners();
  }

  void point(Direction dir) {
    playerDir = dir;
    cpuDir = Direction.values[_rand.nextInt(2)];
    final playerWonJanken = _playerWonLastJanken();
    if (playerWonJanken) {
      if (playerDir == cpuDir) {
        status = 'プレイヤーの勝ち！';
        speak('勝ち！');
      } else {
        status = '外れ。じゃんけんからやり直し';
        speak('外れました。じゃんけんからやり直し。');
      }
    } else {
      if (playerDir == cpuDir) {
        status = 'プレイヤーの負け...';
        speak('負けです');
      } else {
        status = '外れ。じゃんけんからやり直し';
        speak('外れました。じゃんけんからやり直し。');
      }
    }
    notifyListeners();
  }

  bool _playerWonLastJanken() {
    if (playerHand == null || cpuHand == null) return false;
    if (playerHand == cpuHand) return false;
    if (playerHand == Janken.gu && cpuHand == Janken.choki) return true;
    if (playerHand == Janken.choki && cpuHand == Janken.pa) return true;
    if (playerHand == Janken.pa && cpuHand == Janken.gu) return true;
    return false;
  }

  String _labelJanken(Janken j) {
    switch (j) {
      case Janken.gu:
        return 'グー';
      case Janken.choki:
        return 'チョキ';
      case Janken.pa:
        return 'パー';
    }
  }
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> with SingleTickerProviderStateMixin {
  final logic = GameLogic();
  late final AnimationController _anim;
  late final Animation<double> _breath;
  bool _eyesClosed = false;
  Timer? _blinkTimer;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _breath = Tween(begin: 0.98, end: 1.02).animate(CurvedAnimation(parent: _anim, curve: Curves.easeInOut));
    _anim.repeat(reverse: true);
    // start random blink timer
    _startBlinkTimer();
  }

  @override
  void dispose() {
    _anim.dispose();
    logic.tts.stop();
    _blinkTimer?.cancel();
    super.dispose();
  }

  void _startBlinkTimer() {
    _blinkTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) {
      // random chance to blink
      if (Random().nextDouble() < 0.35) {
        setState(() => _eyesClosed = true);
        Future.delayed(const Duration(milliseconds: 180), () => setState(() => _eyesClosed = false));
      }
    });
  }

  Widget _handWidget(Janken? j) {
    final label = j == null ? '—' : (j == Janken.gu ? '✊' : j == Janken.choki ? '✌️' : '🖐️');
    return Text(label, style: const TextStyle(fontSize: 48));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('あっちむいてほい')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedBuilder(
              animation: logic,
              builder: (_, __) => Column(
                children: [
                  Text(logic.status, style: const TextStyle(fontSize: 18)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(children: [const Text('あなた'), _handWidget(logic.playerHand)]),
                      Column(children: [
                        const Text('CPU'),
                        AnimatedBuilder(
                          animation: _breath,
                          builder: (_, __) => Transform.scale(
                            scale: _breath.value,
                            child: SizedBox(
                              width: 120,
                              height: 120,
                              child: Stack(children: [
                                SvgPicture.asset('assets/cpu.svg', fit: BoxFit.contain),
                                if (_eyesClosed)
                                  Positioned.fill(child: CustomPaint(painter: _EyeOverlayPainter())),
                              ]),
                            ),
                          ),
                        ),
                        _handWidget(logic.cpuHand),
                      ]),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text('じゃんけん', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                ElevatedButton(onPressed: () { logic.playJanken(Janken.gu); setState((){}); }, child: const Text('グー')),
                ElevatedButton(onPressed: () { logic.playJanken(Janken.choki); setState((){}); }, child: const Text('チョキ')),
                ElevatedButton(onPressed: () { logic.playJanken(Janken.pa); setState((){}); }, child: const Text('パー')),
              ],
            ),
            const SizedBox(height: 20),
            const Text('指差し', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                ElevatedButton(onPressed: () { logic.point(Direction.left); setState((){}); }, child: const Text('左')),
                ElevatedButton(onPressed: () { logic.point(Direction.right); setState((){}); }, child: const Text('右')),
              ],
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: () {
                logic.playerHand = null;
                logic.cpuHand = null;
                logic.playerDir = null;
                logic.cpuDir = null;
                logic.status = 'じゃんけんを選んでください';
                logic.notifyListeners();
                setState(() {});
              },
              child: const Text('リセット'),
            ),
          ],
        ),
      ),
    );
  }
}
