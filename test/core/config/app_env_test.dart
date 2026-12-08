import 'package:drillvy/app/env_banner_widget.dart';
import 'package:drillvy/core/config/app_env.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('environment values determine equality', () {
    const dev = AppEnv(
      name: 'dev',
      appNameSuffix: ' DEV',
      showDebugTools: true,
    );
    const anotherDev = AppEnv(
      name: 'dev',
      appNameSuffix: ' DEV',
      showDebugTools: true,
    );
    const prod = AppEnv(name: 'prod', appNameSuffix: '', showDebugTools: false);
    expect(dev, anotherDev);
    expect(dev, isNot(prod));
  });

  test('reads dev, staging and prod values', () {
    final defaultEnv = AppEnv.fromEnvironment();
    expect(defaultEnv.name, 'dev');
    expect(defaultEnv.appNameSuffix, ' DEV');
    expect(defaultEnv.showDebugTools, isTrue);
    expect(defaultEnv.isProd, isFalse);

    const staging = AppEnv(
      name: 'staging',
      appNameSuffix: ' STG',
      showDebugTools: true,
    );
    expect(staging.name, 'staging');
    expect(staging.appNameSuffix, ' STG');
    expect(staging.showDebugTools, isTrue);
    expect(staging.isProd, isFalse);

    const prod = AppEnv(name: 'prod', appNameSuffix: '', showDebugTools: false);
    expect(prod.name, 'prod');
    expect(prod.appNameSuffix, '');
    expect(prod.showDebugTools, isFalse);
    expect(prod.isProd, isTrue);
  });

  testWidgets('prod hides the banner and debug tools', (tester) async {
    const prod = AppEnv(name: 'prod', appNameSuffix: '', showDebugTools: false);

    expect(prod.isProd, isTrue);
    expect(prod.showDebugTools, isFalse);

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: EnvBannerWidget(env: prod, child: Text('body')),
      ),
    );

    expect(find.text('body'), findsOneWidget);
    expect(find.byType(Banner), findsNothing);
  });

  testWidgets('env banner shows STG in staging and nothing in prod', (
    tester,
  ) async {
    const staging = AppEnv(
      name: 'staging',
      appNameSuffix: ' STG',
      showDebugTools: true,
    );

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: EnvBannerWidget(env: staging, child: Text('body')),
      ),
    );

    final banner = tester.widget<Banner>(find.byType(Banner));
    expect(banner.message, 'STG');
    expect(banner.location, BannerLocation.topEnd);

    const prod = AppEnv(name: 'prod', appNameSuffix: '', showDebugTools: false);

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: EnvBannerWidget(env: prod, child: Text('body')),
      ),
    );

    expect(find.byType(Banner), findsNothing);
    expect(find.text('body'), findsOneWidget);
  });
}
