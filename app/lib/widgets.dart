import 'dart:math';

import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'metrics.dart';
import 'models.dart';
import 'photos.dart';
import 'rules.dart';
import 'screens/idea_detail.dart';
import 'screens/me.dart';
import 'store.dart';
import 'theme.dart';

/// Runs an action and shows a plain message if it is refused.
Future<bool> attempt(BuildContext context, Future<void> Function() action, {String? done}) async {
  final overlay = Overlay.of(context, rootOverlay: true);
  try {
    await action();
    if (done != null) _say(overlay, done);
    return true;
  } on LeanError catch (e) {
    _say(overlay, e.message, problem: true);
    return false;
  }
}

OverlayEntry? _message;

/// Messages drop in at the top, where neither the keyboard, a bottom sheet nor
/// the main button can be in the way.
void _say(OverlayState overlay, String text, {bool problem = false}) {
  if (_message?.mounted ?? false) _message!.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Message(
      text: text,
      problem: problem,
      onGone: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  _message = entry;
  overlay.insert(entry);
}

class _Message extends StatefulWidget {
  const _Message({required this.text, required this.problem, required this.onGone});
  final String text;
  final bool problem;
  final VoidCallback onGone;

  @override
  State<_Message> createState() => _MessageState();
}

class _MessageState extends State<_Message> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: const Duration(seconds: 4))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onGone();
    })
    ..forward();

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    left: 12,
    right: 12,
    top: MediaQuery.paddingOf(context).top + 8,
    child: FadeTransition(
      opacity: TweenSequence([
        TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 5),
        TweenSequenceItem(tween: ConstantTween(1.0), weight: 88),
        TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 7),
      ]).animate(_time),
      child: Semantics(
        liveRegion: true,
        child: Material(
          color: widget.problem ? AppColors.red : AppColors.ink,
          elevation: 6,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: widget.onGone,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(widget.text, style: const TextStyle(color: Colors.white, fontSize: 16.5)),
            ),
          ),
        ),
      ),
    ),
  );
}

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
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
  const StatusTag(this.status, {super.key, this.late = false});
  final IdeaStatus status;
  final bool late;

  Color get _color => late ? AppColors.red : status.color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 11,
        height: 11,
        decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          late ? '${status.label}, late' : status.label,
          style: TextStyle(color: _color, fontWeight: FontWeight.w700, fontSize: 15),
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

/// Screen title with the way into your own profile, the same on every tab.
class PageHeader extends StatelessWidget {
  const PageHeader(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(header: true, child: Text(title, style: text.headlineLarge)),
                if (subtitle != null)
                  Text(subtitle!, style: text.bodyLarge!.copyWith(color: AppColors.muted)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: 'My profile',
            padding: EdgeInsets.zero,
            onPressed: () => openPage(context, const MeScreen()),
            icon: PersonAvatar(Lean.of(context).me!, size: 48),
          ),
        ],
      ),
    );
  }
}

/// Four short bars: shared, approved, under way, done.
class IdeaTrack extends StatelessWidget {
  const IdeaTrack(this.status, {super.key});
  final IdeaStatus status;

  @override
  Widget build(BuildContext context) {
    final reached = switch (status) {
      IdeaStatus.submitted => 1,
      IdeaStatus.approved => 2,
      IdeaStatus.inProgress => 3,
      IdeaStatus.done => 4,
      IdeaStatus.declined => 0,
    };
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var n = 1; n <= 4; n++)
            Expanded(
              child: Container(
                height: 5,
                margin: EdgeInsets.only(right: n == 4 ? 0 : 4),
                decoration: BoxDecoration(
                  color: n <= reached ? status.color : AppColors.line,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class IdeaCard extends StatelessWidget {
  const IdeaCard(this.idea, {super.key});
  final Idea idea;

  @override
  Widget build(BuildContext context) {
    final store = Lean.of(context);
    final text = Theme.of(context).textTheme;
    final saving = idea.confirmed ?? idea.estimate;
    final late = isOverdue(idea, store.now()) || isReplyLate(idea, store.now());
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        onTap: () => openPage(context, IdeaDetailScreen(ideaId: idea.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              idea.problem,
              style: text.titleMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            IdeaTrack(idea.status),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: StatusTag(idea.status, late: late)),
                if (saving > 0)
                  Text(
                    '${idea.confirmed == null ? 'about ' : ''}'
                    '${money(saving, store.company.currency)}',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5),
                  ),
              ],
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
    final overlay = Overlay.of(context, rootOverlay: true);
    try {
      final f = await ImagePicker().pickImage(source: source, maxWidth: 1280, imageQuality: 70);
      if (f != null) onChanged(await f.readAsBytes());
    } on Exception {
      _say(
        overlay,
        'The photo could not be opened. Try again or carry on without it.',
        problem: true,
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
Future<T?> openSheet<T>(
  BuildContext context,
  String title,
  List<Widget> Function(BuildContext) build,
) => showModalBottomSheet<T>(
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

/// Runs an action, then marks it with a full-screen moment. New badges earned
/// along the way are shown too.
Future<bool> celebrate(
  BuildContext context,
  Future<void> Function() action, {
  required String title,
  required String body,
}) async {
  final store = Lean.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  Set<String> earned() => {
    for (final a in store.myAwards)
      if (a.earned) a.name,
  };
  final before = earned();
  if (!await attempt(context, action)) return false;
  final fresh = earned().difference(before);
  HapticFeedback.mediumImpact();
  // Let the caller close its own page first, so the moment sits on top.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    navigator.push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: true,
        barrierLabel: 'Close',
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
        pageBuilder: (_, _, _) => _Celebration(title: title, body: body, badges: fresh.toList()),
      ),
    );
  });
  return true;
}

class _Celebration extends StatefulWidget {
  const _Celebration({required this.title, required this.body, required this.badges});
  final String title;
  final String body;
  final List<String> badges;

  @override
  State<_Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<_Celebration> with SingleTickerProviderStateMixin {
  late final _fall = AnimationController(vsync: this, duration: const Duration(seconds: 3));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) && _fall.isDismissed) _fall.forward();
  }

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.green,
    child: Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(child: CustomPaint(painter: _ConfettiPainter(_fall))),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(
                      fontFamily: displayFont,
                      fontSize: 52,
                      height: 1.02,
                      fontWeight: FontWeight.w700,
                      color: AppColors.tape,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.body,
                    style: const TextStyle(fontSize: 19, height: 1.35, color: Colors.white),
                  ),
                  for (final b in widget.badges)
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 26,
                            backgroundColor: AppColors.tape,
                            foregroundColor: AppColors.ink,
                            child: Icon(Icons.military_tech, size: 30),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'New badge: $b',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 36),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.tape,
                      foregroundColor: AppColors.ink,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Carry on'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.time) : super(repaint: time);
  final Animation<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    if (time.value == 0 || time.value == 1) return;
    final r = Random(7);
    for (var i = 0; i < 60; i++) {
      final x = r.nextDouble() * size.width;
      final start = -r.nextDouble() * size.height * 0.8;
      final speed = 1.5 + r.nextDouble();
      final y = start + time.value * size.height * speed;
      final spin = r.nextDouble() * 6 + time.value * 9;
      final colour = [
        const Color(0xFFD9A000),
        const Color(0xFF2E8266),
        const Color(0xFF4FA383),
      ][i % 3];
      canvas
        ..save()
        ..translate(x + sin(spin) * 14, y)
        ..rotate(spin)
        ..drawRect(const Rect.fromLTWH(-5, -9, 10, 18), Paint()..color = colour)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
