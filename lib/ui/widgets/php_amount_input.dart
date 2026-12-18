import 'package:flutter/material.dart';
import '../../models/wallet_models.dart';

/// Real currency denomination tap-to-add amount picker.
/// Shows a live tapped-bills/coins chip list (e.g. "3× ₱5 ✕", "2× ₱20 ✕")
/// and a single CLEAR button that resets everything cleanly.
class PhpAmountInput extends StatefulWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final VoidCallback? onClear;
  final Color accentColor;
  final String label;

  const PhpAmountInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.onClear,
    required this.accentColor,
    this.label = 'AMOUNT',
  });

  @override
  State<PhpAmountInput> createState() => _PhpAmountInputState();
}

class _PhpAmountInputState extends State<PhpAmountInput> {
  static const List<int> _coins = [1, 5, 10, 20];
  static const List<int> _bills = [50, 100, 200, 500, 1000];
  static const List<int> _allDenoms = [1000, 500, 200, 100, 50, 20, 10, 5, 1];

  final Map<int, int> _tapCounts = {};

  void _addDenom(int denom) {
    setState(() {
      _tapCounts[denom] = (_tapCounts[denom] ?? 0) + 1;
    });
    widget.onChanged(widget.value + denom);
  }

  void _removeOneDenom(int denom) {
    final cur = _tapCounts[denom] ?? 0;
    if (cur <= 0) return;
    setState(() {
      if (cur == 1) {
        _tapCounts.remove(denom);
      } else {
        _tapCounts[denom] = cur - 1;
      }
    });
    final next = (widget.value - denom).clamp(0.0, double.infinity);
    widget.onChanged(next);
  }

  void _removeAllDenom(int denom) {
    final cur = _tapCounts[denom] ?? 0;
    if (cur <= 0) return;
    final sub = denom * cur;
    setState(() {
      _tapCounts.remove(denom);
    });
    final next = (widget.value - sub).clamp(0.0, double.infinity);
    widget.onChanged(next);
  }

  void _clearAll() {
    setState(() {
      _tapCounts.clear();
    });
    if (widget.onClear != null) {
      widget.onClear!();
    } else if (widget.value > 0) {
      widget.onChanged(0);
    }
  }

  Future<void> _openManualDialog() async {
    final sym = activeCurrencySymbol;
    final ctrl = TextEditingController(
      text: widget.value == 0
          ? ''
          : (widget.value == widget.value.roundToDouble()
              ? widget.value.toStringAsFixed(0)
              : widget.value.toStringAsFixed(2)),
    );
    final entered = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF101018),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: widget.accentColor.withOpacity(0.6)),
        ),
        title: Text('ENTER ${widget.label} ($sym)', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            prefixText: '$sym ',
            prefixStyle: TextStyle(color: widget.accentColor, fontSize: 22, fontWeight: FontWeight.w900),
            hintText: '0.00',
            hintStyle: const TextStyle(color: Colors.white24),
          ),
          onSubmitted: (v) {
            final parsed = double.tryParse(v.replaceAll(',', '').trim());
            Navigator.pop(ctx, parsed);
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('CANCEL', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: widget.accentColor, foregroundColor: Colors.white),
            onPressed: () {
              final parsed = double.tryParse(ctrl.text.replaceAll(',', '').trim()) ?? 0.0;
              Navigator.pop(ctx, parsed < 0 ? 0.0 : parsed);
            },
            child: const Text('SET', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (entered != null) {
      setState(() => _tapCounts.clear());
      widget.onChanged(entered);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor;
    final sym = activeCurrencySymbol;
    final activeDenoms = _allDenoms.where((d) => (_tapCounts[d] ?? 0) > 0).toList();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF12121B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(widget.label, style: const TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
              const SizedBox(width: 6),
              const Text('(tap amount to type)', style: TextStyle(color: Colors.white30, fontSize: 10)),
              const Spacer(),
              if (widget.value > 0 || activeDenoms.isNotEmpty)
                InkWell(
                  onTap: _clearAll,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    child: Text('CLEAR', style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.w900)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: _openManualDialog,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF0A0A10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      formatPhp(widget.value),
                      style: TextStyle(
                        color: widget.value > 0 ? Colors.white : Colors.white38,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  Icon(Icons.keyboard_rounded, color: accent.withOpacity(0.8), size: 20),
                ],
              ),
            ),
          ),

          // Live Tapped Bills/Coins Breakdown (Tap a chip to subtract 1×, hold to remove all)
          if (activeDenoms.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: activeDenoms.map((d) {
                final count = _tapCounts[d]!;
                return GestureDetector(
                  onTap: () => _removeOneDenom(d),
                  onLongPress: () => _removeAllDenom(d),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: accent.withOpacity(0.55)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$count× $sym$d',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.close_rounded, color: accent, size: 13),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          const SizedBox(height: 10),
          // Coins Row
          Row(
            children: _coins.map((c) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: c == _coins.last ? 0 : 6),
                  child: _denomBtn('+$sym$c', () => _addDenom(c), const Color(0xFF1A1A26), Colors.white),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          // Bills Row
          Row(
            children: _bills.map((b) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: b == _bills.last ? 0 : 5),
                  child: _denomBtn('+$sym$b', () => _addDenom(b), accent.withOpacity(0.18), accent, border: accent.withOpacity(0.5)),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _denomBtn(String label, VoidCallback onTap, Color bg, Color fg, {Color? border}) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border ?? Colors.white12),
          ),
          child: Text(
            label,
            style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w900),
            maxLines: 1,
            overflow: TextOverflow.visible,
          ),
        ),
      ),
    );
  }
}
