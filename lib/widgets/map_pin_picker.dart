// map_pin_picker.dart
//
// Lat/lng picker + paste-from-maps helper.
// Accepts Google Maps links, "@lat,lng" URLs, "q=lat,lng", or plain "lat, lng".

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class MapPinPicker extends StatefulWidget {
  final double? latitude;
  final double? longitude;
  final ValueChanged<double?> onLatitudeChanged;
  final ValueChanged<double?> onLongitudeChanged;
  final String? hint;

  const MapPinPicker({
    super.key,
    this.latitude,
    this.longitude,
    required this.onLatitudeChanged,
    required this.onLongitudeChanged,
    this.hint,
  });

  /// Parse coordinates out of any of the common Google Maps text formats.
  static (double lat, double lng)? parseLatLng(String text) {
    final patterns = [
      RegExp(r'@(-?\d+\.?\d*),(-?\d+\.?\d*)'), // @lat,lng in URL
      RegExp(r'[?&]q=(-?\d+\.?\d*),(-?\d+\.?\d*)'), // q=lat,lng
      RegExp(r'/(?:place|search)/[^/]+/(-?\d+\.?\d*),(-?\d+\.?\d*)'),
      RegExp(r'(-?\d+\.\d+)\s*[,\s]\s*(-?\d+\.\d+)'), // plain lat,lng
    ];
    for (final p in patterns) {
      final m = p.firstMatch(text);
      if (m == null) continue;
      final lat = double.tryParse(m.group(1)!);
      final lng = double.tryParse(m.group(2)!);
      if (lat == null || lng == null) continue;
      if (lat.abs() > 90 || lng.abs() > 180) continue;
      return (lat, lng);
    }
    return null;
  }

  @override
  State<MapPinPicker> createState() => _MapPinPickerState();
}

class _MapPinPickerState extends State<MapPinPicker> {
  late final TextEditingController _lat;
  late final TextEditingController _lng;
  final _paste = TextEditingController();

  @override
  void initState() {
    super.initState();
    _lat = TextEditingController(text: _fmt(widget.latitude));
    _lng = TextEditingController(text: _fmt(widget.longitude));
  }

  String _fmt(double? v) => v == null ? '' : v.toStringAsFixed(6);

  @override
  void dispose() {
    _lat.dispose();
    _lng.dispose();
    _paste.dispose();
    super.dispose();
  }

  /// Parse coordinates out of any of the common Google Maps text formats.
  // ignore: unused_element
  static (double lat, double lng)? parseLatLng(String text) {
    final patterns = [
      RegExp(r'@(-?\d+\.?\d*),(-?\d+\.?\d*)'), // @lat,lng in URL
      RegExp(r'[?&]q=(-?\d+\.?\d*),(-?\d+\.?\d*)'), // q=lat,lng
      RegExp(r'/(?:place|search)/[^/]+/(-?\d+\.?\d*),(-?\d+\.?\d*)'),
      RegExp(r'(-?\d+\.\d+)\s*[,\s]\s*(-?\d+\.\d+)'), // plain lat,lng
    ];
    for (final p in patterns) {
      final m = p.firstMatch(text);
      if (m == null) continue;
      final lat = double.tryParse(m.group(1)!);
      final lng = double.tryParse(m.group(2)!);
      if (lat == null || lng == null) continue;
      if (lat.abs() > 90 || lng.abs() > 180) continue;
      return (lat, lng);
    }
    return null;
  }

  void _applyPasted(String text) {
    final parsed = MapPinPicker.parseLatLng(text);
    if (parsed == null) {
      if (text.trim().isEmpty) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text(
            'Could not find coordinates. Paste a full Google Maps link '
            'or "lat, lng". Short links (maps.app.goo.gl) need to be opened first.',
          ),
        ),
      );
      return;
    }
    setState(() {
      _lat.text = parsed.$1.toStringAsFixed(6);
      _lng.text = parsed.$2.toStringAsFixed(6);
    });
    widget.onLatitudeChanged(parsed.$1);
    widget.onLongitudeChanged(parsed.$2);
    _paste.clear();
  }

  Future<void> _pasteFromClipboard() async {
    final clip = await Clipboard.getData('text/plain');
    final text = clip?.text;
    if (text == null || text.isEmpty) return;
    _paste.text = text;
    _applyPasted(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _MapCanvasPlaceholder(
          latitude: widget.latitude,
          longitude: widget.longitude,
        ),
        const SizedBox(height: 8),
        Text(
          widget.hint ?? 'Paste a Google Maps link or enter coordinates',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _lat,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Latitude',
                  isDense: true,
                ),
                onChanged: (v) =>
                    widget.onLatitudeChanged(double.tryParse(v.trim())),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _lng,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Longitude',
                  isDense: true,
                ),
                onChanged: (v) =>
                    widget.onLongitudeChanged(double.tryParse(v.trim())),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _paste,
          decoration: InputDecoration(
            labelText: 'Paste map link or "lat, lng"',
            prefixIcon: const Icon(Icons.link, size: 18),
            suffixIcon: IconButton(
              tooltip: 'Paste from clipboard',
              onPressed: _pasteFromClipboard,
              icon: const Icon(Icons.content_paste, size: 18),
            ),
            isDense: true,
          ),
          onChanged: _applyPasted,
        ),
      ],
    );
  }
}

class _MapCanvasPlaceholder extends StatelessWidget {
  final double? latitude;
  final double? longitude;
  const _MapCanvasPlaceholder({this.latitude, this.longitude});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasPin = latitude != null && longitude != null;
    return Container(
      height: 120,
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasPin ? Icons.location_on : Icons.location_searching,
            size: 32,
            color: hasPin ? colors.primary : colors.onSurfaceVariant,
          ),
          const SizedBox(height: 4),
          Text(
            hasPin
                ? '${latitude!.toStringAsFixed(4)}, ${longitude!.toStringAsFixed(4)}'
                : 'No pin set',
            style: TextStyle(
              color: hasPin ? colors.onSurface : colors.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Map view coming soon',
            style: TextStyle(
              color: colors.onSurfaceVariant.withValues(alpha: 0.7),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
