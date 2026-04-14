import 'package:flutter/material.dart';
import 'package:unitool_app/core/theme/app_color.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  final List<Map<String, String>> onboardingData = [
    {
      "title": "Share Tools",
      "desc": "Lend your unused lab kits and earn money.",
      "img": "assets/images/onboarding1.png",
    },
    {
      "title": "Rent Easily",
      "desc": "Access expensive engineering tools for a fraction of the price.",
      "img": "assets/images/onboarding2.png",
    },
    {
      "title": "Save Money",
      "desc": "Smart spending for a smarter graduation.",
      "img": "assets/images/onboarding3.png",
    },
  ];

  @override
  void dispose() {
    _pageController.dispose(); // مهم جدًا
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            /// الصفحات
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _currentIndex = index);
                },
                itemCount: onboardingData.length,
                itemBuilder: (context, index) => onboardingContent(
                  title: onboardingData[index]['title']!,
                  desc: onboardingData[index]['desc']!,
                  image: onboardingData[index]['img']!,
                ),
              ),
            ),

            /// الجزء السفلي (الأزرار)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  /// Skip
                  TextButton(
                    onPressed: () {
                      Navigator.pushReplacementNamed(context, '/login');
                    },
                    child: const Text("Skip"),
                  ),

                  /// Dots
                  Row(
                    children: List.generate(
                      onboardingData.length,
                      (index) => buildDot(index),
                    ),
                  ),

                  /// Next / Done
                  FloatingActionButton(
                    backgroundColor: AppColors.primary,
                    onPressed: () {
                      if (_currentIndex == onboardingData.length - 1) {
                        Navigator.pushReplacementNamed(context, '/login');
                      } else {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.ease,
                        );
                      }
                    },
                    child: Icon(
                      _currentIndex == onboardingData.length - 1
                          ? Icons.check
                          : Icons.arrow_forward,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget onboardingContent({
    required String title,
    required String desc,
    required String image,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(
          image,
          height: 300,
          errorBuilder: (context, error, stackTrace) {
            return const Icon(Icons.error, size: 100); // لو الصورة بايظة
          },
        ),
        const SizedBox(height: 30),
        Text(
          title,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 15),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            desc,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ),
      ],
    );
  }

  Widget buildDot(int index) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(right: 5),
      height: 8,
      width: _currentIndex == index ? 24 : 8,
      decoration: BoxDecoration(
        color: _currentIndex == index ? AppColors.primary : Colors.grey,
        borderRadius: BorderRadius.circular(5),
      ),
    );
  }
}
