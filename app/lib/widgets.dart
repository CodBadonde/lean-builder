import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'photos.dart';
import 'rules.dart';
import 'screens/idea_detail.dart';
import 'store.dart';
import 'theme.dart';

/// Runs an action and shows a plain message if it is refused.
Future<bool> attempt(BuildContext context, Future<void> Function() action, {String? done}) async {
  final bar = ScaffoldMessenger.of(context);
  try {
    await action();
    if (done != null) _say(bar, done);
    return true;
  } on LeanError catch (e) {
    _say(bar, e.message);
    return false;
  }
}

void _say(ScaffoldMessengerState bar, String text) => bar
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

void openPage(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.onTap, this.padding = 16, this.color});
  final Widget child;
  final VoidCallback? onTap;
  final double padding;
  final Color? color;

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? AppColors.card,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: color == null ? const BorderSide(color: AppColors.line) : BorderSide.none,
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: EdgeInsets.all(padding), child: child),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: Theme.of(context).textTheme.titleLarge),
          ),
        ),
        if (action != null)
          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: onAction, child: Text(action!)),
            ),
          ),
      ],
    ),
  );
}

/// Progress drawn as black and yellow floor-marking tape.
class TapeBar extends StatelessWidget {
  const TapeBar({super.key, required this.value, required this.label, this.height = 16});
  final double value;
  final String label;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    value: '${(value.clamp(0, 1) * 100).round()}%',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) =>
            CustomPaint(size: Size(double.infinity, height), painter: _TapePainter(v)),
      ),
    ),
  );
}

class _TapePainter extends CustomPainter {
  _TapePainter(this.value);
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.line);
    final w = size.width * value;
    if (w <= 0) return;
    canvas
      ..clipRect(Rect.fromLTWH(0, 0, w, size.height))
      ..drawRect(Offset.zero & size, Paint()..color = AppColors.tape);
    final h = size.height;
    final stripe = Paint()..color = AppColors.ink;
    for (var x = -h; x < w + h; x += h * 1.6) {
      canvas.drawPath(
        Path()
          ..moveTo(x, h)
          ..lineTo(x + h, 0)
          ..lineTo(x + h * 1.7, 0)
          ..lineTo(x + h * 0.7, h)
          ..close(),
        stripe,
      );
    }
  }

  @override
  bool shouldRepaint(_TapePainter old) => old.value != value;
}

/// The company's confirmed savings, shown like a production counter.
class SavingsCounter extends StatelessWidget {
  const SavingsCounter({super.key, required this.amount, required this.currency});
  final double amount;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final text = money(amount, currency);
    return Semantics(
      label: '$text saved',
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            for (final c in text.characters)
              if (RegExp(r'\d').hasMatch(c))
                Container(
                  width: 42,
                  height: 62,
                  margin: const EdgeInsets.only(right: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(c, style: _digit.copyWith(color: AppColors.tape)),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(c, style: _digit.copyWith(color: Colors.white)),
                ),
          ],
        ),
      ),
    );
  }

  static const _digit = TextStyle(
    fontFamily: displayFont,
    fontSize: 48,
    fontWeight: FontWeight.w700,
    height: 1.1,
  );
}

class StatusTag extends StatelessWidget {
  const StatusTag(this.status, {super.key});
  final IdeaStatus status;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 11,
        height: 11,
        decoration: BoxDecoration(color: status.color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          status.label,
          style: TextStyle(color: status.color, fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
    ],
  );
}

class PersonAvatar extends StatelessWidget {
  const PersonAvatar(this.person, {super.key, this.size = 44, this.anonymous = false});
  final Person person;
  final double size;
  final bool anonymous;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CircleAvatar(
      radius: size / 2,
      backgroundColor: AppColors.greenTint,
      foregroundColor: AppColors.green,
      child: anonymous
          ? const Icon(Icons.person_outline)
          : Text(
              person.initials,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: size * 0.36),
            ),
    ),
  );
}

class IdeaCard extends StatelessWidget {
  const IdeaCard(this.idea, {super.key, this.showWait = false});
  final Idea idea;
  final bool showWait;

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    final text = Theme.of(context).textTheme;
    final waited = store.now().difference(idea.createdAt);
    final late = waited > replyTarget;
    final saving = idea.confirmed ?? idea.estimate;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        onTap: () => openPage(context, IdeaDetailScreen(ideaId: idea.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (showWait)
                  Expanded(
                    child: Text(
                      waited.inDays == 0
                          ? 'Shared today'
                          : 'Waiting ${waited.inDays} ${waited.inDays == 1 ? 'day' : 'days'}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: late ? AppColors.red : AppColors.blue,
                      ),
                    ),
                  )
                else
                  Expanded(child: StatusTag(idea.status)),
                if (saving > 0)
                  Text(
                    '${idea.confirmed == null ? 'about ' : ''}'
                    '${money(saving, store.company.currency)}',
                    style: text.titleMedium,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(idea.problem, style: text.titleMedium, maxLines: 3, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Text(
              '${store.displayName(idea.authorId)} · ${idea.waste.label} · '
              '${ago(idea.createdAt, store.now())}',
              style: text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Panel(
    child: SizedBox(
      width: double.infinity,
      child: Text(text, style: const TextStyle(color: AppColors.muted)),
    ),
  );
}

class StoredPhoto extends StatefulWidget {
  const StoredPhoto(this.id, {super.key, required this.label});
  final String id;
  final String label;

  @override
  State<StoredPhoto> createState() => _StoredPhotoState();
}

class _StoredPhotoState extends State<StoredPhoto> {
  late final Future<Uint8List?> _bytes = loadPhoto(widget.id);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(widget.label, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 4),
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: FutureBuilder(
            future: _bytes,
            builder: (_, s) => s.data == null
                ? const ColoredBox(color: AppColors.line)
                : Image.memory(s.data!, fit: BoxFit.cover, semanticLabel: widget.label),
          ),
        ),
      ),
    ],
  );
}

class PhotoField extends StatelessWidget {
  const PhotoField({super.key, required this.label, required this.photo, required this.onChanged});
  final String label;
  final Uint8List? photo;
  final ValueChanged<Uint8List?> onChanged;

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final bar = ScaffoldMessenger.of(context);
    try {
      final f = await ImagePicker().pickImage(source: source, maxWidth: 1280, imageQuality: 70);
      if (f != null) onChanged(await f.readAsBytes());
    } on Exception {
      bar.showSnackBar(
        const SnackBar(content: Text('The photo could not be opened. Try again or carry on without it.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (photo != null) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.memory(photo!, fit: BoxFit.cover, semanticLabel: label),
            ),
          ),
          Positioned(
            right: 8,
            top: 8,
            child: IconButton.filled(
              tooltip: 'Remove photo',
              onPressed: () => onChanged(null),
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _pick(context, ImageSource.camera),
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(label),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.outlined(
          tooltip: 'Choose a photo from the phone',
          constraints: const BoxConstraints(minWidth: 54, minHeight: 54),
          onPressed: () => _pick(context, ImageSource.gallery),
          icon: const Icon(Icons.photo_library_outlined),
        ),
      ],
    );
  }
}

/// Full-width button that shows it is working and cannot be tapped twice.
class ActionButton extends StatefulWidget {
  const ActionButton(this.label, this.onPressed, {super.key, this.icon});
  final String label;
  final Future<void> Function() onPressed;
  final IconData? icon;

  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    // Let the busy state paint before password hashing starts.
    await Future<void>.delayed(const Duration(milliseconds: 30));
    try {
      await widget.onPressed();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton.icon(
      onPressed: _busy ? null : _run,
      icon: _busy
          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
          : (widget.icon == null ? null : Icon(widget.icon)),
      label: Text(widget.label),
    ),
  );
}

/// Bottom sheet that stays above the keyboard and scrolls when needed.
Future<T?> openSheet<T>(BuildContext context, String title, List<Widget> Function(BuildContext) build) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.concrete,
      builder: (context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            ...build(context),
          ],
        ),
      ),
    );

Future<bool> confirm(BuildContext context, String title, String body, String action) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

double? parseNumber(String s) {
  final v = double.tryParse(s.trim().replaceAll(',', ''));
  return v != null && v.isFinite && v >= 0 ? v : null;
}
