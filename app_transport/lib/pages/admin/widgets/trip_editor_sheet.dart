import 'dart:async';
import 'dart:convert';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../../../models/trip_model.dart';
import '../../../services/trip_media_service.dart';
import '../../../widgets/trip_image.dart';
import '../../auth_widgets.dart';
import '../admin_theme.dart';

class _PickedImage {
  final XFile file;
  final Uint8List bytes;

  const _PickedImage({required this.file, required this.bytes});
}

/// Bottom sheet used by the admin dashboard to create or edit a catalog trip.
class TripEditorSheet extends StatefulWidget {
  final TripModel? trip;
  final Future<void> Function(TripModel) onSave;

  const TripEditorSheet({super.key, required this.trip, required this.onSave});

  @override
  State<TripEditorSheet> createState() => _TripEditorSheetState();
}

class _TripEditorSheetState extends State<TripEditorSheet> {
  final TripMediaService _media = TripMediaService();
  final ImagePicker _picker = ImagePicker();

  late final String _tripId;
  late final String _initialCoverUrl;
  late TripType _type;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _shortCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _durationCtrl;
  late final TextEditingController _flightCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _colorCtrl;
  late final TextEditingController _routeCtrl;
  late final TextEditingController _mapCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _includedCtrl;
  late final TextEditingController _itineraryCtrl;

  _PickedImage? _coverPick;
  String _coverUrl = '';
  final List<String> _galleryUrls = [];
  final List<_PickedImage> _newGalleryImages = [];

  XFile? get _coverFile => _coverPick?.file;

  bool _isSaving = false;
  double _uploadProgress = 0;
  String _uploadLabel = '';

  @override
  void initState() {
    super.initState();
    final trip = widget.trip;
    _tripId = trip?.id ?? const Uuid().v4();
    _type = trip?.type ?? TripType.transit;
    _nameCtrl = TextEditingController(text: trip?.name ?? '');
    _shortCtrl = TextEditingController(text: trip?.shortDescription ?? '');
    _descCtrl = TextEditingController(text: trip?.description ?? '');
    _durationCtrl = TextEditingController(
      text: trip?.durationMinutes.toString() ?? '0',
    );
    _flightCtrl = TextEditingController(
      text: trip?.flightMinutes.toString() ?? '0',
    );
    _priceCtrl = TextEditingController(text: trip?.priceUsd.toString() ?? '0');
    _colorCtrl = TextEditingController(
      text: _toHex(trip?.accentColorValue ?? 0xFF187BCD),
    );
    _routeCtrl = TextEditingController(text: trip?.routeLabel ?? '');
    _mapCtrl = TextEditingController(text: trip?.mapHint ?? '');
    _locationCtrl = TextEditingController(
      text: trip?.locationLabel ?? 'Cairo International Airport',
    );
    _includedCtrl = TextEditingController(
      text: (trip?.included ?? []).join(', '),
    );
    _itineraryCtrl = TextEditingController(
      text: _serializeStops(trip?.itinerary ?? []),
    );
    _coverUrl = trip?.imageUrl ?? '';
    _initialCoverUrl = _coverUrl;
    _galleryUrls.addAll(trip?.galleryImageUrls ?? const []);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _shortCtrl.dispose();
    _descCtrl.dispose();
    _durationCtrl.dispose();
    _flightCtrl.dispose();
    _priceCtrl.dispose();
    _colorCtrl.dispose();
    _routeCtrl.dispose();
    _mapCtrl.dispose();
    _locationCtrl.dispose();
    _includedCtrl.dispose();
    _itineraryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final height = MediaQuery.of(context).size.height;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: height * 0.93,
        decoration: const BoxDecoration(
          color: AdminColors.sheet,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            _buildHeader(),
            if (_isSaving) _buildUploadStatus(),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionCard(
                      icon: Icons.info_outline_rounded,
                      title: 'Basics',
                      child: Column(
                        children: [
                          _sectionLabel('Trip Type'),
                          DropdownButtonFormField<TripType>(
                            initialValue: _type,
                            dropdownColor: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            items: TripType.values
                                .map(
                                  (t) => DropdownMenuItem(
                                    value: t,
                                    child: Row(
                                      children: [
                                        Icon(
                                          t == TripType.flying
                                              ? Icons.flight_takeoff_rounded
                                              : Icons.directions_bus_rounded,
                                          size: 17,
                                          color: t == TripType.flying
                                              ? AdminColors.purple
                                              : AdminColors.blue,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          t == TripType.flying
                                              ? 'Flying taxi'
                                              : 'Transit trip',
                                          style: roboto(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: AdminColors.ink,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _type = value);
                              }
                            },
                            style: roboto(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AdminColors.ink,
                            ),
                            decoration: _fieldDecoration(),
                          ),
                          const SizedBox(height: 12),
                          _sectionLabel('Name'),
                          TextField(
                            controller: _nameCtrl,
                            style: _fieldTextStyle,
                            decoration: _fieldDecoration(
                              hint: 'e.g. Pyramids & Landmarks Flight',
                            ),
                          ),
                          const SizedBox(height: 12),
                          _sectionLabel('Short Description'),
                          TextField(
                            controller: _shortCtrl,
                            style: _fieldTextStyle,
                            decoration: _fieldDecoration(
                              hint: 'One line shown on trip cards',
                            ),
                            maxLines: 2,
                          ),
                          const SizedBox(height: 12),
                          _sectionLabel('Full Description'),
                          TextField(
                            controller: _descCtrl,
                            style: _fieldTextStyle,
                            decoration: _fieldDecoration(
                              hint: 'Tell travelers what the trip includes',
                            ),
                            maxLines: 3,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionCard(
                      icon: Icons.photo_library_rounded,
                      title: 'Media',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionLabel('Cover Image'),
                          _buildCoverPicker(),
                          const SizedBox(height: 16),
                          _sectionLabel('Gallery Images'),
                          _buildGalleryPicker(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionCard(
                      icon: Icons.sell_rounded,
                      title: 'Pricing & Timing',
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _sectionLabel('Duration (min)'),
                                    TextField(
                                      controller: _durationCtrl,
                                      style: _fieldTextStyle,
                                      decoration: _fieldDecoration(
                                        hint: 'e.g. 120',
                                      ),
                                      keyboardType: TextInputType.number,
                                    ),
                                  ],
                                ),
                              ),
                              if (_type == TripType.flying) ...[
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _sectionLabel('Flight (min)'),
                                      TextField(
                                        controller: _flightCtrl,
                                        style: _fieldTextStyle,
                                        decoration: _fieldDecoration(
                                          hint: 'e.g. 20',
                                        ),
                                        keyboardType: TextInputType.number,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _sectionLabel('Price (USD)'),
                                    TextField(
                                      controller: _priceCtrl,
                                      style: _fieldTextStyle,
                                      decoration: _fieldDecoration(
                                        hint: 'e.g. 150',
                                      ),
                                      keyboardType: TextInputType.number,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _sectionLabel('Accent Color (Hex)'),
                                    TextField(
                                      controller: _colorCtrl,
                                      style: _fieldTextStyle,
                                      decoration: _fieldDecoration(
                                        hint: 'FF187BCD',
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
                    const SizedBox(height: 14),
                    _sectionCard(
                      icon: Icons.route_rounded,
                      title: 'Routing',
                      child: Column(
                        children: [
                          _sectionLabel('Route Label'),
                          TextField(
                            controller: _routeCtrl,
                            style: _fieldTextStyle,
                            decoration: _fieldDecoration(
                              hint: 'Airport -> ...',
                            ),
                            maxLines: 2,
                          ),
                          const SizedBox(height: 12),
                          _sectionLabel('Map Hint'),
                          TextField(
                            controller: _mapCtrl,
                            style: _fieldTextStyle,
                            decoration: _fieldDecoration(
                              hint: 'Route outline for map',
                            ),
                            maxLines: 2,
                          ),
                          const SizedBox(height: 12),
                          _sectionLabel('Location Label'),
                          TextField(
                            controller: _locationCtrl,
                            style: _fieldTextStyle,
                            decoration: _fieldDecoration(
                              hint: 'Cairo International Airport',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionCard(
                      icon: Icons.checklist_rounded,
                      title: 'Included & Itinerary',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionLabel('Included (comma separated)'),
                          TextField(
                            controller: _includedCtrl,
                            style: _fieldTextStyle,
                            decoration: _fieldDecoration(
                              hint: 'Transfer, Guide, Tickets',
                            ),
                          ),
                          const SizedBox(height: 12),
                          _sectionLabel('Itinerary (one stop per line)'),
                          TextField(
                            controller: _itineraryCtrl,
                            style: _fieldTextStyle,
                            decoration: _fieldDecoration(
                              hint:
                                  'Title|Subtitle|Duration|iconName|colorHex|imageUrl',
                            ),
                            maxLines: 4,
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'Icons: ${TripIconHelper.iconNames().join(', ')}',
                            style: roboto(
                              fontSize: 10,
                              color: AdminColors.inkMuted,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    _buildSaveButton(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  TextStyle get _fieldTextStyle => roboto(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AdminColors.ink,
  );

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 12, 8),
      child: Column(
        children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFD5E2EE),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: AdminColors.blueGradient,
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: AdminShadows.glow(AdminColors.blue),
                ),
                child: const Icon(
                  Icons.flight_takeoff_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.trip == null ? 'Create Trip' : 'Edit Trip',
                      style: roboto(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AdminColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _type == TripType.flying
                          ? 'Flying taxi experience'
                          : 'Transit layover trip',
                      style: roboto(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AdminColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AdminColors.border),
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 19,
                    color: AdminColors.inkSoft,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return GestureDetector(
      onTap: _isSaving ? null : _save,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: _isSaving ? 0.65 : 1,
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            gradient: AdminColors.blueGradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: AdminShadows.glow(AdminColors.blue),
          ),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isSaving)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                else
                  const Icon(
                    Icons.cloud_upload_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                const SizedBox(width: 9),
                Text(
                  _isSaving
                      ? 'Saving trip...'
                      : (widget.trip == null ? 'Publish Trip' : 'Save Changes'),
                  style: roboto(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUploadStatus() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _uploadLabel,
            style: roboto(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AdminColors.inkSoft,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: _uploadProgress > 0 ? _uploadProgress : null,
              minHeight: 6,
              backgroundColor: AdminColors.border,
              color: AdminColors.blue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AdminColors.border),
        boxShadow: AdminShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AdminColors.blue.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 15, color: AdminColors.blue),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: roboto(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AdminColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildCoverPicker() {
    final hasFile = _coverPick != null;
    final hasUrl = _coverUrl.isNotEmpty;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 118,
            height: 86,
            child: hasFile
                ? _buildPickedImage(
                    _coverFile!,
                    fallback: _coverFallback,
                    bytes: _coverPick!.bytes,
                  )
                : hasUrl
                ? TripImage(
                    imageUrl: _coverUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_) => _coverFallback(),
                  )
                : _coverFallback(),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hasFile || hasUrl ? 'Cover selected' : 'No cover selected',
                style: roboto(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AdminColors.inkSoft,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ElevatedButton.icon(
                    onPressed: _pickCover,
                    icon: const Icon(Icons.photo_rounded, size: 16),
                    label: Text(
                      'Select',
                      style: roboto(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.blue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: (hasFile || hasUrl) ? _removeCover : null,
                    child: Text(
                      'Remove',
                      style: roboto(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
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
    );
  }

  Widget _buildGalleryPicker() {
    final tiles = <Widget>[];
    for (final url in _galleryUrls) {
      tiles.add(
        _buildGalleryTile(
          child: TripImage(
            imageUrl: url,
            fit: BoxFit.cover,
            errorBuilder: (_) => _galleryFallback(),
          ),
          onRemove: () => _removeGalleryUrl(url),
        ),
      );
    }
    for (final pick in _newGalleryImages) {
      tiles.add(
        _buildGalleryTile(
          child: _buildPickedImage(
            pick.file,
            fallback: _galleryFallback,
            bytes: pick.bytes,
          ),
          onRemove: () => _removeGalleryPick(pick),
        ),
      );
    }
    tiles.add(_buildGalleryAddTile());

    return Wrap(spacing: 10, runSpacing: 10, children: tiles);
  }

  Widget _buildGalleryTile({
    required Widget child,
    required VoidCallback onRemove,
  }) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(width: 84, height: 84, child: child),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.close_rounded,
                size: 14,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGalleryAddTile() {
    return InkWell(
      onTap: _pickGallery,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 84,
        height: 84,
        decoration: BoxDecoration(
          color: AdminColors.field,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AdminColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.add_photo_alternate_rounded,
              size: 22,
              color: AdminColors.blue,
            ),
            const SizedBox(height: 4),
            Text(
              'Add',
              style: roboto(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AdminColors.blue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _coverFallback() {
    return Container(
      color: AdminColors.field,
      child: const Icon(Icons.photo_rounded, color: AdminColors.inkMuted),
    );
  }

  Widget _galleryFallback() {
    return Container(
      color: AdminColors.field,
      child: const Icon(Icons.photo_rounded, color: AdminColors.inkMuted),
    );
  }

  Widget _buildPickedImage(
    XFile file, {
    required Widget Function() fallback,
    Uint8List? bytes,
  }) {
    if (bytes != null) {
      return Image.memory(bytes, fit: BoxFit.cover);
    }
    if (kIsWeb) {
      return FutureBuilder<Uint8List>(
        future: file.readAsBytes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done &&
              snapshot.hasData) {
            return Image.memory(snapshot.data!, fit: BoxFit.cover);
          }
          if (snapshot.hasError) {
            return fallback();
          }
          return Container(
            color: AdminColors.field,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
      );
    }

    return Image.memory(
      bytes ?? Uint8List(0),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback(),
    );
  }

  Future<void> _pickCover() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      _coverPick = _PickedImage(file: picked, bytes: bytes);
    });
  }

  void _removeCover() {
    setState(() {
      _coverPick = null;
      _coverUrl = '';
    });
  }

  Future<void> _pickGallery() async {
    final picked = await _picker.pickMultiImage();
    if (picked.isEmpty) return;
    final picks = <_PickedImage>[];
    for (final file in picked) {
      final bytes = await file.readAsBytes();
      picks.add(_PickedImage(file: file, bytes: bytes));
    }
    setState(() {
      _newGalleryImages.addAll(picks);
    });
  }

  Future<void> _removeGalleryUrl(String url) async {
    setState(() {
      _galleryUrls.remove(url);
    });
    await _media.deleteByUrl(url);
  }

  void _removeGalleryPick(_PickedImage pick) {
    setState(() {
      _newGalleryImages.remove(pick);
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please enter a trip name first.',
            style: roboto(color: Colors.white, fontWeight: FontWeight.w600),
          ),
          backgroundColor: AdminColors.warning,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _uploadProgress = 0;
      _uploadLabel = 'Preparing uploads...';
    });

    try {
      var hadMediaUploadFailure = false;
      final duration = int.tryParse(_durationCtrl.text.trim()) ?? 0;
      final flight = int.tryParse(_flightCtrl.text.trim()) ?? 0;
      final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
      final color = _parseColor(_colorCtrl.text.trim(), 0xFF187BCD);
      final included = _includedCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final itinerary = _parseStops(_itineraryCtrl.text.trim());

      var coverUrl = _coverUrl;
      if (_coverFile != null) {
        try {
          final task = _media.uploadCover(
            tripId: _tripId,
            file: _coverFile!,
            bytes: _coverPick?.bytes,
          );
          coverUrl = await _uploadWithProgress(task, 'Uploading cover');
        } catch (e) {
          final canUseInlineImage =
              kIsWeb &&
              _coverPick?.bytes != null &&
              _coverPick!.bytes.isNotEmpty;
          if (!canUseInlineImage) rethrow;
          hadMediaUploadFailure = true;
          coverUrl = _asDataUrl(_coverPick!.bytes, _coverPick!.file.name);
          debugPrint(
            '[TripEditor] Cover upload failed, using inline image data: $e',
          );
        }
        if (_initialCoverUrl.isNotEmpty && _initialCoverUrl != coverUrl) {
          await _media.deleteByUrl(_initialCoverUrl);
        }
      } else if (_coverUrl.isEmpty && _initialCoverUrl.isNotEmpty) {
        await _media.deleteByUrl(_initialCoverUrl);
      }

      final galleryUrls = List<String>.from(_galleryUrls);
      for (var i = 0; i < _newGalleryImages.length; i++) {
        try {
          final pick = _newGalleryImages[i];
          try {
            final task = _media.uploadGallery(
              tripId: _tripId,
              file: pick.file,
              bytes: pick.bytes,
            );
            final url = await _uploadWithProgress(
              task,
              'Uploading gallery ${i + 1}/${_newGalleryImages.length}',
            );
            galleryUrls.add(url);
          } catch (e) {
            final canUseInlineImage = kIsWeb && pick.bytes.isNotEmpty;
            if (!canUseInlineImage) rethrow;
            hadMediaUploadFailure = true;
            galleryUrls.add(_asDataUrl(pick.bytes, pick.file.name));
            debugPrint(
              '[TripEditor] Gallery upload ${i + 1} failed, using inline image data: $e',
            );
          }
        } catch (e) {
          hadMediaUploadFailure = true;
          debugPrint(
            '[TripEditor] Gallery upload ${i + 1} failed, continuing save: $e',
          );
        }
      }

      final trip = TripModel(
        id: _tripId,
        type: _type,
        name: _nameCtrl.text.trim(),
        shortDescription: _shortCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        durationMinutes: duration,
        flightMinutes: flight,
        priceUsd: price,
        imageUrl: coverUrl,
        galleryImageUrls: galleryUrls,
        accentColorValue: color,
        routeLabel: _routeCtrl.text.trim(),
        mapHint: _mapCtrl.text.trim(),
        locationLabel: _locationCtrl.text.trim(),
        included: included,
        itinerary: itinerary,
        isActive: widget.trip?.isActive ?? true,
        createdAt: widget.trip?.createdAt,
      );

      await widget.onSave(trip);
      if (!mounted) return;

      if (hadMediaUploadFailure) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Trip saved, but some images failed to upload.',
              style: roboto(color: Colors.white, fontWeight: FontWeight.w500),
            ),
            backgroundColor: AdminColors.warning,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }

      Navigator.of(context).pop();
    } catch (e) {
      final msg = e.toString();
      debugPrint('[TripEditor] ❌ Save FAILED!');
      debugPrint('[TripEditor] Error Type: ${e.runtimeType}');
      debugPrint('[TripEditor] Error Message: $msg');

      String userMessage;
      if (msg.contains('PERMISSION_DENIED') ||
          msg.contains('permission-denied') ||
          msg.contains('Permission denied')) {
        userMessage =
            '❌ Firebase Permission Error\n\n'
            'Check:\n'
            '✓ Firebase Database Rules\n'
            '✓ Firebase Storage Rules\n'
            '✓ Your account is Admin?';
        debugPrint('[TripEditor] → Fix: Update Firebase Rules');
      } else if (msg.contains('CORS') || msg.contains('preflight')) {
        userMessage =
            '❌ CORS Error\n\n'
            'Fix: Apply cors.json to Firebase';
        debugPrint('[TripEditor] → Fix: Run gsutil cors set');
      } else if (msg.contains('timeout') || msg.contains('Timeout')) {
        userMessage =
            '❌ Connection timeout\n\n'
            'Check:\n'
            '✓ Internet is enabled?\n'
            '✓ Firebase is accessible?';
      } else {
        userMessage = '❌ Error: ${msg.split('\n').first}';
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            userMessage,
            style: roboto(color: Colors.white, fontWeight: FontWeight.w500),
          ),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _uploadProgress = 0;
          _uploadLabel = '';
        });
      }
    }
  }

  Future<String> _uploadWithProgress(
    UploadTask task,
    String label, {
    Duration timeout = const Duration(seconds: 45),
  }) async {
    if (mounted) {
      setState(() {
        _uploadLabel = label;
        _uploadProgress = 0;
      });
    }

    final sub = task.snapshotEvents.listen(
      (snapshot) {
        final total = snapshot.totalBytes;
        if (total <= 0 || !mounted) return;
        setState(() {
          _uploadProgress = snapshot.bytesTransferred / total;
        });
      },
      onError: (_) {
        // Task completion is handled by await task; ignore stream noise here.
      },
      cancelOnError: false,
    );

    try {
      final result = await task.timeout(
        timeout,
        onTimeout: () async {
          await task.cancel();
          throw TimeoutException('Upload timed out');
        },
      );
      return result.ref.getDownloadURL();
    } finally {
      await sub.cancel();
    }
  }

  String _asDataUrl(Uint8List bytes, String fileName) {
    final lower = fileName.toLowerCase();
    final mime = lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
        ? 'image/webp'
        : lower.endsWith('.gif')
        ? 'image/gif'
        : 'image/jpeg';
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  InputDecoration _fieldDecoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: roboto(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: AdminColors.inkMuted,
      ),
      filled: true,
      fillColor: AdminColors.field,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AdminColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AdminColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: AdminColors.blue, width: 1.6),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: roboto(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AdminColors.inkSoft,
        ),
      ),
    );
  }

  int _parseColor(String raw, int fallback) {
    var hex = raw.replaceAll('#', '').trim();
    if (hex.length == 6) hex = 'FF$hex';
    if (hex.length != 8) return fallback;
    return int.tryParse(hex, radix: 16) ?? fallback;
  }

  String _toHex(int value) {
    return value.toRadixString(16).padLeft(8, '0').toUpperCase();
  }

  String _serializeStops(List<TripStop> stops) {
    return stops
        .map(
          (s) =>
              '${s.title}|${s.subtitle}|${s.duration}|${s.iconName}|${_toHex(s.colorValue)}|${s.imageUrl}',
        )
        .join('\n');
  }

  List<TripStop> _parseStops(String raw) {
    if (raw.isEmpty) return [];
    final lines = raw.split('\n');
    final stops = <TripStop>[];
    for (final line in lines) {
      final parts = line.split('|').map((e) => e.trim()).toList();
      if (parts.isEmpty || parts.first.isEmpty) continue;
      stops.add(
        TripStop(
          title: parts[0],
          subtitle: parts.length > 1 ? parts[1] : '',
          duration: parts.length > 2 ? parts[2] : '',
          iconName: parts.length > 3 ? parts[3] : 'place',
          colorValue: _parseColor(parts.length > 4 ? parts[4] : '', 0xFF187BCD),
          imageUrl: parts.length > 5 ? parts[5] : '',
        ),
      );
    }
    return stops;
  }
}
