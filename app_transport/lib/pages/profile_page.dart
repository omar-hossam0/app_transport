import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../widgets/trip_image.dart';
import 'auth_widgets.dart';
import 'help_center_page.dart';
import 'contact_us_page.dart';
import 'privacy_policy_page.dart';
import 'terms_conditions_page.dart';
import 'sign_in_page.dart';
import '../services/auth_service.dart';
import '../services/favorites_service.dart';
import '../services/booking_service.dart';
import '../services/language_service.dart';
import '../services/smooth_navigation.dart';

// ── Card brand SVG logos ────────────────────────────────────────────────────
const _kVisaSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 750 471">
  <rect width="750" height="471" rx="40" fill="#1a1f71"/>
  <path d="M300 189.2l-48.6 92.2H230l-23.9-73.6c-1.4-5.6-2.7-7.6-7-10-7.1-3.9-18.7-7.5-29-9.7l.7-3.4h49.7c6.3 0 12 4.2 13.5 11.5l12.3 65.5 30.5-77H300zm108.5 62c.1-29.9-41.4-31.6-41.1-44.9.1-4.1 4-8.4 12.5-9.5 4.2-.6 15.8-.9 28.9 5.1l5.2-24.1c-7-2.5-16-5-27.2-5-28.7 0-48.9 15.3-49.1 37.1-.2 16.1 14.4 25.2 25.3 30.5 11.3 5.5 15.1 9.1 15.1 14 0 7.5-9 10.9-17.4 11-14.6.3-23-3.9-29.7-6.9l-5.2 24.5c6.7 3.1 19.2 5.8 32.2 6 30.4 0 50.2-15 50.3-38.8V251.2zm75.7 55.2h22.5L478.5 189.2h-20.8c-5.5 0-10.1 3.2-12.1 8l-42.6 95.2h29.9l5.9-16.4H478l3.2 16.4zm-41.7-39l14.8-40.7 8.5 40.7h-23.3zm-133.2-94.2l-23.5 95.2H258l23.5-95.2h27.8z" fill="#fff"/>
</svg>
''';

const _kMastercardSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 152.4 108">
  <rect width="152.4" height="108" rx="10" fill="#252525"/>
  <circle cx="60.2" cy="54" r="33" fill="#eb001b"/>
  <circle cx="92.2" cy="54" r="33" fill="#f79e1b"/>
  <path d="M76.2 26.3a33 33 0 0 1 0 55.4 33 33 0 0 1 0-55.4z" fill="#ff5f00"/>
</svg>
''';

// ─────────────────────────────────────────────────────────────────────────────
//  ProfilePage
// ─────────────────────────────────────────────────────────────────────────────
class ProfilePage extends StatefulWidget {
  final VoidCallback? onLogout;
  const ProfilePage({super.key, this.onLogout});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // ── User data ──────────────────────────────────────────────────────────────
  String _name = 'Omar Hossam';
  String _email = 'omar.hossam@email.com';
  String _phone = '+20 101 234 5678';
  String _photoUrl = '';
  bool _didLoadUser = false;
  bool _isUploadingPhoto = false;

  // ── Payment cards ──────────────────────────────────────────────────────────
  final List<Map<String, String>> _cards = [
    {'type': 'Visa', 'last4': '4242', 'expiry': '12/27', 'default': 'true'},
    {
      'type': 'Mastercard',
      'last4': '8812',
      'expiry': '08/26',
      'default': 'false',
    },
  ];

  // ── Preferences ───────────────────────────────────────────────────────────
  bool _notifyTrips = true;
  bool _notifyOffers = false;
  bool _notifyReminder = true;

  String _t(String en, String ar) =>
      context.read<LanguageService>().isArabic ? ar : en;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didLoadUser) return;
    final user = context.read<AuthService>().currentUser;
    if (user != null) {
      setState(() {
        _name = user.name;
        _email = user.email;
        _phone = user.phoneNumber;
        _photoUrl = user.photoUrl;
      });
    }
    _didLoadUser = true;
  }

  Future<String?> _handleChangePhoto() async {
    if (_isUploadingPhoto) return null;
    final auth = context.read<AuthService>();
    final user = auth.currentUser;
    if (user == null) return null;

    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 720,
    );
    if (file == null) return null;

    setState(() => _isUploadingPhoto = true);
    try {
      final bytes = await file.readAsBytes();
      const maxBytes = 700 * 1024;
      if (bytes.length > maxBytes) {
        _snack(
          _t(
            'Image too large. Please choose a smaller photo',
            'الصورة كبيرة جدا. من فضلك اختر صورة اصغر',
          ),
        );
        return null;
      }

      final base64Url = _bytesToDataUrl(bytes, file.name);
      final ok = await auth.updateUserPhotoUrl(base64Url);
      if (!mounted) return null;
      if (ok) {
        setState(() => _photoUrl = base64Url);
        _snack(_t('Profile photo updated', 'تم تحديث الصورة الشخصية'));
        return base64Url;
      }
      _snack(_t('Failed to update photo', 'فشل تحديث الصورة'));
      return null;
    } catch (e) {
      debugPrint('[Profile] Failed to upload photo: $e');
      if (mounted) {
        _snack(_t('Failed to update photo', 'فشل تحديث الصورة'));
      }
      return null;
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  String _bytesToDataUrl(Uint8List bytes, String fileName) {
    final lower = fileName.toLowerCase();
    final mime = lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
        ? 'image/webp'
        : lower.endsWith('.gif')
        ? 'image/gif'
        : 'image/jpeg';
    final encoded = base64Encode(bytes);
    return 'data:$mime;base64,$encoded';
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageService>();
    final topPad = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFE8F4F8),
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Header bar ───────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(26),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x0A000000),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                padding: EdgeInsets.fromLTRB(22, topPad + 14, 22, 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _t('Profile', 'الملف الشخصي'),
                        style: roboto(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1A1A2E),
                        ),
                      ),
                    ),
                    _iconBtn(
                      Icons.settings_outlined,
                      onTap: () => _showSettingsSnack(),
                    ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
                child: Column(
                  children: [
                    // ── 1. User info card ───────────────────────────────────
                    _UserInfoCard(
                      name: _name,
                      email: _email,
                      phone: _phone,
                      photoUrl: _photoUrl,
                      onChangePhoto: _handleChangePhoto,
                      onEdit: () => _showEditProfile(),
                    ),

                    const SizedBox(height: 18),

                    // ── 2. Account Settings ─────────────────────────────────
                    _SectionBlock(
                      icon: Icons.manage_accounts_rounded,
                      title: _t('Account Settings', 'اعدادات الحساب'),
                      children: [
                        _SectionTile(
                          icon: Icons.lock_outline_rounded,
                          label: _t('Change Password', 'تغيير كلمة المرور'),
                          onTap: () => _showChangePassword(),
                        ),
                        _SectionTile(
                          icon: Icons.swap_horiz_rounded,
                          label: _t('Switch Account', 'تبديل الحساب'),
                          onTap: () => _showSwitchAccount(),
                        ),
                        _SectionTile(
                          icon: Icons.logout_rounded,
                          label: _t('Log Out', 'تسجيل الخروج'),
                          labelColor: const Color(0xFFE02850),
                          iconColor: const Color(0xFFE02850),
                          onTap: () => _confirmLogout(),
                          showDivider: false,
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // ── 3. Language ─────────────────────────────────────────
                    _SectionBlock(
                      icon: Icons.language_rounded,
                      title: _t('Language', 'اللغة'),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: _LanguageSelector(
                            selectedCode: language.isArabic ? 'ar' : 'en',
                            onChanged: (code) async {
                              await context
                                  .read<LanguageService>()
                                  .setLanguageCode(code);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    code == 'ar'
                                        ? 'تم تغيير اللغة إلى العربية'
                                        : 'Language changed to English',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                  backgroundColor: kBlue,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // ── 4. Payment Methods ──────────────────────────────────
                    _SectionBlock(
                      icon: Icons.credit_card_rounded,
                      title: _t('Payment Methods', 'طرق الدفع'),
                      trailing: _smallBtn(
                        _t('Add Card', 'اضافة بطاقة'),
                        Icons.add,
                        onTap: () => _showAddCard(),
                      ),
                      children: [
                        ..._cards.asMap().entries.map(
                          (e) => _PaymentCardTile(
                            card: e.value,
                            isDefault: e.value['default'] == 'true',
                            onSetDefault: () => setState(() {
                              for (var c in _cards) {
                                c['default'] = 'false';
                              }
                              _cards[e.key]['default'] = 'true';
                            }),
                            onRemove: () =>
                                setState(() => _cards.removeAt(e.key)),
                            showDivider: e.key < _cards.length - 1,
                          ),
                        ),
                        if (_cards.isEmpty)
                          _emptyRow(
                            _t(
                              'No saved cards yet',
                              'لا توجد بطاقات محفوظة بعد',
                            ),
                            Icons.credit_card_off_rounded,
                          ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // ── 5. Preferences ──────────────────────────────────────
                    _SectionBlock(
                      icon: Icons.tune_rounded,
                      title: _t('Preferences', 'التفضيلات'),
                      children: [
                        _ToggleTile(
                          icon: Icons.flight_takeoff_rounded,
                          label: _t('Trip Notifications', 'اشعارات الرحلات'),
                          value: _notifyTrips,
                          onChanged: (v) => setState(() => _notifyTrips = v),
                        ),
                        _ToggleTile(
                          icon: Icons.local_offer_rounded,
                          label: _t('Deals & Discounts', 'العروض والخصومات'),
                          value: _notifyOffers,
                          onChanged: (v) => setState(() => _notifyOffers = v),
                        ),
                        _ToggleTile(
                          icon: Icons.alarm_rounded,
                          label: _t('Trip Reminder', 'تذكير الرحلة'),
                          value: _notifyReminder,
                          onChanged: (v) => setState(() => _notifyReminder = v),
                          showDivider: false,
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // ── 6. Support ──────────────────────────────────────────
                    _SectionBlock(
                      icon: Icons.support_agent_rounded,
                      title: _t('Support', 'الدعم'),
                      children: [
                        _SectionTile(
                          icon: Icons.help_outline_rounded,
                          label: _t('Help Center', 'مركز المساعدة'),
                          onTap: _openHelpCenter,
                        ),
                        _SectionTile(
                          icon: Icons.mail_outline_rounded,
                          label: _t('Contact Us', 'تواصل معنا'),
                          sub: 'support@apptransport.com',
                          onTap: _openContactUs,
                          showDivider: false,
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // ── 7. Legal ────────────────────────────────────────────
                    _SectionBlock(
                      icon: Icons.gavel_rounded,
                      title: _t('Legal', 'القانونية'),
                      children: [
                        _SectionTile(
                          icon: Icons.privacy_tip_outlined,
                          label: _t('Privacy Policy', 'سياسة الخصوصية'),
                          onTap: _openPrivacyPolicy,
                        ),
                        _SectionTile(
                          icon: Icons.description_outlined,
                          label: _t('Terms & Conditions', 'الشروط والاحكام'),
                          onTap: _openTerms,
                          showDivider: false,
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  Widget _iconBtn(IconData icon, {required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F4F8),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: kBlue),
        ),
      );

  Widget _smallBtn(
    String label,
    IconData icon, {
    required VoidCallback onTap,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: kBlue,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: roboto(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _emptyRow(String msg, IconData icon) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: Colors.grey.shade400, size: 18),
        const SizedBox(width: 8),
        Text(msg, style: roboto(color: Colors.grey.shade400, fontSize: 13)),
      ],
    ),
  );

  void _snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        msg,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF3B82F6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  void _showSettingsSnack() =>
      _snack(_t('Settings page coming soon', 'صفحة الاعدادات قريبا'));

  void _openHelpCenter() {
    SmoothNavigation.slideRight(
      context,
      (_) => const HelpCenterPage(),
      routeName: 'help_center',
    );
  }

  void _openContactUs() {
    SmoothNavigation.slideRight(
      context,
      (_) => const ContactUsPage(),
      routeName: 'contact_us',
    );
  }

  void _openPrivacyPolicy() {
    SmoothNavigation.slideRight(
      context,
      (_) => const PrivacyPolicyPage(),
      routeName: 'privacy_policy',
    );
  }

  void _openTerms() {
    SmoothNavigation.slideRight(
      context,
      (_) => const TermsConditionsPage(),
      routeName: 'terms_conditions',
    );
  }

  // ── Edit Profile ───────────────────────────────────────────────────────────
  void _showEditProfile() {
    final nameCtrl = TextEditingController(text: _name);
    final phoneCtrl = TextEditingController(text: _phone);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditProfileSheet(
        nameCtrl: nameCtrl,
        phoneCtrl: phoneCtrl,
        photoUrl: _photoUrl,
        onChangePhoto: _handleChangePhoto,
        onSave: (name, phone) async {
          final auth = context.read<AuthService>();
          final ok = await auth.updateUserProfile(
            name: name,
            phoneNumber: phone,
          );
          if (!mounted) return;
          if (ok) {
            setState(() {
              _name = name;
              _phone = phone;
            });
            Navigator.pop(ctx);
            _snack(
              _t('Profile updated successfully', 'تم تحديث الملف الشخصي بنجاح'),
            );
          } else {
            _snack(_t('Failed to update profile', 'فشل تحديث الملف الشخصي'));
          }
        },
      ),
    );
  }

  // ── Change Password ────────────────────────────────────────────────────────
  void _showChangePassword() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ChangePasswordSheet(
        isArabic: context.read<LanguageService>().isArabic,
      ),
    );
  }

  // ── Switch Account ─────────────────────────────────────────────────────────
  void _showSwitchAccount() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ConfirmSheet(
        icon: Icons.swap_horiz_rounded,
        iconColor: kBlue,
        title: _t('Switch Account', 'تبديل الحساب'),
        body: _t(
          'You will be logged out of your current account. Continue?',
          'سيتم تسجيل الخروج من حسابك الحالي. هل تريد المتابعة؟',
        ),
        confirmLabel: _t('Switch', 'تبديل'),
        confirmColor: kBlue,
        onConfirm: () async {
          final auth = context.read<AuthService>();
          final favorites = context.read<FavoritesService>();
          final bookings = context.read<BookingService>();

          await auth.logAccountSwitch();
          favorites.clearFavorites();
          bookings.clearBookings();
          await auth.signOut();

          if (!mounted) return;

          // Navigate directly to sign in
          SmoothNavigation.resetTo(context, const SignInPage());
        },
      ),
    );
  }

  // ── Logout confirm ─────────────────────────────────────────────────────────
  void _confirmLogout() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ConfirmSheet(
        icon: Icons.logout_rounded,
        iconColor: const Color(0xFFE02850),
        title: _t('Log Out', 'تسجيل الخروج'),
        body: _t(
          'Are you sure you want to log out of App Transport?',
          'هل انت متأكد انك تريد تسجيل الخروج من التطبيق؟',
        ),
        confirmLabel: _t('Log Out', 'تسجيل الخروج'),
        confirmColor: const Color(0xFFE02850),
        onConfirm: () async {
          final auth = context.read<AuthService>();
          final favorites = context.read<FavoritesService>();
          final bookings = context.read<BookingService>();

          // Clear favorites first
          favorites.clearFavorites();
          bookings.clearBookings();

          // Sign out
          await auth.signOut();

          if (!mounted) return;

          // Navigate directly to sign in
          SmoothNavigation.resetTo(context, const SignInPage());
        },
      ),
    );
  }

  // ── Add Card ───────────────────────────────────────────────────────────────
  void _showAddCard() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AddCardSheet(
        onSave: (card) {
          setState(() => _cards.add(card));
          Navigator.pop(ctx);
          _snack(_t('Card added successfully', 'تمت اضافة البطاقة بنجاح'));
        },
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  User Info Card
// ═════════════════════════════════════════════════════════════════════════════
class _UserInfoCard extends StatelessWidget {
  final String name, email, phone;
  final String photoUrl;
  final Future<String?> Function() onChangePhoto;
  final VoidCallback onEdit;
  const _UserInfoCard({
    required this.name,
    required this.email,
    required this.phone,
    required this.photoUrl,
    required this.onChangePhoto,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<LanguageService>().isArabic;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0B000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Avatar
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [kBlue, kLightBlue],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: kBlue.withValues(alpha: 0.30),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: photoUrl.isEmpty
                      ? const Icon(
                          Icons.person_rounded,
                          color: Colors.white,
                          size: 44,
                        )
                      : TripImage(
                          imageUrl: photoUrl,
                          fit: BoxFit.cover,
                          width: 86,
                          height: 86,
                        ),
                ),
              ),
              GestureDetector(
                onTap: onChangePhoto,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: kBlue,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: roboto(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1A1A2E),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            email,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: roboto(fontSize: 13, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 2),
          Text(
            phone,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: roboto(fontSize: 13, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 16),
          // Info chips row
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoChip(
                icon: Icons.flight_rounded,
                label: isArabic ? '12 رحلة' : '12 Trips',
                color: kBlue,
              ),
              _InfoChip(
                icon: Icons.star_rounded,
                label: isArabic ? 'تقييم 4.8' : '4.8 Rating',
                color: const Color(0xFFFFC107),
              ),
              _InfoChip(
                icon: Icons.calendar_month_rounded,
                label: isArabic ? 'منذ 2024' : 'Since 2024',
                color: const Color(0xFF4CAF50),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Edit Profile button
          GestureDetector(
            onTap: onEdit,
            child: Container(
              width: double.infinity,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kBlue, kLightBlue],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(13),
                boxShadow: [
                  BoxShadow(
                    color: kBlue.withValues(alpha: 0.30),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.edit_rounded, color: Colors.white, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    isArabic ? 'تعديل الملف الشخصي' : 'Edit Profile',
                    style: roboto(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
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

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: roboto(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  Section Block
// ═════════════════════════════════════════════════════════════════════════════
class _SectionBlock extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> children;
  final Widget? trailing;
  const _SectionBlock({
    required this.icon,
    required this.title,
    required this.children,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0B000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Section header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: kBlue.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: kBlue),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: roboto(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1A1A2E),
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
          Container(height: 1, color: const Color(0xFFE8F4F8)),
          ...children,
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  Section Tile
// ═════════════════════════════════════════════════════════════════════════════
class _SectionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? sub;
  final Color? labelColor;
  final Color? iconColor;
  final VoidCallback onTap;
  final bool showDivider;
  const _SectionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.sub,
    this.labelColor,
    this.iconColor,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: (iconColor ?? kBlue).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: iconColor ?? kBlue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: roboto(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: labelColor ?? const Color(0xFF1A1A2E),
                        ),
                      ),
                      if (sub != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          sub!,
                          style: roboto(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(height: 1, color: const Color(0xFFF0F6FB)),
          ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  Toggle Tile
// ═════════════════════════════════════════════════════════════════════════════
class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool showDivider;
  const _ToggleTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: kBlue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: kBlue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: roboto(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1A1A2E),
                  ),
                ),
              ),
              Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: kBlue,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ],
          ),
        ),
        if (showDivider)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(height: 1, color: const Color(0xFFF0F6FB)),
          ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  Language Selector
// ═════════════════════════════════════════════════════════════════════════════
class _LanguageSelector extends StatelessWidget {
  final String selectedCode;
  final ValueChanged<String> onChanged;
  const _LanguageSelector({
    required this.selectedCode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const langs = [('en', 'English', '🇬🇧'), ('ar', 'العربية', '🇪🇬')];
    return Row(
      children: langs.map((l) {
        final active = selectedCode == l.$1;
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(l.$1),
            child: Container(
              margin: EdgeInsets.only(right: l == langs.first ? 8 : 0),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: active ? kBlue : const Color(0xFFE8F4F8),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: active ? kBlue : Colors.grey.shade200,
                ),
              ),
              child: Column(
                children: [
                  Text(l.$3, style: const TextStyle(fontSize: 22)),
                  const SizedBox(height: 4),
                  Text(
                    l.$2,
                    style: roboto(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : const Color(0xFF1A1A2E),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  Payment Card Tile
// ═════════════════════════════════════════════════════════════════════════════
class _PaymentCardTile extends StatelessWidget {
  final Map<String, String> card;
  final bool isDefault;
  final VoidCallback onSetDefault;
  final VoidCallback onRemove;
  final bool showDivider;
  const _PaymentCardTile({
    required this.card,
    required this.isDefault,
    required this.onSetDefault,
    required this.onRemove,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<LanguageService>().isArabic;
    final isVisa = card['type'] == 'Visa';
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              // Card logo
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 56,
                  height: 36,
                  child: SvgPicture.string(
                    isVisa ? _kVisaSvg : _kMastercardSvg,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '•••• •••• •••• ${card['last4']}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: roboto(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1A1A2E),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isDefault)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: kBlue.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isArabic ? 'افتراضي' : 'Default',
                              style: roboto(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: kBlue,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isArabic
                          ? 'ينتهي ${card['expiry']}'
                          : 'Expires ${card['expiry']}',
                      style: roboto(fontSize: 11, color: Colors.grey.shade500),
                    ),
                  ],
                ),
              ),
              // Actions
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: Colors.grey.shade400,
                  size: 20,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                onSelected: (v) {
                  if (v == 'default') onSetDefault();
                  if (v == 'remove') onRemove();
                },
                itemBuilder: (_) => [
                  if (!isDefault)
                    PopupMenuItem(
                      value: 'default',
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            size: 16,
                            color: kBlue,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isArabic ? 'تعيين كافتراضي' : 'Set as Default',
                            style: roboto(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  PopupMenuItem(
                    value: 'remove',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: Color(0xFFE02850),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isArabic ? 'حذف' : 'Remove',
                          style: roboto(
                            fontSize: 13,
                            color: const Color(0xFFE02850),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (showDivider)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(height: 1, color: const Color(0xFFF0F6FB)),
          ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  Edit Profile Sheet
// ═════════════════════════════════════════════════════════════════════════════
class _EditProfileSheet extends StatefulWidget {
  final TextEditingController nameCtrl;
  final TextEditingController phoneCtrl;
  final String photoUrl;
  final Future<String?> Function() onChangePhoto;
  final void Function(String name, String phone) onSave;
  const _EditProfileSheet({
    required this.nameCtrl,
    required this.phoneCtrl,
    required this.photoUrl,
    required this.onChangePhoto,
    required this.onSave,
  });

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late String _photoUrl;
  bool _isChangingPhoto = false;

  @override
  void initState() {
    super.initState();
    _photoUrl = widget.photoUrl;
  }

  Future<void> _changePhoto() async {
    if (_isChangingPhoto) return;
    setState(() => _isChangingPhoto = true);
    final url = await widget.onChangePhoto();
    if (!mounted) return;
    if (url != null && url.isNotEmpty) {
      setState(() => _photoUrl = url);
    }
    setState(() => _isChangingPhoto = false);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<LanguageService>().isArabic;
    final btm = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: btm),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: (MediaQuery.of(context).size.height - btm) * 0.92,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
          _SheetHandle(),
          const SizedBox(height: 16),
          Text(
            isArabic ? 'تعديل الملف الشخصي' : 'Edit Profile',
            style: roboto(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: 74,
            height: 74,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [kBlue, kLightBlue],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: ClipOval(
              child: _photoUrl.isEmpty
                  ? const Icon(
                      Icons.person_rounded,
                      color: Colors.white,
                      size: 38,
                    )
                  : TripImage(
                      imageUrl: _photoUrl,
                      fit: BoxFit.cover,
                      width: 74,
                      height: 74,
                    ),
            ),
          ),
          TextButton.icon(
            onPressed: _isChangingPhoto ? null : _changePhoto,
            icon: _isChangingPhoto
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.camera_alt_rounded, size: 15, color: kBlue),
            label: Text(
              isArabic ? 'تغيير الصورة' : 'Change Photo',
              style: roboto(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: kBlue,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _SheetField(
            controller: widget.nameCtrl,
            label: isArabic ? 'الاسم الكامل' : 'Full Name',
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 12),
          _SheetField(
            controller: widget.phoneCtrl,
            label: isArabic ? 'رقم الهاتف' : 'Phone Number',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 20),
          _SheetPrimaryBtn(
            label: isArabic ? 'حفظ التغييرات' : 'Save Changes',
            onTap: () => widget.onSave(
              widget.nameCtrl.text.trim(),
              widget.phoneCtrl.text.trim(),
            ),
          ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  Change Password Sheet
// ═════════════════════════════════════════════════════════════════════════════
class _ChangePasswordSheet extends StatefulWidget {
  final bool isArabic;
  const _ChangePasswordSheet({required this.isArabic});

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscureCur = true, _obscureNew = true, _obscureConf = true;
  bool _isSaving = false;

  Future<void> _handleUpdatePassword() async {
    if (_isSaving) return;

    final current = _currentCtrl.text.trim();
    final next = _newCtrl.text.trim();
    final confirm = _confirmCtrl.text.trim();

    if (current.isEmpty || next.isEmpty || confirm.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isArabic
                ? 'برجاء ملء كل حقول كلمة المرور'
                : 'Please fill all password fields',
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (next != confirm) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isArabic
                ? 'كلمة المرور الجديدة وتأكيدها غير متطابقين'
                : 'New password and confirmation do not match',
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (next.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isArabic
                ? 'كلمة المرور يجب ان تكون 6 حروف على الاقل'
                : 'Password must be at least 6 characters',
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final auth = context.read<AuthService>();
    final ok = await auth.changePassword(
      currentPassword: current,
      newPassword: next,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isArabic
                ? 'تم تحديث كلمة المرور وحفظها في قاعدة البيانات'
                : 'Password updated and saved to database',
          ),
          backgroundColor: kBlue,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final err =
        auth.errorMessage ??
        (widget.isArabic
            ? 'فشل تحديث كلمة المرور'
            : 'Failed to update password');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final btm = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: btm),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: (MediaQuery.of(context).size.height - btm) * 0.92,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
          _SheetHandle(),
          const SizedBox(height: 16),
          Text(
            widget.isArabic ? 'تغيير كلمة المرور' : 'Change Password',
            style: roboto(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 20),
          _SheetField(
            controller: _currentCtrl,
            label: widget.isArabic ? 'كلمة المرور الحالية' : 'Current Password',
            icon: Icons.lock_outline_rounded,
            obscure: _obscureCur,
            suffix: IconButton(
              icon: Icon(
                _obscureCur
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
                color: Colors.grey.shade400,
              ),
              onPressed: () => setState(() => _obscureCur = !_obscureCur),
            ),
          ),
          const SizedBox(height: 12),
          _SheetField(
            controller: _newCtrl,
            label: widget.isArabic ? 'كلمة المرور الجديدة' : 'New Password',
            icon: Icons.lock_rounded,
            obscure: _obscureNew,
            suffix: IconButton(
              icon: Icon(
                _obscureNew
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
                color: Colors.grey.shade400,
              ),
              onPressed: () => setState(() => _obscureNew = !_obscureNew),
            ),
          ),
          const SizedBox(height: 12),
          _SheetField(
            controller: _confirmCtrl,
            label: widget.isArabic
                ? 'تأكيد كلمة المرور الجديدة'
                : 'Confirm New Password',
            icon: Icons.lock_reset_rounded,
            obscure: _obscureConf,
            suffix: IconButton(
              icon: Icon(
                _obscureConf
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
                color: Colors.grey.shade400,
              ),
              onPressed: () => setState(() => _obscureConf = !_obscureConf),
            ),
          ),
          const SizedBox(height: 20),
          _SheetPrimaryBtn(
            label: _isSaving
                ? (widget.isArabic ? 'جاري التحديث...' : 'Updating...')
                : (widget.isArabic ? 'تحديث كلمة المرور' : 'Update Password'),
            onTap: _isSaving ? () {} : _handleUpdatePassword,
          ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  Add Card Sheet
// ═════════════════════════════════════════════════════════════════════════════
class _AddCardSheet extends StatelessWidget {
  final void Function(Map<String, String>) onSave;
  const _AddCardSheet({required this.onSave});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<LanguageService>().isArabic;
    final btm = MediaQuery.of(context).viewInsets.bottom;
    final numberCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final expiryCtrl = TextEditingController();
    final cvvCtrl = TextEditingController();
    return Padding(
      padding: EdgeInsets.only(bottom: btm),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: (MediaQuery.of(context).size.height - btm) * 0.92,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
          _SheetHandle(),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [kBlue, kLightBlue]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.credit_card_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                isArabic ? 'اضافة بطاقة دفع' : 'Add Payment Card',
                style: roboto(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _SheetField(
            controller: numberCtrl,
            label: isArabic ? 'رقم البطاقة' : 'Card Number',
            icon: Icons.credit_card_rounded,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          _SheetField(
            controller: nameCtrl,
            label: isArabic ? 'اسم حامل البطاقة' : 'Card Holder Name',
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SheetField(
                  controller: expiryCtrl,
                  label: isArabic ? 'شهر/سنة' : 'MM/YY',
                  icon: Icons.calendar_today_outlined,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SheetField(
                  controller: cvvCtrl,
                  label: 'CVV',
                  icon: Icons.lock_outline_rounded,
                  keyboardType: TextInputType.number,
                  obscure: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _SheetPrimaryBtn(
            label: isArabic ? 'حفظ البطاقة' : 'Save Card',
            onTap: () {
              final num = numberCtrl.text.trim();
              onSave({
                'type': num.startsWith('4') ? 'Visa' : 'Mastercard',
                'last4': num.length >= 4
                    ? num.substring(num.length - 4)
                    : '0000',
                'expiry': expiryCtrl.text.trim(),
                'default': 'false',
              });
            },
          ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  Confirm Sheet (Logout / Switch Account)
// ═════════════════════════════════════════════════════════════════════════════
class _ConfirmSheet extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title, body, confirmLabel;
  final Color confirmColor;
  final VoidCallback onConfirm;
  const _ConfirmSheet({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.body,
    required this.confirmLabel,
    required this.confirmColor,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<LanguageService>().isArabic;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SheetHandle(),
          const SizedBox(height: 20),
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 30),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: roboto(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: roboto(
              fontSize: 13,
              color: Colors.grey.shade500,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F4F8),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        isArabic ? 'الغاء' : 'Cancel',
                        style: roboto(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1A1A2E),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: onConfirm,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: confirmColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        confirmLabel,
                        style: roboto(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  Shared sheet helpers
// ═════════════════════════════════════════════════════════════════════════════
class _SheetHandle extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 36,
      height: 4,
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(4),
      ),
    ),
  );
}

class _SheetField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscure;
  final Widget? suffix;
  final TextInputType? keyboardType;
  const _SheetField({
    required this.controller,
    required this.label,
    required this.icon,
    this.obscure = false,
    this.suffix,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      style: roboto(fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: roboto(fontSize: 13, color: Colors.grey.shade500),
        prefixIcon: Icon(icon, size: 18, color: kBlue),
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0xFFF5F8FC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: Colors.grey.shade200, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: kBlue, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
    );
  }
}

class _SheetPrimaryBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _SheetPrimaryBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 50,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [kBlue, kLightBlue],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: kBlue.withValues(alpha: 0.30),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: roboto(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
