import 'package:domain/app_info/app_info.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appInfoRepositoryProvider = Provider<AppInfoRepository>(
  (ref) => throw StateError('AppInfoRepository must be provided by bootstrap'),
);

final appInfoProvider = Provider<AppInfo>((ref) => ref.watch(appInfoRepositoryProvider).getAppInfo());
