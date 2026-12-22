import 'package:material_ui/material_ui.dart';

import '../models/video_info.dart';

class PartList extends StatelessWidget {
  const PartList({
    super.key,
    required this.parts,
    required this.selected,
    required this.onChanged,
  });

  final List<VideoPart> parts;

  /// Berisi [VideoPart.index].
  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final all = selected.length == parts.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        TextButton(
          onPressed: () =>
              onChanged(all ? {} : {for (final part in parts) part.index}),
          child: Text(all ? 'Kosongkan pilihan' : 'Pilih semua'),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 160),
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final part in parts)
                  FilterChip(
                    label: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Text(part.title, overflow: TextOverflow.ellipsis),
                    ),
                    tooltip: part.title,
                    selected: selected.contains(part.index),
                    onSelected: (on) => onChanged(
                      on
                          ? {...selected, part.index}
                          : selected.difference({part.index}),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
