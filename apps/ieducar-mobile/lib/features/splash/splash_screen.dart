import 'package:flutter/material.dart';

import '../../core/brand.dart';
import '../../core/theme.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppBrand.foam,
              IEducarTheme.canvas,
              AppBrand.mint,
            ],
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BrandMark(size: 88),
              SizedBox(height: 20),
              Text(
                AppBrand.name,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: IEducarTheme.ink,
                ),
              ),
              SizedBox(height: 6),
              Text(
                AppBrand.tagline,
                style: TextStyle(color: IEducarTheme.inkSoft, fontWeight: FontWeight.w500),
              ),
              SizedBox(height: 28),
              SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
