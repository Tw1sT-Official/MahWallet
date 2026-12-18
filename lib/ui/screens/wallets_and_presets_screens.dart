import 'package:flutter/material.dart';
import '../../models/wallet_models.dart';
import '../../state/wallet_state.dart';
import '../sheets/transaction_sheets.dart';
import '../widgets/php_amount_input.dart';

// ==================== WALLETS SCREEN ====================
class WalletsView extends StatelessWidget {
  final WalletState state;
  const WalletsView({super.key, required this.state});

  Future<void> _showAddWalletSheet(BuildContext context) async {
    final nameCtrl = TextEditingController();
    double startBal = 0.0;
    String iconKey = 'ewallet';
    int colorVal = 0xFF0077FF;
    final accent = state.accentColor;

    final templates = <(String, String, int)>[
      ('GCash', 'ewallet', 0xFF0077FF),
      ('Maya', 'ewallet', 0xFF22C55E),
      ('Bank', 'bank', 0xFFFF9F1C),
      ('Savings', 'savings', 0xFF8338EC),
      ('Cash 2', 'cash', 0xFFE51930),
    ];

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
                  Text('ADD WALLET', style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1.4)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: templates.map((t) {
                      return ActionChip(
                        backgroundColor: const Color(0xFF161622),
                        side: BorderSide(color: Color(t.$3).withOpacity(0.6)),
                        label: Text(t.$1, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                        onPressed: () => setM(() {
                          nameCtrl.text = t.$1;
                          iconKey = t.$2;
                          colorVal = t.$3;
                        }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Wallet name (e.g., GCash, BDO, Savings)',
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                      filled: true,
                      fillColor: const Color(0xFF14141F),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 10),
                  PhpAmountInput(value: startBal, accentColor: accent, label: 'STARTING BALANCE', onChanged: (v) => setM(() => startBal = v)),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      onPressed: () {
                        if (nameCtrl.text.trim().isEmpty) return;
                        state.addWallet(name: nameCtrl.text.trim(), initialBalance: startBal, iconKey: iconKey, colorValue: colorVal);
                        Navigator.pop(ctx);
                      },
                      child: const Text('CREATE WALLET', style: TextStyle(fontWeight: FontWeight.w900)),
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
    final accent = state.accentColor;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      children: [
        Row(
          children: [
            const Text('MY WALLETS', style: TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
            const Spacer(),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF00B4D8),
                side: const BorderSide(color: Color(0x8800B4D8)),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                minimumSize: Size.zero,
              ),
              icon: const Icon(Icons.swap_horiz_rounded, size: 16),
              label: const Text('TRANSFER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
              onPressed: () => showTransferSheet(context, state),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), minimumSize: Size.zero),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('ADD', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
              onPressed: () => _showAddWalletSheet(context),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...state.wallets.map((w) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF12121B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: w.color.withOpacity(0.55)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(backgroundColor: w.color.withOpacity(0.18), child: Icon(WalletCatalog.iconForWallet(w.iconKey), color: w.color, size: 20)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(w.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                            Text(formatPhp(w.balance, hidden: state.hideBalances), style: TextStyle(color: w.color, fontWeight: FontWeight.w900, fontSize: 20)),
                          ],
                        ),
                      ),
                      if (state.wallets.length > 1)
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: Colors.white38, size: 20),
                          onPressed: () => state.deleteWallet(w.id),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(foregroundColor: accent, side: BorderSide(color: accent.withOpacity(0.5)), padding: const EdgeInsets.symmetric(vertical: 8)),
                          icon: const Icon(Icons.remove_rounded, size: 16),
                          label: const Text('Spend', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          onPressed: () => showSpendSheet(context, state, initialWalletId: w.id),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF22C55E), side: const BorderSide(color: Color(0x6622C55E)), padding: const EdgeInsets.symmetric(vertical: 8)),
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text('Add', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          onPressed: () => showAddMoneySheet(context, state, initialWalletId: w.id),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.white70, side: const BorderSide(color: Colors.white24), padding: const EdgeInsets.symmetric(vertical: 8)),
                          icon: const Icon(Icons.tune_rounded, size: 16),
                          label: const Text('Set', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          onPressed: () => showAdjustBalanceSheet(context, state, w),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )),
      ],
    );
  }
}

// ==================== PRESETS SCREEN (GROUPED + EDITABLE + DISCORD-STYLE DRAG ORDER) ====================
class PresetsView extends StatelessWidget {
  final WalletState state;
  const PresetsView({super.key, required this.state});

  Future<void> _showReorderCategoriesSheet(BuildContext context) async {
    final accent = state.accentColor;
    final cats = List<String>.from(state.orderedPresetCategories);
    if (cats.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add presets in at least 2 categories to reorder them.')),
      );
      return;
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0E0E15),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setM) => SafeArea(
          child: SizedBox(
            height: 440,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 6),
                  child: Row(
                    children: [
                      Icon(Icons.drag_indicator_rounded, color: accent, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text('EDIT CATEGORY ORDER', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1.2)),
                      ),
                      TextButton(
                        onPressed: () {
                          state.setPresetCategoryOrder(cats);
                          Navigator.pop(ctx);
                        },
                        child: Text('DONE', style: TextStyle(color: accent, fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text('Drag & drop categories to change their display order in Presets and Spend.', style: TextStyle(color: Colors.white54, fontSize: 11)),
                ),
                const Divider(color: Colors.white12, height: 1),
                Expanded(
                  child: ReorderableListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: cats.length,
                    onReorder: (oldIndex, newIndex) {
                      setM(() {
                        if (newIndex > oldIndex) newIndex -= 1;
                        final moved = cats.removeAt(oldIndex);
                        cats.insert(newIndex, moved);
                      });
                      state.setPresetCategoryOrder(cats);
                    },
                    itemBuilder: (_, i) {
                      final cat = cats[i];
                      final count = state.presets.where((p) => p.category == cat).length;
                      return Card(
                        key: ValueKey('cat_ord_$cat'),
                        color: const Color(0xFF14141F),
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: accent.withOpacity(0.35))),
                        child: ListTile(
                          dense: true,
                          leading: Icon(WalletCatalog.iconForCategory(cat), color: accent, size: 20),
                          title: Text(cat, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                          subtitle: Text('$count preset(s)', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                          trailing: ReorderableDragStartListener(
                            index: i,
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(Icons.drag_handle_rounded, color: Colors.white54),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDeletePreset(BuildContext context, CostPreset pr) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF101018),
        title: const Text('DELETE PRESET', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
        content: Text('Delete preset "${pr.name}" (${formatPhp(pr.price)})?', style: const TextStyle(color: Colors.white70, fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('DELETE', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (ok == true) state.deletePreset(pr.id);
  }

  @override
  Widget build(BuildContext context) {
    final accent = state.accentColor;
    final orderedCats = state.orderedPresetCategories;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      children: [
        Row(
          children: [
            const Text('PRESETS', style: TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
            const Spacer(),
            if (orderedCats.length >= 2) ...[
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white24),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  minimumSize: Size.zero,
                ),
                icon: const Icon(Icons.swap_vert_rounded, size: 16),
                label: const Text('EDIT ORDER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                onPressed: () => _showReorderCategoriesSheet(context),
              ),
              const SizedBox(width: 8),
            ],
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), minimumSize: Size.zero),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('NEW PRESET', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
              onPressed: () => showCreatePresetDialog(context, state),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (state.presets.isEmpty)
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: const Color(0xFF12121B), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white10)),
            child: const Column(
              children: [
                Icon(Icons.bolt_rounded, color: Colors.white24, size: 38),
                SizedBox(height: 10),
                Text('No Cost Presets Yet', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                SizedBox(height: 6),
                Text(
                  'Save your common daily expenses like "Commute 1", "Commute 2", or "Siomai" so you can log them in 1 tap inside Spend.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          )
        else
          ...orderedCats.map((cat) {
            final items = state.presets.where((p) => p.category == cat).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
                  child: Row(
                    children: [
                      Icon(WalletCatalog.iconForCategory(cat), color: accent, size: 15),
                      const SizedBox(width: 6),
                      Text(cat.toUpperCase(), style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                    ],
                  ),
                ),
                ...items.map((pr) => Card(
                      color: const Color(0xFF12121B),
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colors.white10)),
                      child: ListTile(
                        onTap: () => showCreatePresetDialog(context, state, existingPreset: pr),
                        leading: CircleAvatar(backgroundColor: accent.withOpacity(0.16), child: Icon(WalletCatalog.iconForCategory(pr.category), color: accent, size: 19)),
                        title: Text(pr.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                        subtitle: const Text('Tap to edit', style: TextStyle(color: Colors.white38, fontSize: 10)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(formatPhp(pr.price), style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 14)),
                            const SizedBox(width: 4),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, color: Colors.white38, size: 19),
                              onPressed: () => _confirmDeletePreset(context, pr),
                            ),
                          ],
                        ),
                      ),
                    )),
                const SizedBox(height: 6),
              ],
            );
          }),
      ],
    );
  }
}
