// map_pin_picker.dart
//
// Lat/lng picker. V1 keeps it dependency-free: manual lat/lng entry plus an
// optional "current map centre" slot. When we add a map package
// (google_maps_flutter or flutter_map) later, only the body of
// `_MapCanvasPlaceholder` needs to change — the public API below stays the same
// so Company Setup and Customer Form don't need edits.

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

  @override
  State<MapPinPicker> createState() => _MapPinPickerState();
}

class _MapPinPickerState extends State<MapPinPicker> {
  late final TextEditingController _latController;
  late final TextEditingController _lngController;

  @override
  void initState() {
    super.initState();
    _latController = TextEditingController(
      text: widget.latitude?.toStringAsFixed(6) ?? '',
    );
    _lngController = TextEditingController(
      text: widget.longitude?.toStringAsFixed(6) ?? '',
    );
  }

  @override
  void dispose() {
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  void _onLatChanged(String v) {
    widget.onLatitudeChanged(double.tryParse(v.trim()));
  }

  void _onLngChanged(String v) {
    widget.onLongitudeChanged(double.tryParse(v.trim()));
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
          widget.hint ?? 'Enter coordinates or paste from a map',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _latController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Latitude',
                  hintText: 'e.g. 24.8607',
                  isDense: true,
                ),
                onChanged: _onLatChanged,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _lngController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Longitude',
                  hintText: 'e.g. 67.0011',
                  isDense: true,
                ),
                onChanged: _onLngChanged,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Placeholder for the future map canvas. Shows a simple grey card with the
/// current pin position so the user gets feedback even without a map package.
class _MapCanvasPlaceholder extends StatelessWidget {
  final double? latitude;
  final double? longitude;

  const _MapCanvasPlaceholder({this.latitude, this.longitude});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasPin = latitude != null && longitude != null;

    return Container(
      height: 140,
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
            size: 36,
            color: hasPin ? colors.primary : colors.onSurfaceVariant,
          ),
          const SizedBox(height: 6),
          Text(
            hasPin
                ? '${latitude!.toStringAsFixed(4)}, ${longitude!.toStringAsFixed(4)}'
                : 'No pin set',
            style: TextStyle(
              color: hasPin ? colors.onSurface : colors.onSurfaceVariant,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Map view coming soon',
            style: TextStyle(
              color: colors.onSurfaceVariant.withValues(alpha: 0.7),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
