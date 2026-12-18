import 'package:flutter/material.dart';

class WalletAccount {
  final String id;
  String name;
  double balance;
  String iconKey;
  int colorValue;

  WalletAccount({
    required this.id,
    required this.name,
    required this.balance,
    this.iconKey = 'cash',
    this.colorValue = 0xFFE51930,
  });

  Color get color => Color(colorValue);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'balance': balance,
        'iconKey': iconKey,
        'colorValue': colorValue,
      };

  factory WalletAccount.fromJson(Map<String, dynamic> j) => WalletAccount(
        id: j['id'] as String,
        name: j['name'] as String? ?? 'Cash',
        balance: (j['balance'] as num?)?.toDouble() ?? 0.0,
        iconKey: j['iconKey'] as String? ?? 'cash',
        colorValue: j['colorValue'] as int? ?? 0xFFE51930,
      );
}

class ExpenseLineItem {
  final String name;
  final double price; // unit price
  final int quantity;

  const ExpenseLineItem({
    required this.name,
    required this.price,
    this.quantity = 1,
  });

  double get subtotal => price * quantity;

  ExpenseLineItem copyWith({String? name, double? price, int? quantity}) =>
      ExpenseLineItem(
        name: name ?? this.name,
        price: price ?? this.price,
        quantity: quantity ?? this.quantity,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'price': price,
        'quantity': quantity,
      };

  factory ExpenseLineItem.fromJson(Map<String, dynamic> j) => ExpenseLineItem(
        name: j['name'] as String? ?? '',
        price: (j['price'] as num?)?.toDouble() ?? 0.0,
        quantity: ((j['quantity'] as num?)?.toInt() ?? 1).clamp(1, 9999),
      );
}

class CostPreset {
  final String id;
  String name;
  double price;
  String category;

  CostPreset({
    required this.id,
    required this.name,
    required this.price,
    this.category = 'Food',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'category': category,
      };

  factory CostPreset.fromJson(Map<String, dynamic> j) => CostPreset(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        price: (j['price'] as num?)?.toDouble() ?? 0.0,
        category: j['category'] as String? ?? 'Food',
      );
}

enum TxType {
  spend,
  add,
  transfer,
  adjust,
  loanOut,
  loanIn,
  loanRepayIn,
  loanRepayOut,
}

class WalletTx {
  final String id;
  final TxType type;
  final double amount;
  final String walletId;
  final String? toWalletId;
  final String category;
  final String note;
  final List<ExpenseLineItem> items;
  final int timestampMs;

  const WalletTx({
    required this.id,
    required this.type,
    required this.amount,
    required this.walletId,
    this.toWalletId,
    required this.category,
    this.note = '',
    this.items = const [],
    required this.timestampMs,
  });

  DateTime get dateTime => DateTime.fromMillisecondsSinceEpoch(timestampMs);

  bool get isOutflow =>
      type == TxType.spend || type == TxType.loanOut || type == TxType.loanRepayOut;

  bool get isInflow =>
      type == TxType.add || type == TxType.loanIn || type == TxType.loanRepayIn;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'amount': amount,
        'walletId': walletId,
        'toWalletId': toWalletId,
        'category': category,
        'note': note,
        'items': items.map((e) => e.toJson()).toList(),
        'timestampMs': timestampMs,
      };

  factory WalletTx.fromJson(Map<String, dynamic> j) {
    final tName = j['type'] as String? ?? 'spend';
    final t = TxType.values.firstWhere((e) => e.name == tName, orElse: () => TxType.spend);
    final rawItems = (j['items'] as List<dynamic>?) ?? [];
    return WalletTx(
      id: j['id'] as String,
      type: t,
      amount: (j['amount'] as num?)?.toDouble() ?? 0.0,
      walletId: j['walletId'] as String? ?? 'cash',
      toWalletId: j['toWalletId'] as String?,
      category: j['category'] as String? ?? 'Other',
      note: j['note'] as String? ?? '',
      items: rawItems.map((e) => ExpenseLineItem.fromJson(e as Map<String, dynamic>)).toList(),
      timestampMs: (j['timestampMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class LoanPayment {
  final String id;
  final double amount;
  final int timestampMs;
  final String? walletId;
  final String note;

  const LoanPayment({
    required this.id,
    required this.amount,
    required this.timestampMs,
    this.walletId,
    this.note = '',
  });

  DateTime get dateTime => DateTime.fromMillisecondsSinceEpoch(timestampMs);

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'timestampMs': timestampMs,
        'walletId': walletId,
        'note': note,
      };

  factory LoanPayment.fromJson(Map<String, dynamic> j) => LoanPayment(
        id: j['id'] as String,
        amount: (j['amount'] as num?)?.toDouble() ?? 0.0,
        timestampMs: (j['timestampMs'] as num?)?.toInt() ?? 0,
        walletId: j['walletId'] as String?,
        note: j['note'] as String? ?? '',
      );
}

class LoanRecord {
  final String id;
  final bool isLent; // true = Owed to Me (Lent), false = I Owe (Borrowed)
  String personName;
  double amount;
  double paidAmount;
  String note;
  final int createdAtMs;
  int? dueDateMs;
  String? walletId; // null if not linked to a wallet
  final List<LoanPayment> payments;

  LoanRecord({
    required this.id,
    required this.isLent,
    required this.personName,
    required this.amount,
    this.paidAmount = 0.0,
    this.note = '',
    required this.createdAtMs,
    this.dueDateMs,
    this.walletId,
    List<LoanPayment>? payments,
  }) : payments = payments ?? [];

  double get remaining => (amount - paidAmount).clamp(0.0, double.infinity);
  bool get isPaid => remaining <= 0.009;
  DateTime get createdAt => DateTime.fromMillisecondsSinceEpoch(createdAtMs);
  DateTime? get dueDate => dueDateMs != null ? DateTime.fromMillisecondsSinceEpoch(dueDateMs!) : null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'isLent': isLent,
        'personName': personName,
        'amount': amount,
        'paidAmount': paidAmount,
        'note': note,
        'createdAtMs': createdAtMs,
        'dueDateMs': dueDateMs,
        'walletId': walletId,
        'payments': payments.map((p) => p.toJson()).toList(),
      };

  factory LoanRecord.fromJson(Map<String, dynamic> j) {
    final rawP = (j['payments'] as List<dynamic>?) ?? [];
    return LoanRecord(
      id: j['id'] as String,
      isLent: j['isLent'] as bool? ?? true,
      personName: j['personName'] as String? ?? 'Person',
      amount: (j['amount'] as num?)?.toDouble() ?? 0.0,
      paidAmount: (j['paidAmount'] as num?)?.toDouble() ?? 0.0,
      note: j['note'] as String? ?? '',
      createdAtMs: (j['createdAtMs'] as num?)?.toInt() ?? 0,
      dueDateMs: (j['dueDateMs'] as num?)?.toInt(),
      walletId: j['walletId'] as String?,
      payments: rawP.map((e) => LoanPayment.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

class WalletCatalog {
  static const List<String> spendCategories = [
    'Food',
    'Commute',
    'Drinks',
    'Groceries',
    'Bills',
    'Load / Data',
    'Shopping',
    'Entertainment',
    'Health',
    'Other',
  ];

  static const List<String> addCategories = [
    'Allowance',
    'Salary',
    'Cash In',
    'Gift',
    'Refund',
    'Side Hustle',
    'Other',
  ];

  static const Set<String> itemizedDefaultCategories = {
    'Food',
    'Groceries',
    'Shopping',
  };

  static const Map<String, IconData> walletIcons = {
    'cash': Icons.payments_rounded,
    'ewallet': Icons.phone_android_rounded,
    'bank': Icons.account_balance_rounded,
    'savings': Icons.savings_rounded,
    'card': Icons.credit_card_rounded,
    'wallet': Icons.account_balance_wallet_rounded,
  };

  static IconData iconForWallet(String key) =>
      walletIcons[key] ?? Icons.account_balance_wallet_rounded;

  static IconData iconForCategory(String cat) {
    switch (cat) {
      case 'Food':
        return Icons.restaurant_rounded;
      case 'Commute':
        return Icons.directions_bus_rounded;
      case 'Drinks':
        return Icons.local_cafe_rounded;
      case 'Groceries':
        return Icons.shopping_cart_rounded;
      case 'Bills':
        return Icons.receipt_long_rounded;
      case 'Load / Data':
        return Icons.wifi_rounded;
      case 'Shopping':
        return Icons.shopping_bag_rounded;
      case 'Entertainment':
        return Icons.sports_esports_rounded;
      case 'Health':
        return Icons.medical_services_rounded;
      case 'Allowance':
        return Icons.card_giftcard_rounded;
      case 'Salary':
        return Icons.work_rounded;
      case 'Cash In':
        return Icons.add_card_rounded;
      case 'Gift':
        return Icons.redeem_rounded;
      case 'Refund':
        return Icons.replay_rounded;
      case 'Side Hustle':
        return Icons.bolt_rounded;
      case 'Transfer':
        return Icons.swap_horiz_rounded;
      case 'Adjustment':
        return Icons.tune_rounded;
      case 'Loan':
        return Icons.handshake_rounded;
      default:
        return Icons.category_rounded;
    }
  }
}

String activeCurrencySymbol = '₱';

const List<(String symbol, String label)> supportedCurrencies = [
  ('₱', 'PHP — Philippine Peso (₱)'),
  ('\$', 'USD — US Dollar (\$)'),
  ('€', 'EUR — Euro (€)'),
  ('£', 'GBP — British Pound (£)'),
  ('¥', 'JPY / CNY — Yen / Yuan (¥)'),
  ('₩', 'KRW — Korean Won (₩)'),
  ('₹', 'INR — Indian Rupee (₹)'),
  ('RM', 'MYR — Malaysian Ringgit (RM)'),
  ('฿', 'THB — Thai Baht (฿)'),
  ('Rp', 'IDR — Indonesian Rupiah (Rp)'),
];

String formatPhp(double value, {bool hidden = false}) {
  final sym = activeCurrencySymbol;
  if (hidden) return '$sym ••••';
  final neg = value < 0;
  final absVal = value.abs();
  final fixed = absVal == absVal.roundToDouble()
      ? absVal.toStringAsFixed(0)
      : absVal.toStringAsFixed(2);
  final parts = fixed.split('.');
  final intPart = parts[0];
  final buf = StringBuffer();
  for (int i = 0; i < intPart.length; i++) {
    final posFromRight = intPart.length - i;
    buf.write(intPart[i]);
    if (posFromRight > 1 && posFromRight % 3 == 1) {
      buf.write(',');
    }
  }
  final formatted = parts.length > 1 ? '${buf.toString()}.${parts[1]}' : buf.toString();
  return '${neg ? "-" : ""}$sym$formatted';
}

String formatDateShort(DateTime dt) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
}

String formatTime12h(DateTime dt) {
  final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final m = dt.minute.toString().padLeft(2, '0');
  final ampm = dt.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $ampm';
}

String formatDateTimeShort(DateTime dt) => '${formatDateShort(dt)} • ${formatTime12h(dt)}';
