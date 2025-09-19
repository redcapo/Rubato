import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';

class EditorPage extends StatefulWidget {
  const EditorPage({super.key});

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  final _player = AudioPlayer();
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    _player.durationStream.listen((d) => setState(() => _duration = d ?? Duration.zero));
    _player.positionStream.listen((p) => setState(() => _position = p));
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _openFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'm4a', 'aac', 'flac'],
    );
    final path = result?.files.single.path;
    if (path != null) {
      await _player.setFilePath(path);
    }
  }

  String _fmt(Duration d) {
    final mm = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final playing = _player.playing;
    final maxMs = _duration.inMilliseconds == 0 ? 1 : _duration.inMilliseconds;

    return Scaffold(
      appBar: AppBar(title: const Text('Rubato Editor (MVP)')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('Waveform placeholder'),
              ),
            ),
            const SizedBox(height: 12),
            Slider(
              value: _position.inMilliseconds.clamp(0, maxMs).toDouble(),
              max: maxMs.toDouble(),
              onChanged: (v) => _player.seek(Duration(milliseconds: v.toInt())),
            ),
            Text('${_fmt(_position)} / ${_fmt(_duration)}', style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: _openFile,
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Open'),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () => playing ? _player.pause() : _player.play(),
                  icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                  label: Text(playing ? 'Pause' : 'Play'),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () => _player.stop(),
                  icon: const Icon(Icons.stop),
                  label: const Text('Stop'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
