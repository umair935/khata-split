import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ledger.dart';
import '../models/group.dart';

/// Where the app keeps its JSON. Swapped for [MemoryStorage] in tests.
abstract class KhataStorage {
  Future<String?> read();
  Future<void> write(String data);
}

class SharedPrefsStorage implements KhataStorage {
  static const _key = 'khata.groups.v1';

  @override
  Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key);
  }

  @override
  Future<void> write(String data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, data);
  }
}

class MemoryStorage implements KhataStorage {
  MemoryStorage([this.data]);

  String? data;

  @override
  Future<String?> read() async => data;

  @override
  Future<void> write(String data) async {
    this.data = data;
  }
}

/// App state. Every change is saved straight away.
class KhataStore extends ChangeNotifier {
  KhataStore(this._storage);

  final KhataStorage _storage;
  final List<Group> _groups = [];
  bool _loaded = false;
  String? loadError;

  List<Group> get groups => List.unmodifiable(_groups);
  bool get isLoaded => _loaded;

  Future<void> load() async {
    try {
      final raw = await _storage.read();
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List<dynamic>;
        _groups
          ..clear()
          ..addAll(list.map((g) => Group.fromJson(g as Map<String, dynamic>)));
      }
    } on FormatException {
      loadError = 'Saved data could not be read, so the app started empty.';
    } on TypeError {
      loadError = 'Saved data could not be read, so the app started empty.';
    }
    _loaded = true;
    notifyListeners();
  }

  Group? groupById(String id) {
    for (final g in _groups) {
      if (g.id == id) return g;
    }
    return null;
  }

  Future<void> _commit() async {
    notifyListeners();
    await _storage.write(jsonEncode(_groups.map((g) => g.toJson()).toList()));
  }

  Future<Group> addGroup(String name, List<String> memberNames) async {
    final group = Group(
      id: newId(),
      name: name.trim(),
      members: [
        for (final n in memberNames)
          if (n.trim().isNotEmpty) Member(id: newId(), name: n.trim()),
      ],
    );
    _groups.insert(0, group);
    await _commit();
    return group;
  }

  Future<void> renameGroup(Group group, String name) async {
    group.name = name.trim();
    await _commit();
  }

  Future<void> deleteGroup(Group group) async {
    _groups.remove(group);
    await _commit();
  }

  Future<void> addMember(Group group, String name) async {
    group.members.add(Member(id: newId(), name: name.trim()));
    await _commit();
  }

  /// Returns false when the member still appears in an expense or settlement.
  Future<bool> removeMember(Group group, Member member) async {
    if (group.isMemberInUse(member.id)) return false;
    group.members.removeWhere((m) => m.id == member.id);
    await _commit();
    return true;
  }

  /// Validates the split before saving; throws [SplitException] if it does not add up.
  Future<void> addExpense(Group group, Expense expense) async {
    splitExpense(expense);
    group.expenses.insert(0, expense);
    await _commit();
  }

  Future<void> deleteExpense(Group group, Expense expense) async {
    group.expenses.removeWhere((e) => e.id == expense.id);
    await _commit();
  }

  Future<void> restoreExpense(Group group, Expense expense, int index) async {
    final at = index < 0 ? 0 : (index > group.expenses.length ? group.expenses.length : index);
    group.expenses.insert(at, expense);
    await _commit();
  }

  Future<void> recordSettlement(Group group, Transfer transfer) async {
    group.settlements.add(Settlement(
      id: newId(),
      from: transfer.from,
      to: transfer.to,
      amount: transfer.amount,
      date: DateTime.now(),
    ));
    await _commit();
  }
}
