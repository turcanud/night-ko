final class AppInfo {
  const AppInfo({required this.name});

  final String name;
}

abstract interface class AppInfoRepository {
  AppInfo getAppInfo();
}
