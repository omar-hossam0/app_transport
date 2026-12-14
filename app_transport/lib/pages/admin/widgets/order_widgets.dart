import 'package:flutter/material.dart';
import '../../../models/booking_model.dart';
import '../../../widgets/trip_image.dart';
import '../../auth_widgets.dart';
import '../admin_theme.dart';
import 'admin_common.dart';

// ── Stats grid ───────────────────────────────────────────────────────────────

class OrderStatsGrid extends StatelessWidget {
  final List<Booking> bookings;
  final int selectedFilterIndex;
  final ValueChanged<int> onSelectFilter;
  final bool wide;

  const OrderStatsGrid({
    super.key,
    required this.bookings,
    required this.selectedFilterIndex,
    required this.onSelectFilter,
    this.wide = false,
  });

  @override
  Widget build(BuildContext context) {
    final total = bookings.length;
    final pending = bookings
        .where((b) => b.status == BookingStatus.pending)
        .length;
    final accepted = bookings
        .where((b) => b.status == BookingStatus.accepted)
        .length;
    final completed = bookings
        .where((b) => b.status == BookingStatus.completed)
        .length;

    final tiles = <Widget>[
      AdminStatTile(
        label: 'Total Orders',
        value: '$total',
        icon: Icons.receipt_long_rounded,
        color: AdminColors.blue,
        selected: selectedFilterIndex == 0,
        onTap: () => onSelectFilter(0),
      ),
      AdminStatTile(
        label: 'Pending',
        value: '$pending',
        icon: Icons.schedule_rounded,
        color: AdminColors.warning,
        selected: selectedFilterIndex == 1,
        onTap: () => onSelectFilter(1),
      ),
      AdminStatTile(
        label: 'Accepted',
        value: '$accepted',
        icon: Icons.verified_rounded,
        color: AdminColors.purple,
        selected: selectedFilterIndex == 2,
        onTap: () => onSelectFilter(2),
      ),
      AdminStatTile(
        label: 'Completed',
        value: '$completed',
        icon: Icons.check_circle_rounded,
        color: AdminColors.success,
        selected: selectedFilterIndex == 4,
        onTap: () => onSelectFilter(4),
      ),
    ];

    if (wide) {
      return Row(
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            Expanded(child: tiles[i]),
            if (i != tiles.length - 1) const SizedBox(width: 10),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: tiles[0]),
            const SizedBox(width: 10),
            Expanded(child: tiles[1]),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: tiles[2]),
            const SizedBox(width: 10),
            Expanded(child: tiles[3]),
          ],
        ),
      ],
    );
  }
}

// ── Status badge ─────────────────────────────────────────────────────────────

class BookingStatusBadge extends StatelessWidget {
  final BookingStatus status;
  final bool compact;

  const BookingStatusBadge({super.key, required this.status, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final color = bookingStatusColor(status);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 9,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: bookingStatusSoft(status),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(bookingStatusIcon(status), size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            bookingStatusLabel(status),
            style: roboto(
              fontSize: 10.5,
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

// ── Order card ───────────────────────────────────────────────────────────────

class OrderCard extends StatelessWidget {
  final Booking booking;
  final VoidCallback onTap;
  final VoidCallback? onQuickAccept;
  final VoidCallback? onQuickReject;

  const OrderCard({
    super.key,
    required this.booking,
    required this.onTap,
    this.onQuickAccept,
    this.onQuickReject,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    final customer = booking.userName.isNotEmpty
        ? booking.userName
        : (booking.userEmail.isNotEmpty ? booking.userEmail : 'Guest traveler');
    final avatarColor = AdminFormat.avatarColor(customer);
    final isPending = booking.status == BookingStatus.pending;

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
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 64,
                        height: 64,
                        child: TripImage(
                          imageUrl: booking.tripImage,
                          fit: BoxFit.cover,
                          errorBuilder: (_) => Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  booking.accentColor.withValues(alpha: 0.85),
                                  booking.accentColor.withValues(alpha: 0.45),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: const Icon(
                              Icons.landscape_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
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
                                child: Text(
                                  booking.tripName.isEmpty
                                      ? 'New trip booking'
                                      : booking.tripName,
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
                              const SizedBox(width: 8),
                              BookingStatusBadge(status: booking.status),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Wrap(
                            spacing: 10,
                            runSpacing: 3,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.calendar_today_rounded,
                                    size: 12,
                                    color: AdminColors.inkMuted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    AdminFormat.date(booking.date),
                                    style: roboto(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AdminColors.inkSoft,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.people_alt_rounded,
                                    size: 12,
                                    color: AdminColors.inkMuted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    AdminFormat.travelers(booking.travelers),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: roboto(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AdminColors.inkSoft,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: avatarColor.withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  AdminFormat.initials(customer, fallback: 'G'),
                                  style: roboto(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    color: avatarColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  customer,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: roboto(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AdminColors.inkSoft,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                Container(height: 1, color: AdminColors.border.withValues(alpha: 0.75)),
                const SizedBox(height: 9),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final price = Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          booking.totalPriceLabel,
                          style: roboto(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AdminColors.navy,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'total',
                          style: roboto(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AdminColors.inkMuted,
                          ),
                        ),
                      ],
                    );
                    final details = Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'View details',
                          style: roboto(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AdminColors.blue,
                          ),
                        ),
                        const SizedBox(width: 1),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 17,
                          color: AdminColors.blue,
                        ),
                      ],
                    );
                    final hasQuickActions =
                        isPending &&
                        onQuickAccept != null &&
                        onQuickReject != null;
                    if (!hasQuickActions) {
                      return Row(
                        children: [price, const Spacer(), details],
                      );
                    }
                    if (constraints.maxWidth < 220) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          price,
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _QuickButton(
                                  label: 'Reject',
                                  icon: Icons.close_rounded,
                                  color: AdminColors.danger,
                                  background: AdminColors.dangerSoft,
                                  onTap: onQuickReject!,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _QuickButton(
                                  label: 'Accept',
                                  icon: Icons.check_rounded,
                                  color: Colors.white,
                                  background: AdminColors.success,
                                  onTap: onQuickAccept!,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        price,
                        const Spacer(),
                        _QuickButton(
                          label: 'Reject',
                          icon: Icons.close_rounded,
                          color: AdminColors.danger,
                          background: AdminColors.dangerSoft,
                          onTap: onQuickReject!,
                        ),
                        const SizedBox(width: 7),
                        _QuickButton(
                          label: 'Accept',
                          icon: Icons.check_rounded,
                          color: Colors.white,
                          background: AdminColors.success,
                          onTap: onQuickAccept!,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  const _QuickButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.background,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 3),
            Text(
              label,
              style: roboto(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Booking detail + status sheet ────────────────────────────────────────────

Future<BookingStatus?> showBookingDetailSheet(
  BuildContext context, {
  required Booking booking,
  required Future<void> Function(BookingStatus) onUpdate,
}) {
  return showModalBottomSheet<BookingStatus>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.42),
    useSafeArea: true,
    builder: (_) => BookingDetailSheet(booking: booking, onUpdate: onUpdate),
  );
}

class BookingDetailSheet extends StatefulWidget {
  final Booking booking;
  final Future<void> Function(BookingStatus) onUpdate;

  const BookingDetailSheet({
    super.key,
    required this.booking,
    required this.onUpdate,
  });

  @override
  State<BookingDetailSheet> createState() => _BookingDetailSheetState();
}

class _BookingDetailSheetState extends State<BookingDetailSheet> {
  BookingStatus? _updating;
  String? _error;

  Booking get booking => widget.booking;

  Future<void> _apply(BookingStatus status) async {
    if (_updating != null || status == booking.status) return;

    if (status == BookingStatus.rejected || status == BookingStatus.cancelled) {
      final isReject = status == BookingStatus.rejected;
      final ok = await showAdminConfirmDialog(
        context,
        icon: bookingStatusIcon(status),
        color: bookingStatusColor(status),
        title: isReject ? 'Reject this booking?' : 'Cancel this booking?',
        message: isReject
            ? 'The traveler will be notified that "${booking.tripName}" booking request was rejected.'
            : 'The traveler will be notified that "${booking.tripName}" booking was cancelled.',
        confirmLabel: isReject ? 'Reject' : 'Cancel Booking',
        cancelLabel: 'Keep it',
      );
      if (!ok || !mounted) return;
    }

    setState(() {
      _updating = status;
      _error = null;
    });

    try {
      await widget.onUpdate(status);
      if (!mounted) return;
      Navigator.of(context).pop(status);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _updating = null;
        _error = 'Could not update this booking. Check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final customer = booking.userName.isNotEmpty
        ? booking.userName
        : (booking.userEmail.isNotEmpty ? booking.userEmail : 'Guest traveler');
    final avatarColor = AdminFormat.avatarColor(customer);

    return Container(
      height: screenHeight * 0.88,
      decoration: const BoxDecoration(
        color: AdminColors.sheet,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Hero image + title
          SizedBox(
            height: 154,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  TripImage(
                    imageUrl: booking.tripImage,
                    fit: BoxFit.cover,
                    errorBuilder: (_) => Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            booking.accentColor.withValues(alpha: 0.95),
                            booking.accentColor.withValues(alpha: 0.55),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          const Color(0xFF06172B).withValues(alpha: 0.86),
                          const Color(0xFF06172B).withValues(alpha: 0.15),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 16,
                    right: 14,
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.35),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 18,
                    right: 18,
                    bottom: 14,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BookingStatusBadge(status: booking.status),
                        const SizedBox(height: 8),
                        Text(
                          booking.tripName.isEmpty
                              ? 'New trip booking'
                              : booking.tripName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: roboto(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Customer + total
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AdminColors.border),
                      boxShadow: AdminShadows.soft,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: avatarColor.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            AdminFormat.initials(customer, fallback: 'G'),
                            style: roboto(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: avatarColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                customer,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: roboto(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AdminColors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                booking.userEmail.isEmpty
                                    ? 'No email on file'
                                    : booking.userEmail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: roboto(
                                  fontSize: 11,
                                  color: AdminColors.inkSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              booking.totalPriceLabel,
                              style: roboto(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AdminColors.blue,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'total',
                              style: roboto(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AdminColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Details grid
                  Row(
                    children: [
                      Expanded(
                        child: _DetailTile(
                          icon: Icons.calendar_today_rounded,
                          label: 'Date',
                          value: AdminFormat.date(booking.date),
                          color: AdminColors.blue,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DetailTile(
                          icon: Icons.access_time_rounded,
                          label: 'Time',
                          value: booking.time.isEmpty ? '—' : booking.time,
                          color: AdminColors.purple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _DetailTile(
                          icon: Icons.people_alt_rounded,
                          label: 'Travelers',
                          value: AdminFormat.travelers(booking.travelers),
                          color: AdminColors.teal,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DetailTile(
                          icon: Icons.credit_card_rounded,
                          label: 'Payment',
                          value: booking.paymentMethod.isEmpty
                              ? '—'
                              : booking.paymentMethod,
                          color: AdminColors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _DetailTile(
                          icon: Icons.event_available_rounded,
                          label: 'Booked on',
                          value: AdminFormat.date(booking.createdAt),
                          color: AdminColors.gold,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DetailTile(
                          icon: Icons.confirmation_number_rounded,
                          label: 'Booking ref',
                          value: booking.id.isEmpty ? '—' : booking.id,
                          color: AdminColors.navy,
                        ),
                      ),
                    ],
                  ),

                  if (booking.pickupLocation.isNotEmpty ||
                      booking.dropoffLocation.isNotEmpty ||
                      booking.routeLabel.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AdminColors.border),
                        boxShadow: AdminShadows.soft,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.route_rounded,
                                size: 15,
                                color: AdminColors.blue,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Trip route',
                                style: roboto(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AdminColors.ink,
                                ),
                              ),
                            ],
                          ),
                          if (booking.pickupLocation.isNotEmpty) ...[
                            const SizedBox(height: 9),
                            _RouteLine(
                              color: AdminColors.blue,
                              label: 'Pickup',
                              value: booking.pickupLocation,
                            ),
                          ],
                          if (booking.dropoffLocation.isNotEmpty) ...[
                            const SizedBox(height: 7),
                            _RouteLine(
                              color: AdminColors.danger,
                              label: 'Drop-off',
                              value: booking.dropoffLocation,
                            ),
                          ],
                          if (booking.routeLabel.isNotEmpty) ...[
                            const SizedBox(height: 7),
                            _RouteLine(
                              color: AdminColors.inkMuted,
                              label: 'Route',
                              value: booking.routeLabel,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 18),
                  Text(
                    'Update booking status',
                    style: roboto(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AdminColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Choose the next step for this booking. The traveler is notified automatically.',
                    style: roboto(
                      fontSize: 11,
                      color: AdminColors.inkSoft,
                      height: 1.4,
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AdminColors.dangerSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            size: 17,
                            color: AdminColors.danger,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _error!,
                              style: roboto(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AdminColors.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final tileWidth = (constraints.maxWidth - 10) / 2;
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final status in const [
                            BookingStatus.accepted,
                            BookingStatus.rejected,
                            BookingStatus.pending,
                            BookingStatus.completed,
                            BookingStatus.cancelled,
                          ])
                            _StatusActionTile(
                              width: tileWidth,
                              status: status,
                              isCurrent: booking.status == status,
                              busy: _updating == status,
                              disabled: _updating != null,
                              onTap: () => _apply(status),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AdminColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: roboto(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: AdminColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: roboto(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AdminColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteLine extends StatelessWidget {
  final Color color;
  final String label;
  final String value;

  const _RouteLine({
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 9,
          height: 9,
          margin: const EdgeInsets.only(top: 3),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: roboto(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: AdminColors.inkMuted,
                ),
              ),
              Text(
                value,
                style: roboto(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AdminColors.ink,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusActionTile extends StatelessWidget {
  final double width;
  final BookingStatus status;
  final bool isCurrent;
  final bool busy;
  final bool disabled;
  final VoidCallback onTap;

  const _StatusActionTile({
    required this.width,
    required this.status,
    required this.isCurrent,
    required this.busy,
    required this.disabled,
    required this.onTap,
  });

  String get _hint {
    switch (status) {
      case BookingStatus.pending:
        return 'Move to review';
      case BookingStatus.accepted:
        return 'Approve booking';
      case BookingStatus.rejected:
        return 'Decline request';
      case BookingStatus.completed:
        return 'Mark trip done';
      case BookingStatus.cancelled:
        return 'Cancel booking';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = bookingStatusColor(status);
    final radius = BorderRadius.circular(16);
    return SizedBox(
      width: width,
      child: Material(
        color: isCurrent ? bookingStatusSoft(status) : Colors.white,
        borderRadius: radius,
        child: InkWell(
          onTap: (isCurrent || disabled) ? null : onTap,
          borderRadius: radius,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: isCurrent
                    ? color.withValues(alpha: 0.55)
                    : AdminColors.border,
                width: isCurrent ? 1.4 : 1,
              ),
              boxShadow: isCurrent ? null : AdminShadows.soft,
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: busy
                      ? Padding(
                          padding: const EdgeInsets.all(8),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: color,
                          ),
                        )
                      : Icon(bookingStatusIcon(status), size: 17, color: color),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bookingStatusLabel(status),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: roboto(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isCurrent ? color : AdminColors.ink,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        isCurrent ? 'Current status' : _hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: roboto(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: isCurrent ? color : AdminColors.inkMuted,
                        ),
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
