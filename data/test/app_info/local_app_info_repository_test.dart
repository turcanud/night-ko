import 'package:data/app_info/local_app_info_repository.dart';
import 'package:test/test.dart';

void main() {
  test('loads app info from local configuration', () {
    final repository = LocalAppInfoRepository(appName: 'Night KO');

    expect(repository.getAppInfo().name, 'Night KO');
  });
}
