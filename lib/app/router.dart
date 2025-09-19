import 'package:go_router/go_router.dart';
import '../features/editor/presentation/pages/editor_page.dart';

final router = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, __) => const EditorPage(),
    ),
  ],
);
