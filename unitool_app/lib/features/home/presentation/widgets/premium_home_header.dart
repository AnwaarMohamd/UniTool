import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unitool_app/core/theme/app_color.dart';
import 'package:unitool_app/core/theme/app_text_styles.dart';
import 'package:unitool_app/features/notifications/data/notification_repository.dart';

class PremiumHomeHeader extends StatefulWidget {
  const PremiumHomeHeader({
    super.key,
    this.onSearchChanged,
    this.onNotificationsTap,
    this.onFilterTap,
  });

  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onFilterTap;

  @override
  State<PremiumHomeHeader> createState() => _PremiumHomeHeaderState();
}

class _PremiumHomeHeaderState extends State<PremiumHomeHeader>
    with SingleTickerProviderStateMixin {
  late AnimationController _gradientAnimationController;
  late Animation<double> _gradientAnimation;
  final NotificationRepository _notificationRepository =
      NotificationRepository();

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good Morning';
    } else if (hour < 17) {
      return 'Hello';
    } else {
      return 'Good Evening';
    }
  }

  String _getEmoji() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return '☀️';
    } else if (hour < 17) {
      return '👋';
    } else {
      return '🌙';
    }
  }

  String _getUserName() {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return 'User';

    // Try to get full name from user metadata
    final fullName = user.userMetadata?['full_name']?.toString();
    if (fullName != null && fullName.isNotEmpty) {
      return fullName.split(' ').first; // Get first name only
    }

    // Fallback to email prefix
    final email = user.email ?? '';
    if (email.isNotEmpty) {
      return email.split('@').first;
    }

    return 'User';
  }

  @override
  void initState() {
    super.initState();
    _gradientAnimationController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _gradientAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _gradientAnimationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _gradientAnimationController.dispose();
    super.dispose();
  }

  Future<void> _onNotificationsTap() async {
    // Navigate to notifications screen and wait for result
    await Navigator.pushNamed(context, '/notifications');
  }

  @override
  Widget build(BuildContext context) {
    final greeting = _getGreeting();
    _getEmoji();

    return Container(
      padding: const EdgeInsets.only(top: 30, left: 24, right: 24, bottom: 30),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.secondary],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(35),
          bottomRight: Radius.circular(35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Inline Greeting with Username
                    FadeInDown(
                      duration: const Duration(milliseconds: 800),
                      child: RichText(
                        text: TextSpan(
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: Colors.white70,
                            fontSize: 15,
                          ),
                          children: [
                            TextSpan(text: '$greeting, '),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.baseline,
                              baseline: TextBaseline.alphabetic,
                              child: _HomeUserNameText(
                                fallbackName: _getUserName(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Animated Gradient UniTool Title
                    FadeInUp(
                      duration: const Duration(milliseconds: 800),
                      delay: const Duration(milliseconds: 200),
                      child: AnimatedBuilder(
                        animation: _gradientAnimation,
                        builder: (context, child) {
                          return ShaderMask(
                            shaderCallback: (bounds) {
                              return LinearGradient(
                                colors: const [
                                  AppColors.primary,
                                  AppColors.white,
                                  AppColors.accent,
                                  AppColors.white,
                                  AppColors.primary,
                                ],
                                stops: [
                                  _gradientAnimation.value * 0.3,
                                  _gradientAnimation.value * 0.5,
                                  _gradientAnimation.value * 0.7,
                                  _gradientAnimation.value * 0.9,
                                  _gradientAnimation.value,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ).createShader(bounds);
                            },
                            child: Text(
                              'UniTool Marketplace',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              // Notification Bell with Pulse Animation
              FadeInRight(
                duration: const Duration(milliseconds: 800),
                delay: const Duration(milliseconds: 300),
                child: _buildNotificationIcon(),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Search Bar
          _buildSearchBar(),
        ],
      ),
    );
  }

  Widget _buildNotificationIcon() {
    return StreamBuilder<int>(
      stream: _notificationRepository.watchUnreadCount(),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data ?? 0;

        return AnimatedScale(
          scale: unreadCount > 0 ? 1.05 : 1.0,
          duration: const Duration(milliseconds: 1500),
          curve: Curves.easeInOut,
          child: InkWell(
            onTap: _onNotificationsTap,
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        unreadCount > 9 ? '9+' : unreadCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 55,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: TextField(
        onChanged: widget.onSearchChanged,
        decoration: InputDecoration(
          hintText: "Search for tools, books...",
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
          prefixIcon: const Icon(Icons.search, color: AppColors.primary),
          suffixIcon: InkWell(
            onTap: widget.onFilterTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.tune_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }
}

class _HomeUserNameText extends StatelessWidget {
  const _HomeUserNameText({required this.fallbackName});

  final String fallbackName;

  String _firstNameFrom(String? fullName) {
    final trimmed = fullName?.trim();
    if (trimmed == null || trimmed.isEmpty) return fallbackName;
    return trimmed.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      return _NameText(name: fallbackName);
    }

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: supabase
          .from('profiles')
          .stream(primaryKey: ['id'])
          .eq('id', userId),
      builder: (context, snapshot) {
        final profile = snapshot.data?.isNotEmpty == true
            ? snapshot.data!.first
            : null;
        return _NameText(
          name: _firstNameFrom(profile?['full_name']?.toString()),
        );
      },
    );
  }
}

class _NameText extends StatelessWidget {
  const _NameText({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Text(
      name,
      style: const TextStyle(
        color: AppColors.accent,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
