import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/router/app_router.dart';

class OnboardingItem {
  final String title;
  final String description;
  final String image;

  OnboardingItem({
    required this.title,
    required this.description,
    required this.image,
  });
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  final List<OnboardingItem> _items = [
    OnboardingItem(
      title: 'Save from anywhere.',
      description:
          'Save films, music, notes, and links from any app in one tap. Keep what matter, close the rest.',
      image: "assets/images/onboarding_img1.png",
    ),
    OnboardingItem(
      title: 'Sorted for you.',
      description:
          'Your links, notes, and screenshots stay neatly grouped so you can find them in seconds.',
      image: "assets/images/onboarding_img2.png",
    ),
    OnboardingItem(
      title: 'Keep or share.',
      description:
          'Your space stays privately on your device. When a collection is worth sharing, export it as a card.',
      image: "assets/images/onboarding_img3.png",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBG,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final item = _items[_currentIndex];
            final horizontalPadding = constraints.maxWidth * 0.06;
            final titleFontSize =
                (constraints.maxWidth * 0.1).clamp(28.0, 48.0).toDouble();
            final descriptionFontSize =
                (constraints.maxWidth * 0.045).clamp(14.0, 20.0).toDouble();

            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: constraints.maxHeight * 0.01,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => context.go(AppRoutes.welcome),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(40, 40),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Skip',
                        style: AppTypography.bodyMedium1.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: constraints.maxHeight * 0.012),
                  Text(
                    item.title,
                    textAlign: TextAlign.left,
                    style: AppTypography.headingLarge1.copyWith(
                      fontSize: titleFontSize,
                    ),
                  ),
                  SizedBox(height: constraints.maxHeight * 0.006),
                  Text(
                    item.description,
                    textAlign: TextAlign.left,
                    style: AppTypography.bodyMedium1.copyWith(
                      color: AppColors.textSecondaryDark,
                      fontSize: descriptionFontSize,
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (index) =>
                          setState(() => _currentIndex = index),
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        return LayoutBuilder(
                          builder: (context, imageConstraints) => Center(
                            child: Image.asset(
                              item.image,
                              width: constraints.maxWidth * 0.75,
                              height: imageConstraints.maxHeight,
                              fit: BoxFit.contain,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: List.generate(
                          _items.length,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: EdgeInsets.only(
                              right: index == _items.length - 1 ? 0 : 4,
                            ),
                            width: _currentIndex == index ? 20 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _currentIndex == index
                                  ? AppColors.scrim
                                  : const Color(0xFF8D97AA),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            switchInCurve: Curves.elasticOut,
                            switchOutCurve: Curves.elasticIn,
                            transitionBuilder: (child, animation) =>
                                SizeTransition(
                              axis: Axis.horizontal,
                              sizeFactor: animation,
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            ),
                            child: _currentIndex > 0
                                ? IconButton(
                                    key: const ValueKey('previous'),
                                    tooltip: 'Previous',
                                    icon: const Icon(Icons.arrow_back_rounded),
                                    onPressed: () {
                                      _pageController.previousPage(
                                        duration:
                                            const Duration(milliseconds: 400),
                                        curve: Curves.easeInOutSine,
                                      );
                                    },
                                    style: const ButtonStyle(
                                      backgroundColor: WidgetStatePropertyAll(
                                        AppColors.scrim,
                                      ),
                                      foregroundColor:
                                          WidgetStatePropertyAll(Colors.white),
                                      shape: WidgetStatePropertyAll(
                                        CircleBorder(),
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey('no-previous'),
                                  ),
                          ),
                          IconButton(
                            tooltip: _currentIndex < _items.length - 1
                                ? 'Next'
                                : 'Get started',
                            icon: const Icon(Icons.arrow_forward_rounded),
                            onPressed: () {
                              if (_currentIndex < _items.length - 1) {
                                _pageController.nextPage(
                                  duration: const Duration(milliseconds: 400),
                                  curve: Curves.easeInOutCubic,
                                );
                              } else {
                                context.go(AppRoutes.welcome);
                              }
                            },
                            style: const ButtonStyle(
                              backgroundColor:
                                  WidgetStatePropertyAll(AppColors.scrim),
                              foregroundColor:
                                  WidgetStatePropertyAll(Colors.white),
                              shape: WidgetStatePropertyAll(CircleBorder()),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
