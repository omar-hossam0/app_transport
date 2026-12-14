import 'package:flutter/material.dart';
import 'page_transition.dart';

/// Navigation helper with one consistent, smooth transition system for the
/// whole app.
class SmoothNavigation {
  SmoothNavigation._();

  /// Push a page with the standard horizontal slide transition.
  static Future<T?> slideRight<T>(
    BuildContext context,
    WidgetBuilder pageBuilder, {
    String routeName = '',
    Duration duration = PageTransition.defaultDuration,
    bool rootNavigator = false,
  }) {
    return Navigator.of(context, rootNavigator: rootNavigator).push<T>(
      PageTransition.slideInRight<T>(
        builder: pageBuilder,
        settings: routeName,
        duration: duration,
      ),
    );
  }

  /// Push a page with a bottom-up slide transition.
  static Future<T?> slideUp<T>(
    BuildContext context,
    WidgetBuilder pageBuilder, {
    String routeName = '',
    Duration duration = PageTransition.defaultDuration,
    bool rootNavigator = false,
  }) {
    return Navigator.of(context, rootNavigator: rootNavigator).push<T>(
      PageTransition.slideInUp<T>(
        builder: pageBuilder,
        settings: routeName,
        duration: duration,
      ),
    );
  }

  /// Push a page with a fade + subtle scale transition.
  static Future<T?> fade<T>(
    BuildContext context,
    WidgetBuilder pageBuilder, {
    String routeName = '',
    Duration duration = const Duration(milliseconds: 320),
    bool rootNavigator = false,
  }) {
    return Navigator.of(context, rootNavigator: rootNavigator).push<T>(
      PageTransition.fadeScale<T>(
        builder: pageBuilder,
        settings: routeName,
        duration: duration,
      ),
    );
  }

  /// Push a page with a zoom transition.
  static Future<T?> zoomIn<T>(
    BuildContext context,
    WidgetBuilder pageBuilder, {
    String routeName = '',
    Duration duration = const Duration(milliseconds: 280),
    bool rootNavigator = false,
  }) {
    return Navigator.of(context, rootNavigator: rootNavigator).push<T>(
      PageTransition.zoomIn<T>(
        builder: pageBuilder,
        settings: routeName,
        duration: duration,
      ),
    );
  }

  /// Push a page with a rotate transition.
  static Future<T?> rotateIn<T>(
    BuildContext context,
    WidgetBuilder pageBuilder, {
    String routeName = '',
    Duration duration = const Duration(milliseconds: 320),
    bool rootNavigator = false,
  }) {
    return Navigator.of(context, rootNavigator: rootNavigator).push<T>(
      PageTransition.rotateIn<T>(
        builder: pageBuilder,
        settings: routeName,
        duration: duration,
      ),
    );
  }

  /// Route used for full-screen resets (splash → home/admin/sign-in, logout).
  static Route<T> fadeRoute<T>(
    Widget page, {
    Duration duration = const Duration(milliseconds: 320),
  }) {
    return PageTransition.fadeScale<T>(
      builder: (_) => page,
      duration: duration,
    );
  }

  /// Clears the navigation stack and shows [page] with a smooth fade.
  static Future<T?> resetTo<T>(
    BuildContext context,
    Widget page, {
    bool rootNavigator = true,
    Duration duration = const Duration(milliseconds: 320),
  }) {
    return Navigator.of(context, rootNavigator: rootNavigator)
        .pushAndRemoveUntil<T>(fadeRoute<T>(page, duration: duration), (_) => false);
  }

  /// Replace the current page with a horizontal slide.
  static Future<T?> replaceWith<T>(
    BuildContext context,
    WidgetBuilder pageBuilder, {
    String routeName = '',
    Duration duration = PageTransition.defaultDuration,
    bool rootNavigator = false,
  }) {
    return Navigator.of(
      context,
      rootNavigator: rootNavigator,
    ).pushReplacement<T, void>(
      PageTransition.slideInRight<T>(
        builder: pageBuilder,
        settings: routeName,
        duration: duration,
      ),
    );
  }

  /// Pop with the route's reverse transition.
  static void pop<T>(BuildContext context, [T? result]) {
    Navigator.of(context).pop<T>(result);
  }
}
