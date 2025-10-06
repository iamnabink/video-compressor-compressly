import 'package:flutter/material.dart';

import '../services/compression_service.dart';

class PresetSelector extends StatelessWidget {
  const PresetSelector({
    super.key,
    required this.current,
    required this.onChanged,
  });
  final QualityPreset current;
  final ValueChanged<QualityPreset> onChanged;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quality Preset',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _presetChip(
              context,
              QualityPreset.standardLossy,
              'Standard (Lossy) – SD-ish',
            ),
            _presetChip(
              context,
              QualityPreset.highSmall,
              'High Small – 640×480',
            ),
            _presetChip(
              context,
              QualityPreset.highMedium,
              'High Medium – 960×540',
            ),
            _presetChip(
              context,
              QualityPreset.highLarge,
              'High Large – 1280×720',
            ),
            _presetChip(
              context,
              QualityPreset.socialMedia,
              'Social Media (Smaller)',
            ),
            _presetChip(
              context,
              QualityPreset.custom,
              'Custom (DefaultQuality)',
            ),
          ],
        ),
      ],
    );
  }

  Widget _presetChip(BuildContext context, QualityPreset p, String label) {
    final bool selected = p == current;
    return ChoiceChip(
      label: Text(label, textAlign: TextAlign.center),
      selected: selected,
      onSelected: (_) => onChanged(p),
    );
  }
}
