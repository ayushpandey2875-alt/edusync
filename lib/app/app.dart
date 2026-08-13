import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/presentation/login_page.dart';

class EduSyncApp extends StatelessWidget {
  const EduSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SHNRGIC',
      theme: AppTheme.lightTheme,
      themeMode: ThemeMode.light,
      home: const LoginPage(),
      builder: (context, child) {
        // System font-scaling ko clamp karta hai taaki accessibility
        // settings se dashboard ke fixed-height cards overflow na ho,
        // lekin text thoda accessible bhi rahe.
        final scaler = MediaQuery.of(context).textScaler;
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scaler.scale(1).clamp(0.9, 1.2)),
          ),
          child: child!,
        );
      },
    );
  }
}
