import 'package:flutter/material.dart';

import '../core/config/app_env.dart';

class EnvBannerWidget extends StatelessWidget {
  const EnvBannerWidget({required this.env, required this.child, super.key});

  final AppEnv env;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (env.isProd) return child;
    return Banner(
      message: env.name == 'staging' ? 'STG' : 'DEV',
      location: BannerLocation.topEnd,
      child: child,
    );
  }
}
