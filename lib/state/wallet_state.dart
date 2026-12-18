import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/wallet_models.dart';

class WalletState extends ChangeNotifier {
  SharedPreferences? _prefs;

  List<WalletAccount> wallets = [
    WalletAccount(id: 'cash', name: 'Cash', balance: 0.0, iconKey: 'cash', colorValue: 0xFFE51930),
  ];
  List<WalletTx> transactions = [];
  List<LoanRecord> loans = [];
  List<CostPreset> presets = []; // Empty by default!

  bool hideBalances = false;
  bool appLockEnabled = false;
  bool swipeBackEnabled = true;
  String primaryBalanceId = 'total'; // 'total' or a wallet.id
  String currencySymbol = '₱';
  String defaultAddCategory = 'Allowance';
  String defaultSpendCategory = 'Food';
  String defaultWalletId = 'cash';
  List<String> presetCategoryOrder = [];
  final Color accentColor = const Color(0xFFFF1A2E); // Bright vibrant Tw1sT crimson red

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _load();
    notifyListeners();
  }

  void _load() {
    final p = _prefs;
    if (p == null) return;
    hideBalances = p.getBool('hideBalances') ?? false;
    appLockEnabled = p.getBool('appLockEnabled') ?? false;
    swipeBackEnabled = p.getBool('swipeBackEnabled') ?? true;
    primaryBalanceId = p.getString('primaryBalanceId') ?? 'total';
    currencySymbol = p.getString('currencySymbol') ?? '₱';
    activeCurrencySymbol = currencySymbol;
    defaultAddCategory = p.getString('defaultAddCategory') ?? 'Allowance';
    defaultSpendCategory = p.getString('defaultSpendCategory') ?? 'Food';
    defaultWalletId = p.getString('defaultWalletId') ?? 'cash';
    presetCategoryOrder = p.getStringList('presetCategoryOrder') ?? [];

    final wRaw = p.getString('wallets');
    if (wRaw != null) {
      try {
        final list = jsonDecode(wRaw) as List<dynamic>;
        final parsed = list.map((e) => WalletAccount.fromJson(e as Map<String, dynamic>)).toList();
        if (parsed.isNotEmpty) wallets = parsed;
      } catch (_) {}
    }

    final tRaw = p.getString('transactions');
    if (tRaw != null) {
      try {
        final list = jsonDecode(tRaw) as List<dynamic>;
        transactions = list.map((e) => WalletTx.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {}
    }

    final lRaw = p.getString('loans');
    if (lRaw != null) {
      try {
        final list = jsonDecode(lRaw) as List<dynamic>;
        loans = list.map((e) => LoanRecord.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {}
    }

    final pRaw = p.getString('presets');
    if (pRaw != null) {
      try {
        final list = jsonDecode(pRaw) as List<dynamic>;
        presets = list.map((e) => CostPreset.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {}
    }
  }

  Future<void> _save() async {
    final p = _prefs;
    if (p == null) return;
    await p.setBool('hideBalances', hideBalances);
    await p.setBool('appLockEnabled', appLockEnabled);
    await p.setBool('swipeBackEnabled', swipeBackEnabled);
    await p.setString('primaryBalanceId', primaryBalanceId);
    await p.setString('currencySymbol', currencySymbol);
    await p.setString('defaultAddCategory', defaultAddCategory);
    await p.setString('defaultSpendCategory', defaultSpendCategory);
    await p.setString('defaultWalletId', defaultWalletId);
    await p.setStringList('presetCategoryOrder', presetCategoryOrder);
    await p.setString('wallets', jsonEncode(wallets.map((e) => e.toJson()).toList()));
    await p.setString('transactions', jsonEncode(transactions.map((e) => e.toJson()).toList()));
    await p.setString('loans', jsonEncode(loans.map((e) => e.toJson()).toList()));
    await p.setString('presets', jsonEncode(presets.map((e) => e.toJson()).toList()));
  }

  // ==================== COMPUTED STATS ====================
  double get totalBalance => wallets.fold(0.0, (s, w) => s + w.balance);

  WalletAccount? walletById(String? id) {
    if (id == null) return null;
    for (final w in wallets) {
      if (w.id == id) return w;
    }
    return null;
  }

  String walletName(String? id) => walletById(id)?.name ?? 'Unlinked';

  double get todaySpent {
    final now = DateTime.now();
    return transactions
        .where((t) =>
            t.type == TxType.spend &&
            t.dateTime.year == now.year &&
            t.dateTime.month == now.month &&
            t.dateTime.day == now.day)
        .fold(0.0, (s, t) => s + t.amount);
  }

  double get monthSpent {
    final now = DateTime.now();
    return transactions
        .where((t) =>
            t.type == TxType.spend &&
            t.dateTime.year == now.year &&
            t.dateTime.month == now.month)
        .fold(0.0, (s, t) => s + t.amount);
  }

  double get monthAdded {
    final now = DateTime.now();
    return transactions
        .where((t) =>
            t.type == TxType.add &&
            t.dateTime.year == now.year &&
            t.dateTime.month == now.month)
        .fold(0.0, (s, t) => s + t.amount);
  }

  double get totalOwedToMe =>
      loans.where((l) => l.isLent && !l.isPaid).fold(0.0, (s, l) => s + l.remaining);

  double get totalIOwe =>
      loans.where((l) => !l.isLent && !l.isPaid).fold(0.0, (s, l) => s + l.remaining);

  Map<String, double> monthSpendByCategory() {
    final now = DateTime.now();
    final map = <String, double>{};
    for (final t in transactions) {
      if (t.type == TxType.spend && t.dateTime.year == now.year && t.dateTime.month == now.month) {
        map[t.category] = (map[t.category] ?? 0) + t.amount;
      }
    }
    return map;
  }

  /// Current week's daily spending strictly Monday (index 0) -> Sunday (index 6).
  List<double> weeklySpendMonToSun() {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final monday = todayStart.subtract(Duration(days: now.weekday - 1));
    final sundayEnd = monday.add(const Duration(days: 7));
    final totals = List<double>.filled(7, 0.0);
    for (final t in transactions) {
      if (t.type != TxType.spend) continue;
      final dt = t.dateTime;
      if (!dt.isBefore(monday) && dt.isBefore(sundayEnd)) {
        final idx = dt.difference(monday).inDays.clamp(0, 6);
        totals[idx] += t.amount;
      }
    }
    return totals;
  }

  /// Current week's spending by category (Monday -> Sunday).
  Map<String, double> weekSpendByCategory() {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final monday = todayStart.subtract(Duration(days: now.weekday - 1));
    final sundayEnd = monday.add(const Duration(days: 7));
    final map = <String, double>{};
    for (final t in transactions) {
      if (t.type != TxType.spend) continue;
      final dt = t.dateTime;
      if (!dt.isBefore(monday) && dt.isBefore(sundayEnd)) {
        map[t.category] = (map[t.category] ?? 0) + t.amount;
      }
    }
    return map;
  }

  /// Current month's spending bucketed into Week 1..5 (Mon-Sun calendar weeks).
  List<double> monthlySpendByWeeks() {
    final now = DateTime.now();
    final buckets = List<double>.filled(5, 0.0);
    for (final t in transactions) {
      if (t.type != TxType.spend) continue;
      final dt = t.dateTime;
      if (dt.year == now.year && dt.month == now.month) {
        final wk = ((dt.day - 1) ~/ 7).clamp(0, 4);
        buckets[wk] += t.amount;
      }
    }
    return buckets;
  }

  void setPrimaryBalanceId(String id) {
    primaryBalanceId = id;
    _prefs?.setString('primaryBalanceId', primaryBalanceId);
    _save();
    notifyListeners();
  }

  String get primaryBalanceLabel {
    if (primaryBalanceId == 'total') return 'TOTAL BALANCE';
    return (walletById(primaryBalanceId)?.name ?? 'TOTAL BALANCE').toUpperCase();
  }

  double get primaryBalanceValue {
    if (primaryBalanceId == 'total') return totalBalance;
    return walletById(primaryBalanceId)?.balance ?? totalBalance;
  }

  // ==================== SETTINGS ====================
  void toggleHideBalances() {
    hideBalances = !hideBalances;
    _save();
    notifyListeners();
  }

  void setAppLockEnabled(bool v) {
    appLockEnabled = v;
    _save();
    notifyListeners();
  }

  void setSwipeBackEnabled(bool v) {
    swipeBackEnabled = v;
    _save();
    notifyListeners();
  }

  void setCurrencySymbol(String sym) {
    currencySymbol = sym;
    activeCurrencySymbol = sym;
    _save();
    notifyListeners();
  }

  void setDefaultAddCategory(String cat) {
    defaultAddCategory = cat;
    _save();
    notifyListeners();
  }

  void setDefaultSpendCategory(String cat) {
    defaultSpendCategory = cat;
    _save();
    notifyListeners();
  }

  void setDefaultWalletId(String id) {
    defaultWalletId = id;
    _save();
    notifyListeners();
  }

  String get resolvedDefaultWalletId {
    if (walletById(defaultWalletId) != null) return defaultWalletId;
    return wallets.first.id;
  }

  List<String> get orderedPresetCategories {
    final available = presets.map((e) => e.category).toSet();
    final ordered = <String>[];
    for (final c in presetCategoryOrder) {
      if (available.contains(c) && !ordered.contains(c)) ordered.add(c);
    }
    for (final c in WalletCatalog.spendCategories) {
      if (available.contains(c) && !ordered.contains(c)) ordered.add(c);
    }
    for (final c in available) {
      if (!ordered.contains(c)) ordered.add(c);
    }
    return ordered;
  }

  void setPresetCategoryOrder(List<String> newOrder) {
    presetCategoryOrder = List<String>.from(newOrder);
    _save();
    notifyListeners();
  }

  // ==================== WALLETS ====================
  void addWallet({required String name, required double initialBalance, required String iconKey, required int colorValue}) {
    final id = 'w_${DateTime.now().microsecondsSinceEpoch}';
    wallets.add(WalletAccount(id: id, name: name.trim(), balance: initialBalance, iconKey: iconKey, colorValue: colorValue));
    if (initialBalance > 0) {
      transactions.insert(
        0,
        WalletTx(
          id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
          type: TxType.add,
          amount: initialBalance,
          walletId: id,
          category: 'Cash In',
          note: 'Starting balance',
          timestampMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
    _save();
    notifyListeners();
  }

  void deleteWallet(String id) {
    if (wallets.length <= 1) return;
    wallets.removeWhere((w) => w.id == id);
    _save();
    notifyListeners();
  }

  void adjustWalletBalance(String walletId, double newBalance, {String note = 'Balance adjustment'}) {
    final w = walletById(walletId);
    if (w == null) return;
    final diff = newBalance - w.balance;
    if (diff.abs() < 0.001) return;
    w.balance = newBalance;
    transactions.insert(
      0,
      WalletTx(
        id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
        type: TxType.adjust,
        amount: diff,
        walletId: walletId,
        category: 'Adjustment',
        note: note.trim().isEmpty ? 'Balance adjustment' : note.trim(),
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    _save();
    notifyListeners();
  }

  // ==================== TRANSACTIONS ====================
  void addSpend({
    required double amount,
    required String walletId,
    required String category,
    required String note,
    required DateTime dateTime,
    List<ExpenseLineItem> items = const [],
  }) {
    final w = walletById(walletId);
    if (w == null || amount <= 0) return;
    w.balance -= amount;
    transactions.insert(
      0,
      WalletTx(
        id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
        type: TxType.spend,
        amount: amount,
        walletId: walletId,
        category: category,
        note: note.trim(),
        items: items,
        timestampMs: dateTime.millisecondsSinceEpoch,
      ),
    );
    transactions.sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
    _save();
    notifyListeners();
  }

  void addMoney({
    required double amount,
    required String walletId,
    required String category,
    required String note,
    required DateTime dateTime,
  }) {
    final w = walletById(walletId);
    if (w == null || amount <= 0) return;
    w.balance += amount;
    transactions.insert(
      0,
      WalletTx(
        id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
        type: TxType.add,
        amount: amount,
        walletId: walletId,
        category: category,
        note: note.trim(),
        timestampMs: dateTime.millisecondsSinceEpoch,
      ),
    );
    transactions.sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
    _save();
    notifyListeners();
  }

  void addTransfer({
    required double amount,
    required String fromWalletId,
    required String toWalletId,
    required String note,
    required DateTime dateTime,
  }) {
    if (fromWalletId == toWalletId || amount <= 0) return;
    final from = walletById(fromWalletId);
    final to = walletById(toWalletId);
    if (from == null || to == null) return;
    from.balance -= amount;
    to.balance += amount;
    transactions.insert(
      0,
      WalletTx(
        id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
        type: TxType.transfer,
        amount: amount,
        walletId: fromWalletId,
        toWalletId: toWalletId,
        category: 'Transfer',
        note: note.trim().isEmpty ? '${from.name} → ${to.name}' : note.trim(),
        timestampMs: dateTime.millisecondsSinceEpoch,
      ),
    );
    transactions.sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
    _save();
    notifyListeners();
  }

  void deleteTransaction(WalletTx tx) {
    _reverseTxBalance(tx);
    transactions.removeWhere((t) => t.id == tx.id);
    _save();
    notifyListeners();
  }

  void updateTransaction(WalletTx oldTx, WalletTx newTx) {
    _reverseTxBalance(oldTx);
    _applyTxBalance(newTx);
    final idx = transactions.indexWhere((t) => t.id == oldTx.id);
    if (idx >= 0) {
      transactions[idx] = newTx;
    } else {
      transactions.insert(0, newTx);
    }
    transactions.sort((a, b) => b.timestampMs.compareTo(a.timestampMs));
    _save();
    notifyListeners();
  }

  void _reverseTxBalance(WalletTx tx) {
    final w = walletById(tx.walletId);
    if (w == null) return;
    if (tx.type == TxType.spend || tx.type == TxType.loanOut || tx.type == TxType.loanRepayOut) {
      w.balance += tx.amount;
    } else if (tx.type == TxType.add || tx.type == TxType.loanIn || tx.type == TxType.loanRepayIn) {
      w.balance -= tx.amount;
    } else if (tx.type == TxType.adjust) {
      w.balance -= tx.amount;
    } else if (tx.type == TxType.transfer) {
      w.balance += tx.amount;
      final toW = walletById(tx.toWalletId);
      if (toW != null) toW.balance -= tx.amount;
    }
  }

  void _applyTxBalance(WalletTx tx) {
    final w = walletById(tx.walletId);
    if (w == null) return;
    if (tx.type == TxType.spend || tx.type == TxType.loanOut || tx.type == TxType.loanRepayOut) {
      w.balance -= tx.amount;
    } else if (tx.type == TxType.add || tx.type == TxType.loanIn || tx.type == TxType.loanRepayIn) {
      w.balance += tx.amount;
    } else if (tx.type == TxType.adjust) {
      w.balance += tx.amount;
    } else if (tx.type == TxType.transfer) {
      w.balance -= tx.amount;
      final toW = walletById(tx.toWalletId);
      if (toW != null) toW.balance += tx.amount;
    }
  }

  // ==================== CUSTOM COST PRESETS (EMPTY BY DEFAULT) ====================
  void addPreset({required String name, required double price, required String category}) {
    if (name.trim().isEmpty || price <= 0) return;
    presets.add(CostPreset(
      id: 'pre_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      price: price,
      category: category,
    ));
    _save();
    notifyListeners();
  }

  void updatePreset(String id, {required String name, required double price, required String category}) {
    if (name.trim().isEmpty || price <= 0) return;
    final idx = presets.indexWhere((p) => p.id == id);
    if (idx < 0) return;
    presets[idx].name = name.trim();
    presets[idx].price = price;
    presets[idx].category = category;
    _save();
    notifyListeners();
  }

  void deletePreset(String id) {
    presets.removeWhere((p) => p.id == id);
    _save();
    notifyListeners();
  }

  // ==================== BORROW / LOAN TRACKER ====================
  void addLoan({
    required bool isLent,
    required String personName,
    required double amount,
    required String note,
    DateTime? dueDate,
    String? linkedWalletId,
  }) {
    if (personName.trim().isEmpty || amount <= 0) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    loans.insert(
      0,
      LoanRecord(
        id: 'loan_$now',
        isLent: isLent,
        personName: personName.trim(),
        amount: amount,
        note: note.trim(),
        createdAtMs: now,
        dueDateMs: dueDate?.millisecondsSinceEpoch,
        walletId: linkedWalletId,
      ),
    );
    if (linkedWalletId != null) {
      final w = walletById(linkedWalletId);
      if (w != null) {
        if (isLent) {
          w.balance -= amount;
        } else {
          w.balance += amount;
        }
        transactions.insert(
          0,
          WalletTx(
            id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
            type: isLent ? TxType.loanOut : TxType.loanIn,
            amount: amount,
            walletId: linkedWalletId,
            category: 'Loan',
            note: '${isLent ? "Lent to" : "Borrowed from"} ${personName.trim()}${note.trim().isNotEmpty ? " • ${note.trim()}" : ""}',
            timestampMs: now,
          ),
        );
      }
    }
    _save();
    notifyListeners();
  }

  void recordLoanPayment({
    required LoanRecord loan,
    required double amount,
    String? linkedWalletId,
    String note = '',
  }) {
    if (amount <= 0) return;
    final actual = amount > loan.remaining ? loan.remaining : amount;
    final now = DateTime.now().millisecondsSinceEpoch;
    loan.paidAmount += actual;
    loan.payments.insert(
      0,
      LoanPayment(
        id: 'lp_$now',
        amount: actual,
        timestampMs: now,
        walletId: linkedWalletId,
        note: note.trim(),
      ),
    );
    if (linkedWalletId != null) {
      final w = walletById(linkedWalletId);
      if (w != null) {
        if (loan.isLent) {
          w.balance += actual; // They paid you back!
        } else {
          w.balance -= actual; // You paid them back!
        }
        transactions.insert(
          0,
          WalletTx(
            id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
            type: loan.isLent ? TxType.loanRepayIn : TxType.loanRepayOut,
            amount: actual,
            walletId: linkedWalletId,
            category: 'Loan',
            note: '${loan.isLent ? "Repaid by" : "Paid back"} ${loan.personName}${note.trim().isNotEmpty ? " • ${note.trim()}" : ""}',
            timestampMs: now,
          ),
        );
      }
    }
    _save();
    notifyListeners();
  }

  void deleteLoan(String id) {
    loans.removeWhere((l) => l.id == id);
    _save();
    notifyListeners();
  }

  // ==================== BACKUP & RESTORE ====================
  String exportAllJson() => const JsonEncoder.withIndent('  ').convert({
        'app': 'Mah Wallet',
        'version': '0.1',
        'exportedAt': DateTime.now().toIso8601String(),
        'wallets': wallets.map((e) => e.toJson()).toList(),
        'transactions': transactions.map((e) => e.toJson()).toList(),
        'loans': loans.map((e) => e.toJson()).toList(),
        'presets': presets.map((e) => e.toJson()).toList(),
      });

  bool importAllJson(String raw) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final wList = (map['wallets'] as List<dynamic>?)
          ?.map((e) => WalletAccount.fromJson(e as Map<String, dynamic>))
          .toList();
      if (wList == null || wList.isEmpty) return false;
      wallets = wList;
      transactions = ((map['transactions'] as List<dynamic>?) ?? [])
          .map((e) => WalletTx.fromJson(e as Map<String, dynamic>))
          .toList();
      loans = ((map['loans'] as List<dynamic>?) ?? [])
          .map((e) => LoanRecord.fromJson(e as Map<String, dynamic>))
          .toList();
      presets = ((map['presets'] as List<dynamic>?) ?? [])
          .map((e) => CostPreset.fromJson(e as Map<String, dynamic>))
          .toList();
      _save();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }
}
