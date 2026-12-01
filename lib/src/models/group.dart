/// Data model. Money is always stored as whole paisa (1 rupee = 100 paisa)
/// so that splitting never produces floating-point rounding errors.
library;

enum SplitType { equal, exact, percent }

int _idCounter = 0;

/// Unique enough for a single-device app.
String newId() => '${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';

class Member {
  const Member({required this.id, required this.name});

  final String id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  factory Member.fromJson(Map<String, dynamic> json) =>
      Member(id: json['id'] as String, name: json['name'] as String);
}

class Expense {
  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.paidBy,
    required this.splitType,
    required this.shares,
    required this.date,
  });

  final String id;
  final String title;

  /// Total in paisa.
  final int amount;

  /// Member id of whoever paid.
  final String paidBy;
  final SplitType splitType;

  /// Who shares this expense and how:
  /// equal   -> member id -> 1 (value ignored, the keys are the participants)
  /// exact   -> member id -> paisa
  /// percent -> member id -> basis points (100% = 10000)
  final Map<String, int> shares;
  final DateTime date;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'paidBy': paidBy,
        'splitType': splitType.name,
        'shares': shares,
        'date': date.toIso8601String(),
      };

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
        id: json['id'] as String,
        title: json['title'] as String,
        amount: json['amount'] as int,
        paidBy: json['paidBy'] as String,
        splitType: SplitType.values.byName(json['splitType'] as String),
        shares: (json['shares'] as Map<String, dynamic>).map((k, v) => MapEntry(k, v as int)),
        date: DateTime.parse(json['date'] as String),
      );
}

/// A repayment recorded after settling up: [from] paid [to].
class Settlement {
  const Settlement({
    required this.id,
    required this.from,
    required this.to,
    required this.amount,
    required this.date,
  });

  final String id;
  final String from;
  final String to;
  final int amount;
  final DateTime date;

  Map<String, dynamic> toJson() => {
        'id': id,
        'from': from,
        'to': to,
        'amount': amount,
        'date': date.toIso8601String(),
      };

  factory Settlement.fromJson(Map<String, dynamic> json) => Settlement(
        id: json['id'] as String,
        from: json['from'] as String,
        to: json['to'] as String,
        amount: json['amount'] as int,
        date: DateTime.parse(json['date'] as String),
      );
}

class Group {
  Group({
    required this.id,
    required this.name,
    List<Member>? members,
    List<Expense>? expenses,
    List<Settlement>? settlements,
    DateTime? createdAt,
  })  : members = members ?? [],
        expenses = expenses ?? [],
        settlements = settlements ?? [],
        createdAt = createdAt ?? DateTime.now();

  final String id;
  String name;
  final List<Member> members;
  final List<Expense> expenses;
  final List<Settlement> settlements;
  final DateTime createdAt;

  int get totalSpent => expenses.fold(0, (sum, e) => sum + e.amount);

  Member? memberById(String id) {
    for (final m in members) {
      if (m.id == id) return m;
    }
    return null;
  }

  String nameOf(String memberId) => memberById(memberId)?.name ?? 'Removed member';

  /// A member can only be removed while no expense or settlement mentions them.
  bool isMemberInUse(String memberId) =>
      expenses.any((e) => e.paidBy == memberId || e.shares.containsKey(memberId)) ||
      settlements.any((s) => s.from == memberId || s.to == memberId);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'members': members.map((m) => m.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'settlements': settlements.map((s) => s.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory Group.fromJson(Map<String, dynamic> json) => Group(
        id: json['id'] as String,
        name: json['name'] as String,
        members: [
          for (final m in json['members'] as List<dynamic>) Member.fromJson(m as Map<String, dynamic>),
        ],
        expenses: [
          for (final e in json['expenses'] as List<dynamic>) Expense.fromJson(e as Map<String, dynamic>),
        ],
        settlements: [
          for (final s in (json['settlements'] as List<dynamic>? ?? const []))
            Settlement.fromJson(s as Map<String, dynamic>),
        ],
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
