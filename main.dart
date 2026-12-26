import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const PravaProApp());
}

class PravaProApp extends StatelessWidget {
  const PravaProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Prava Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        textTheme: GoogleFonts.plusJakartaSansTextTheme(
          ThemeData.dark().textTheme,
        ),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF38BDF8),
          secondary: Color(0xFFF59E0B),
        ),
      ),
      home: const MainShell(),
    );
  }
}

class Question {
  final int id;
  final String q;
  final List<String> options;
  final int correct;
  final String ai;
  final String audio;

  Question({
    required this.id,
    required this.q,
    required this.options,
    required this.correct,
    required this.ai,
    required this.audio,
  });

  factory Question.fromJson(Map<String, dynamic> j) => Question(
        id: j['id'],
        q: j['q'],
        options: List<String>.from(j['options']),
        correct: j['correct'],
        ai: j['ai'],
        audio: j['audio'] ?? '',
      );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  bool _isPro = false;
  int _score = 0;
  int _solved = 0;
  int _aiLeft = 2;
  List<Question> _allQuestions = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = await rootBundle.loadString('assets/questions.json');
    final List decoded = json.decode(raw);

    setState(() {
      _isPro = prefs.getBool('isPro') ?? false;
      _score = prefs.getInt('score') ?? 0;
      _solved = prefs.getInt('solved') ?? 0;
      _aiLeft = prefs.getInt('aiLeft') ?? 2;
      _allQuestions = decoded.map((e) => Question.fromJson(e)).toList();
    });
  }

  Future<void> _saveState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isPro', _isPro);
    await prefs.setInt('score', _score);
    await prefs.setInt('solved', _solved);
    await prefs.setInt('aiLeft', _aiLeft);
  }

  void _openPaywall() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('⭐ Prava Pro Obuna',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFFFBBF24))),
            const SizedBox(height: 12),
            const Text(
              '• 20 talik rasmiy imtihon (25 daqiqa)\n• Barcha 1500 ta savol bazasi\n• Cheksiz sof o‘zbekcha ovozli AI yordamchi',
              style: TextStyle(height: 1.7, color: Colors.white70),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  setState(() => _isPro = true);
                  _saveState();
                  Navigator.pop(ctx);
                },
                child: const Text('Demo: PRO ni yoqish', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startQuiz(String mode) {
    if ((mode == 'exam20' || mode == 'all1500') && !_isPro) {
      _openPaywall();
      return;
    }
    if (_allQuestions.isEmpty) return;

    List<Question> list = List.from(_allQuestions);
    if (mode == 'trial10') {
      list.shuffle();
      list = list.take(10).toList();
    } else if (mode == 'exam20') {
      list.shuffle();
      list = list.take(20).toList();
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizScreen(
          title: mode == 'trial10'
              ? '10 talik Bepul'
              : mode == 'exam20'
                  ? '20 talik Imtihon'
                  : '1500 ta savol',
          questions: list,
          hasTimer: mode == 'exam20',
          isPro: _isPro,
          aiLeft: _aiLeft,
          onAiUsed: () {
            if (!_isPro && _aiLeft > 0) {
              setState(() => _aiLeft--);
              _saveState();
            }
          },
          onRequirePro: _openPaywall,
          onFinish: (correct, wrong) {
            setState(() {
              _solved += (correct + wrong);
              _score += correct * 10;
            });
            _saveState();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: const Text('🚗 Prava Pro', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF38BDF8))),
        actions: [
          GestureDetector(
            onTap: _openPaywall,
            child: Container(
              margin: const EdgeInsets.only(right: 16, top: 12, bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _isPro ? const Color(0xFFF59E0B) : const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _isPro ? 'PRO ⭐' : 'FREE',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _isPro ? Colors.black : Colors.white),
              ),
            ),
          )
        ],
      ),
      body: _tab == 0
          ? _buildHome()
          : _tab == 1
              ? _buildBank()
              : _buildRating(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        backgroundColor: const Color(0xFF0F172A),
        onDestinationSelected: (i) {
          if (i == 3) {
            _openPaywall();
          } else {
            setState(() => _tab = i);
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Asosiy'),
          NavigationDestination(icon: Icon(Icons.menu_book_rounded), label: '1500 baza'),
          NavigationDestination(icon: Icon(Icons.emoji_events_rounded), label: 'Reyting'),
          NavigationDestination(icon: Icon(Icons.star_rounded), label: 'PRO'),
        ],
      ),
    );
  }

  Widget _buildHome() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            _statCard('$_score', 'Ball'),
            const SizedBox(width: 8),
            _statCard('$_solved', 'Yechilgan'),
            const SizedBox(width: 8),
            _statCard(_isPro ? '∞' : '$_aiLeft', 'AI limit'),
          ],
        ),
        const SizedBox(height: 16),
        _menuCard('🎯 10 talik Probniy test', 'Bepul sinov • Aralash savollar', 'BEPUL', false, () => _startQuiz('trial10')),
        _menuCard('⏱ 20 talik Imtihon (PRO)', '25 daqiqa • Max 2 ta xato', _isPro ? 'OCHIQ' : '🔒 PRO', !_isPro, () => _startQuiz('exam20')),
        _menuCard('📚 Barcha 1500 ta savol', 'To‘liq baza ketma-ket', _isPro ? 'OCHIQ' : '🔒 PRO', !_isPro, () => _startQuiz('all1500')),
      ],
    );
  }

  Widget _statCard(String val, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Text(val, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF38BDF8))),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.white60)),
          ],
        ),
      ),
    );
  }

  Widget _menuCard(String title, String sub, String badge, bool locked, VoidCallback onTap) {
    return Card(
      color: const Color(0xFF1E293B),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: onTap,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(sub, style: const TextStyle(fontSize: 12, color: Colors.white60)),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: locked ? const Color(0xFF334155) : const Color(0xFF0284C7),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(badge, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: locked ? const Color(0xFFFBBF24) : Colors.white)),
        ),
      ),
    );
  }

  Widget _buildBank() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ElevatedButton(
          onPressed: () => _startQuiz('all1500'),
          child: const Text('Barcha savollarni ishlashni boshlash'),
        ),
        const SizedBox(height: 12),
        ..._allQuestions.take(20).map((q) => Card(
              color: const Color(0xFF1E293B),
              child: ListTile(
                title: Text('Savol #${q.id}', style: const TextStyle(fontSize: 12, color: Color(0xFF38BDF8))),
                subtitle: Text(q.q),
              ),
            )),
      ],
    );
  }

  Widget _buildRating() {
    final list = [
      {'name': 'Azizbek T.', 'score': 1420},
      {'name': 'Madina K.', 'score': 1280},
      {'name': 'Sardor M.', 'score': 1150},
      {'name': 'Siz (Me)', 'score': _score},
    ]..sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (_, i) => Card(
        color: const Color(0xFF1E293B),
        child: ListTile(
          leading: Text('#${i + 1}', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFFBBF24), fontSize: 16)),
          title: Text(list[i]['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
          trailing: Text('${list[i]['score']} ball', style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

class QuizScreen extends StatefulWidget {
  final String title;
  final List<Question> questions;
  final bool hasTimer;
  final bool isPro;
  final int aiLeft;
  final VoidCallback onAiUsed;
  final VoidCallback onRequirePro;
  final Function(int correct, int wrong) onFinish;

  const QuizScreen({
    super.key,
    required this.title,
    required this.questions,
    required this.hasTimer,
    required this.isPro,
    required this.aiLeft,
    required this.onAiUsed,
    required this.onRequirePro,
    required this.onFinish,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final AudioPlayer _player = AudioPlayer();
  int _idx = 0;
  int? _selected;
  int _correct = 0;
  int _wrong = 0;
  bool _showAi = false;
  int _aiRemaining = 0;
  Timer? _timer;
  int _secLeft = 25 * 60;

  @override
  void initState() {
    super.initState();
    _aiRemaining = widget.aiLeft;
    if (widget.hasTimer) {
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (_secLeft <= 0) {
          _finish();
        } else {
          setState(() => _secLeft--);
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _playAi(Question q) async {
    if (!widget.isPro && _aiRemaining <= 0) {
      widget.onRequirePro();
      return;
    }
    if (!widget.isPro) {
      setState(() => _aiRemaining--);
      widget.onAiUsed();
    }
    setState(() => _showAi = true);
    if (q.audio.isNotEmpty) {
      try {
        await _player.stop();
        await _player.play(AssetSource(q.audio));
      } catch (_) {}
    }
  }

  void _finish() {
    _timer?.cancel();
    _player.stop();
    widget.onFinish(_correct, _wrong);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.questions[_idx];
    final mm = (_secLeft ~/ 60).toString().padLeft(2, '0');
    final ss = (_secLeft % 60).toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.title} (${_idx + 1}/${widget.questions.length})'),
        actions: [
          if (widget.hasTimer)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: Text('⏱ $mm:$ss', style: const TextStyle(fontWeight: FontWeight.w700))),
            )
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LinearProgressIndicator(value: (_idx + 1) / widget.questions.length),
          const SizedBox(height: 16),
          Text(q.q, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.4)),
          const SizedBox(height: 16),
          ...List.generate(q.options.length, (i) {
            Color bg = const Color(0xFF1E293B);
            if (_selected != null) {
              if (i == q.correct) {
                bg = const Color(0xFF065F46);
              } else if (i == _selected) {
                bg = const Color(0xFF991B1B);
              }
            }
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: bg,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.all(14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _selected != null
                    ? null
                    : () {
                        setState(() {
                          _selected = i;
                          if (i == q.correct) {
                            _correct++;
                          } else {
                            _wrong++;
                          }
                        });
                      },
                child: Text(q.options[i], style: const TextStyle(color: Colors.white)),
              ),
            );
          }),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4338CA)),
            onPressed: () => _playAi(q),
            icon: const Icon(Icons.volume_up_rounded),
            label: const Text('AI Yordamchi (O‘zbekcha ovozli)'),
          ),
          if (_showAi)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1B4B),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF6366F1)),
              ),
              child: Text(q.ai, style: const TextStyle(height: 1.45)),
            ),
          if (_selected != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0284C7), padding: const EdgeInsets.all(14)),
                onPressed: () async {
                  await _player.stop();
                  if (_idx < widget.questions.length - 1) {
                    setState(() {
                      _idx++;
                      _selected = null;
                      _showAi = false;
                    });
                  } else {
                    _finish();
                  }
                },
                child: Text(_idx < widget.questions.length - 1 ? 'Keyingi savol ➜' : 'Yakunlash'),
              ),
            ),
        ],
      ),
    );
  }
}
