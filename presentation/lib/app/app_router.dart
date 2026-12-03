import 'package:go_router/go_router.dart';

import '../features/home/presentation/pages/my_home_page.dart';

GoRouter createAppRouter() => GoRouter(
  routes: [GoRoute(path: '/', builder: (context, state) => const MyHomePage())],
);
