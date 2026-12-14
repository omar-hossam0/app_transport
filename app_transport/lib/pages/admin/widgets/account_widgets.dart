import 'package:flutter/material.dart';
import '../../../models/user_model.dart';
import '../../../widgets/trip_image.dart';
import '../../auth_widgets.dart';
import '../admin_theme.dart';
import 'admin_common.dart';

// ── Account stats row ────────────────────────────────────────────────────────

class AccountStatsRow extends StatelessWidget {
  final List<UserModel> users;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const AccountStatsRow({
    super.key,
    required this.users,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final total = users.length;
    final admins = users.where((u) => u.isAdmin).length;
    final travelers = total - admins;

    return Row(
      children: [
        Expanded(
          child: _AccountStatTile(
            label: 'Total Users',
            value: '$total',
            icon: Icons.groups_rounded,
            color: AdminColors.blue,
            selected: selectedIndex == 0,
            onTap: () => onSelect(0),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _AccountStatTile(
            label: 'Admins',
            value: '$admins',
            icon: Icons.verified_user_rounded,
            color: AdminColors.purple,
            selected: selectedIndex == 1,
            onTap: () => onSelect(1),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _AccountStatTile(
            label: 'Travelers',
            value: '$travelers',
            icon: Icons.person_rounded,
            color: AdminColors.teal,
            selected: selectedIndex == 2,
            onTap: () => onSelect(2),
          ),
        ),
      ],
    );
  }
}

class _AccountStatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _AccountStatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Material(
      color: Colors.white,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: selected
                  ? color.withValues(alpha: 0.55)
                  : AdminColors.border,
              width: selected ? 1.4 : 1,
            ),
            boxShadow: AdminShadows.soft,
          ),
          child: Column(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 16),
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: roboto(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AdminColors.ink,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: roboto(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: AdminColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Account card ─────────────────────────────────────────────────────────────

class AccountCard extends StatelessWidget {
  final UserModel user;
  final bool isCurrentUser;
  final ValueChanged<bool> onToggleAdmin;

  const AccountCard({
    super.key,
    required this.user,
    required this.isCurrentUser,
    required this.onToggleAdmin,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = user.name.trim().isEmpty ? 'Unnamed user' : user.name;
    final isAdmin = user.isAdmin;
    final roleColor = isAdmin ? AdminColors.purple : AdminColors.blue;
    final roleSoft = isAdmin ? AdminColors.purpleSoft : const Color(0xFFE4F2FD);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.border),
        boxShadow: AdminShadows.card,
      ),
      child: Row(
        children: [
          _AccountAvatar(user: user, displayName: displayName),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: roboto(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AdminColors.ink,
                        ),
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AdminColors.blue.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          'You',
                          style: roboto(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: AdminColors.blue,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  user.email.isEmpty ? 'No email' : user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: roboto(fontSize: 11, color: AdminColors.inkSoft),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 10.5,
                      color: AdminColors.inkMuted,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Joined ${AdminFormat.monthYear(user.createdAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: roboto(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AdminColors.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: roleSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isAdmin
                          ? Icons.verified_user_rounded
                          : Icons.person_rounded,
                      size: 11,
                      color: roleColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isAdmin ? 'Admin' : 'Traveler',
                      style: roboto(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: roleColor,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              AdminToggle(
                value: isAdmin,
                activeColor: AdminColors.purple,
                onChanged: onToggleAdmin,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccountAvatar extends StatelessWidget {
  final UserModel user;
  final String displayName;

  const _AccountAvatar({required this.user, required this.displayName});

  @override
  Widget build(BuildContext context) {
    final color = user.isAdmin
        ? AdminColors.purple
        : AdminFormat.avatarColor(user.email.isNotEmpty ? user.email : displayName);
    final fallback = Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Text(
        AdminFormat.initials(displayName, fallback: 'U'),
        style: roboto(
          fontSize: 14.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );

    return SizedBox(
      width: 46,
      height: 46,
      child: user.photoUrl.trim().isEmpty
          ? fallback
          : ClipOval(
              child: TripImage(
                imageUrl: user.photoUrl,
                fit: BoxFit.cover,
                width: 46,
                height: 46,
                errorBuilder: (_) => fallback,
              ),
            ),
    );
  }
}
