import 'package:flutter/material.dart';
import 'dart:async';

import 'package:unitool_app/core/helpers/cache_helper.dart';
import 'package:unitool_app/core/theme/app_color.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  // أنيميشن للوجو (ظهور بس)
  late Animation<double> _logoFadeAnimation;

  // أنيميشن لاسم التطبيق (بيتحرك سيكة من تحت لفوق وهو بيظهر)
  late Animation<double> _textFadeAnimation;
  late Animation<Offset> _textSlideAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000), // مدة هادية وسريعة
    );

    // 1. الأيقونة تظهر أولاً في أول نصف ثانية بنعومة
    _logoFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
      ),
    );

    // 2. اسم التطبيق يبدأ يظهر بعد ما الأيقونة تبان (تأثير التتابع المريح)
    _textFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.4, 0.8, curve: Curves.easeIn),
      ),
    );

    // 3. حركة الـ Slide الهادية جداً لاسم التطبيق (بيتحرك مسافة صغيرة قوي لفوق)
    _textSlideAnimation =
        Tween<Offset>(begin: const Offset(0.0, 0.2), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.4, 0.9, curve: Curves.easeOutCubic),
          ),
        );
    // تشغيل الأنيميشن
    _controller.forward();

    // الـ Logic الأصلي بتاعك ثابت ومستقر
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        bool visited = CacheHelper.getData(key: 'onBoardingVisited') ?? false;

        if (visited) {
          Navigator.pushReplacementNamed(context, '/authGate');
        } else {
          Navigator.pushReplacementNamed(context, '/onboarding');
        }
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // خلفية سادة بلون التطبيق الأساسي الفخم (هادية تماماً ومريحة للعين)
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // ظهور اللوجو أولاً بنعومة وثبات
            FadeTransition(
              opacity: _logoFadeAnimation,
              child: Image.asset(
                'assets/images/logo.png',
                width: 140, // حجم أصغر سيكة عشان يدي إيحاء الـ Minimalism الشيك
              ),
            ),
            // ظهور اسم التطبيق بتأثير الـ Slide & Fade المتتابع
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return FractionalTranslation(
                  translation: _textSlideAnimation.value,
                  child: FadeTransition(
                    opacity: _textFadeAnimation,
                    child: Text(
                      'UniTool', // اسم تطبيقك الجميل
                      style: TextStyle(
                        color: AppColors.secondary,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Cairo',
                        letterSpacing: 1.5, // مسافة بين الحروف بتدي مظهر فخم
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
