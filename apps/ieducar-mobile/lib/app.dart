import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/brand.dart';
import 'core/router.dart';
import 'core/theme.dart';

class IEducarApp extends ConsumerWidget {
  const IEducarApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: AppBrand.name,
      debugShowCheckedModeBanner: false,
      theme: IEducarTheme.light,
      routerConfig: router,
    );
  }
}
