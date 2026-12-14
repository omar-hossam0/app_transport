import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_transport/models/booking_model.dart';
import 'package:app_transport/models/trip_model.dart';
import 'package:app_transport/models/user_model.dart';
import 'package:app_transport/pages/admin/admin_theme.dart';
import 'package:app_transport/pages/admin/widgets/account_widgets.dart';
import 'package:app_transport/pages/admin/widgets/admin_common.dart';
import 'package:app_transport/pages/admin/widgets/admin_header.dart';
import 'package:app_transport/pages/admin/widgets/order_widgets.dart';
import 'package:app_transport/pages/admin/widgets/trip_widgets.dart';

Directory? _findFlutterFontsDir() {
  final candidates = <Directory>[];
  final env = Platform.environment['FLUTTER_ROOT'];
  if (env != null && env.isNotEmpty) {
    candidates.add(Directory('$env/bin/cache/artifacts/material_fonts'));
  }
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++) {
    candidates.add(Directory('${dir.path}/bin/cache/artifacts/material_fonts'));
    dir = dir.parent;
  }
  for (final candidate in candidates) {
    if (candidate.existsSync()) return candidate;
  }
  return null;
}

/// Registers the real Roboto font shipped with the Flutter SDK under every
/// family name `google_fonts` generates (`Roboto_400`, `Roboto_700`, ...), so
/// layout tests measure text with the same metrics as the app instead of the
/// square test font.
Future<void> _loadRobotoForTests() async {
  final dir = _findFlutterFontsDir();
  if (dir == null) return;

  const families = {
    'Roboto': 'roboto-regular.ttf',
    'Roboto_': 'roboto-regular.ttf',
    'Roboto_100': 'roboto-thin.ttf',
    'Roboto_300': 'roboto-light.ttf',
    'Roboto_400': 'roboto-regular.ttf',
    'Roboto_500': 'roboto-medium.ttf',
    'Roboto_600': 'roboto-bold.ttf',
    'Roboto_700': 'roboto-bold.ttf',
    'Roboto_800': 'roboto-black.ttf',
    'Roboto_900': 'roboto-black.ttf',
  };
  for (final entry in families.entries) {
    final file = File('${dir.path}/${entry.value}');
    if (!file.existsSync()) continue;
    final bytes = file.readAsBytesSync();
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadRobotoForTests);

  final user = UserModel(
    uid: 'u1',
    email: 'admin@gmail.com',
    name: 'Omar Hossam',
    isAdmin: true,
    createdAt: DateTime(2026, 3, 12),
    lastLogin: DateTime(2026, 12, 14),
  );

  final bookings = [
    Booking(
      id: 'FLY-1734000000000-123',
      tripName: 'Pyramids & Landmarks Flight',
      tripImage: '',
      date: DateTime(2026, 12, 15),
      time: '10:00 AM',
      travelers: 2,
      pricePerPerson: 240,
      paymentMethod: 'Visa',
      pickupLocation: 'Cairo International Airport',
      dropoffLocation: 'Cairo International Airport',
      routeLabel: 'Airport -> Pyramids -> Sphinx -> Airport',
      accentColor: AdminColors.gold,
      userId: 'u2',
      userEmail: 'amor.hossam2005@gmail.com',
      userName: 'Omar Hossam',
      status: BookingStatus.pending,
      createdAt: DateTime(2026, 12, 14, 10, 30),
    ),
    Booking(
      id: 'TRX-1734000000000-456',
      tripName: 'Citadel & Nile Aerial Tour',
      tripImage: '',
      date: DateTime(2026, 12, 20),
      time: '10:00 AM',
      travelers: 1,
      pricePerPerson: 120,
      paymentMethod: 'Cash',
      pickupLocation: 'Cairo International Airport',
      dropoffLocation: 'Cairo International Airport',
      routeLabel: 'Airport -> Citadel -> Nile -> Airport',
      accentColor: AdminColors.orange,
      userId: 'u3',
      userEmail: 'sara@example.com',
      userName: 'Sara Ahmed',
      status: BookingStatus.accepted,
      createdAt: DateTime(2026, 12, 13, 9, 0),
    ),
  ];

  final trips = [
    TripModel(
      id: 'flying_1',
      type: TripType.flying,
      name: 'Citadel & Nile Aerial Tour',
      durationMinutes: 70,
      flightMinutes: 15,
      priceUsd: 120,
      accentColorValue: 0xFF8B4513,
      isActive: true,
    ),
    TripModel(
      id: 'transit_1',
      type: TripType.transit,
      name: 'Pyramids, NMEC & Nile Corniche',
      durationMinutes: 480,
      priceUsd: 220,
      accentColorValue: 0xFF0D7377,
      isActive: false,
    ),
  ];

  final users = [
    user,
    UserModel(
      uid: 'u2',
      email: 'amor.hossam2005@gmail.com',
      name: 'Omar Hossam',
      createdAt: DateTime(2026, 5, 2),
      lastLogin: DateTime(2026, 12, 14),
    ),
    UserModel(
      uid: 'u3',
      email: 'sara.ahmed@example.com',
      name: 'Sara Ahmed',
      isAdmin: true,
      createdAt: DateTime(2026, 1, 20),
      lastLogin: DateTime(2026, 12, 10),
    ),
  ];

  testWidgets('Admin orders widgets render at phone size', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: AdminColors.sheet,
          body: Column(
            children: [
              AdminHeroHeader(
                user: user,
                title: 'Good morning, Omar 👋',
                subtitle: "Here's what's happening with your bookings today.",
                emblemIcon: Icons.receipt_long_rounded,
                pendingCount: 1,
                onAvatarTap: () {},
                onBellTap: () {},
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  child: ColoredBox(
                    color: AdminColors.sheet,
                    child: ListView(
                      padding: const EdgeInsets.all(14),
                      children: [
                        OrderStatsGrid(
                          bookings: bookings,
                          selectedFilterIndex: 0,
                          onSelectFilter: (_) {},
                        ),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              AdminFilterChip(
                                label: 'All',
                                count: 2,
                                selected: true,
                                onTap: () {},
                              ),
                              const SizedBox(width: 8),
                              AdminFilterChip(
                                label: 'Pending',
                                count: 1,
                                selected: false,
                                accent: AdminColors.warning,
                                onTap: () {},
                              ),
                              const SizedBox(width: 8),
                              AdminFilterChip(
                                label: 'Accepted',
                                count: 1,
                                selected: false,
                                accent: AdminColors.purple,
                                onTap: () {},
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        AdminSearchField(
                          controller: TextEditingController(),
                          hint: 'Search by trip, traveler or booking ref',
                          onChanged: (_) {},
                        ),
                        const SizedBox(height: 12),
                        for (final b in bookings)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: OrderCard(
                              booking: b,
                              onTap: () {},
                              onQuickAccept: b.status == BookingStatus.pending
                                  ? () {}
                                  : null,
                              onQuickReject: b.status == BookingStatus.pending
                                  ? () {}
                                  : null,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin trips widgets render at phone size', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: AdminColors.sheet,
          body: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              TripStatsRow(
                trips: trips,
                selectedIndex: 0,
                onSelect: (_) {},
              ),
              const SizedBox(height: 12),
              TripSegmentedTabs(
                selectedIndex: 0,
                segments: const [('All Trips', 2), ('Active', 1), ('Inactive', 1)],
                onChanged: (_) {},
              ),
              const SizedBox(height: 10),
              for (final t in trips)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TripCard(
                    trip: t,
                    onToggle: (_) {},
                    onEdit: () {},
                    onDelete: () {},
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin accounts widgets render at phone size', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: AdminColors.sheet,
          body: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              AccountStatsRow(
                users: users,
                selectedIndex: 0,
                onSelect: (_) {},
              ),
              const SizedBox(height: 12),
              for (final u in users)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AccountCard(
                    user: u,
                    isCurrentUser: u.uid == user.uid,
                    onToggleAdmin: (_) {},
                  ),
                ),
              const SizedBox(height: 8),
              AdminBottomNav(
                currentIndex: 0,
                pendingOrders: 1,
                onTap: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Trip catalog header with Add trip action fits small phones', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360 * 3, 800 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: DecoratedBox(
          decoration: const BoxDecoration(gradient: AdminColors.headerGradient),
          child: Column(
            children: [
              AdminHeroHeader(
                user: user,
                title: 'Trip Catalog',
                subtitle:
                    'Upload new trips and control what travelers can book.',
                emblemIcon: Icons.flight_takeoff_rounded,
                pendingCount: 12,
                onAvatarTap: () {},
                onBellTap: () {},
                action: GestureDetector(
                  onTap: () {},
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_rounded, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          'Add trip',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'Roboto_800',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Booking detail sheet renders without overflow', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: BookingDetailSheet(
            booking: bookings.first,
            onUpdate: (_) async {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('Update booking status'), findsOneWidget);
  });

  testWidgets('Admin profile sheet renders without overflow', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: AdminProfileSheet(
              user: user,
              pendingOrders: 1,
              totalTrips: 2,
              totalUsers: 3,
              onLogout: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('Sign out'), findsOneWidget);
  });
}
