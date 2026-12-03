import 'package:domain/app_info/app_info.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/flavors.dart';
import '../providers/app_info_provider.dart';

class MyHomePage extends ConsumerWidget {
  const MyHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appInfo = ref.watch(appInfoProvider);

    return Scaffold(
      appBar: AppBar(title: Text(appInfo.name)),
      body: Center(child: Text('Hello ${appInfo.name}')),
    );
  }
}

@Preview(name: 'Home page')
Widget homePagePreview() => ProviderScope(
  overrides: [appInfoProvider.overrideWithValue(AppInfo(name: F.title))],
  child: const MyHomePage(),
);
