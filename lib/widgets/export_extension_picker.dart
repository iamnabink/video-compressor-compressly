import 'package:flutter/material.dart';

class ExportExtensionPicker extends StatelessWidget {
  const ExportExtensionPicker({
    super.key,
    required this.current,
    required this.onChanged,
  });
  final String current;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    const extensions = ['.mp4', '.mov', '.mkv', '.webm'];
    return Row(
      children: [
        const Text('Export:'),
        const SizedBox(width: 8),
        DropdownButton<String>(
          value: current,
          items: extensions
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ],
    );
  }
}
