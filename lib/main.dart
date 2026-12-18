import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models/wallet_models.dart';
import 'services/native_bridge.dart';
import 'state/wallet_state.dart';
import 'ui/screens/loans_screen.dart';
import 'ui/screens/summary_and_settings_screens.dart';
import 'ui/screens/wallets_and_presets_screens.dart';
import 'ui/sheets/transaction_sheets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MahWalletApp());
}

enum _AppSection { dashboard, transactions, wallets, presets, loans, summary, settings }

class MahWalletApp extends StatefulWidget {
  const MahWalletApp({super.key});

  @override
  State<MahWalletApp> createState() => _MahWalletAppState();
}

class _MahWalletAppState extends State<MahWalletApp> {
  final WalletState _state = WalletState();
  bool _unlocked = true;

  @override
  void initState() {
    super.initState();
    _state.addListener(_onUpdate);
    _boot();
  }

  Future<void> _boot() async {
    await _state.init();
    if (_state.appLockEnabled && mounted) {
      setState(() => _unlocked = false);
      _promptUnlock();
    }
  }

  Future<void> _promptUnlock() async {
    final ok = await NativeBridge.authenticateDevice();
    if (mounted && ok) setState(() => _unlocked = true);
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _state.removeListener(_onUpdate);
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = _state.accentColor;
    return MaterialApp(
      title: 'Mah Wallet',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF08080C),
        colorScheme: ColorScheme.dark(primary: accent, secondary: accent, surface: const Color(0xFF101018)),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: const Color(0xFF181826),
          contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: accent.withOpacity(0.75), width: 1.2),
          ),
        ),
      ),
      home: _unlocked
          ? _MahWalletShell(state: _state)
          : Scaffold(
              backgroundColor: const Color(0xFF08080C),
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset('assets/app_icon.png', width: 90, height: 90),
                    const SizedBox(height: 16),
                    const Text('MAH WALLET LOCKED', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 2)),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.fingerprint_rounded),
                      label: const Text('UNLOCK', style: TextStyle(fontWeight: FontWeight.w900)),
                      onPressed: _promptUnlock,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _MahWalletShell extends StatefulWidget {
  final WalletState state;
  const _MahWalletShell({required this.state});

  @override
  State<_MahWalletShell> createState() => _MahWalletShellState();
}

class _MahWalletShellState extends State<_MahWalletShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchCtrl = TextEditingController();
  _AppSection _section = _AppSection.dashboard;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _title() {
    switch (_section) {
      case _AppSection.dashboard:
        return 'MAH WALLET';
      case _AppSection.transactions:
        return 'HISTORY';
      case _AppSection.wallets:
        return 'WALLETS';
      case _AppSection.presets:
        return 'PRESETS';
      case _AppSection.loans:
        return 'BORROW & LOAN';
      case _AppSection.summary:
        return 'STATS';
      case _AppSection.settings:
        return 'SETTINGS';
    }
  }

  void _openSearchResults(String query) {
    setState(() {
      _searchQuery = query.trim();
      _section = _AppSection.transactions;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final accent = s.accentColor;

    return PopScope(
      canPop: _section == _AppSection.dashboard,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
          Navigator.pop(context);
          return;
        }
        if (_section != _AppSection.dashboard) {
          setState(() {
            _section = _AppSection.dashboard;
            _searchQuery = '';
          });
        }
      },
      child: Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFF08080C),
      drawerEdgeDragWidth: 42,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E0E15),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: Icon(Icons.menu_rounded, color: accent),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: Text(_title(), style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1.5)),
        actions: [
          IconButton(
            icon: Icon(s.hideBalances ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: Colors.white70, size: 20),
            tooltip: s.hideBalances ? 'Show Amounts' : 'Hide Amounts',
            onPressed: s.toggleHideBalances,
          ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: const Color(0xFF0A0A10),
        width: 288,
        child: SafeArea(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF101018),
                  border: Border(bottom: BorderSide(color: accent.withOpacity(0.35))),
                ),
                child: Row(
                  children: [
                    Image.asset('assets/app_icon.png', width: 34, height: 34),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('MAH WALLET', style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1.6)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: accent.withOpacity(0.18), borderRadius: BorderRadius.circular(6), border: Border.all(color: accent.withOpacity(0.5))),
                      child: Text('v0.4', style: TextStyle(color: accent, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
              // Global Search inside Sidebar
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: TextField(
                  controller: _searchCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (q) {
                    Navigator.pop(context);
                    _openSearchResults(q);
                  },
                  decoration: InputDecoration(
                    hintText: 'Search expenses, items, people...',
                    hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                    prefixIcon: Icon(Icons.search_rounded, color: accent, size: 19),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, color: Colors.white38, size: 16),
                            onPressed: () {
                              setState(() {
                                _searchCtrl.clear();
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFF14141F),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    _navTile(Icons.dashboard_rounded, 'Dashboard', _AppSection.dashboard, accent),
                    _navTile(Icons.receipt_long_rounded, 'History', _AppSection.transactions, accent),
                    _navTile(Icons.account_balance_wallet_rounded, 'Wallets', _AppSection.wallets, accent),
                    _navTile(Icons.handshake_rounded, 'Borrow & Loan', _AppSection.loans, accent),
                    _navTile(Icons.bar_chart_rounded, 'Stats', _AppSection.summary, accent),
                    const Divider(color: Colors.white12),
                    _navTile(Icons.bolt_rounded, 'Presets', _AppSection.presets, accent),
                    _navTile(Icons.settings_rounded, 'Settings', _AppSection.settings, accent),
                  ],
                ),
              ),
              // Pinned Share Mah Wallet Button at bottom of Sidebar (Tw1sT Standard, matching Void Space!)
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF101018),
                  border: Border(top: BorderSide(color: accent.withOpacity(0.35))),
                ),
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.share_rounded, color: accent, size: 20),
                  title: const Text('Share Mah Wallet', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                  subtitle: const Text('Send Mah Wallet APK via Android Share', style: TextStyle(color: Colors.white38, fontSize: 10)),
                  onTap: () {
                    Navigator.pop(context);
                    NativeBridge.shareAppApk();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragEnd: (details) {
          if (!s.swipeBackEnabled) return;
          final v = details.primaryVelocity ?? 0;
          if (v < -380 && _section != _AppSection.dashboard) {
            setState(() {
              _section = _AppSection.dashboard;
              _searchQuery = '';
            });
          }
        },
        child: _buildSectionBody(s, accent),
      ),
    ),
    );
  }

  Widget _navTile(IconData icon, String title, _AppSection sec, Color accent) {
    final active = _section == sec;
    return ListTile(
      dense: true,
      selected: active,
      selectedTileColor: accent.withOpacity(0.14),
      leading: Icon(icon, color: active ? accent : Colors.white70, size: 20),
      title: Text(title, style: TextStyle(color: active ? accent : Colors.white, fontWeight: active ? FontWeight.w800 : FontWeight.normal, fontSize: 13)),
      onTap: () {
        Navigator.pop(context);
        setState(() {
          _section = sec;
          if (sec != _AppSection.transactions) _searchQuery = '';
        });
      },
    );
  }

  Widget _buildSectionBody(WalletState s, Color accent) {
    switch (_section) {
      case _AppSection.dashboard:
        return _buildDashboard(s, accent);
      case _AppSection.transactions:
        return _buildTransactionsList(s, accent);
      case _AppSection.wallets:
        return WalletsView(state: s);
      case _AppSection.presets:
        return PresetsView(state: s);
      case _AppSection.loans:
        return LoansView(state: s);
      case _AppSection.summary:
        return SummaryView(state: s);
      case _AppSection.settings:
        return SettingsView(state: s);
    }
  }

  // ==================== OPTION B DASHBOARD (UPPER-CENTER CARD + BOTTOM THUMB-ZONE BUTTONS) ====================
  Widget _buildDashboard(WalletState s, Color accent) {
    // Build the "Other Balances" strip above the primary card
    final otherPills = <(String id, String label, double amount, Color color)>[];
    if (s.primaryBalanceId != 'total') {
      otherPills.add(('total', 'Total', s.totalBalance, accent));
    }
    for (final w in s.wallets) {
      if (w.id != s.primaryBalanceId) {
        otherPills.add((w.id, w.name, w.balance, w.color));
      }
    }

    final primaryWallet = s.primaryBalanceId == 'total' ? null : s.walletById(s.primaryBalanceId);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Column(
          children: [
            const Spacer(flex: 2),

            // 1. Other Balances Strip ABOVE the Primary Card (tap any pill to swap to Primary!)
            if (otherPills.isNotEmpty) ...[
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: otherPills.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final item = otherPills[i];
                    return InkWell(
                      onTap: () => s.setPrimaryBalanceId(item.$1),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFF12121B),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: item.$4.withOpacity(0.45)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('${item.$2}: ', style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.w600)),
                            Text(formatPhp(item.$3, hidden: s.hideBalances), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],

            // 2. Primary Balance Card (Clean — no Swap button; tap small pills above to swap!)
            GestureDetector(
              onTap: primaryWallet != null ? () => showAdjustBalanceSheet(context, s, primaryWallet) : null,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1C090F), Color(0xFF101018)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: accent.withOpacity(0.65), width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.primaryBalanceLabel,
                      style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.5),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      formatPhp(s.primaryBalanceValue, hidden: s.hideBalances),
                      style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: 0.4),
                    ),
                    const SizedBox(height: 18),
                    const Divider(color: Colors.white10, height: 1),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _miniStat('Today Spent', formatPhp(s.todaySpent, hidden: s.hideBalances), accent),
                        const SizedBox(width: 12),
                        _miniStat('Month Spent', formatPhp(s.monthSpent, hidden: s.hideBalances), Colors.orangeAccent),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _miniStat('Owed to Me', formatPhp(s.totalOwedToMe, hidden: s.hideBalances), const Color(0xFF22C55E)),
                        const SizedBox(width: 12),
                        _miniStat('I Owe', formatPhp(s.totalIOwe, hidden: s.hideBalances), const Color(0xFFFF9F1C)),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 3. Main Action Buttons Directly Below Primary Card (Consistent Tw1sT Outlined Style)
            Row(
              children: [
                Expanded(
                  child: _bigThumbBtn(
                    icon: Icons.add_rounded,
                    label: 'ADD',
                    color: const Color(0xFF22C55E),
                    onTap: () => showAddMoneySheet(context, s, initialWalletId: primaryWallet?.id),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _bigThumbBtn(
                    icon: Icons.remove_rounded,
                    label: 'SPEND',
                    color: accent,
                    onTap: () => showSpendSheet(context, s, initialWalletId: primaryWallet?.id),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // 4. Quick Navigation Row: HISTORY & BORROW / LOAN
            Row(
              children: [
                Expanded(
                  child: _secondaryDashBtn(
                    icon: Icons.receipt_long_rounded,
                    label: 'HISTORY',
                    color: Colors.white70,
                    onTap: () => setState(() => _section = _AppSection.transactions),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _secondaryDashBtn(
                    icon: Icons.handshake_rounded,
                    label: 'BORROW / LOAN',
                    color: const Color(0xFFFF9F1C),
                    onTap: () => setState(() => _section = _AppSection.loans),
                  ),
                ),
              ],
            ),

            const Spacer(flex: 3),
          ],
        ),
      ),
    );
  }

  Widget _secondaryDashBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFF12121B),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.45), width: 1.2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.0),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bigThumbBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 72,
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.8), width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionsList(WalletState s, Color accent) {
    final q = _searchQuery.toLowerCase();
    final list = q.isEmpty
        ? s.transactions
        : s.transactions.where((tx) {
            final itemsText = tx.items.map((e) => e.name.toLowerCase()).join(' ');
            return tx.category.toLowerCase().contains(q) ||
                tx.note.toLowerCase().contains(q) ||
                itemsText.contains(q) ||
                s.walletName(tx.walletId).toLowerCase().contains(q);
          }).toList();

    return Column(
      children: [
        if (_searchQuery.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: accent.withOpacity(0.14),
            child: Row(
              children: [
                Expanded(child: Text('Search: "$_searchQuery" (${list.length})', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
                GestureDetector(
                  onTap: () => setState(() {
                    _searchQuery = '';
                    _searchCtrl.clear();
                  }),
                  child: const Icon(Icons.close, color: Colors.white70, size: 18),
                ),
              ],
            ),
          ),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('No transactions yet.', style: TextStyle(color: Colors.white54)))
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: list.length,
                  itemBuilder: (_, i) => _txCard(list[i], s, accent),
                ),
        ),
      ],
    );
  }

  Widget _txCard(WalletTx tx, WalletState s, Color accent) {
    final color = tx.isInflow
        ? const Color(0xFF22C55E)
        : tx.isOutflow
            ? accent
            : const Color(0xFF00B4D8);
    final sign = tx.isInflow ? '+' : (tx.isOutflow ? '-' : '');
    final subtitleParts = <String>[
      s.walletName(tx.walletId),
      formatDateTimeShort(tx.dateTime),
    ];
    if (tx.note.isNotEmpty) subtitleParts.insert(0, tx.note);

    return Card(
      color: const Color(0xFF12121B),
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colors.white10)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showEditTransactionSheet(context, s, tx),
        onLongPress: () => _confirmDeleteTx(tx, s),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: color.withOpacity(0.16),
                    child: Icon(WalletCatalog.iconForCategory(tx.category), color: color, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tx.category, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                        Text(subtitleParts.join(' • '), style: const TextStyle(color: Colors.white54, fontSize: 10), maxLines: 2, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('$sign${formatPhp(tx.amount, hidden: s.hideBalances)}', style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 14)),
                ],
              ),
              if (tx.items.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B0B11),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Column(
                    children: tx.items.map((it) {
                      final leftLabel = it.quantity > 1
                          ? '${it.quantity}× ${it.name} (${formatPhp(it.price, hidden: s.hideBalances)})'
                          : it.name;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2.5),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(leftLabel, style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                            ),
                            Text(formatPhp(it.subtotal, hidden: s.hideBalances), style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteTx(WalletTx tx, WalletState s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF101018),
        title: const Text('DELETE TRANSACTION', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
        content: Text('Delete "${tx.category}" (${formatPhp(tx.amount)}) and reverse its effect on your wallet?', style: const TextStyle(color: Colors.white70, fontSize: 13)),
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
    if (ok == true) s.deleteTransaction(tx);
  }

  Widget _miniStat(String label, String val, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white38, fontSize: 10)),
          const SizedBox(height: 2),
          Text(val, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w900), overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
