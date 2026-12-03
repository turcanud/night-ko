import 'package:domain/app_info/app_info.dart';

final class LocalAppInfoRepository implements AppInfoRepository {
  const LocalAppInfoRepository({required this.appName});

  final String appName;

  @override
  AppInfo getAppInfo() => AppInfo(name: appName);
}
