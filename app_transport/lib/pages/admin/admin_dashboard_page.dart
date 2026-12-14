import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/booking_model.dart';
import '../../models/trip_model.dart';
import '../../models/user_model.dart';
import '../../services/admin_service.dart';
import '../../services/auth_service.dart';
import '../../services/booking_service.dart';
import '../../services/favorites_service.dart';
import '../../services/smooth_navigation.dart';
import '../../services/trip_service.dart';
import '../auth_widgets.dart';
import '../sign_in_page.dart';
import 'admin_theme.dart';
import 'widgets/account_widgets.dart';
import 'widgets/admin_common.dart';
import 'widgets/admin_header.dart';
import 'widgets/order_widgets.dart';
import 'widgets/trip_editor_sheet.dart';
import 'widgets/trip_widgets.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  int _navIndex = 0;

  // Orders
  int _orderFilterIndex = 0;
  final TextEditingController _orderSearchCtrl = TextEditingController();
  String _orderQuery = '';
  static const _orderFilters = [
    'All',
    'Pending',
    'Accepted',
    'Rejected',
    'Completed',
    'Cancelled',
  ];

  // Trips
  int _tripFilterIndex = 0; // 0 all, 1 active, 2 inactive
  final TextEditingController _tripSearchCtrl = TextEditingController();
  String _tripQuery = '';

  // Accounts
  int _accountFilterIndex = 0; // 0 all, 1 admins, 2 travelers
  final TextEditingController _userSearchCtrl = TextEditingController();
  String _userQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TripService>().loadTrips();
      context.read<BookingService>().loadAllBookings();
      context.read<AdminService>().loadUsers();
    });
  }

  @override
  void dispose() {
    _orderSearchCtrl.dispose();
    _tripSearchCtrl.dispose();
    _userSearchCtrl.dispose();
    super.dispose();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    if (auth.currentUser == null || auth.currentUser!.isAdmin != true) {
      return _AccessDenied(onBack: () => _toSignIn());
    }

    final isCompact = MediaQuery.of(context).size.width < 900;
    if (isCompact) {
      return _mobileScaffold(auth.currentUser!);
    }
    return _desktopScaffold(auth.currentUser!);
  }

  Widget _mobileScaffold(UserModel user) {
    final bookingSvc = context.watch<BookingService>();
    final pendingCount = bookingSvc.allBookings
        .where((b) => b.status == BookingStatus.pending)
        .length;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AdminColors.navy,
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: AdminColors.headerGradient),
          child: Column(
            children: [
              _buildHeader(user, pendingCount),
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  child: ColoredBox(
                    color: AdminColors.sheet,
                    child: IndexedStack(
                      index: _navIndex,
                      children: [
                        _buildOrdersTab(wide: false),
                        _buildTripsTab(wide: false),
                        _buildAccountsTab(wide: false),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: AdminBottomNav(
          currentIndex: _navIndex,
          pendingOrders: pendingCount,
          onTap: (index) => setState(() => _navIndex = index),
        ),
      ),
    );
  }

  Widget _desktopScaffold(UserModel user) {
    final bookingSvc = context.watch<BookingService>();
    final pendingCount = bookingSvc.allBookings
        .where((b) => b.status == BookingStatus.pending)
        .length;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F6FB),
      body: Row(
        children: [
          _buildSidebar(user, pendingCount),
          Expanded(
            child: Column(
              children: [
                _buildDesktopTopBar(),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1060),
                      child: IndexedStack(
                        index: _navIndex,
                        children: [
                          _buildOrdersTab(wide: true),
                          _buildTripsTab(wide: true),
                          _buildAccountsTab(wide: true),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(UserModel user, int pendingCount) {
    final now = DateTime.now();
    final name = user.name.trim();
    final firstName = name.isEmpty
        ? 'Admin'
        : name.split(RegExp(r'\s+')).first;
    final greeting = '${AdminFormat.greeting(now)}, $firstName 👋';

    switch (_navIndex) {
      case 1:
        return AdminHeroHeader(
          user: user,
          title: 'Trip Catalog',
          subtitle: 'Upload new trips and control what travelers can book.',
          emblemIcon: Icons.flight_takeoff_rounded,
          pendingCount: pendingCount,
          onAvatarTap: () => _openProfileSheet(user, pendingCount),
          onBellTap: _jumpToPendingOrders,
          action: _AddTripButton(onTap: () => _openTripEditor()),
        );
      case 2:
        return AdminHeroHeader(
          user: user,
          title: greeting,
          subtitle: 'Manage travelers and admin access across TripNest.',
          emblemIcon: Icons.groups_rounded,
          pendingCount: pendingCount,
          onAvatarTap: () => _openProfileSheet(user, pendingCount),
          onBellTap: _jumpToPendingOrders,
        );
      default:
        return AdminHeroHeader(
          user: user,
          title: greeting,
          subtitle: "Here's what's happening with your bookings today.",
          emblemIcon: Icons.receipt_long_rounded,
          pendingCount: pendingCount,
          onAvatarTap: () => _openProfileSheet(user, pendingCount),
          onBellTap: _jumpToPendingOrders,
        );
    }
  }

  // ── Orders tab ─────────────────────────────────────────────────────────────

  Widget _buildOrdersTab({required bool wide}) {
    final service = context.watch<BookingService>();
    final all = service.allBookings;
    final filtered = _filteredBookings(all);
    final loading = service.isAllLoading && all.isEmpty;
    final hasError = service.allError != null && all.isEmpty;
    final hPad = wide ? 20.0 : 14.0;
    final hasActiveFilter = _orderFilterIndex != 0 || _orderQuery.trim().isNotEmpty;

    return RefreshIndicator(
      color: AdminColors.blue,
      backgroundColor: Colors.white,
      onRefresh: _refreshBookings,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, wide ? 4 : 14, hPad, 0),
              child: Column(
                children: [
                  OrderStatsGrid(
                    bookings: all,
                    selectedFilterIndex: _orderFilterIndex,
                    onSelectFilter: (index) =>
                        setState(() => _orderFilterIndex = index),
                    wide: wide,
                  ),
                  const SizedBox(height: 12),
                  _buildOrderFilterChips(all),
                  const SizedBox(height: 10),
                  AdminSearchField(
                    controller: _orderSearchCtrl,
                    hint: 'Search by trip, traveler or booking ref',
                    onChanged: (value) =>
                        setState(() => _orderQuery = value),
                  ),
                ],
              ),
            ),
          ),
          if (loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: CircularProgressIndicator(color: AdminColors.blue),
              ),
            )
          else if (hasError)
            SliverFillRemaining(
              hasScrollBody: false,
              child: AdminEmptyState(
                icon: Icons.cloud_off_rounded,
                title: "Couldn't load bookings",
                message: service.allError!,
                actionLabel: 'Try again',
                onAction: _refreshBookings,
              ),
            )
          else if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: AdminEmptyState(
                icon: _orderQuery.trim().isNotEmpty
                    ? Icons.search_off_rounded
                    : Icons.receipt_long_rounded,
                title: _orderQuery.trim().isNotEmpty
                    ? 'No matching bookings'
                    : 'No bookings here yet',
                message: _orderQuery.trim().isNotEmpty
                    ? 'Try a different trip name, traveler or booking reference.'
                    : (_orderFilterIndex == 0
                          ? 'New traveler bookings will appear here for review.'
                          : 'There are no ${_orderFilters[_orderFilterIndex].toLowerCase()} bookings right now.'),
                actionLabel: hasActiveFilter ? 'Clear filters' : null,
                onAction: hasActiveFilter ? _clearOrderFilters : null,
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 26),
              sliver: SliverList.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final booking = filtered[index];
                  final isPending = booking.status == BookingStatus.pending;
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index == filtered.length - 1 ? 0 : 10,
                    ),
                    child: OrderCard(
                      booking: booking,
                      onTap: () => _openBookingDetails(booking),
                      onQuickAccept: isPending
                          ? () => _updateBookingStatus(
                              booking,
                              BookingStatus.accepted,
                            )
                          : null,
                      onQuickReject: isPending
                          ? () => _confirmRejectBooking(booking)
                          : null,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOrderFilterChips(List<Booking> all) {
    final counts = <int>[
      all.length,
      all.where((b) => b.status == BookingStatus.pending).length,
      all.where((b) => b.status == BookingStatus.accepted).length,
      all.where((b) => b.status == BookingStatus.rejected).length,
      all.where((b) => b.status == BookingStatus.completed).length,
      all.where((b) => b.status == BookingStatus.cancelled).length,
    ];
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _orderFilters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) => AdminFilterChip(
          label: _orderFilters[index],
          count: counts[index],
          selected: _orderFilterIndex == index,
          accent: index == 0
              ? AdminColors.blue
              : bookingStatusColor(BookingStatus.values[index - 1]),
          onTap: () => setState(() => _orderFilterIndex = index),
        ),
      ),
    );
  }

  List<Booking> _filteredBookings(List<Booking> all) {
    final query = _orderQuery.trim().toLowerCase();
    return all.where((booking) {
      if (_orderFilterIndex >= 1) {
        final status = BookingStatus.values[_orderFilterIndex - 1];
        if (booking.status != status) return false;
      }
      if (query.isEmpty) return true;
      final haystack = [
        booking.tripName,
        booking.userName,
        booking.userEmail,
        booking.id,
        booking.tripId,
        booking.routeLabel,
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList();
  }

  void _clearOrderFilters() {
    _orderSearchCtrl.clear();
    setState(() {
      _orderFilterIndex = 0;
      _orderQuery = '';
    });
  }

  // ── Trips tab ──────────────────────────────────────────────────────────────

  Widget _buildTripsTab({required bool wide}) {
    final service = context.watch<TripService>();
    final trips = service.trips;
    final activeCount = trips.where((t) => t.isActive).length;
    final inactiveCount = trips.length - activeCount;
    final query = _tripQuery.trim().toLowerCase();

    final filtered = trips.where((trip) {
      if (_tripFilterIndex == 1 && !trip.isActive) return false;
      if (_tripFilterIndex == 2 && trip.isActive) return false;
      if (query.isEmpty) return true;
      final haystack = [
        trip.name,
        trip.shortDescription,
        trip.description,
        trip.routeLabel,
        trip.locationLabel,
        trip.type.name,
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList();

    final loading = service.isLoading && trips.isEmpty;
    final hPad = wide ? 20.0 : 14.0;
    final hasActiveFilter = _tripFilterIndex != 0 || _tripQuery.trim().isNotEmpty;

    return RefreshIndicator(
      color: AdminColors.blue,
      backgroundColor: Colors.white,
      onRefresh: _refreshTrips,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, wide ? 4 : 14, hPad, 0),
              child: Column(
                children: [
                  TripStatsRow(
                    trips: trips,
                    selectedIndex: _tripFilterIndex,
                    onSelect: (index) =>
                        setState(() => _tripFilterIndex = index),
                  ),
                  const SizedBox(height: 12),
                  TripSegmentedTabs(
                    selectedIndex: _tripFilterIndex,
                    segments: [
                      ('All Trips', trips.length),
                      ('Visible', activeCount),
                      ('Hidden', inactiveCount),
                    ],
                    onChanged: (index) =>
                        setState(() => _tripFilterIndex = index),
                  ),
                  const SizedBox(height: 10),
                  AdminSearchField(
                    controller: _tripSearchCtrl,
                    hint: 'Search trips by name, route or type',
                    onChanged: (value) => setState(() => _tripQuery = value),
                  ),
                ],
              ),
            ),
          ),
          if (loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: CircularProgressIndicator(color: AdminColors.blue),
              ),
            )
          else if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: AdminEmptyState(
                icon: query.isNotEmpty
                    ? Icons.search_off_rounded
                    : (_tripFilterIndex == 1
                          ? Icons.visibility_off_rounded
                          : _tripFilterIndex == 2
                          ? Icons.visibility_rounded
                          : Icons.flight_takeoff_rounded),
                title: query.isNotEmpty
                    ? 'No matching trips'
                    : (_tripFilterIndex == 1
                          ? 'No visible trips'
                          : _tripFilterIndex == 2
                          ? 'No hidden trips'
                          : 'No trips in the catalog yet'),
                message: query.isNotEmpty
                    ? 'Try another trip name, route or type.'
                    : (_tripFilterIndex == 0
                          ? 'Publish your first trip or restore the default catalog.'
                          : 'Switch the filter above to see the rest of the catalog.'),
                actionLabel: hasActiveFilter
                    ? 'Clear filters'
                    : 'Restore defaults',
                onAction: hasActiveFilter
                    ? () {
                        _tripSearchCtrl.clear();
                        setState(() {
                          _tripFilterIndex = 0;
                          _tripQuery = '';
                        });
                      }
                    : _confirmReseedTrips,
              ),
            )
          else ...[
            SliverPadding(
              padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 6),
              sliver: SliverList.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final trip = filtered[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index == filtered.length - 1 ? 0 : 10,
                    ),
                    child: TripCard(
                      trip: trip,
                      onEdit: () => _openTripEditor(trip: trip),
                      onToggle: (value) => _toggleTripActive(trip, value),
                      onDelete: () => _confirmDeleteTrip(trip),
                    ),
                  );
                },
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(hPad, 6, hPad, 26),
                child: Center(
                  child: TextButton.icon(
                    onPressed: _confirmReseedTrips,
                    icon: const Icon(
                      Icons.cloud_upload_outlined,
                      size: 16,
                      color: AdminColors.inkSoft,
                    ),
                    label: Text(
                      'Restore default trips',
                      style: roboto(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.inkSoft,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Accounts tab ───────────────────────────────────────────────────────────

  Widget _buildAccountsTab({required bool wide}) {
    final service = context.watch<AdminService>();
    final auth = context.watch<AuthService>();
    final users = service.users;
    final currentUid = auth.currentUser?.uid ?? '';
    final adminCount = users.where((u) => u.isAdmin).length;
    final travelerCount = users.length - adminCount;
    final query = _userQuery.trim().toLowerCase();

    final filtered = users.where((user) {
      if (_accountFilterIndex == 1 && !user.isAdmin) return false;
      if (_accountFilterIndex == 2 && user.isAdmin) return false;
      if (query.isEmpty) return true;
      return user.name.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query) ||
          user.phoneNumber.toLowerCase().contains(query);
    }).toList();

    final loading = service.isLoading && users.isEmpty;
    final hasError = service.errorMessage != null && users.isEmpty;
    final hPad = wide ? 20.0 : 14.0;
    final hasActiveFilter = _accountFilterIndex != 0 || _userQuery.trim().isNotEmpty;

    return RefreshIndicator(
      color: AdminColors.blue,
      backgroundColor: Colors.white,
      onRefresh: _refreshUsers,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(hPad, wide ? 4 : 14, hPad, 0),
              child: Column(
                children: [
                  AccountStatsRow(
                    users: users,
                    selectedIndex: _accountFilterIndex,
                    onSelect: (index) =>
                        setState(() => _accountFilterIndex = index),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: 3,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, index) => AdminFilterChip(
                        label: const [
                          'All Accounts',
                          'Admins',
                          'Travelers',
                        ][index],
                        count: [users.length, adminCount, travelerCount][index],
                        selected: _accountFilterIndex == index,
                        accent: const [
                          AdminColors.blue,
                          AdminColors.purple,
                          AdminColors.teal,
                        ][index],
                        onTap: () =>
                            setState(() => _accountFilterIndex = index),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  AdminSearchField(
                    controller: _userSearchCtrl,
                    hint: 'Search by name or email',
                    onChanged: (value) => setState(() => _userQuery = value),
                  ),
                ],
              ),
            ),
          ),
          if (loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: CircularProgressIndicator(color: AdminColors.blue),
              ),
            )
          else if (hasError)
            SliverFillRemaining(
              hasScrollBody: false,
              child: AdminEmptyState(
                icon: Icons.cloud_off_rounded,
                title: "Couldn't load accounts",
                message: service.errorMessage!,
                actionLabel: 'Try again',
                onAction: _refreshUsers,
              ),
            )
          else if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: AdminEmptyState(
                icon: _userQuery.trim().isNotEmpty
                    ? Icons.search_off_rounded
                    : Icons.groups_rounded,
                title: _userQuery.trim().isNotEmpty
                    ? 'No matching accounts'
                    : 'No accounts here yet',
                message: _userQuery.trim().isNotEmpty
                    ? 'Try a different name or email address.'
                    : (_accountFilterIndex == 0
                          ? 'Registered travelers will appear here.'
                          : 'No accounts match this filter right now.'),
                actionLabel: hasActiveFilter ? 'Clear filters' : null,
                onAction: hasActiveFilter
                    ? () {
                        _userSearchCtrl.clear();
                        setState(() {
                          _accountFilterIndex = 0;
                          _userQuery = '';
                        });
                      }
                    : null,
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 26),
              sliver: SliverList.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final user = filtered[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index == filtered.length - 1 ? 0 : 10,
                    ),
                    child: AccountCard(
                      user: user,
                      isCurrentUser: user.uid == currentUid,
                      onToggleAdmin: (value) => _handleRoleToggle(user, value),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  // ── Desktop chrome ─────────────────────────────────────────────────────────

  Widget _buildSidebar(UserModel user, int pendingCount) {
    final items = <(IconData, String, String, int)>[
      (
        Icons.receipt_long_rounded,
        'Orders',
        'Review & approve bookings',
        pendingCount,
      ),
      (Icons.flight_takeoff_rounded, 'Trips', 'Manage trip catalog', 0),
      (Icons.groups_rounded, 'Accounts', 'Users & admin roles', 0),
    ];

    return Container(
      width: 252,
      decoration: const BoxDecoration(gradient: AdminColors.sidebarGradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: const Icon(
                    Icons.flight_takeoff_rounded,
                    color: Colors.white,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TripNest',
                      style: roboto(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Admin Panel',
                      style: roboto(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [AdminColors.ice, AdminColors.sky],
                      ),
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
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name.isEmpty ? 'Admin' : user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: roboto(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: roboto(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'MANAGE',
              style: roboto(
                color: Colors.white.withValues(alpha: 0.45),
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < items.length; i++) _sidebarItem(i, items[i]),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
            child: GestureDetector(
              onTap: _handleLogout,
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      size: 18,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Sign out',
                      style: roboto(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebarItem(int index, (IconData, String, String, int) item) {
    final active = _navIndex == index;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _navIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.14),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: active
                      ? AdminColors.blue.withValues(alpha: 0.12)
                      : Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  item.$1,
                  size: 18,
                  color: active
                      ? AdminColors.blue
                      : Colors.white.withValues(alpha: 0.82),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.$2,
                      style: roboto(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: active ? AdminColors.navy : Colors.white,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      item.$3,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: roboto(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: active
                            ? AdminColors.inkSoft
                            : Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
              if (item.$4 > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AdminColors.danger,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    item.$4 > 99 ? '99+' : '${item.$4}',
                    style: roboto(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopTopBar() {
    const titles = ['Orders', 'Trips', 'Accounts'];
    const subtitles = [
      'Review, accept or reject traveler bookings',
      'Upload trips and control catalog visibility',
      'Manage traveler accounts and admin roles',
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titles[_navIndex],
                  style: roboto(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AdminColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitles[_navIndex],
                  style: roboto(fontSize: 12, color: AdminColors.inkSoft),
                ),
              ],
            ),
          ),
          if (_navIndex == 1) ...[
            ElevatedButton.icon(
              onPressed: () => _openTripEditor(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(
                'Add trip',
                style: roboto(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AdminColors.blue,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AdminColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AdminColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Online',
                  style: roboto(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AdminColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Tooltip(
            message: 'Refresh',
            child: GestureDetector(
              onTap: _refreshCurrentTab,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AdminColors.border),
                ),
                child: const Icon(
                  Icons.refresh_rounded,
                  size: 19,
                  color: AdminColors.inkSoft,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<void> _refreshBookings() async {
    final svc = context.read<BookingService>();
    await svc.loadAllBookings(force: true);
    if (!mounted) return;
    if (svc.allError != null) _showSnack(svc.allError!, error: true);
  }

  Future<void> _refreshTrips() async {
    final svc = context.read<TripService>();
    try {
      await svc.reloadTrips();
    } catch (e) {
      debugPrint('[Admin] refreshTrips failed: $e');
      if (!mounted) return;
      _showSnack('Could not refresh trips. Check your connection.', error: true);
    }
  }

  Future<void> _refreshUsers() async {
    final svc = context.read<AdminService>();
    await svc.loadUsers();
    if (!mounted) return;
    if (svc.errorMessage != null) _showSnack(svc.errorMessage!, error: true);
  }

  Future<void> _refreshCurrentTab() async {
    switch (_navIndex) {
      case 0:
        await _refreshBookings();
        break;
      case 1:
        await _refreshTrips();
        break;
      default:
        await _refreshUsers();
        break;
    }
  }

  Future<void> _updateBookingStatus(
    Booking booking,
    BookingStatus status, {
    bool rethrowError = false,
  }) async {
    final svc = context.read<BookingService>();
    try {
      await svc.updateStatus(booking.userId, booking.id, status);
      if (!mounted) return;
      _showSnack(
        'Booking marked as ${bookingStatusLabel(status).toLowerCase()}.',
      );
    } catch (e) {
      debugPrint('[Admin] updateBookingStatus failed: $e');
      if (!mounted) return;
      if (rethrowError) rethrow;
      _showSnack(
        'Could not update this booking. Check your connection and try again.',
        error: true,
      );
    }
  }

  Future<void> _confirmRejectBooking(Booking booking) async {
    final name = booking.tripName.isEmpty
        ? 'this trip'
        : '"${booking.tripName}"';
    final ok = await showAdminConfirmDialog(
      context,
      icon: Icons.block_rounded,
      color: AdminColors.danger,
      title: 'Reject this booking?',
      message: 'The traveler will be notified that the $name booking request was rejected.',
      confirmLabel: 'Reject',
      cancelLabel: 'Keep it',
    );
    if (!ok || !mounted) return;
    await _updateBookingStatus(booking, BookingStatus.rejected);
  }

  Future<void> _openBookingDetails(Booking booking) async {
    await showBookingDetailSheet(
      context,
      booking: booking,
      onUpdate: (status) =>
          _updateBookingStatus(booking, status, rethrowError: true),
    );
  }

  Future<void> _openTripEditor({TripModel? trip}) async {
    final svc = context.read<TripService>();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      useSafeArea: true,
      builder: (ctx) => TripEditorSheet(
        trip: trip,
        onSave: (updated) async {
          if (trip == null) {
            await svc.createTrip(updated);
            if (mounted) _showSnack('Trip published successfully.');
          } else {
            await svc.updateTrip(updated);
            if (mounted) _showSnack('Trip updated successfully.');
          }
        },
      ),
    );
  }

  Future<void> _toggleTripActive(TripModel trip, bool value) async {
    final svc = context.read<TripService>();
    final name = trip.name.isEmpty ? 'Trip' : trip.name;
    try {
      await svc.setTripActive(trip.id, value);
      if (!mounted) return;
      _showSnack(
        value
            ? '"$name" is now visible to travelers.'
            : '"$name" is now hidden from travelers.',
      );
    } catch (e) {
      debugPrint('[Admin] toggleTripActive failed: $e');
      if (!mounted) return;
      _showSnack('Could not change trip visibility. Please try again.', error: true);
    }
  }

  Future<void> _confirmDeleteTrip(TripModel trip) async {
    final name = trip.name.isEmpty ? 'This trip' : '"${trip.name}"';
    final ok = await showAdminConfirmDialog(
      context,
      icon: Icons.delete_outline_rounded,
      color: AdminColors.danger,
      title: 'Delete this trip?',
      message:
          '$name will be removed from the catalog and hidden from travelers. This cannot be undone.',
      confirmLabel: 'Delete Trip',
      cancelLabel: 'Keep Trip',
    );
    if (!ok || !mounted) return;

    final svc = context.read<TripService>();
    try {
      await svc.deleteTrip(trip.id);
      if (!mounted) return;
      _showSnack('Trip deleted from the catalog.');
    } catch (e) {
      debugPrint('[Admin] deleteTrip failed: $e');
      if (!mounted) return;
      _showSnack('Could not delete this trip. Please try again.', error: true);
    }
  }

  Future<void> _confirmReseedTrips() async {
    final ok = await showAdminConfirmDialog(
      context,
      icon: Icons.cloud_upload_rounded,
      color: AdminColors.blue,
      title: 'Restore default trips?',
      message:
          'This re-uploads the default TripNest trips and makes them visible again. Your custom trips are kept.',
      confirmLabel: 'Restore',
    );
    if (!ok || !mounted) return;

    final svc = context.read<TripService>();
    try {
      await svc.reseedDefaultTrips();
      if (!mounted) return;
      _showSnack('Default trips restored successfully.');
    } catch (e) {
      debugPrint('[Admin] reseedDefaultTrips failed: $e');
      if (!mounted) return;
      _showSnack('Could not restore default trips: $e', error: true);
    }
  }

  Future<void> _handleRoleToggle(UserModel user, bool value) async {
    final adminSvc = context.read<AdminService>();
    final auth = context.read<AuthService>();
    final actingUid = auth.currentUser?.uid;
    final label = user.name.trim().isEmpty ? user.email : user.name;

    if (actingUid != null && user.uid == actingUid) {
      _showSnack("You can't change your own admin access.", error: true);
      return;
    }

    if (value) {
      final ok = await showAdminConfirmDialog(
        context,
        icon: Icons.verified_user_rounded,
        color: AdminColors.purple,
        title: 'Make admin?',
        message:
            'Give $label full access to manage bookings, trips and accounts?',
        confirmLabel: 'Make Admin',
      );
      if (!ok || !mounted) return;
    } else {
      final ok = await showAdminConfirmDialog(
        context,
        icon: Icons.remove_moderator_rounded,
        color: AdminColors.danger,
        title: 'Remove admin access?',
        message:
            '$label will lose access to the admin dashboard and management tools.',
        confirmLabel: 'Remove Access',
      );
      if (!ok || !mounted) return;
    }

    try {
      await adminSvc.setAdminRole(
        uid: user.uid,
        isAdmin: value,
        actingUid: actingUid,
      );
      if (!mounted) return;
      _showSnack(
        value
            ? '$label is now an admin.'
            : 'Admin access removed from $label.',
      );
    } catch (e) {
      debugPrint('[Admin] setAdminRole failed: $e');
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      _showSnack(msg, error: true);
    }
  }

  void _jumpToPendingOrders() {
    setState(() {
      _navIndex = 0;
      _orderFilterIndex = 1;
    });
  }

  Future<void> _openProfileSheet(UserModel user, int pendingCount) async {
    final totalTrips = context.read<TripService>().trips.length;
    final totalUsers = context.read<AdminService>().users.length;
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (ctx) => AdminProfileSheet(
        user: user,
        pendingOrders: pendingCount,
        totalTrips: totalTrips,
        totalUsers: totalUsers,
        onLogout: _handleLogout,
      ),
    );
  }

  Future<void> _handleLogout() async {
    final auth = context.read<AuthService>();
    final bookings = context.read<BookingService>();
    final favorites = context.read<FavoritesService>();
    await auth.signOut();
    bookings.clearBookings();
    favorites.clearFavorites();
    if (!mounted) return;
    _toSignIn();
  }

  void _toSignIn() {
    if (!mounted) return;
    SmoothNavigation.resetTo(context, const SignInPage());
  }

  void _showSnack(String message, {bool error = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline_rounded : Icons.check_circle_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: roboto(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: error ? AdminColors.danger : AdminColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        margin: const EdgeInsets.all(14),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

class _AddTripButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddTripButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: AdminShadows.float,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: AdminColors.blue,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add_rounded, size: 15, color: Colors.white),
            ),
            const SizedBox(width: 7),
            Text(
              'Add trip',
              style: roboto(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: AdminColors.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccessDenied extends StatelessWidget {
  final VoidCallback onBack;

  const _AccessDenied({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminColors.sheet,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AdminColors.blue.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  size: 34,
                  color: AdminColors.blue,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Admin access required',
                style: roboto(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AdminColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Please sign in with an admin account.',
                textAlign: TextAlign.center,
                style: roboto(color: AdminColors.inkSoft, fontSize: 12.5),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: onBack,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.blue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Back to Sign In',
                  style: roboto(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
