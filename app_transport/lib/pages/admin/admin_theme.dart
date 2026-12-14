import 'package:flutter/material.dart';
import '../../models/booking_model.dart';
import '../auth_widgets.dart';

/// Shared colour tokens for the admin dashboard. They extend the TripNest
/// palette (`kBlue`, `kLightBlue`, navy header gradient, light blue page
/// background) so the admin area feels like the same product as the traveler
/// app.
class AdminColors {
  AdminColors._();

  static const navy = Color(0xFF0F2D52);
  static const navyDeep = Color(0xFF0A1F3C);
  static const navyMid = Color(0xFF123C6B);
  static const blue = kBlue; // #187BCD
  static const sky = kLightBlue; // #5BC0EB
  static const ice = Color(0xFF8BD4FF);

  static const page = Color(0xFFEAF3FA);
  static const sheet = Color(0xFFF5F9FD);
  static const surface = Colors.white;
  static const border = Color(0xFFE3EDF6);
  static const field = Color(0xFFF3F8FC);

  static const ink = Color(0xFF16324A);
  static const inkSoft = Color(0xFF4E6B82);
  static const inkMuted = Color(0xFF8AA3B7);

  static const success = Color(0xFF1FA971);
  static const successSoft = Color(0xFFE2F7EE);
  static const warning = Color(0xFFF09819);
  static const warningSoft = Color(0xFFFFF2DF);
  static const danger = Color(0xFFE02850);
  static const dangerSoft = Color(0xFFFDE7EC);
  static const purple = Color(0xFF5B4BC4);
  static const purpleSoft = Color(0xFFEDEAFB);
  static const teal = Color(0xFF0D8A8A);
  static const tealSoft = Color(0xFFE0F4F4);
  static const orange = Color(0xFFE87832);
  static const gold = Color(0xFFD4A843);
  static const grey = Color(0xFF7B8FA3);
  static const greySoft = Color(0xFFEDF2F7);

  static const headerGradient = LinearGradient(
    colors: [Color(0xFF0A2244), Color(0xFF0F3159), Color(0xFF0A4E86)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const blueGradient = LinearGradient(
    colors: [Color(0xFF187BCD), Color(0xFF5BC0EB)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const promoGradient = LinearGradient(
    colors: [Color(0xFF0D6DB0), Color(0xFF61B5E6)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const sidebarGradient = LinearGradient(
    colors: [Color(0xFF0A2244), Color(0xFF0F3159), Color(0xFF0B3B6B)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const avatarPalette = <Color>[
    Color(0xFF187BCD),
    Color(0xFF5B4BC4),
    Color(0xFF0D8A8A),
    Color(0xFFE87832),
    Color(0xFFD4A843),
    Color(0xFFE02850),
  ];
}

class AdminShadows {
  AdminShadows._();

  static List<BoxShadow> get card => [
    BoxShadow(
      color: const Color(0xFF2C6B9E).withValues(alpha: 0.08),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> get soft => [
    BoxShadow(
      color: const Color(0xFF2C6B9E).withValues(alpha: 0.07),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get float => [
    BoxShadow(
      color: const Color(0xFF0F2D52).withValues(alpha: 0.20),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> glow(Color color) => [
    BoxShadow(
      color: color.withValues(alpha: 0.28),
      blurRadius: 14,
      offset: const Offset(0, 5),
    ),
  ];
}

// ── Booking status styling ───────────────────────────────────────────────────

Color bookingStatusColor(BookingStatus status) {
  switch (status) {
    case BookingStatus.pending:
      return AdminColors.warning;
    case BookingStatus.accepted:
      return AdminColors.purple;
    case BookingStatus.rejected:
      return AdminColors.danger;
    case BookingStatus.completed:
      return AdminColors.success;
    case BookingStatus.cancelled:
      return AdminColors.grey;
  }
}

Color bookingStatusSoft(BookingStatus status) {
  switch (status) {
    case BookingStatus.pending:
      return AdminColors.warningSoft;
    case BookingStatus.accepted:
      return AdminColors.purpleSoft;
    case BookingStatus.rejected:
      return AdminColors.dangerSoft;
    case BookingStatus.completed:
      return AdminColors.successSoft;
    case BookingStatus.cancelled:
      return AdminColors.greySoft;
  }
}

IconData bookingStatusIcon(BookingStatus status) {
  switch (status) {
    case BookingStatus.pending:
      return Icons.schedule_rounded;
    case BookingStatus.accepted:
      return Icons.verified_rounded;
    case BookingStatus.rejected:
      return Icons.block_rounded;
    case BookingStatus.completed:
      return Icons.check_circle_rounded;
    case BookingStatus.cancelled:
      return Icons.cancel_rounded;
  }
}

String bookingStatusLabel(BookingStatus status) {
  switch (status) {
    case BookingStatus.pending:
      return 'Pending';
    case BookingStatus.accepted:
      return 'Accepted';
    case BookingStatus.rejected:
      return 'Rejected';
    case BookingStatus.completed:
      return 'Completed';
    case BookingStatus.cancelled:
      return 'Cancelled';
  }
}

// ── Small formatting helpers ─────────────────────────────────────────────────

class AdminFormat {
  AdminFormat._();

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String date(DateTime value) {
    final d = value.toLocal();
    if (d.millisecondsSinceEpoch <= 0) return '—';
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  static String monthYear(DateTime value) {
    final d = value.toLocal();
    if (d.millisecondsSinceEpoch <= 0) return '—';
    return '${_months[d.month - 1]} ${d.year}';
  }

  static String greeting(DateTime now) {
    if (now.hour < 12) return 'Good morning';
    if (now.hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  static String initials(String name, {String fallback = 'A'}) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return fallback;
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts[1].substring(0, 1))
        .toUpperCase();
  }

  static Color avatarColor(String seed) {
    final value = seed.trim();
    if (value.isEmpty) return AdminColors.blue;
    var hash = 0;
    for (final code in value.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return AdminColors.avatarPalette[hash % AdminColors.avatarPalette.length];
  }

  static String travelers(int count) => '$count ${count == 1 ? 'traveler' : 'travelers'}';
}
