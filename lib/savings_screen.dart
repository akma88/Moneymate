import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_settings.dart';
import 'models/savings_model.dart';

const _icons = [
  Icons.flight_takeoff_rounded,
  Icons.laptop_mac_rounded,
  Icons.home_rounded,
  Icons.favorite_rounded,
];
const _labels = ['Travel', 'Technology', 'Home goal', 'Dream'];
const _accents = [
  Color(0xFF6337D9),
  Color(0xFF126B70),
  Color(0xFF9C4C24),
  Color(0xFFA2356C),
];

void openSavings(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const SavingsScreen()));

class SavingsEntryCard extends StatelessWidget {
  const SavingsEntryCard({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppSettings.of(context);
    final goals = context.watch<SavingsModel>().goals;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('open-savings'),
        onTap: () => openSavings(context),
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF392065), Color(0xFF7750C9)],
            ),
          ),
          padding: const EdgeInsets.all(22),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 26,
                backgroundColor: Color(0xFFFFD9A0),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFF392065),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.text('Savings goals'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      goals.isEmpty
                          ? s.text('Make room for your dreams')
                          : s
                                .text('{count} goals in progress')
                                .replaceAll(
                                  '{count}',
                                  '${goals.where((g) => !g.completed).length}',
                                ),
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class SavingsScreen extends StatelessWidget {
  const SavingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppSettings.of(context);
    final goals = context.watch<SavingsModel>().goals;
    return Scaffold(
      appBar: AppBar(title: Text(s.text('Savings goals'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF241742),
                      Color(0xFF6337D9),
                      Color(0xFF9965DA),
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      size: 38,
                      color: Color(0xFFFFD9A0),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      s.text('Small steps. Big dreams.'),
                      style: const TextStyle(
                        fontSize: 30,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.text('Give every dream a plan'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                key: const ValueKey('new-goal'),
                onPressed: () => _edit(context),
                icon: const Icon(Icons.add),
                label: Text(s.text('New goal')),
              ),
              const SizedBox(height: 12),
              Text(
                s.text(
                  'Goals track savings separately and do not change your balance.',
                ),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 22),
              if (goals.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Column(
                    children: [
                      Icon(
                        Icons.savings_outlined,
                        size: 64,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        s.text('Your first dream starts here'),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.text('Create a goal and watch your progress grow'),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              for (final goal in goals) _GoalCard(goal: goal),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _edit(BuildContext context, [SavingsGoal? goal]) => Navigator.of(
  context,
).push<void>(MaterialPageRoute(builder: (_) => _GoalEditor(goal: goal)));

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal});
  final SavingsGoal goal;
  @override
  Widget build(BuildContext context) {
    final s = AppSettings.of(context);
    final accent = _accents[goal.style];
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(_icons[goal.style], color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    goal.name,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: s.text('Goal actions'),
                  onSelected: (value) async {
                    if (value == 'edit') {
                      _edit(context, goal);
                      return;
                    }
                    final model = context.read<SavingsModel>();
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(s.text('Delete goal?')),
                        content: Text(goal.name),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(s.text('Cancel')),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(s.text('Delete')),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true && context.mounted) {
                      await _trySave(context, () => model.remove(goal.id));
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'edit', child: Text(s.text('Edit'))),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(s.text('Delete')),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              s.formatMoney(goal.saved),
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            ),
            Text(
              '${s.text('Target amount')}: ${s.formatMoney(goal.target)}',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            if (goal.deadline != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${s.text('Deadline')}: ${MaterialLocalizations.of(context).formatMediumDate(goal.deadline!)}',
                ),
              ),
            const SizedBox(height: 16),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: goal.progress),
              duration: const Duration(milliseconds: 600),
              builder: (_, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 12,
                borderRadius: BorderRadius.circular(20),
                color: Theme.of(context).brightness == Brightness.dark
                    ? Color.lerp(accent, Colors.white, .5)
                    : accent,
                backgroundColor: accent.withValues(alpha: .12),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              goal.completed
                  ? s.text('Goal achieved!')
                  : '${s.hideAmounts ? '••••' : '${(goal.progress * 100).floor()}%'} · ${s.text('Remaining')}: ${s.formatMoney(goal.target - goal.saved)}',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _GoalEditor(goal: goal, contribution: true),
                ),
              ),
              icon: Icon(
                goal.completed ? Icons.celebration_outlined : Icons.add_rounded,
              ),
              label: Text(s.text('Add savings')),
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool> _trySave(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppSettings.of(context).text('Could not save. Please try again.'),
          ),
        ),
      );
    }
    return false;
  }
}

class _GoalEditor extends StatefulWidget {
  const _GoalEditor({this.goal, this.contribution = false});
  final SavingsGoal? goal;
  final bool contribution;
  @override
  State<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends State<_GoalEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.goal?.name);
  late final _target = TextEditingController(
    text: widget.contribution ? '' : widget.goal?.target.toString(),
  );
  late final _saved = TextEditingController(
    text: widget.goal?.saved.toString() ?? '0',
  );
  late int _style = widget.goal?.style ?? 0;
  late DateTime? _deadline = widget.goal?.deadline;
  bool _busy = false;
  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _saved.dispose();
    super.dispose();
  }

  double _number(String value) =>
      double.tryParse(value.trim().replaceAll(',', '.')) ?? double.nan;
  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final model = context.read<SavingsModel>();
    final ok = await _trySave(
      context,
      () => widget.contribution
          ? model.contribute(widget.goal!.id, _number(_target.text))
          : model.save(
              SavingsGoal(
                id:
                    widget.goal?.id ??
                    DateTime.now().microsecondsSinceEpoch.toString(),
                name: _name.text.trim(),
                target: _number(_target.text),
                saved: _number(_saved.text),
                style: _style,
                deadline: _deadline,
              ),
            ),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppSettings.of(context);
    Widget amount(
      TextEditingController controller,
      String label,
      String key, {
      bool zero = false,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextFormField(
        key: ValueKey(key),
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: s.text(label),
          prefixText: '${s.currencySymbol} ',
        ),
        validator: (value) {
          final n = _number(value ?? '');
          return !n.isFinite || (zero ? n < 0 : n <= 0)
              ? s.text(
                  zero
                      ? 'Enter zero or a positive amount'
                      : 'Enter a positive amount',
                )
              : null;
        },
      ),
    );
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            s.text(
              widget.contribution
                  ? 'Add savings'
                  : widget.goal == null
                  ? 'New goal'
                  : 'Edit goal',
            ),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  if (widget.contribution)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: Text(
                        widget.goal!.name,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  if (!widget.contribution) ...[
                    TextFormField(
                      key: const ValueKey('goal-name'),
                      controller: _name,
                      maxLength: 60,
                      decoration: InputDecoration(
                        labelText: s.text('Goal name'),
                      ),
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? s.text('Enter a goal name')
                          : null,
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: List.generate(
                        _icons.length,
                        (index) => ChoiceChip(
                          label: Text(s.text(_labels[index])),
                          avatar: Icon(_icons[index], size: 18),
                          selected: _style == index,
                          onSelected: _busy
                              ? null
                              : (_) => setState(() => _style = index),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  amount(
                    _target,
                    widget.contribution ? 'Amount' : 'Target amount',
                    'goal-target',
                  ),
                  if (!widget.contribution)
                    amount(_saved, 'Already saved', 'goal-saved', zero: true),
                  if (!widget.contribution) ...[
                    OutlinedButton.icon(
                      key: const ValueKey('goal-deadline'),
                      onPressed: _busy
                          ? null
                          : () async {
                              final now = DateUtils.dateOnly(DateTime.now());
                              final selected = await showDatePicker(
                                context: context,
                                initialDate: _deadline ?? now,
                                firstDate:
                                    _deadline != null &&
                                        _deadline!.isBefore(now)
                                    ? _deadline!
                                    : now,
                                lastDate: DateTime(now.year + 100, 12, 31),
                              );
                              if (selected != null && mounted) {
                                setState(() => _deadline = selected);
                              }
                            },
                      icon: const Icon(Icons.event_outlined),
                      label: Text(
                        _deadline == null
                            ? s.text('Set deadline (optional)')
                            : MaterialLocalizations.of(
                                context,
                              ).formatMediumDate(_deadline!),
                      ),
                    ),
                    if (_deadline != null)
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() => _deadline = null),
                        child: Text(s.text('Remove deadline')),
                      ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    s.text(
                      'Goals track savings separately and do not change your balance.',
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Text(
                      s.text(
                        _busy
                            ? 'Saving…'
                            : widget.contribution
                            ? 'Add savings'
                            : 'Save goal',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SavingsHomeCard extends StatelessWidget {
  const SavingsHomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppSettings.of(context);
    final goal = context.watch<SavingsModel>().nearestGoal;
    return Card(
      child: InkWell(
        key: const ValueKey('home-savings'),
        borderRadius: BorderRadius.circular(24),
        onTap: () => openSavings(context),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.savings_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.text('Savings goals'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 12),
              if (goal == null)
                Text(s.text('Create a goal and watch your progress grow'))
              else ...[
                Text(goal.name, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  '${s.formatMoney(goal.saved)} / ${s.formatMoney(goal.target)}',
                ),
                if (!s.hideAmounts) ...[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: goal.progress,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  '${s.text('Remaining')}: ${s.formatMoney(goal.target - goal.saved)}',
                ),
                if (goal.deadline != null)
                  Text(
                    '${s.text('Deadline')}: ${MaterialLocalizations.of(context).formatMediumDate(goal.deadline!)}',
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
