import 'package:material_ui/material_ui.dart';

import '../metrics.dart';
import '../models.dart';
import '../store.dart';
import '../widgets.dart';

enum IdeaFilter {
  all('All'),
  mine('Mine'),
  late('Late'),
  submitted('New'),
  approved('Approved'),
  inProgress('In progress'),
  done('Done'),
  declined('Not this time');

  const IdeaFilter(this.label);
  final String label;

  static IdeaFilter forStatus(IdeaStatus? s) => s == null ? late : values.byName(s.name);

  bool matches(Idea i, LeanStore store) => switch (this) {
    all => true,
    mine => i.authorId == store.me!.id || i.assigneeId == store.me!.id,
    late => isReplyLate(i, store.now()) || isOverdue(i, store.now()),
    _ => i.status.name == name,
  };
}

class IdeasTab extends StatefulWidget {
  const IdeasTab({super.key, required this.filter, required this.onFilter});
  final IdeaFilter filter;
  final ValueChanged<IdeaFilter> onFilter;
  @override
  State<IdeasTab> createState() => _IdeasTabState();
}

class _IdeasTabState extends State<IdeasTab> {
  String _words = '';

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    final all = store.ideas;
    final words = _words.trim().toLowerCase();
    final shown = all
        .where(
          (i) =>
              widget.filter.matches(i, store) &&
              (words.isEmpty ||
                  '${i.problem} ${i.fix} ${i.waste.label}'.toLowerCase().contains(words)),
        )
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        const PageHeader('Ideas'),
        TextField(
          onChanged: (v) => setState(() => _words = v),
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Search ideas',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final f in IdeaFilter.values)
                if (f == IdeaFilter.all ||
                    f == widget.filter ||
                    all.any((i) => f.matches(i, store)))
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${f.label} ${all.where((i) => f.matches(i, store)).length}'),
                      selected: widget.filter == f,
                      showCheckmark: false,
                      onSelected: (_) => widget.onFilter(f),
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (shown.isEmpty)
          EmptyNote(all.isEmpty ? 'No ideas yet. Share the first one.' : 'No ideas match.'),
        for (final i in shown) IdeaCard(i),
      ],
    );
  }
}
