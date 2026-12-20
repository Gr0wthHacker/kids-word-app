import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

const _numberWords = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine'];

/// Shows the parent gate. Resolves true only when an adult follows the written instruction.
/// Pre-readers cannot pass it: the instruction is written, never spoken, and the pad is shuffled.
Future<bool> showParentGate(BuildContext context, {Random? random, DateTime Function()? clock}) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (_) => ParentGate(random: random ?? Random(), clock: clock ?? DateTime.now),
  );
  return ok ?? false;
}

class ParentGate extends StatefulWidget {
  const ParentGate({super.key, required this.random, required this.clock});
  final Random random;
  final DateTime Function() clock;

  /// Lockout shared across openings, so closing and reopening does not reset it.
  static DateTime? lockedUntil;
  static int failures = 0;

  @override
  State<ParentGate> createState() => ParentGateState();
}

class ParentGateState extends State<ParentGate> {
  late List<int> code;
  late List<int> pad;
  final List<int> entered = [];

  @override
  void initState() {
    super.initState();
    _newCode();
  }

  void _newCode() {
    final r = widget.random;
    final digits = List.generate(9, (i) => i + 1)..shuffle(r);
    code = digits.take(3).toList();
    pad = List.generate(9, (i) => i + 1)..shuffle(r);
    entered.clear();
  }

  bool get locked {
    final u = ParentGate.lockedUntil;
    return u != null && widget.clock().isBefore(u);
  }

  void _tap(int d) {
    if (locked) return;
    setState(() => entered.add(d));
    if (entered.length < code.length) return;
    if (entered.join() == code.join()) {
      ParentGate.failures = 0;
      Navigator.of(context).pop(true);
      return;
    }
    ParentGate.failures++;
    if (ParentGate.failures >= 3) {
      ParentGate.failures = 0;
      ParentGate.lockedUntil = widget.clock().add(const Duration(seconds: 30));
    }
    setState(_newCode);
  }

  @override
  Widget build(BuildContext context) {
    final instruction = 'Tap ${_numberWords[code[0]]}, then ${_numberWords[code[1]]}, then ${_numberWords[code[2]]}';
    return Dialog(
      backgroundColor: LarkColors.paper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.lock_rounded, color: LarkColors.inkSoft),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('For grown-ups', overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (locked)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Too many tries. Please wait 30 seconds.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18),
                  ),
                )
              else ...[
                Text(
                  instruction,
                  key: const Key('gate-instruction'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          i < entered.length ? Icons.circle : Icons.circle_outlined,
                          size: 14,
                          color: LarkColors.inkSoft,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.count(
                  shrinkWrap: true,
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (final d in pad)
                      ElevatedButton(
                        key: Key('gate-$d'),
                        onPressed: () => _tap(d),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: LarkColors.ink),
                        child: Text('$d', style: const TextStyle(fontSize: 26)),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
