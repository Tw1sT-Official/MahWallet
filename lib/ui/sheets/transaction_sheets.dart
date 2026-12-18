import 'package:flutter/material.dart';
import '../../models/wallet_models.dart';
import '../../state/wallet_state.dart';
import '../screens/loans_screen.dart';
import '../widgets/php_amount_input.dart';

void _addOrMergeItem(List<ExpenseLineItem> items, String name, double price) {
  final clean = name.trim();
  if (clean.isEmpty || price <= 0) return;
  final idx = items.indexWhere(
    (e) => e.name.toLowerCase() == clean.toLowerCase() && (e.price - price).abs() < 0.005,
  );
  if (idx >= 0) {
    items[idx] = items[idx].copyWith(quantity: items[idx].quantity + 1);
  } else {
    items.add(ExpenseLineItem(name: clean, price: price, quantity: 1));
  }
}

/// If there is 1 item of unit price P and the user raises totalAmount to >= P * (qty + 1),
/// automatically scale that item's quantity to floor(totalAmount / P).
void _applySurplusMultiplier(List<ExpenseLineItem> items, double totalAmount) {
  if (items.length != 1) return;
  final item = items.first;
  if (item.price <= 0) return;
  final fitQty = (totalAmount + 0.001) ~/ item.price;
  if (fitQty >= 1 && fitQty > item.quantity) {
    items[0] = item.copyWith(quantity: fitQty);
  }
}

// ==================== SPEND SHEET (DETAILS OPEN BY DEFAULT + ITEMS ON TOP + PINNED CONFIRM) ====================
Future<void> showSpendSheet(BuildContext context, WalletState state, {String? initialWalletId}) async {
  double amount = 0.0;
  String walletId = initialWalletId ?? state.resolvedDefaultWalletId;
  if (state.walletById(walletId) == null) walletId = state.wallets.first.id;
  String category = state.defaultSpendCategory;
  DateTime chosenDt = DateTime.now();
  final noteCtrl = TextEditingController();
  bool showDetails = true;
  final List<ExpenseLineItem> items = [];
  final itemNameCtrl = TextEditingController();
  final itemPriceCtrl = TextEditingController();
  final itemNameFocus = FocusNode();
  final itemPriceFocus = FocusNode();

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0E0E15),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setM) {
        final accent = state.accentColor;

        void syncTotalFromItems() {
          if (items.isNotEmpty) {
            amount = items.fold(0.0, (s, e) => s + e.subtotal);
          }
        }

        void applyPreset(CostPreset preset) {
          setM(() {
            category = preset.category;
            _addOrMergeItem(items, preset.name, preset.price);
            syncTotalFromItems();
          });
        }

        void addManualItem() {
          final n = itemNameCtrl.text.trim();
          final p = double.tryParse(itemPriceCtrl.text.replaceAll(',', '').trim()) ?? 0.0;
          if (n.isEmpty || p <= 0) return;
          setM(() {
            _addOrMergeItem(items, n, p);
            itemNameCtrl.clear();
            itemPriceCtrl.clear();
            syncTotalFromItems();
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            itemNameFocus.requestFocus();
          });
        }

        final orderedCats = state.orderedPresetCategories;

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.90),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Fixed Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 10, 4),
                    child: Row(
                      children: [
                        Icon(Icons.remove_circle_rounded, color: accent, size: 22),
                        const SizedBox(width: 8),
                        Text('SPEND / PAY', style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1.4)),
                        const Spacer(),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFFF9F1C),
                            side: const BorderSide(color: Color(0x88FF9F1C)),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            minimumSize: Size.zero,
                          ),
                          icon: const Icon(Icons.handshake_rounded, size: 15),
                          label: const Text('LOAN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                          onPressed: () {
                            Navigator.pop(ctx);
                            showAddLoanSheet(context, state);
                          },
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white54, size: 20),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),

                  // Scrollable Content
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PhpAmountInput(
                            value: amount,
                            accentColor: accent,
                            label: 'SPEND AMOUNT',
                            onChanged: (v) => setM(() {
                              amount = v;
                              _applySurplusMultiplier(items, amount);
                            }),
                            onClear: () => setM(() {
                              amount = 0.0;
                              items.clear();
                              itemNameCtrl.clear();
                              itemPriceCtrl.clear();
                            }),
                          ),
                          const SizedBox(height: 10),

                          InkWell(
                            onTap: () => setM(() => showDetails = !showDetails),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF14141F),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: showDetails ? accent.withOpacity(0.5) : Colors.white12),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.tune_rounded, color: accent, size: 17),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${state.walletName(walletId)} • $category${items.isNotEmpty ? " • ${items.fold<int>(0, (s, e) => s + e.quantity)} item(s)" : ""}',
                                      style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(showDetails ? 'HIDE' : 'DETAILS', style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.w900)),
                                  const SizedBox(width: 2),
                                  Icon(showDetails ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: accent, size: 18),
                                ],
                              ),
                            ),
                          ),

                          if (showDetails) ...[
                            const SizedBox(height: 12),

                            // A. ITEMS BOUGHT AT THE TOP OF THE ACCORDION
                            _buildItemsCard(
                              items: items,
                              accent: accent,
                              nameCtrl: itemNameCtrl,
                              priceCtrl: itemPriceCtrl,
                              nameFocus: itemNameFocus,
                              priceFocus: itemPriceFocus,
                              onAddItem: addManualItem,
                              onUpdateQty: (idx, delta) => setM(() {
                                final next = items[idx].quantity + delta;
                                if (next <= 0) {
                                  items.removeAt(idx);
                                } else {
                                  items[idx] = items[idx].copyWith(quantity: next);
                                }
                                syncTotalFromItems();
                              }),
                              onRemove: (idx) => setM(() {
                                items.removeAt(idx);
                                syncTotalFromItems();
                              }),
                            ),
                            const SizedBox(height: 12),

                            // B. Saved Cost Presets — Grouped by Category ("What is it for?") in custom order
                            Row(
                              children: [
                                const Text('PRESETS', style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                                const Spacer(),
                                InkWell(
                                  onTap: () async {
                                    await showCreatePresetDialog(
                                      ctx,
                                      state,
                                      prefillName: itemNameCtrl.text.trim().isNotEmpty ? itemNameCtrl.text.trim() : noteCtrl.text.trim(),
                                      prefillPrice: amount > 0 ? amount : null,
                                      prefillCategory: category,
                                    );
                                    setM(() {});
                                  },
                                  child: Text('+ SAVE PRESET', style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.w900)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            if (state.presets.isEmpty)
                              const Text(
                                'No presets yet. Tap "+ SAVE PRESET" to save daily costs (e.g., Commute 1, Siomai).',
                                style: TextStyle(color: Colors.white30, fontSize: 11),
                              )
                            else
                              ...orderedCats.map((cat) {
                                final catPresets = state.presets.where((pr) => pr.category == cat).toList();
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(WalletCatalog.iconForCategory(cat), color: Colors.white54, size: 13),
                                          const SizedBox(width: 5),
                                          Text(cat.toUpperCase(), style: const TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.9)),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: catPresets.map((pr) {
                                          return ActionChip(
                                            backgroundColor: const Color(0xFF171724),
                                            side: BorderSide(color: accent.withOpacity(0.5)),
                                            label: Text('${pr.name} • ${formatPhp(pr.price)}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                                            onPressed: () => applyPreset(pr),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            const SizedBox(height: 8),

                            // C. Wallet Picker
                            const Text('PAY FROM WALLET', style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: state.wallets.map((w) {
                                final sel = w.id == walletId;
                                return ChoiceChip(
                                  selected: sel,
                                  selectedColor: accent,
                                  backgroundColor: const Color(0xFF151520),
                                  label: Text('${w.name} (${formatPhp(w.balance, hidden: state.hideBalances)})', style: TextStyle(color: sel ? Colors.white : Colors.white70, fontSize: 11)),
                                  onSelected: (_) => setM(() => walletId = w.id),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),

                            // D. Purpose Category Chips
                            const Text('WHAT IS IT FOR?', style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: WalletCatalog.spendCategories.map((c) {
                                final sel = c == category;
                                return ChoiceChip(
                                  selected: sel,
                                  selectedColor: accent,
                                  backgroundColor: const Color(0xFF151520),
                                  avatar: Icon(WalletCatalog.iconForCategory(c), color: sel ? Colors.white : Colors.white54, size: 15),
                                  label: Text(c, style: TextStyle(color: sel ? Colors.white : Colors.white70, fontSize: 11)),
                                  onSelected: (_) => setM(() => category = c),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),

                            // E. Note + Date & Time Chips
                            TextField(
                              controller: noteCtrl,
                              style: const TextStyle(color: Colors.white, fontSize: 13),
                              decoration: InputDecoration(
                                hintText: 'Note (optional)',
                                hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                                prefixIcon: const Icon(Icons.notes_rounded, color: Colors.white38, size: 18),
                                filled: true,
                                fillColor: const Color(0xFF14141F),
                                isDense: true,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                              ),
                            ),
                            const SizedBox(height: 10),
                            _dateTimeRow(ctx, chosenDt, accent, (dt) => setM(() => chosenDt = dt)),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Pinned Bottom CONFIRM Bar (Always visible, zero scrolling needed!)
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF101018),
                      border: Border(top: BorderSide(color: accent.withOpacity(0.35))),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.check_rounded),
                        label: Text('CONFIRM (${formatPhp(amount)})', style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                        onPressed: amount <= 0
                            ? null
                            : () {
                                if (itemNameCtrl.text.trim().isNotEmpty) {
                                  final p = double.tryParse(itemPriceCtrl.text.replaceAll(',', '').trim()) ?? 0.0;
                                  if (p > 0) _addOrMergeItem(items, itemNameCtrl.text.trim(), p);
                                }
                                _applySurplusMultiplier(items, amount);
                                state.addSpend(
                                  amount: amount,
                                  walletId: walletId,
                                  category: category,
                                  note: noteCtrl.text,
                                  dateTime: chosenDt,
                                  items: items,
                                );
                                Navigator.pop(ctx);
                              },
                      ),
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

  itemNameFocus.dispose();
  itemPriceFocus.dispose();
}

// ==================== EDIT / DELETE TRANSACTION SHEET (WITH CONFIRMATIONS) ====================
Future<void> showEditTransactionSheet(BuildContext context, WalletState state, WalletTx tx) async {
  double amount = tx.amount;
  String walletId = tx.walletId;
  if (state.walletById(walletId) == null) walletId = state.wallets.first.id;
  String category = tx.category;
  DateTime chosenDt = tx.dateTime;
  final noteCtrl = TextEditingController(text: tx.note);
  final List<ExpenseLineItem> items = tx.items.map((e) => e.copyWith()).toList();
  final itemNameCtrl = TextEditingController();
  final itemPriceCtrl = TextEditingController();
  final itemNameFocus = FocusNode();
  final itemPriceFocus = FocusNode();

  final isSpend = tx.type == TxType.spend;
  final isAdd = tx.type == TxType.add;
  final accent = isAdd ? const Color(0xFF22C55E) : state.accentColor;

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0E0E15),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setM) {
        void syncTotalFromItems() {
          if (items.isNotEmpty) {
            amount = items.fold(0.0, (s, e) => s + e.subtotal);
          }
        }

        void addManualItem() {
          final n = itemNameCtrl.text.trim();
          final p = double.tryParse(itemPriceCtrl.text.replaceAll(',', '').trim()) ?? 0.0;
          if (n.isEmpty || p <= 0) return;
          setM(() {
            _addOrMergeItem(items, n, p);
            itemNameCtrl.clear();
            itemPriceCtrl.clear();
            syncTotalFromItems();
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            itemNameFocus.requestFocus();
          });
        }

        Future<void> confirmDelete() async {
          final ok = await showDialog<bool>(
            context: ctx,
            builder: (dCtx) => AlertDialog(
              backgroundColor: const Color(0xFF101018),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.redAccent.withOpacity(0.6))),
              title: const Text('CONFIRM DELETE', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
              content: Text('Delete "${tx.category}" (${formatPhp(tx.amount)}) and reverse its effect on your wallet?', style: const TextStyle(color: Colors.white70, fontSize: 13)),
              actions: [
                TextButton(onPressed: () => Navigator.pop(dCtx, false), child: const Text('CANCEL', style: TextStyle(color: Colors.white54))),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
                  onPressed: () => Navigator.pop(dCtx, true),
                  child: const Text('DELETE', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );
          if (ok == true) {
            state.deleteTransaction(tx);
            if (ctx.mounted) Navigator.pop(ctx);
          }
        }

        Future<void> confirmSave() async {
          if (amount <= 0) return;
          final ok = await showDialog<bool>(
            context: ctx,
            builder: (dCtx) => AlertDialog(
              backgroundColor: const Color(0xFF101018),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: accent.withOpacity(0.6))),
              title: const Text('CONFIRM EDIT', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
              content: Text('Save changes to "$category" (${formatPhp(amount)}) and update your wallet balance?', style: const TextStyle(color: Colors.white70, fontSize: 13)),
              actions: [
                TextButton(onPressed: () => Navigator.pop(dCtx, false), child: const Text('CANCEL', style: TextStyle(color: Colors.white54))),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white),
                  onPressed: () => Navigator.pop(dCtx, true),
                  child: const Text('SAVE', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );
          if (ok == true) {
            if (itemNameCtrl.text.trim().isNotEmpty) {
              final p = double.tryParse(itemPriceCtrl.text.replaceAll(',', '').trim()) ?? 0.0;
              if (p > 0) _addOrMergeItem(items, itemNameCtrl.text.trim(), p);
            }
            if (isSpend) _applySurplusMultiplier(items, amount);
            final updated = WalletTx(
              id: tx.id,
              type: tx.type,
              amount: amount,
              walletId: walletId,
              toWalletId: tx.toWalletId,
              category: category,
              note: noteCtrl.text.trim(),
              items: isSpend ? items : tx.items,
              timestampMs: chosenDt.millisecondsSinceEpoch,
            );
            state.updateTransaction(tx, updated);
            if (ctx.mounted) Navigator.pop(ctx);
          }
        }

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
                      Icon(Icons.edit_rounded, color: accent, size: 20),
                      const SizedBox(width: 8),
                      Text('EDIT TRANSACTION', style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1.3)),
                      const Spacer(),
                      IconButton(icon: const Icon(Icons.close, color: Colors.white54, size: 20), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  PhpAmountInput(
                    value: amount,
                    accentColor: accent,
                    label: 'AMOUNT',
                    onChanged: (v) => setM(() {
                      amount = v;
                      if (isSpend) _applySurplusMultiplier(items, amount);
                    }),
                  ),
                  if (isSpend) ...[
                    const SizedBox(height: 12),
                    _buildItemsCard(
                      items: items,
                      accent: accent,
                      nameCtrl: itemNameCtrl,
                      priceCtrl: itemPriceCtrl,
                      nameFocus: itemNameFocus,
                      priceFocus: itemPriceFocus,
                      onAddItem: addManualItem,
                      onUpdateQty: (idx, delta) => setM(() {
                        final next = items[idx].quantity + delta;
                        if (next <= 0) {
                          items.removeAt(idx);
                        } else {
                          items[idx] = items[idx].copyWith(quantity: next);
                        }
                        syncTotalFromItems();
                      }),
                      onRemove: (idx) => setM(() {
                        items.removeAt(idx);
                        syncTotalFromItems();
                      }),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Text('WALLET', style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: state.wallets.map((w) {
                      final sel = w.id == walletId;
                      return ChoiceChip(
                        selected: sel,
                        selectedColor: accent,
                        backgroundColor: const Color(0xFF151520),
                        label: Text(w.name, style: TextStyle(color: sel ? Colors.white : Colors.white70, fontSize: 11)),
                        onSelected: (_) => setM(() => walletId = w.id),
                      );
                    }).toList(),
                  ),
                  if (isSpend || isAdd) ...[
                    const SizedBox(height: 12),
                    const Text('CATEGORY', style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: (isSpend ? WalletCatalog.spendCategories : WalletCatalog.addCategories).map((c) {
                        final sel = c == category;
                        return ChoiceChip(
                          selected: sel,
                          selectedColor: accent,
                          backgroundColor: const Color(0xFF151520),
                          label: Text(c, style: TextStyle(color: sel ? Colors.white : Colors.white70, fontSize: 11)),
                          onSelected: (_) => setM(() => category = c),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Note',
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                      prefixIcon: const Icon(Icons.notes_rounded, color: Colors.white38, size: 18),
                      filled: true,
                      fillColor: const Color(0xFF14141F),
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _dateTimeRow(ctx, chosenDt, accent, (dt) => setM(() => chosenDt = dt)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            side: const BorderSide(color: Colors.redAccent),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.delete_outline_rounded, size: 18),
                          label: const Text('DELETE', style: TextStyle(fontWeight: FontWeight.w900)),
                          onPressed: confirmDelete,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('SAVE EDIT', style: TextStyle(fontWeight: FontWeight.w900)),
                          onPressed: amount <= 0 ? null : confirmSave,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );

  itemNameFocus.dispose();
  itemPriceFocus.dispose();
}

Widget _buildItemsCard({
  required List<ExpenseLineItem> items,
  required Color accent,
  required TextEditingController nameCtrl,
  required TextEditingController priceCtrl,
  required FocusNode nameFocus,
  required FocusNode priceFocus,
  required VoidCallback onAddItem,
  required void Function(int idx, int delta) onUpdateQty,
  required void Function(int idx) onRemove,
}) {
  return Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: const Color(0xFF12121B),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: accent.withOpacity(0.35)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('ITEMS (AUTO-TOTALS & GROUPS)', style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
        const SizedBox(height: 6),
        if (items.isNotEmpty)
          ...items.asMap().entries.map((entry) {
            final idx = entry.key;
            final it = entry.value;
            final label = it.quantity > 1 ? '${it.quantity}× ${it.name} (${formatPhp(it.price)})' : it.name;
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                  ),
                  Text(formatPhp(it.subtotal), style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 12)),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => onUpdateQty(idx, -1),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(5)),
                      child: const Icon(Icons.remove, color: Colors.white70, size: 14),
                    ),
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () => onUpdateQty(idx, 1),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(color: accent.withOpacity(0.25), borderRadius: BorderRadius.circular(5)),
                      child: Icon(Icons.add, color: accent, size: 14),
                    ),
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () => onRemove(idx),
                    child: const Icon(Icons.close, color: Colors.white38, size: 15),
                  ),
                ],
              ),
            );
          }),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: nameCtrl,
                focusNode: nameFocus,
                textInputAction: TextInputAction.next,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: const InputDecoration(
                  hintText: 'Item (e.g. Water, Burger)',
                  hintStyle: TextStyle(color: Colors.white30, fontSize: 12),
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                ),
                onSubmitted: (_) => priceFocus.requestFocus(),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: 2,
              child: TextField(
                controller: priceCtrl,
                focusNode: priceFocus,
                textInputAction: TextInputAction.done,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: const InputDecoration(
                  hintText: '₱ Price',
                  hintStyle: TextStyle(color: Colors.white30, fontSize: 12),
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                ),
                onSubmitted: (_) => onAddItem(),
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              style: IconButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white),
              icon: const Icon(Icons.add_rounded, size: 18),
              onPressed: onAddItem,
            ),
          ],
        ),
      ],
    ),
  );
}

// ==================== ADD MONEY SHEET (ALLOWANCE DEFAULT + PINNED CONFIRM) ====================
Future<void> showAddMoneySheet(BuildContext context, WalletState state, {String? initialWalletId}) async {
  double amount = 0.0;
  String walletId = initialWalletId ?? state.resolvedDefaultWalletId;
  if (state.walletById(walletId) == null) walletId = state.wallets.first.id;
  String category = state.defaultAddCategory;
  DateTime chosenDt = DateTime.now();
  final noteCtrl = TextEditingController();
  bool showDetails = false;
  const green = Color(0xFF22C55E);

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0E0E15),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setM) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.90),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 10, 4),
                  child: Row(
                    children: [
                      const Icon(Icons.add_circle_rounded, color: green, size: 22),
                      const SizedBox(width: 8),
                      const Text('ADD MONEY', style: TextStyle(color: green, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1.4)),
                      const Spacer(),
                      IconButton(icon: const Icon(Icons.close, color: Colors.white54, size: 20), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PhpAmountInput(
                          value: amount,
                          accentColor: green,
                          label: 'AMOUNT TO ADD',
                          onChanged: (v) => setM(() => amount = v),
                        ),
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () => setM(() => showDetails = !showDetails),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF14141F),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: showDetails ? green.withOpacity(0.5) : Colors.white12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.tune_rounded, color: green, size: 17),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${state.walletName(walletId)} • $category',
                                    style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(showDetails ? 'HIDE' : 'DETAILS', style: const TextStyle(color: green, fontSize: 10, fontWeight: FontWeight.w900)),
                                const SizedBox(width: 2),
                                Icon(showDetails ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: green, size: 18),
                              ],
                            ),
                          ),
                        ),
                        if (showDetails) ...[
                          const SizedBox(height: 12),
                          const Text('ADD TO WALLET', style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: state.wallets.map((w) {
                              final sel = w.id == walletId;
                              return ChoiceChip(
                                selected: sel,
                                selectedColor: green,
                                backgroundColor: const Color(0xFF151520),
                                label: Text('${w.name} (${formatPhp(w.balance, hidden: state.hideBalances)})', style: TextStyle(color: sel ? Colors.white : Colors.white70, fontSize: 11)),
                                onSelected: (_) => setM(() => walletId = w.id),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12),
                          const Text('SOURCE', style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: WalletCatalog.addCategories.map((c) {
                              final sel = c == category;
                              return ChoiceChip(
                                selected: sel,
                                selectedColor: green,
                                backgroundColor: const Color(0xFF151520),
                                label: Text(c, style: TextStyle(color: sel ? Colors.white : Colors.white70, fontSize: 11)),
                                onSelected: (_) => setM(() => category = c),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: noteCtrl,
                            style: const TextStyle(color: Colors.white, fontSize: 13),
                            decoration: InputDecoration(
                              hintText: 'Note (e.g., Allowance, Salary, ATM withdraw)',
                              hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                              prefixIcon: const Icon(Icons.notes_rounded, color: Colors.white38, size: 18),
                              filled: true,
                              fillColor: const Color(0xFF14141F),
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _dateTimeRow(ctx, chosenDt, green, (dt) => setM(() => chosenDt = dt)),
                        ],
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF101018),
                    border: Border(top: BorderSide(color: green.withOpacity(0.35))),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.check_rounded),
                      label: Text('CONFIRM (${formatPhp(amount)})', style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                      onPressed: amount <= 0
                          ? null
                          : () {
                              state.addMoney(
                                amount: amount,
                                walletId: walletId,
                                category: category,
                                note: noteCtrl.text,
                                dateTime: chosenDt,
                              );
                              Navigator.pop(ctx);
                            },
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

// ==================== TRANSFER SHEET ====================
Future<void> showTransferSheet(BuildContext context, WalletState state) async {
  if (state.wallets.length < 2) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Add at least 2 wallets (e.g., Cash & GCash) to transfer between them.')),
    );
    return;
  }
  double amount = 0.0;
  String fromId = state.wallets[0].id;
  String toId = state.wallets[1].id;
  DateTime chosenDt = DateTime.now();
  final noteCtrl = TextEditingController();
  const cyan = Color(0xFF00B4D8);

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
                Row(
                  children: [
                    const Icon(Icons.swap_horiz_rounded, color: cyan, size: 22),
                    const SizedBox(width: 8),
                    const Text('TRANSFER BETWEEN WALLETS', style: TextStyle(color: cyan, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1.2)),
                    const Spacer(),
                    IconButton(icon: const Icon(Icons.close, color: Colors.white54, size: 20), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const SizedBox(height: 6),
                PhpAmountInput(value: amount, accentColor: cyan, label: 'TRANSFER AMOUNT', onChanged: (v) => setM(() => amount = v)),
                const SizedBox(height: 12),
                const Text('FROM', style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  children: state.wallets.map((w) {
                    final sel = w.id == fromId;
                    return ChoiceChip(
                      selected: sel,
                      selectedColor: cyan,
                      backgroundColor: const Color(0xFF151520),
                      label: Text(w.name, style: TextStyle(color: sel ? Colors.white : Colors.white70, fontSize: 11)),
                      onSelected: (_) => setM(() => fromId = w.id),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                const Text('TO', style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  children: state.wallets.map((w) {
                    final sel = w.id == toId;
                    return ChoiceChip(
                      selected: sel,
                      selectedColor: cyan,
                      backgroundColor: const Color(0xFF151520),
                      label: Text(w.name, style: TextStyle(color: sel ? Colors.white : Colors.white70, fontSize: 11)),
                      onSelected: (_) => setM(() => toId = w.id),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Note (optional)',
                    hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                    filled: true,
                    fillColor: const Color(0xFF14141F),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 10),
                _dateTimeRow(ctx, chosenDt, cyan, (dt) => setM(() => chosenDt = dt)),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: cyan, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    icon: const Icon(Icons.swap_horiz_rounded),
                    label: Text('TRANSFER ${formatPhp(amount)}', style: const TextStyle(fontWeight: FontWeight.w900)),
                    onPressed: (amount <= 0 || fromId == toId)
                        ? null
                        : () {
                            state.addTransfer(amount: amount, fromWalletId: fromId, toWalletId: toId, note: noteCtrl.text, dateTime: chosenDt);
                            Navigator.pop(ctx);
                          },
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

// ==================== ADJUST WALLET BALANCE SHEET ====================
Future<void> showAdjustBalanceSheet(BuildContext context, WalletState state, WalletAccount wallet) async {
  double amount = wallet.balance;
  final noteCtrl = TextEditingController();
  final accent = state.accentColor;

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
                Text('SET ${wallet.name.toUpperCase()} BALANCE', style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1.3)),
                const SizedBox(height: 4),
                Text('Current: ${formatPhp(wallet.balance)}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 12),
                PhpAmountInput(value: amount, accentColor: accent, label: 'ACTUAL BALANCE IN HAND', onChanged: (v) => setM(() => amount = v)),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Reason (optional, e.g., Counted physical cash)',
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
                    style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: () {
                      state.adjustWalletBalance(wallet.id, amount, note: noteCtrl.text);
                      Navigator.pop(ctx);
                    },
                    child: Text('UPDATE TO ${formatPhp(amount)}', style: const TextStyle(fontWeight: FontWeight.w900)),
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

// ==================== CREATE OR EDIT CUSTOM COST PRESET DIALOG ====================
Future<void> showCreatePresetDialog(
  BuildContext context,
  WalletState state, {
  CostPreset? existingPreset,
  String? prefillName,
  double? prefillPrice,
  String? prefillCategory,
}) async {
  final isEdit = existingPreset != null;
  final nameCtrl = TextEditingController(text: existingPreset?.name ?? prefillName ?? '');
  double price = existingPreset?.price ?? prefillPrice ?? 0.0;
  String category = existingPreset?.category ?? prefillCategory ?? state.defaultSpendCategory;
  final accent = state.accentColor;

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
                Text(isEdit ? 'EDIT COST PRESET' : 'NEW COST PRESET', style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1.4)),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  autofocus: nameCtrl.text.isEmpty,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Name (e.g., Commute 1, Siomai, Iced Coffee)',
                    hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                    filled: true,
                    fillColor: const Color(0xFF14141F),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 10),
                PhpAmountInput(value: price, accentColor: accent, label: 'PRESET PRICE', onChanged: (v) => setM(() => price = v)),
                const SizedBox(height: 10),
                const Text('WHAT IS IT FOR?', style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: WalletCatalog.spendCategories.map((c) {
                    final sel = c == category;
                    return ChoiceChip(
                      selected: sel,
                      selectedColor: accent,
                      backgroundColor: const Color(0xFF151520),
                      label: Text(c, style: TextStyle(color: sel ? Colors.white : Colors.white70, fontSize: 11)),
                      onSelected: (_) => setM(() => category = c),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: () {
                      if (nameCtrl.text.trim().isEmpty || price <= 0) return;
                      if (isEdit) {
                        state.updatePreset(existingPreset.id, name: nameCtrl.text.trim(), price: price, category: category);
                      } else {
                        state.addPreset(name: nameCtrl.text.trim(), price: price, category: category);
                      }
                      Navigator.pop(ctx);
                    },
                    child: Text(isEdit ? 'SAVE CHANGES' : 'SAVE PRESET', style: const TextStyle(fontWeight: FontWeight.w900)),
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

Widget _dateTimeRow(BuildContext ctx, DateTime dt, Color accent, ValueChanged<DateTime> onPicked) {
  return Row(
    children: [
      Expanded(
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white70,
            side: const BorderSide(color: Colors.white12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: Icon(Icons.calendar_today_rounded, color: accent, size: 15),
          label: Text(formatDateShort(dt), style: const TextStyle(fontSize: 12)),
          onPressed: () async {
            final d = await showDatePicker(
              context: ctx,
              initialDate: dt,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
            );
            if (d != null) {
              onPicked(DateTime(d.year, d.month, d.day, dt.hour, dt.minute));
            }
          },
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white70,
            side: const BorderSide(color: Colors.white12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: Icon(Icons.access_time_rounded, color: accent, size: 15),
          label: Text(formatTime12h(dt), style: const TextStyle(fontSize: 12)),
          onPressed: () async {
            final t = await showTimePicker(context: ctx, initialTime: TimeOfDay.fromDateTime(dt));
            if (t != null) {
              onPicked(DateTime(dt.year, dt.month, dt.day, t.hour, t.minute));
            }
          },
        ),
      ),
    ],
  );
}
