import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:fin_trace/core/constants/app_strings.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingPage> _pages = [
    _OnboardingPage(
      icon: Icons.trending_up_rounded,
      color: AppColors.primaryColor,
      title: AppStrings.welcomeTitle1,
      description: AppStrings.welcomeDesc1,
      illustration: _IllustrationType.finance,
    ),
    _OnboardingPage(
      icon: Icons.receipt_long_rounded,
      color: AppColors.secondaryColor,
      title: AppStrings.welcomeTitle2,
      description: AppStrings.welcomeDesc2,
      illustration: _IllustrationType.transactions,
    ),
    _OnboardingPage(
      icon: Icons.pie_chart_rounded,
      color: AppColors.infoColor,
      title: AppStrings.welcomeTitle3,
      description: AppStrings.welcomeDesc3,
      illustration: _IllustrationType.analytics,
    ),
    _OnboardingPage(
      icon: Icons.phone_android_rounded,
      color: AppColors.secondaryColor,
      title: AppStrings.welcomeTitle4,
      description: AppStrings.welcomeDesc4,
      illustration: _IllustrationType.mobileMoney,
    ),
    _OnboardingPage(
      icon: Icons.shield_rounded,
      color: AppColors.primaryColor,
      title: AppStrings.welcomeTitle5,
      description: AppStrings.welcomeDesc5,
      illustration: _IllustrationType.security,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToLogin() {
    context.push('/login');
  }

  void _goToSignup() {
    context.push('/signup');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Logo and Skip button row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Logo
                  Image.asset(
                    'assets/images/logo.png',
                    height: 40,
                    fit: BoxFit.contain,
                  ),
                  // Skip button
                  TextButton(
                    onPressed: _goToLogin,
                    child: Text(
                      AppStrings.skip,
                      style: TextStyle(
                        color: AppColors.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Page content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  return _buildPageContent(page, isDark);
                },
              ),
            ),

            // Page indicators
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pages.length, (index) {
                  final isActive = _currentPage == index;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: isActive ? 32 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isActive
                          ? _pages[index].color
                          : (isDark ? AppColors.grey600 : AppColors.grey300),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),

            // Navigation buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  // Next / Get Started button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_currentPage < _pages.length - 1) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeInOut,
                          );
                        } else {
                          _goToSignup();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _currentPage == _pages.length - 1
                            ? AppColors.primaryColor
                            : _pages[_currentPage].color,
                        foregroundColor: AppColors.white,
                        elevation: 2,
                        shadowColor: _pages[_currentPage].color.withValues(
                          alpha: 0.4,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _currentPage < _pages.length - 1
                                ? AppStrings.next
                                : AppStrings.getStarted,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                            ),
                          ),
                          if (_currentPage == _pages.length - 1) ...[
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 20),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Login link
                  InkWell(
                    onTap: _goToLogin,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 16,
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 2,
                        children: [
                          Text(
                            AppStrings.alreadyHaveAccount,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          Text(
                            AppStrings.login,
                            style: TextStyle(
                              color: AppColors.primaryColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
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

  Widget _buildPageContent(_OnboardingPage page, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Illustration
            Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                color: page.color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: _buildIllustration(
                  page.illustration,
                  page.color,
                  isDark,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Icon badge
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: page.color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(page.icon, size: 32, color: page.color),
            ),
            const SizedBox(height: 16),

            // Title
            Text(
              page.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.white : AppColors.grey900,
              ),
            ),
            const SizedBox(height: 12),

            // Description
            Text(
              page.description,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: isDark ? const Color(0xFFB0B0B0) : AppColors.grey600,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildIllustration(_IllustrationType type, Color color, bool isDark) {
    final iconColor = isDark ? AppColors.white : color;
    final bgAlpha = isDark ? 0.3 : 0.2;

    switch (type) {
      case _IllustrationType.finance:
        return Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.show_chart, size: 80, color: iconColor),
            Positioned(
              bottom: 30,
              left: 30,
              child: Icon(
                Icons.account_balance_wallet,
                size: 28,
                color: color.withValues(alpha: bgAlpha + 0.4),
              ),
            ),
            Positioned(
              top: 30,
              right: 30,
              child: Icon(
                Icons.savings,
                size: 28,
                color: color.withValues(alpha: bgAlpha + 0.4),
              ),
            ),
          ],
        );
      case _IllustrationType.transactions:
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.arrow_upward, size: 36, color: AppColors.successColor),
            const SizedBox(height: 8),
            Icon(Icons.arrow_downward, size: 36, color: AppColors.errorColor),
            const SizedBox(height: 8),
            Icon(Icons.swap_horiz, size: 36, color: iconColor),
          ],
        );
      case _IllustrationType.analytics:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _buildBar(40, AppColors.primaryColor.withValues(alpha: 0.5)),
            const SizedBox(width: 8),
            _buildBar(65, AppColors.secondaryColor.withValues(alpha: 0.7)),
            const SizedBox(width: 8),
            _buildBar(50, AppColors.infoColor.withValues(alpha: 0.6)),
            const SizedBox(width: 8),
            _buildBar(80, color),
          ],
        );
      case _IllustrationType.mobileMoney:
        return Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.phone_android, size: 60, color: iconColor),
            Positioned(
              bottom: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.successColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.check,
                  size: 16,
                  color: AppColors.white,
                ),
              ),
            ),
          ],
        );
      case _IllustrationType.security:
        return Icon(Icons.shield, size: 80, color: iconColor);
    }
  }

  Widget _buildBar(double height, Color color) {
    return Container(
      width: 24,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

enum _IllustrationType {
  finance,
  transactions,
  analytics,
  mobileMoney,
  security,
}

class _OnboardingPage {
  final IconData icon;
  final Color color;
  final String title;
  final String description;
  final _IllustrationType illustration;

  const _OnboardingPage({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
    required this.illustration,
  });
}
