import 'package:flutter/material.dart';

/// Unified, GPU-friendly page transitions used across the whole app.
///
/// All transitions are short (≈280–320ms), rely only on opacity + transform
/// (no expensive blur/filter passes) and share the same easing so navigation
/// feels consistent and smooth on every screen.
class PageTransition {
  PageTransition._();

  static const Duration defaultDuration = Duration(milliseconds: 300);
  static const Duration reverseDuration = Duration(milliseconds: 240);

  /// Fade + subtle scale — used for auth flows and full-screen resets.
  static PageRoute<T> fadeScale<T>({
    required WidgetBuilder builder,
    String settings = '',
    Duration duration = const Duration(milliseconds: 320),
  }) {
    return PageRouteBuilder<T>(
      settings: RouteSettings(name: settings),
      transitionDuration: duration,
      reverseTransitionDuration: reverseDuration,
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.985, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Standard horizontal push transition (iOS-like slide + light fade).
  static PageRoute<T> slideInRight<T>({
    required WidgetBuilder builder,
    String settings = '',
    Duration duration = defaultDuration,
  }) {
    return PageRouteBuilder<T>(
      settings: RouteSettings(name: settings),
      transitionDuration: duration,
      reverseTransitionDuration: reverseDuration,
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.14, 0),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.7, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Bottom-up transition (booking detail pages, sheets opened as pages).
  static PageRoute<T> slideInUp<T>({
    required WidgetBuilder builder,
    String settings = '',
    Duration duration = defaultDuration,
  }) {
    return PageRouteBuilder<T>(
      settings: RouteSettings(name: settings),
      transitionDuration: duration,
      reverseTransitionDuration: reverseDuration,
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.06),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.7, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Fade + subtle scale (kept for backwards compatibility).
  static PageRoute<T> zoomIn<T>({
    required WidgetBuilder builder,
    String settings = '',
    Duration duration = const Duration(milliseconds: 280),
  }) {
    return PageRouteBuilder<T>(
      settings: RouteSettings(name: settings),
      transitionDuration: duration,
      reverseTransitionDuration: reverseDuration,
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.6, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Rotate + Fade transition (available for demos/examples).
  static PageRoute<T> rotateIn<T>({
    required WidgetBuilder builder,
    String settings = '',
    Duration duration = const Duration(milliseconds: 320),
  }) {
    return PageRouteBuilder<T>(
      settings: RouteSettings(name: settings),
      transitionDuration: duration,
      reverseTransitionDuration: reverseDuration,
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return RotationTransition(
          turns: Tween<double>(begin: -0.06, end: 0.0).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: FadeTransition(opacity: curved, child: child),
          ),
        );
      },
    );
  }
}

/// Smooth animated switcher for switching between widgets.
class AnimatedPageSwitcher extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final Duration reverseDuration;
  final Curve switchInCurve;
  final Curve switchOutCurve;
  final int? animationKey;

  const AnimatedPageSwitcher({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 280),
    this.reverseDuration = const Duration(milliseconds: 200),
    this.switchInCurve = Curves.easeOutCubic,
    this.switchOutCurve = Curves.easeInCubic,
    this.animationKey,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      reverseDuration: reverseDuration,
      switchInCurve: switchInCurve,
      switchOutCurve: switchOutCurve,
      transitionBuilder: (child, animation) {
        return _buildTransition(child, animation);
      },
      child: KeyedSubtree(key: ValueKey<int?>(animationKey), child: child),
    );
  }

  Widget _buildTransition(Widget child, Animation<double> animation) {
    return FadeTransition(
      opacity: animation.drive(CurveTween(curve: switchInCurve)),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.03, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: switchInCurve)),
        child: child,
      ),
    );
  }
}
