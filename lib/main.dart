import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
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
  String? _fileName; // 선택된 파일명 표시용


  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
  Future<void> _pickAndLoad() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio, withData: kIsWeb);
    if (result == null) return; // 사용자가 취소
    final picked = result.files.single;


// 파일명 표시
    setState(() => _fileName = picked.name);


// 실제 로드
    if (kIsWeb) {
// Web은 파일 경로가 없고, bytes 기반으로 처리해야 함.
// Step 3에서 재생까지 가능한 Web 경로를 붙일 예정이라, 여기서는 로드 확인만 건너뜁니다.
// (데스크톱/모바일로 실행하면 아래 setFilePath가 동작합니다.)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Web: 파일 선택 완료 (로드는 Step 3에서 처리)')),
        );
      }
    } else {
      final path = picked.path;
      if (path != null) {
        await _player.setFilePath(path); // 데스크톱/모바일에서 로드
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('오디오 로드 완료 (재생은 Step 3에서)')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rubato')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton.icon(
              onPressed: _pickAndLoad,
              icon: const Icon(Icons.folder_open),
              label: const Text('오디오 파일 열기'),
            ),
            const SizedBox(height: 16),
            if (_fileName != null)
              Text('선택됨: ' + _fileName!, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 8),
            const Text('Step 2: 파일 선택/로드 준비', style: TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}