import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../store.dart';
import '../widgets.dart';

class IdeasTab extends StatefulWidget {
  const IdeasTab({super.key});
  @override
  State<IdeasTab> createState() => _IdeasTabState();
}

class _IdeasTabState extends State<IdeasTab> {
  IdeaStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final all = Lean.of(context).ideas;
    final shown = all.where((i) => _filter == null || i.status == _filter).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Text('Ideas', style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final s in [null, ...IdeaStatus.values])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      s == null
                          ? 'All ${all.length}'
                          : '${s.label} ${all.where((i) => i.status == s).length}',
                    ),
                    selected: _filter == s,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _filter = s),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (shown.isEmpty)
          EmptyNote(all.isEmpty ? 'No ideas yet. Share the first one.' : 'No ideas here right now.'),
        for (final i in shown) IdeaCard(i),
      ],
    );
  }
}
