import 'package:flutter/material.dart';
import '../../models/wallet_models.dart';
import '../../state/wallet_state.dart';
import '../widgets/php_amount_input.dart';

Future<void> showAddLoanSheet(BuildContext context, WalletState state, {bool initialIsLent = true}) async {
  bool isLent = initialIsLent;
  double amount = 0.0;
  final nameCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  DateTime? dueDate;
  bool linkWallet = true;
  String walletId = state.wallets.first.id;
  final accent = state.accentColor;

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0E0E15),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setM) {
        final col = isLent ? const Color(0xFF22C55E) : const Color(0xFFFF9F1C);
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.handshake_rounded, color: col, size: 22),
                      const SizedBox(width: 8),
                      Text('NEW BORROW / LOAN', style: TextStyle(color: col, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1.3)),
                      const Spacer(),
                      IconButton(icon: const Icon(Icons.close, color: Colors.white54, size: 20), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          selected: isLent,
                          selectedColor: const Color(0xFF22C55E),
                          backgroundColor: const Color(0xFF151520),
                          label: Center(child: Text('Owed to Me (Lent)', style: TextStyle(color: isLent ? Colors.white : Colors.white70, fontSize: 12, fontWeight: FontWeight.bold))),
                          onSelected: (_) => setM(() => isLent = true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          selected: !isLent,
                          selectedColor: const Color(0xFFFF9F1C),
                          backgroundColor: const Color(0xFF151520),
                          label: Center(child: Text('I Owe (Borrowed)', style: TextStyle(color: !isLent ? Colors.white : Colors.white70, fontSize: 12, fontWeight: FontWeight.bold))),
                          onSelected: (_) => setM(() => isLent = false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: isLent ? 'Who borrowed from you? (Name)' : 'Who did you borrow from? (Name)',
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                      prefixIcon: const Icon(Icons.person_rounded, color: Colors.white54, size: 19),
                      filled: true,
                      fillColor: const Color(0xFF14141F),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 10),
                  PhpAmountInput(value: amount, accentColor: col, label: 'LOAN AMOUNT', onChanged: (v) => setM(() => amount = v)),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: col,
                    title: const Text('Update Wallet Balance', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      linkWallet
                          ? (isLent ? 'Deducts from selected wallet now' : 'Adds to selected wallet now')
                          : 'Track only (does not change wallet balance)',
                      style: const TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                    value: linkWallet,
                    onChanged: (v) => setM(() => linkWallet = v),
                  ),
                  if (linkWallet) ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: state.wallets.map((w) {
                        final sel = w.id == walletId;
                        return ChoiceChip(
                          selected: sel,
                          selectedColor: col,
                          backgroundColor: const Color(0xFF151520),
                          label: Text('${w.name} (${formatPhp(w.balance, hidden: state.hideBalances)})', style: TextStyle(color: sel ? Colors.white : Colors.white70, fontSize: 11)),
                          onSelected: (_) => setM(() => walletId = w.id),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: noteCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Reason / Note (optional)',
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                      prefixIcon: const Icon(Icons.notes_rounded, color: Colors.white38, size: 18),
                      filled: true,
                      fillColor: const Color(0xFF14141F),
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.white70, side: const BorderSide(color: Colors.white12)),
                    icon: Icon(Icons.event_rounded, color: accent, size: 16),
                    label: Text(dueDate == null ? 'Set Due Date (optional)' : 'Due: ${formatDateShort(dueDate!)}', style: const TextStyle(fontSize: 12)),
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: dueDate ?? DateTime.now().add(const Duration(days: 7)),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (d != null) setM(() => dueDate = d);
                    },
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: col, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      icon: const Icon(Icons.check_rounded),
                      label: Text('SAVE LOAN (${formatPhp(amount)})', style: const TextStyle(fontWeight: FontWeight.w900)),
                      onPressed: (amount <= 0 || nameCtrl.text.trim().isEmpty)
                          ? null
                          : () {
                              state.addLoan(
                                isLent: isLent,
                                personName: nameCtrl.text.trim(),
                                amount: amount,
                                note: noteCtrl.text,
                                dueDate: dueDate,
                                linkedWalletId: linkWallet ? walletId : null,
                              );
                              Navigator.pop(ctx);
                            },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class LoansView extends StatefulWidget {
  final WalletState state;
  const LoansView({super.key, required this.state});

  @override
  State<LoansView> createState() => _LoansViewState();
}

class _LoansViewState extends State<LoansView> {
  bool _showLentTab = true;
  bool _showPaid = false;

  Future<void> _showRepaySheet(LoanRecord loan) async {
    double payAmount = loan.remaining;
    bool linkWallet = true;
    String walletId = loan.walletId ?? widget.state.wallets.first.id;
    if (widget.state.walletById(walletId) == null) {
      walletId = widget.state.wallets.first.id;
    }
    final noteCtrl = TextEditingController();
    const green = Color(0xFF22C55E);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0E0E15),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('RECORD PAYMENT — ${loan.personName.toUpperCase()}', style: const TextStyle(color: green, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1.2)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text('Remaining: ${formatPhp(loan.remaining)}', style: const TextStyle(color: Colors.white60, fontSize: 12)),
                      const Spacer(),
                      TextButton(
                        onPressed: () => setM(() => payAmount = loan.remaining),
                        child: const Text('FULL REMAINING', style: TextStyle(color: green, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  PhpAmountInput(value: payAmount, accentColor: green, label: 'PAYMENT AMOUNT', onChanged: (v) => setM(() => payAmount = v)),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: green,
                    title: const Text('Update Wallet Balance', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      linkWallet
                          ? (loan.isLent ? 'Adds payment into selected wallet' : 'Deducts payment from selected wallet')
                          : 'Record payment only (no wallet change)',
                      style: const TextStyle(color: Colors.white54, fontSize: 11),
                    ),
                    value: linkWallet,
                    onChanged: (v) => setM(() => linkWallet = v),
                  ),
                  if (linkWallet) ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: widget.state.wallets.map((w) {
                        final sel = w.id == walletId;
                        return ChoiceChip(
                          selected: sel,
                          selectedColor: green,
                          backgroundColor: const Color(0xFF151520),
                          label: Text(w.name, style: TextStyle(color: sel ? Colors.white : Colors.white70, fontSize: 11)),
                          onSelected: (_) => setM(() => walletId = w.id),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: noteCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Note (e.g., Paid via GCash, partial)',
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                      filled: true,
                      fillColor: const Color(0xFF14141F),
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      onPressed: payAmount <= 0
                          ? null
                          : () {
                              widget.state.recordLoanPayment(
                                loan: loan,
                                amount: payAmount,
                                linkedWalletId: linkWallet ? walletId : null,
                                note: noteCtrl.text,
                              );
                              Navigator.pop(ctx);
                            },
                      child: Text('CONFIRM PAYMENT (${formatPhp(payAmount)})', style: const TextStyle(fontWeight: FontWeight.w900)),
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

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final accent = s.accentColor;
    final filtered = s.loans.where((l) => l.isLent == _showLentTab && l.isPaid == _showPaid).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      children: [
        // Top Summary
        Row(
          children: [
            Expanded(
              child: _statBox('OWED TO ME', formatPhp(s.totalOwedToMe, hidden: s.hideBalances), const Color(0xFF22C55E), _showLentTab, () => setState(() => _showLentTab = true)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statBox('I OWE', formatPhp(s.totalIOwe, hidden: s.hideBalances), const Color(0xFFFF9F1C), !_showLentTab, () => setState(() => _showLentTab = false)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ChoiceChip(
              selected: !_showPaid,
              selectedColor: accent,
              backgroundColor: const Color(0xFF151520),
              label: Text('Active', style: TextStyle(color: !_showPaid ? Colors.white : Colors.white70, fontSize: 11)),
              onSelected: (_) => setState(() => _showPaid = false),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              selected: _showPaid,
              selectedColor: accent,
              backgroundColor: const Color(0xFF151520),
              label: Text('Paid', style: TextStyle(color: _showPaid ? Colors.white : Colors.white70, fontSize: 11)),
              onSelected: (_) => setState(() => _showPaid = true),
            ),
            const Spacer(),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), minimumSize: Size.zero),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('NEW LOAN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
              onPressed: () => showAddLoanSheet(context, s, initialIsLent: _showLentTab),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: const Color(0xFF12121B), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white10)),
            child: Text(
              _showPaid
                  ? 'No settled loans here yet.'
                  : (_showLentTab ? 'Nobody owes you money right now.' : 'You don\'t owe anyone right now.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
          )
        else
          ...filtered.map((loan) {
            final col = loan.isLent ? const Color(0xFF22C55E) : const Color(0xFFFF9F1C);
            final pct = loan.amount > 0 ? (loan.paidAmount / loan.amount).clamp(0.0, 1.0) : 1.0;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF12121B),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: col.withOpacity(0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(backgroundColor: col.withOpacity(0.18), radius: 18, child: Icon(Icons.person_rounded, color: col, size: 19)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(loan.personName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                            Text(
                              '${formatDateShort(loan.createdAt)}${loan.walletId != null ? " • ${s.walletName(loan.walletId)}" : ""}',
                              style: const TextStyle(color: Colors.white38, fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(formatPhp(loan.remaining, hidden: s.hideBalances), style: TextStyle(color: col, fontWeight: FontWeight.w900, fontSize: 16)),
                          Text('of ${formatPhp(loan.amount, hidden: s.hideBalances)}', style: const TextStyle(color: Colors.white38, fontSize: 10)),
                        ],
                      ),
                    ],
                  ),
                  if (loan.note.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(loan.note, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                  ],
                  if (loan.dueDate != null) ...[
                    const SizedBox(height: 4),
                    Text('Due: ${formatDateShort(loan.dueDate!)}', style: const TextStyle(color: Colors.amberAccent, fontSize: 11, fontWeight: FontWeight.w600)),
                  ],
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: pct, minHeight: 5, color: col, backgroundColor: Colors.white12),
                  ),
                  if (loan.payments.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ...loan.payments.take(3).map((pm) => Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            '✓ Paid ${formatPhp(pm.amount)} on ${formatDateShort(pm.dateTime)}${pm.walletId != null ? " (${s.walletName(pm.walletId)})" : ""}',
                            style: const TextStyle(color: Colors.white54, fontSize: 10),
                          ),
                        )),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (!loan.isPaid)
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: col, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 8)),
                            icon: const Icon(Icons.payments_rounded, size: 16),
                            label: const Text('RECORD PAYMENT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                            onPressed: () => _showRepaySheet(loan),
                          ),
                        ),
                      if (!loan.isPaid) const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.white38, size: 20),
                        onPressed: () => s.deleteLoan(loan.id),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _statBox(String title, String value, Color color, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.16) : const Color(0xFF12121B),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? color : Colors.white12, width: selected ? 1.5 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: selected ? color : Colors.white54, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }
}
