import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/special/anniversary.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/providers/app_providers.dart';
import '../../l10n/strings.dart';

/// Sheet kunci Mode Spesial. Benar → `pop(true)` setelah pesan tampil.
Future<bool> showSpecialLockSheet(BuildContext context, WidgetRef ref) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _SpecialLockBody(ref: ref),
  );
  return r ?? false;
}

class _SpecialLockBody extends StatefulWidget {
  final WidgetRef ref;
  const _SpecialLockBody({required this.ref});

  @override
  State<_SpecialLockBody> createState() => _SpecialLockBodyState();
}

class _SpecialLockBodyState extends State<_SpecialLockBody> {
  final _c = TextEditingController();
  bool _wrong = false;
  bool _unlocked = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ref = widget.ref;
    final ok = matchesSpecialKey(
      input: _c.text,
      pin: ref.read(specialPinProvider),
      anniversary: ref.read(specialAnniversaryProvider),
    );
    if (!ok) {
      setState(() => _wrong = true);
      return;
    }
    await ref.read(prefsServiceProvider).setSpecialUnlocked(true);
    ref.read(specialUnlockedProvider.notifier).value = true;
    if (!mounted) return;
    setState(() => _unlocked = true);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final message = widget.ref.watch(specialMessageProvider);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppTokens.pad,
          AppTokens.gap,
          AppTokens.pad,
          AppTokens.pad + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: AnimatedSwitcher(
          duration: AppTokens.motionBase,
          child: _unlocked
              ? Column(
                  key: const ValueKey('specialUnlocked'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.favorite, size: 32, color: scheme.primary),
                    const SizedBox(height: AppTokens.gap),
                    Text(
                      message.trim().isEmpty
                          ? tr(context, 'specialLockedDefaultMessage')
                          : message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: AppTokens.fontSection),
                    ),
                    const SizedBox(height: AppTokens.gapL),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(tr(context, 'close')),
                    ),
                  ],
                )
              : Column(
                  key: const ValueKey('specialLocked'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.favorite, size: 32, color: scheme.primary),
                    const SizedBox(height: AppTokens.gap),
                    Text(
                      tr(context, 'specialLockedTitle'),
                      style: const TextStyle(
                        fontSize: AppTokens.fontSection,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppTokens.gapS),
                    Text(
                      tr(context, 'specialLockedHint'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppTokens.fontMeta,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppTokens.gapL),
                    TextField(
                      key: const ValueKey('specialKeyField'),
                      controller: _c,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      textAlign: TextAlign.center,
                      obscureText: true,
                      onSubmitted: (_) => _submit(),
                      onChanged: (_) {
                        if (_wrong) setState(() => _wrong = false);
                      },
                    ),
                    if (_wrong)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppTokens.gap),
                        child: Text(
                          tr(context, 'wrongKey'),
                          style: TextStyle(fontSize: AppTokens.fontMeta, color: scheme.error),
                        ),
                      ),
                    const SizedBox(height: AppTokens.gap),
                    FilledButton(
                      key: const ValueKey('specialUnlockButton'),
                      onPressed: _submit,
                      child: Text(tr(context, 'unlock')),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
