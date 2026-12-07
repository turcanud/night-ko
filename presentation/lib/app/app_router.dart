import 'package:go_router/go_router.dart';

import '../features/home/presentation/pages/main_shell.dart';
import 'session_gate.dart';

GoRouter createAppRouter() => GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SessionGate()),
    GoRoute(
      path: '/events/:id',
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        return id == null ? const SessionGate() : MainShell(eventId: id);
      },
    ),
  ],
);
