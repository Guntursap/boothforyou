import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/special/anniversary.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/providers/app_providers.dart';
import '../../l10n/strings.dart';
import 'widgets/basic_rows.dart';
import 'widgets/settings_group.dart';

/// Mode Spesial: tanggal jadian, PIN, pesan untuk pacar, kunci lagi.
class SpecialModeScreen extends ConsumerWidget {
  const SpecialModeScreen({super.key});

  String _dateLabel(BuildContext context, DateTime? date) {
    if (date == null) return tr(context, 'anniversaryNotSet');
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year}';
  }

  Future<void> _pickDate(BuildContext context, WidgetRef ref) async {
    final current = ref.read(specialAnniversaryProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    final prefs = ref.read(prefsServiceProvider);
    await prefs.setSpecialAnniversary(formatIsoDay(picked));
    ref.read(specialAnniversaryProvider.notifier).value = dayOnly(picked);
  }

  Future<void> _editPin(BuildContext context, WidgetRef ref) async {
    final current = ref.read(specialPinProvider);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => _PinDialog(initial: current),
    );
    if (result == null) return;
    final prefs = ref.read(prefsServiceProvider);
    await prefs.setSpecialPin(result);
    ref.read(specialPinProvider.notifier).value = result;
  }

  Future<void> _editMessage(BuildContext context, WidgetRef ref) async {
    final current = ref.read(specialMessageProvider);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => _MessageDialog(initial: current),
    );
    if (result == null) return;
    final prefs = ref.read(prefsServiceProvider);
    await prefs.setSpecialMessage(result);
    ref.read(specialMessageProvider.notifier).value = result;
  }

  Future<void> _lockAgain(WidgetRef ref) async {
    final prefs = ref.read(prefsServiceProvider);
    await prefs.setSpecialUnlocked(false);
    ref.read(specialUnlockedProvider.notifier).value = false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = ref.watch(specialAnniversaryProvider);
    final pin = ref.watch(specialPinProvider);
    final message = ref.watch(specialMessageProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'specialMode'))),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.pad),
        children: [
          SettingsGroup(
            title: tr(context, 'specialMode'),
            children: [
              SettingsNavRow(
                icon: Icons.favorite_border,
                title: tr(context, 'anniversaryDate'),
                subtitle: _dateLabel(context, date),
                onTap: () => _pickDate(context, ref),
              ),
              if (date != null)
                SettingsValueRow(
                  icon: Icons.timelapse,
                  title: tr(context, 'daysTogetherLabel'),
                  value: '${daysTogether(date, DateTime.now())}',
                ),
              SettingsNavRow(
                icon: Icons.pin_outlined,
                title: tr(context, 'specialPin'),
                subtitle: pin.isEmpty
                    ? tr(context, 'anniversaryNotSet')
                    : '••••',
                onTap: () => _editPin(context, ref),
              ),
              SettingsNavRow(
                icon: Icons.edit_note_outlined,
                title: tr(context, 'specialMessage'),
                subtitle: message.isEmpty
                    ? tr(context, 'anniversaryNotSet')
                    : message,
                onTap: () => _editMessage(context, ref),
              ),
              SettingsNavRow(
                icon: Icons.lock_outline,
                title: tr(context, 'lockAgain'),
                onTap: () => _lockAgain(ref),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PinDialog extends StatefulWidget {
  final String initial;
  const _PinDialog({required this.initial});

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  late final TextEditingController _c;
  bool _valid = false;

  @override
  void initState() {
    super.initState();
    _c = TextEditingController(text: widget.initial);
    _valid = RegExp(r'^\d{4}$').hasMatch(widget.initial);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr(context, 'specialPin')),
      content: TextField(
        controller: _c,
        autofocus: true,
        keyboardType: TextInputType.number,
        maxLength: 4,
        obscureText: true,
        onChanged: (v) => setState(() => _valid = RegExp(r'^\d{4}$').hasMatch(v)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'cancel')),
        ),
        TextButton(
          onPressed:
              _valid ? () => Navigator.pop(context, _c.text) : null,
          child: Text(tr(context, 'save')),
        ),
      ],
    );
  }
}

class _MessageDialog extends StatefulWidget {
  final String initial;
  const _MessageDialog({required this.initial});

  @override
  State<_MessageDialog> createState() => _MessageDialogState();
}

class _MessageDialogState extends State<_MessageDialog> {
  late final TextEditingController _c;

  @override
  void initState() {
    super.initState();
    _c = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr(context, 'specialMessage')),
      content: TextField(
        controller: _c,
        autofocus: true,
        maxLines: 3,
        maxLength: 200,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'cancel')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _c.text),
          child: Text(tr(context, 'save')),
        ),
      ],
    );
  }
}
