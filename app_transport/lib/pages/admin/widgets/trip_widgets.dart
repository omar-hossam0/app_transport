import 'package:flutter/material.dart';
import '../../../models/trip_model.dart';
import '../../../widgets/trip_image.dart';
import '../../auth_widgets.dart';
import '../admin_theme.dart';
import 'admin_common.dart';

enum TripMenuAction { edit, toggle, delete }

// ── Compact 3-across trip stats ──────────────────────────────────────────────

class TripStatsRow extends StatelessWidget {
  final List<TripModel> trips;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const TripStatsRow({
    super.key,
    required this.trips,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final total = trips.length;
    final active = trips.where((t) => t.isActive).length;
    final inactive = total - active;

    return Row(
      children: [
        Expanded(
          child: _TripStatTile(
            label: 'Total Trips',
            value: '$total',
            icon: Icons.flight_takeoff_rounded,
            color: AdminColors.blue,
            selected: selectedIndex == 0,
            onTap: () => onSelect(0),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _TripStatTile(
            label: 'Visible',
            value: '$active',
            icon: Icons.visibility_rounded,
            color: AdminColors.success,
            selected: selectedIndex == 1,
            onTap: () => onSelect(1),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _TripStatTile(
            label: 'Hidden',
            value: '$inactive',
            icon: Icons.visibility_off_rounded,
            color: AdminColors.grey,
            selected: selectedIndex == 2,
            onTap: () => onSelect(2),
          ),
        ),
      ],
    );
  }
}

class _TripStatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _TripStatTile({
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

// ── Segmented tabs (All / Active / Inactive) ─────────────────────────────────

class TripSegmentedTabs extends StatelessWidget {
  final int selectedIndex;
  final List<(String, int)> segments;
  final ValueChanged<int> onChanged;

  const TripSegmentedTabs({
    super.key,
    required this.selectedIndex,
    required this.segments,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.border),
        boxShadow: AdminShadows.soft,
      ),
      child: Row(
        children: List.generate(segments.length, (i) {
          final selected = i == selectedIndex;
          final segment = segments[i];
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: selected ? AdminColors.navy : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: selected ? AdminShadows.soft : null,
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            segment.$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: roboto(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: selected
                                  ? Colors.white
                                  : AdminColors.inkSoft,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? Colors.white.withValues(alpha: 0.18)
                                : AdminColors.greySoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${segment.$2}',
                            style: roboto(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: selected
                                  ? Colors.white
                                  : AdminColors.inkSoft,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ── Trip card ────────────────────────────────────────────────────────────────

class TripCard extends StatelessWidget {
  final TripModel trip;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const TripCard({
    super.key,
    required this.trip,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    final active = trip.isActive;
    final typeColor = trip.isFlying ? AdminColors.purple : AdminColors.blue;
    final typeSoft = trip.isFlying
        ? AdminColors.purpleSoft
        : const Color(0xFFE4F2FD);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: radius,
        border: Border.all(color: AdminColors.border),
        boxShadow: AdminShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onEdit,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 76,
                    height: 76,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Opacity(
                          opacity: active ? 1 : 0.5,
                          child: TripImage(
                            imageUrl: trip.imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_) => Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    trip.accentColor.withValues(alpha: 0.85),
                                    trip.accentColor.withValues(alpha: 0.45),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: Icon(
                                trip.isFlying
                                    ? Icons.flight_rounded
                                    : Icons.directions_bus_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          ),
                        ),
                        if (!active)
                          Container(
                            color: Colors.white.withValues(alpha: 0.28),
                            alignment: Alignment.center,
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.visibility_off_rounded,
                                size: 16,
                                color: AdminColors.inkSoft,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                trip.name.isEmpty ? 'Untitled trip' : trip.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: roboto(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: AdminColors.ink,
                                  height: 1.25,
                                ),
                              ),
                            ),
                          ),
                          PopupMenuButton<TripMenuAction>(
                            padding: EdgeInsets.zero,
                            tooltip: 'Trip actions',
                            offset: const Offset(0, 32),
                            color: Colors.white,
                            elevation: 8,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            onSelected: (action) {
                              switch (action) {
                                case TripMenuAction.edit:
                                  onEdit();
                                  break;
                                case TripMenuAction.toggle:
                                  onToggle(!active);
                                  break;
                                case TripMenuAction.delete:
                                  onDelete();
                                  break;
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem<TripMenuAction>(
                                value: TripMenuAction.edit,
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.edit_rounded,
                                      size: 18,
                                      color: AdminColors.blue,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Edit trip',
                                      style: roboto(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AdminColors.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem<TripMenuAction>(
                                value: TripMenuAction.toggle,
                                child: Row(
                                  children: [
                                    Icon(
                                      active
                                          ? Icons.visibility_off_rounded
                                          : Icons.visibility_rounded,
                                      size: 18,
                                      color: AdminColors.inkSoft,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      active
                                          ? 'Hide from users'
                                          : 'Show to users',
                                      style: roboto(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AdminColors.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const PopupMenuDivider(height: 8),
                              PopupMenuItem<TripMenuAction>(
                                value: TripMenuAction.delete,
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: AdminColors.danger,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Delete trip',
                                      style: roboto(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AdminColors.danger,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: AdminColors.field,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: const Icon(
                                Icons.more_horiz_rounded,
                                size: 18,
                                color: AdminColors.inkSoft,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 5,
                        children: [
                          _Tag(
                            icon: trip.isFlying
                                ? Icons.flight_takeoff_rounded
                                : Icons.directions_bus_rounded,
                            label: trip.type.name.toUpperCase(),
                            color: typeColor,
                            background: typeSoft,
                          ),
                          _Tag(
                            icon: Icons.schedule_rounded,
                            label: trip.durationLabel,
                            color: AdminColors.inkSoft,
                            background: AdminColors.field,
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          Text(
                            trip.priceLabel,
                            style: roboto(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AdminColors.orange,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: Text(
                                    active ? 'Visible' : 'Hidden',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: roboto(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: active
                                          ? AdminColors.success
                                          : AdminColors.grey,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                AdminToggle(
                                  value: active,
                                  onChanged: onToggle,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color background;

  const _Tag({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: roboto(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: color,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
