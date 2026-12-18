import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/wallet_models.dart';
import '../../services/native_bridge.dart';
import '../../state/wallet_state.dart';

// ==================== SUMMARY / WEEKLY (MON-SUN) & MONTHLY STATISTICS ====================
class SummaryView extends StatefulWidget {
  final WalletState state;
  const SummaryView({super.key, required this.state});

  @override
  State<SummaryView> createState() => _SummaryViewState();
}

class _SummaryViewState extends State<SummaryView> {
  bool _isWeekly = true; // Weekly (Mon -> Sun) vs Monthly

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final accent = s.accentColor;

    final weekBars = s.weeklySpendMonToSun();
    final monthBars = s.monthlySpendByWeeks();
    final weekTotal = weekBars.fold(0.0, (a, b) => a + b);
    final monthTotal = s.monthSpent;
    final monthAdded = s.monthAdded;
    final net = monthAdded - monthTotal;

    final catMap = _isWeekly ? s.weekSpendByCategory() : s.monthSpendByCategory();
    final activeTotal = _isWeekly ? weekTotal : monthTotal;
    final sortedCats = catMap.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    final barLabels = _isWeekly
        ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
        : const ['Wk 1', 'Wk 2', 'Wk 3', 'Wk 4', 'Wk 5'];
    final barValues = _isWeekly ? weekBars : monthBars;
    final maxVal = barValues.fold(0.0, (m, v) => math.max(m, v));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      children: [
        // Weekly / Monthly Segmented Toggle
        Row(
          children: [
            Expanded(
              child: _modeChip('WEEKLY (MON–SUN)', _isWeekly, accent, () => setState(() => _isWeekly = true)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _modeChip('MONTHLY', !_isWeekly, accent, () => setState(() => _isWeekly = false)),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Visual Bar Chart Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF12121B),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accent.withOpacity(0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    _isWeekly ? 'THIS WEEK SPENDING' : 'THIS MONTH SPENDING',
                    style: const TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2),
                  ),
                  const Spacer(),
                  Text(
                    formatPhp(activeTotal, hidden: s.hideBalances),
                    style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 148,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(barValues.length, (i) {
                    final v = barValues[i];
                    final ratio = maxVal > 0 ? (v / maxVal).clamp(0.0, 1.0) : 0.0;
                    final barH = math.max(4.0, ratio * 102.0);
                    final isToday = _isWeekly && (DateTime.now().weekday - 1 == i);
                    return Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            v > 0 ? (s.hideBalances ? '••' : _compactPhp(v)) : '',
                            style: TextStyle(color: isToday ? accent : Colors.white54, fontSize: 9, fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 280),
                            height: barH,
                            width: _isWeekly ? 22 : 30,
                            decoration: BoxDecoration(
                              color: v > 0 ? (isToday ? accent : accent.withOpacity(0.68)) : Colors.white10,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            barLabels[i],
                            style: TextStyle(
                              color: isToday ? accent : Colors.white60,
                              fontSize: 10,
                              fontWeight: isToday ? FontWeight.w900 : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Monthly Cash Flow KPIs
        Row(
          children: [
            Expanded(child: _kpi('MONTH ADDED', formatPhp(monthAdded, hidden: s.hideBalances), const Color(0xFF22C55E))),
            const SizedBox(width: 8),
            Expanded(child: _kpi('MONTH SPENT', formatPhp(monthTotal, hidden: s.hideBalances), accent)),
            const SizedBox(width: 8),
            Expanded(child: _kpi('NET', formatPhp(net, hidden: s.hideBalances), net >= 0 ? const Color(0xFF22C55E) : accent)),
          ],
        ),
        const SizedBox(height: 18),

        Text(
          _isWeekly ? 'WEEKLY BREAKDOWN BY CATEGORY' : 'MONTHLY BREAKDOWN BY CATEGORY',
          style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.3),
        ),
        const SizedBox(height: 10),
        if (sortedCats.isEmpty)
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: const Color(0xFF12121B), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white10)),
            child: Text(
              _isWeekly ? 'No spending recorded this week (Mon–Sun).' : 'No spending recorded this month yet.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
          )
        else
          ...sortedCats.map((e) {
            final ratio = activeTotal > 0 ? (e.value / activeTotal).clamp(0.0, 1.0) : 0.0;
            final pct = (ratio * 100).toStringAsFixed(0);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFF12121B), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(WalletCatalog.iconForCategory(e.key), color: accent, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(e.key, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))),
                      Text('$pct%  •  ${formatPhp(e.value, hidden: s.hideBalances)}', style: TextStyle(color: accent, fontWeight: FontWeight.w800, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: ratio, minHeight: 6, color: accent, backgroundColor: Colors.white12),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  String _compactPhp(double v) {
    final sym = activeCurrencySymbol;
    if (v >= 1000) return '$sym${(v / 1000).toStringAsFixed(1)}k';
    return '$sym${v.toStringAsFixed(0)}';
  }

  Widget _modeChip(String label, bool active, Color accent, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? accent.withOpacity(0.18) : const Color(0xFF12121B),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? accent : Colors.white12, width: active ? 1.4 : 1),
        ),
        child: Text(
          label,
          style: TextStyle(color: active ? accent : Colors.white60, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.8),
        ),
      ),
    );
  }

  Widget _kpi(String label, String val, Color color) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(color: const Color(0xFF12121B), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.4))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.9)),
          const SizedBox(height: 4),
          Text(val, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w900), overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

// ==================== SETTINGS VIEW ====================
class SettingsView extends StatefulWidget {
  final WalletState state;
  const SettingsView({super.key, required this.state});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  bool _biometricAvailable = false;

  @override
  void initState() {
    super.initState();
    _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    final can = await NativeBridge.canAuthenticateDevice();
    if (mounted) setState(() => _biometricAvailable = can);
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _pickOption({
    required String title,
    required List<(String value, String label)> options,
    required String current,
    required ValueChanged<String> onSelected,
  }) {
    final accent = widget.state.accentColor;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF101018),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Text(title, style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1.2)),
            ),
            const Divider(color: Colors.white12),
            ...options.map((opt) {
              final sel = opt.$1 == current;
              return ListTile(
                dense: true,
                title: Text(opt.$2, style: TextStyle(color: sel ? accent : Colors.white, fontWeight: sel ? FontWeight.bold : FontWeight.normal, fontSize: 13)),
                trailing: sel ? Icon(Icons.check_rounded, color: accent, size: 18) : null,
                onTap: () {
                  onSelected(opt.$1);
                  Navigator.pop(ctx);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final accent = s.accentColor;

    return ListView(
      padding: const EdgeInsets.only(bottom: 60),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text('DEFAULTS', style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.4)),
        ),
        ListTile(
          dense: true,
          leading: Icon(Icons.currency_exchange_rounded, color: accent, size: 20),
          title: const Text('Currency Sign', style: TextStyle(color: Colors.white, fontSize: 14)),
          subtitle: Text('Currently: ${s.currencySymbol}', style: const TextStyle(color: Colors.white54, fontSize: 11)),
          trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white38),
          onTap: () => _pickOption(
            title: 'CURRENCY SIGN',
            options: supportedCurrencies,
            current: s.currencySymbol,
            onSelected: s.setCurrencySymbol,
          ),
        ),
        ListTile(
          dense: true,
          leading: Icon(Icons.account_balance_wallet_rounded, color: accent, size: 20),
          title: const Text('Default Wallet', style: TextStyle(color: Colors.white, fontSize: 14)),
          subtitle: Text(s.walletName(s.resolvedDefaultWalletId), style: const TextStyle(color: Colors.white54, fontSize: 11)),
          trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white38),
          onTap: () => _pickOption(
            title: 'DEFAULT WALLET',
            options: s.wallets.map((w) => (w.id, w.name)).toList(),
            current: s.resolvedDefaultWalletId,
            onSelected: s.setDefaultWalletId,
          ),
        ),
        ListTile(
          dense: true,
          leading: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF22C55E), size: 20),
          title: const Text('Default Add Source', style: TextStyle(color: Colors.white, fontSize: 14)),
          subtitle: Text(s.defaultAddCategory, style: const TextStyle(color: Colors.white54, fontSize: 11)),
          trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white38),
          onTap: () => _pickOption(
            title: 'DEFAULT ADD SOURCE',
            options: WalletCatalog.addCategories.map((c) => (c, c)).toList(),
            current: s.defaultAddCategory,
            onSelected: s.setDefaultAddCategory,
          ),
        ),
        ListTile(
          dense: true,
          leading: Icon(Icons.remove_circle_outline_rounded, color: accent, size: 20),
          title: const Text('Default Spend Category', style: TextStyle(color: Colors.white, fontSize: 14)),
          subtitle: Text(s.defaultSpendCategory, style: const TextStyle(color: Colors.white54, fontSize: 11)),
          trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white38),
          onTap: () => _pickOption(
            title: 'DEFAULT SPEND CATEGORY',
            options: WalletCatalog.spendCategories.map((c) => (c, c)).toList(),
            current: s.defaultSpendCategory,
            onSelected: s.setDefaultSpendCategory,
          ),
        ),
        SwitchListTile(
          dense: true,
          activeColor: accent,
          title: const Text('Swipe Right-to-Left to Return', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
          subtitle: const Text('Slide from the right side to go back to Dashboard.', style: TextStyle(color: Colors.white54, fontSize: 11)),
          value: s.swipeBackEnabled,
          onChanged: s.setSwipeBackEnabled,
        ),
        const Divider(color: Colors.white12),
        SwitchListTile(
          activeColor: accent,
          title: const Text('App Lock', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
          subtitle: const Text('Require device fingerprint, face, PIN, or pattern to open Mah Wallet.', style: TextStyle(color: Colors.white54, fontSize: 12)),
          value: s.appLockEnabled,
          onChanged: (val) async {
            if (val) {
              final can = await NativeBridge.canAuthenticateDevice();
              if (!can) {
                _toast('Set up a screen lock or fingerprint in Android Settings first.');
                return;
              }
              final ok = await NativeBridge.authenticateDevice(title: 'Enable Mah Wallet Lock');
              if (ok) s.setAppLockEnabled(true);
            } else {
              final ok = await NativeBridge.authenticateDevice(title: 'Disable Mah Wallet Lock');
              if (ok) s.setAppLockEnabled(false);
            }
          },
        ),
        SwitchListTile(
          activeColor: accent,
          title: const Text('Hide Balances by Default', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
          subtitle: Text('Mask ${s.currencySymbol} amounts on screen for privacy.', style: const TextStyle(color: Colors.white54, fontSize: 12)),
          value: s.hideBalances,
          onChanged: (_) => s.toggleHideBalances(),
        ),
        const Divider(color: Colors.white12),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Text('BACKUP & RESTORE', style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.4)),
        ),
        ListTile(
          leading: Icon(Icons.upload_file_rounded, color: accent),
          title: const Text('Export Backup (JSON)', style: TextStyle(color: Colors.white, fontSize: 14)),
          subtitle: const Text('Save all wallets, history, loans & presets to a file.', style: TextStyle(color: Colors.white54, fontSize: 11)),
          onTap: () async {
            final ok = await NativeBridge.exportBackupJson(s.exportAllJson());
            _toast(ok ? 'Backup saved!' : 'Export cancelled.');
          },
        ),
        ListTile(
          leading: const Icon(Icons.download_rounded, color: Color(0xFF22C55E)),
          title: const Text('Import Backup (JSON)', style: TextStyle(color: Colors.white, fontSize: 14)),
          subtitle: const Text('Restore data from a previously exported MahWallet_Backup.json.', style: TextStyle(color: Colors.white54, fontSize: 11)),
          onTap: () async {
            final raw = await NativeBridge.importBackupJson();
            if (raw == null || raw.isEmpty) return;
            final ok = s.importAllJson(raw);
            _toast(ok ? 'Backup restored!' : 'Invalid backup file.');
          },
        ),
        const Divider(color: Colors.white12),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: [
              Icon(Icons.verified_user_rounded, color: accent, size: 17),
              const SizedBox(width: 8),
              Text('PERMISSIONS', style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.4)),
              const Spacer(),
              TextButton(
                onPressed: NativeBridge.openAppSettings,
                child: const Text('SYSTEM SETTINGS', style: TextStyle(color: Colors.white54, fontSize: 10)),
              ),
            ],
          ),
        ),
        ListTile(
          dense: true,
          leading: Icon(Icons.fingerprint_rounded, color: _biometricAvailable ? const Color(0xFF22C55E) : Colors.white38),
          title: const Text('Biometric / Device Lock', style: TextStyle(color: Colors.white, fontSize: 13)),
          subtitle: Text(
            _biometricAvailable ? 'Available on device • Ready for App Lock' : 'No screen lock set on device',
            style: TextStyle(color: _biometricAvailable ? const Color(0xFF22C55E) : Colors.white38, fontSize: 11),
          ),
          onTap: NativeBridge.openAppSettings,
        ),
        const Divider(color: Colors.white12),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF11111A),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: accent.withOpacity(0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Image.asset('assets/app_icon.png', width: 38, height: 38),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('MAH WALLET v0.4', style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1.4)),
                        const Text('Offline Cash, E-Wallet & Loan Tracker', style: TextStyle(color: Colors.white54, fontSize: 11)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Fast, button-first personal wallet and borrow/loan tracker built for PHP (₱) with real bill/coin tap counters, itemized food & purchase logging, custom cost presets, and weekly/monthly statistics.',
                  style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                ),
                const Divider(color: Colors.white12, height: 20),
                Row(
                  children: [
                    Icon(Icons.code_rounded, color: accent, size: 17),
                    const SizedBox(width: 8),
                    const Text('Developer: ', style: TextStyle(color: Colors.white54, fontSize: 12)),
                    Text('Made by Tw1sT', style: TextStyle(color: accent, fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
