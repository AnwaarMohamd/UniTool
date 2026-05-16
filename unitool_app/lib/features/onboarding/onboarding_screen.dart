import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:unitool_app/core/helpers/cache_helper.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_spacing.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
import 'package:animate_do/animate_do.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();

  int currentIndex = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void nextPage() async {
    if (currentIndex == onboardingPages.length - 1) {
      await CacheHelper.saveData(key: 'onBoardingVisited', value: true);

      Navigator.pushReplacementNamed(context, '/login');
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xffF7FBFB), Color(0xffEAF7F7)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),

        child: SafeArea(
          child: Column(
            children: [
              /// Skip
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: TextButton(
                    onPressed: () async {
                      await CacheHelper.saveData(
                        key: 'onBoardingVisited',
                        value: true,
                      );

                      Navigator.pushReplacementNamed(context, '/login');
                    },
                    child: Text(
                      "Skip",
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),

              /// Pages
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: onboardingPages.length,

                  onPageChanged: (index) {
                    setState(() {
                      currentIndex = index;
                    });
                  },

                  itemBuilder: (context, index) {
                    final item = onboardingPages[index];

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),

                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          /// Lottie
                          FadeIn(
                            duration: const Duration(milliseconds: 800),

                            child: Lottie.asset(item.lottie, height: 320),
                          ),
                          AppSpacing.verticalS32,

                          /// Title
                          FadeInUp(
                            duration: const Duration(milliseconds: 600),

                            child: Text(
                              item.title,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.heading1.copyWith(
                                fontSize: 30,
                              ),
                            ),
                          ),

                          AppSpacing.verticalS16,

                          /// Description
                          FadeInUp(
                            delay: const Duration(milliseconds: 200),
                            duration: const Duration(milliseconds: 700),

                            child: Text(
                              item.description,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyLarge.copyWith(
                                height: 1.7,
                                fontSize: 15,
                                color: AppColors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              /// Bottom Area
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 30,
                ),

                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    /// Indicator
                    SmoothPageIndicator(
                      controller: _controller,
                      count: onboardingPages.length,

                      effect: ExpandingDotsEffect(
                        activeDotColor: AppColors.primary,
                        dotColor: Colors.grey.shade300,
                        dotHeight: 8,
                        dotWidth: 8,
                        expansionFactor: 4,
                      ),
                    ),

                    /// Button
                    GestureDetector(
                      onTap: nextPage,

                      child: Container(
                        height: 60,
                        width: 60,

                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),

                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(.3),
                              blurRadius: 15,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),

                        child: Icon(
                          currentIndex == onboardingPages.length - 1
                              ? Icons.check_rounded
                              : Icons.arrow_forward_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final List<OnboardingModel> onboardingPages = [
  OnboardingModel(
    title: "Your Tools Have Value",
    description:
        "Turn unused engineering tools into income and help other students build smarter.",
    lottie: "assets/lotties/uniTools.json",
  ),

  OnboardingModel(
    title: "Borrow What You Need",
    description:
        "Access expensive kits, devices, and lab tools without paying full price.",
    lottie: "assets/lotties/rent.json",
  ),

  OnboardingModel(
    title: "Graduate Smarter",
    description:
        "Save money, reduce waste, and make your graduation journey easier with UniTool.",
    lottie: "assets/lotties/savingMoney.json",
  ),
];

//model
class OnboardingModel {
  final String title;
  final String description;
  final String lottie;

  OnboardingModel({
    required this.title,
    required this.description,
    required this.lottie,
  });
}
