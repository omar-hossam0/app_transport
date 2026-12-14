import 'package:flutter/material.dart';
import '../../../models/user_model.dart';
import '../admin_theme.dart';
import '../../auth_widgets.dart';

/// Shared navy hero header used by all three admin tabs. It keeps the
/// TripNest brand row (logo, bell, avatar) consistent while letting each tab
/// supply its own title, subtitle, emblem and optional primary action.
class AdminHeroHeader extends StatelessWidget {
  final UserModel user;
  final String title;
  final String subtitle;
  final IconData emblemIcon;
  final int pendingCount;
  final VoidCallback onAvatarTap;
  final VoidCallback onBellTap;
  final Widget? action;

  const AdminHeroHeader({
    super.key,
    required this.user,
    required this.title,
    required this.subtitle,
    required this.emblemIcon,
    required this.onAvatarTap,
    required this.onBellTap,
    this.pendingCount = 0,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
          Positioned(
            right: -52,
            top: -46,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: -26,
            bottom: -64,
            child: Container(
              width: 236,
              height: 150,
              decoration: BoxDecoration(
                color: const Color(0xFF65B3E3).withValues(alpha: 0.20),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(170),
                  topRight: Radius.circular(110),
                ),
              ),
            ),
          ),
          Positioned(
            left: -64,
            bottom: -96,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                color: AdminColors.sky.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(18, topPad + 10, 18, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildBrandRow(),
                const SizedBox(height: 22),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: roboto(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            subtitle,
                            style: roboto(
                              color: Colors.white.withValues(alpha: 0.80),
                              fontSize: 11.5,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (action != null)
                      action!
                    else
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Icon(
                          emblemIcon,
                          color: Colors.white.withValues(alpha: 0.92),
                          size: 25,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildBrandRow() {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
          ),
          child: const Icon(
            Icons.flight_takeoff_rounded,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(width: 9),
        Text(
          'TripNest',
          style: roboto(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'ADMIN',
            style: roboto(
              color: Colors.white,
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
        ),
        const Spacer(),
        _HeaderIconButton(
          icon: Icons.notifications_none_rounded,
          badge: pendingCount,
          onTap: onBellTap,
          tooltip: 'Pending bookings',
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onAvatarTap,
          child: Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [AdminColors.ice, AdminColors.sky],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.55),
                width: 1.6,
              ),
              boxShadow: AdminShadows.glow(AdminColors.blue),
            ),
            child: Text(
              AdminFormat.initials(user.name),
              style: roboto(
                color: AdminColors.navy,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final int badge;
  final VoidCallback onTap;
  final String tooltip;

  const _HeaderIconButton({
    required this.icon,
    required this.badge,
    required this.onTap,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            if (badge > 0)
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1.5,
                  ),
                  constraints: const BoxConstraints(minWidth: 17),
                  decoration: BoxDecoration(
                    color: AdminColors.danger,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Text(
                    badge > 99 ? '99+' : '$badge',
                    textAlign: TextAlign.center,
                    style: roboto(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Compact account sheet opened from the header avatar. Gives mobile admins
/// access to their account info and a way to sign out.
class AdminProfileSheet extends StatelessWidget {
  final UserModel user;
  final int pendingOrders;
  final int totalTrips;
  final int totalUsers;
  final VoidCallback onLogout;

  const AdminProfileSheet({
    super.key,
    required this.user,
    required this.pendingOrders,
    required this.totalTrips,
    required this.totalUsers,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD8E4EE),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: 66,
              height: 66,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [AdminColors.blue, AdminColors.sky],
                ),
                boxShadow: AdminShadows.glow(AdminColors.blue),
              ),
              child: Text(
                AdminFormat.initials(user.name),
                style: roboto(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              user.name.isEmpty ? 'Admin' : user.name,
              textAlign: TextAlign.center,
              style: roboto(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AdminColors.ink,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              user.email,
              textAlign: TextAlign.center,
              style: roboto(fontSize: 12, color: AdminColors.inkSoft),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: AdminColors.purpleSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.verified_user_rounded,
                    size: 14,
                    color: AdminColors.purple,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Admin access',
                    style: roboto(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: AdminColors.purple,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: AdminColors.sheet,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AdminColors.border),
              ),
              child: Row(
                children: [
                  _MiniStat(
                    label: 'Pending',
                    value: '$pendingOrders',
                    color: AdminColors.warning,
                  ),
                  _divider(),
                  _MiniStat(
                    label: 'Trips',
                    value: '$totalTrips',
                    color: AdminColors.blue,
                  ),
                  _divider(),
                  _MiniStat(
                    label: 'Users',
                    value: '$totalUsers',
                    color: AdminColors.teal,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onLogout();
                },
                icon: const Icon(
                  Icons.logout_rounded,
                  size: 18,
                  color: AdminColors.danger,
                ),
                label: Text(
                  'Sign out',
                  style: roboto(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AdminColors.danger,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AdminColors.dangerSoft,
                  side: BorderSide(
                    color: AdminColors.danger.withValues(alpha: 0.25),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Container(
    width: 1,
    height: 30,
    color: AdminColors.border,
  );
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: roboto(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: color,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: roboto(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AdminColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}
