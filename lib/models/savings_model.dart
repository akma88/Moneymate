import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.target,
    this.saved = 0,
    this.style = 0,
    this.deadline,
  });
  final String id;
  final String name;
  final double target;
  final double saved;
  final int style;
  final DateTime? deadline;
  double get progress => (saved / target).clamp(0.0, 1.0);
  bool get completed => saved >= target;
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'target': target,
    'saved': saved,
    'style': style,
    'deadline': deadline?.toIso8601String(),
  };
  bool get isValid =>
      id.isNotEmpty &&
      name.trim().isNotEmpty &&
      target.isFinite &&
      target > 0 &&
      saved.isFinite &&
      saved >= 0 &&
      style >= 0 &&
      style < 4;
}

class SavingsModel extends ChangeNotifier {
  SavingsModel([this._preferences]) {
    try {
      final rows =
          jsonDecode(_preferences?.getString('savings_goals_v1') ?? '[]')
              as List;
      for (final row in rows) {
        try {
          final goal = SavingsGoal(
            id: row['id'] as String,
            name: row['name'] as String,
            target: (row['target'] as num).toDouble(),
            saved: (row['saved'] as num).toDouble(),
            style: row['style'] as int,
            deadline: row['deadline'] == null
                ? null
                : DateTime.parse(row['deadline'] as String),
          );
          if (goal.isValid && !_goals.any((g) => g.id == goal.id)) {
            _goals.add(goal);
          }
        } catch (_) {
          /* Ignore an invalid record, preserving other goals. */
        }
      }
    } catch (_) {
      /* A damaged payload must not prevent startup. */
    }
  }
  final SharedPreferences? _preferences;
  List<SavingsGoal> _goals = [];
  Future<void> _pending = Future.value();
  List<SavingsGoal> get goals => List.unmodifiable(_goals);

  SavingsGoal? get nearestGoal {
    final active = _goals.where((g) => !g.completed).toList()
      ..sort((a, b) {
        if (a.deadline != null && b.deadline != null) {
          final result = a.deadline!.compareTo(b.deadline!);
          if (result != 0) return result;
        } else if (a.deadline != null) {
          return -1;
        } else if (b.deadline != null) {
          return 1;
        }
        return b.progress.compareTo(a.progress);
      });
    return active.isEmpty ? null : active.first;
  }

  Future<void> _change(List<SavingsGoal> Function() update) {
    final operation = _pending.then((_) async {
      final next = update();
      final saved = await _preferences?.setString(
        'savings_goals_v1',
        jsonEncode(next.map((g) => g.toJson()).toList()),
      );
      if (saved == false) throw StateError('Could not save goals');
      _goals = next;
      notifyListeners();
    });
    _pending = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace stack) {},
    );
    return operation;
  }

  Future<void> save(SavingsGoal goal) => _change(() {
    if (!goal.isValid) throw ArgumentError('Invalid goal');
    final next = [..._goals];
    final index = next.indexWhere((g) => g.id == goal.id);
    if (index < 0) {
      next.add(goal);
    } else {
      next[index] = goal;
    }
    return next;
  });
  Future<void> contribute(String id, double amount) => _change(() {
    if (!amount.isFinite || amount <= 0) throw ArgumentError.value(amount);
    final goal = _goals.firstWhere((g) => g.id == id);
    final updated = SavingsGoal(
      id: id,
      name: goal.name,
      target: goal.target,
      saved: goal.saved + amount,
      style: goal.style,
      deadline: goal.deadline,
    );
    if (!updated.isValid) throw ArgumentError('Invalid total');
    return _goals.map((g) => g.id == id ? updated : g).toList();
  });
  Future<void> remove(String id) =>
      _change(() => _goals.where((g) => g.id != id).toList());
}
