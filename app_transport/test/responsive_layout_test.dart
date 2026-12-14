import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app_transport/models/booking_model.dart';
import 'package:app_transport/models/trip_model.dart';
import 'package:app_transport/models/user_model.dart';
import 'package:app_transport/pages/admin/admin_theme.dart';
import 'package:app_transport/pages/admin/widgets/account_widgets.dart';
import 'package:app_transport/pages/admin/widgets/admin_common.dart';
import 'package:app_transport/pages/admin/widgets/order_widgets.dart';
import 'package:app_transport/pages/admin/widgets/trip_widgets.dart';
import 'package:app_transport/pages/places_page.dart';
import 'package:app_transport/pages/services_page.dart';
import 'package:app_transport/services/language_service.dart';

Directory? _findFlutterFontsDir() {
  final candidates = <Directory>[];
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

  Future<void> pumpAt(
    WidgetTester tester,
    Widget child, {
    required Size size,
  }) async {
    tester.view.physicalSize = Size(size.width * 3, size.height * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => LanguageService(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: child,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('Services page fits small phones', (tester) async {
    await pumpAt(
      tester,
      const ServicesPage(),
      size: const Size(320, 568),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Our Services'), findsOneWidget);
  });

  testWidgets('Places page fits small phones', (tester) async {
    await pumpAt(
      tester,
      const PlacesPage(),
      size: const Size(320, 568),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Popular Places'), findsOneWidget);
  });

  testWidgets('Admin cards fit 320px phones', (tester) async {
    final booking = Booking(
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
      routeLabel: 'Airport -> Pyramids -> Airport',
      accentColor: AdminColors.gold,
      userId: 'u2',
      userEmail: 'amor.hossam2005@gmail.com',
      userName: 'Omar Hossam',
      status: BookingStatus.pending,
      createdAt: DateTime(2026, 12, 14),
    );
    final trip = TripModel(
      id: 'flying_1',
      type: TripType.flying,
      name: 'Citadel & Nile Aerial Tour',
      durationMinutes: 70,
      priceUsd: 120,
      accentColorValue: 0xFF8B4513,
      isActive: true,
    );
    final user = UserModel(
      uid: 'u2',
      email: 'amor.hossam2005@gmail.com',
      name: 'Omar Hossam',
      createdAt: DateTime(2026, 5, 2),
      lastLogin: DateTime(2026, 12, 14),
    );

    await pumpAt(
      tester,
      Scaffold(
        backgroundColor: AdminColors.sheet,
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            OrderCard(
              booking: booking,
              onTap: () {},
              onQuickAccept: () {},
              onQuickReject: () {},
            ),
            const SizedBox(height: 10),
            TripCard(
              trip: trip,
              onToggle: (_) {},
              onEdit: () {},
              onDelete: () {},
            ),
            const SizedBox(height: 10),
            AccountCard(
              user: user,
              isCurrentUser: false,
              onToggleAdmin: (_) {},
            ),
            const SizedBox(height: 10),
            AdminBottomNav(currentIndex: 0, pendingOrders: 1, onTap: (_) {}),
          ],
        ),
      ),
      size: const Size(320, 568),
    );
    expect(tester.takeException(), isNull);
  });
}
