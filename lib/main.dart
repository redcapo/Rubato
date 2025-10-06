// main.dart — Step 4: 재생 + 타임라인 + 이펙트 파라미터 UI(상태만, DSP 미적용)

import 'dart:math' as math;
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html; // Web에서만 사용

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';

void main() {
  runApp(const RubatoApp());
}

class RubatoApp extends StatelessWidget {
  const RubatoApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rubato',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _player = AudioPlayer();
  String? _fileName;
  String? _objectUrl; // Web용 Blob URL

  // ===== Effect States (상태만 저장) =====
  bool gateOn = false;
  double gateThreshold = -40; // dB (-80 ~ 0)
  double gateAttack = 5;      // ms (0~50)
  double gateRelease = 50;    // ms (0~300)

  bool compOn = false;
  double compThreshold = -18; // dB (-60~0)
  double compRatio = 4;       // (1~20)
  double compMakeup = 0;      // dB (-24~+24)

  bool eqOn = false;
  double eq1Freq = 100,  eq1Q = 1,  eq1Gain = 0;    // Low
  double eq2Freq = 1000, eq2Q = 1,  eq2Gain = 0;    // Mid
  double eq3Freq = 8000, eq3Q = 1,  eq3Gain = 0;    // High

  @override
  void dispose() {
    _player.dispose();
    if (kIsWeb && _objectUrl != null) {
      html.Url.revokeObjectUrl(_objectUrl!);
    }
    super.dispose();
  }

  Future<void> _pickAndLoad() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      withData: kIsWeb, // 웹은 bytes 필요
    );
    if (result == null) return; // 취소
    final picked = result.files.single;

    setState(() => _fileName = picked.name);

    if (kIsWeb) {
      final bytes = picked.bytes;
      if (bytes == null) return;
      // mimeType은 버전 따라 없을 수 있으므로 안전 기본값 사용
      final blob = html.Blob([bytes], 'audio/*');
      if (_objectUrl != null) html.Url.revokeObjectUrl(_objectUrl!);
      _objectUrl = html.Url.createObjectUrlFromBlob(blob);
      await _player.setUrl(_objectUrl!);
    } else {
      final path = picked.path;
      if (path != null) {
        await _player.setFilePath(path);
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('오디오 로드 완료! 재생해보세요.')),
      );
    }
  }

  Future<void> _seekToFraction(double t, Duration total) async {
    final pos = total * t.clamp(0.0, 1.0);
    await _player.seek(pos);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rubato')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _pickAndLoad,
                      icon: const Icon(Icons.folder_open),
                      label: const Text('오디오 파일 열기'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_fileName != null)
                  Text('선택됨: $_fileName', textAlign: TextAlign.center),
                const SizedBox(height: 12),

                // === 재생 컨트롤 ===
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.play_arrow, size: 32),
                      onPressed: () => _player.play(),
                      tooltip: '재생',
                    ),
                    IconButton(
                      icon: const Icon(Icons.pause, size: 32),
                      onPressed: () => _player.pause(),
                      tooltip: '일시정지',
                    ),
                    IconButton(
                      icon: const Icon(Icons.stop, size: 28),
                      onPressed: () => _player.stop(),
                      tooltip: '정지',
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // === 타임라인 ===
                StreamBuilder<Duration?>(
                  stream: _player.durationStream,
                  builder: (context, durSnap) {
                    final total = durSnap.data ?? Duration.zero;
                    return StreamBuilder<Duration>(
                      stream: _player.positionStream,
                      builder: (context, posSnap) {
                        final pos = posSnap.data ?? Duration.zero;
                        final frac = total.inMilliseconds == 0
                            ? 0.0
                            : pos.inMilliseconds / total.inMilliseconds;
                        return Column(
                          children: [
                            Slider(
                              value: frac.clamp(0.0, 1.0),
                              onChanged: (t) => _seekToFraction(t, total),
                            ),
                            Text(_fmt(pos) + ' / ' + _fmt(total)),
                          ],
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 8),

                // === 이펙트 체인 (상태만 저장) ===
                Expanded(
                  child: SingleChildScrollView(
                    child: ExpansionTile(
                      title: const Text('이펙트 체인 (상태만 저장)'),
                      childrenPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      children: [
                        _gateTile(),
                        _compTile(),
                        _eqTile(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ====== Effect Tiles ======

  Widget _gateTile() {
    return SwitchListTile.adaptive(
      value: gateOn,
      onChanged: (v) => setState(() => gateOn = v),
      title: const Text('Gate (노이즈 게이트)'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _labeledSlider(
            label: 'Threshold (dB): ${gateThreshold.toStringAsFixed(0)}',
            value: (gateThreshold + 80) / 80, // -80~0 → 0~1
            onChanged: (t) => setState(() => gateThreshold = t * 80 - 80),
          ),
          _labeledSlider(
            label: 'Attack (ms): ${gateAttack.toStringAsFixed(0)}',
            value: gateAttack / 50,
            onChanged: (t) => setState(() => gateAttack = t * 50),
          ),
          _labeledSlider(
            label: 'Release (ms): ${gateRelease.toStringAsFixed(0)}',
            value: gateRelease / 300,
            onChanged: (t) => setState(() => gateRelease = t * 300),
          ),
        ],
      ),
    );
  }

  Widget _compTile() {
    return SwitchListTile.adaptive(
      value: compOn,
      onChanged: (v) => setState(() => compOn = v),
      title: const Text('Compressor'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _labeledSlider(
            label: 'Threshold (dB): ${compThreshold.toStringAsFixed(0)}',
            value: (compThreshold + 60) / 60, // -60~0 → 0~1
            onChanged: (t) => setState(() => compThreshold = t * 60 - 60),
          ),
          _labeledSlider(
            label: 'Ratio: ${compRatio.toStringAsFixed(1)}:1',
            value: (compRatio - 1) / 19, // 1~20 → 0~1
            onChanged: (t) => setState(() => compRatio = 1 + t * 19),
          ),
          _labeledSlider(
            label: 'Makeup (dB): ${compMakeup.toStringAsFixed(1)}',
            value: (compMakeup + 24) / 48, // -24~+24 → 0~1
            onChanged: (t) => setState(() => compMakeup = t * 48 - 24),
          ),
        ],
      ),
    );
  }

  Widget _eqTile() {
    return SwitchListTile.adaptive(
      value: eqOn,
      onChanged: (v) => setState(() => eqOn = v),
      title: const Text('EQ (3-Band Parametric)'),
      subtitle: Column(
        children: [
          _eqBand('Low',  () => eq1Freq, (v) => eq1Freq = v,
                  () => eq1Q, (v) => eq1Q = v,
                  () => eq1Gain, (v) => eq1Gain = v),
          _eqBand('Mid',  () => eq2Freq, (v) => eq2Freq = v,
                  () => eq2Q, (v) => eq2Q = v,
                  () => eq2Gain, (v) => eq2Gain = v),
          _eqBand('High', () => eq3Freq, (v) => eq3Freq = v,
                  () => eq3Q, (v) => eq3Q = v,
                  () => eq3Gain, (v) => eq3Gain = v),
        ],
      ),
    );
  }

  Widget _eqBand(
      String label,
      double Function() getFreq, void Function(double) setFreq,
      double Function() getQ,    void Function(double) setQ,
      double Function() getG,    void Function(double) setG,
      ) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
            _labeledSlider(
              label: 'Freq (Hz): ${getFreq().toStringAsFixed(0)}',
              value: _mapLog(getFreq(), 100, 10000), // 100~10000 → 0~1
              onChanged: (t) => setState(() => setFreq(_invMapLog(t, 100, 10000))),
            ),
            _labeledSlider(
              label: 'Q: ${getQ().toStringAsFixed(2)}',
              value: (getQ() - 0.3) / 9.7, // 0.3~10 → 0~1
              onChanged: (t) => setState(() => setQ(0.3 + t * 9.7)),
            ),
            _labeledSlider(
              label: 'Gain (dB): ${getG().toStringAsFixed(1)}',
              value: (getG() + 24) / 48, // -24~+24 → 0~1
              onChanged: (t) => setState(() => setG(t * 48 - 24)),
            ),
          ],
        ),
      ),
    );
  }

  // ===== Helpers =====

  Widget _labeledSlider({
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label),
        Slider(value: value.clamp(0, 1), onChanged: onChanged),
      ],
    );
  }

  // log 스케일 매핑 (Hz 슬라이더용)
  double _mapLog(double v, double min, double max) {
    final lv = (v <= 0 ? min : v);
    final a = (log10(lv) - log10(min)) / (log10(max) - log10(min));
    return a.clamp(0.0, 1.0);
  }

  double _invMapLog(double t, double min, double max) {
    final x = log10(min) + t.clamp(0.0, 1.0) * (log10(max) - log10(min));
    return pow10(x);
  }

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final h = two(d.inHours);
    final m = two(d.inMinutes.remainder(60));
    final s = two(d.inSeconds.remainder(60));
    return d.inHours > 0 ? '$h:$m:$s' : '$m:$s';
  }

  double log10(num x) => math.log(x) / math.ln10;
  double pow10(num x) => math.pow(10, x).toDouble();
}
