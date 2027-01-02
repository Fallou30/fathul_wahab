import 'package:flutter/material.dart';

import '../data.dart';
import '../dates.dart';
import '../phone.dart';
import 'common.dart';
import 'phone_field.dart';
import 'profile.dart';

/// Le bureau inscrit un membre, avec ou sans e-mail.
class AddMemberDialog extends StatefulWidget {
  const AddMemberDialog({super.key});

  @override
  State<AddMemberDialog> createState() => _AddMemberDialogState();
}

class _AddMemberDialogState extends State<AddMemberDialog> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final phone = TextEditingController();
  final area = TextEditingController();
  final email = TextEditingController();
  String dialCode = '+221';
  String gender = '';
  bool consent = false, busy = false;

  @override
  void dispose() {
    for (final c in [name, phone, area, email]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    final ok = await guard(
        context,
        () async {
          final added = await db.functions.invoke('members', body: {
            'action': 'add',
            'full_name': name.text.trim(),
            'phone': internationalNumber(dialCode, phone.text),
            'neighbourhood': area.text.trim(),
            'email': email.text.trim(),
          });
          if (gender.isNotEmpty) {
            await db.rpc('set_gender',
                params: {'member': (added.data as Map)['id'], 'value': gender});
          }
        });
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
      appBar: AppBar(title: Text(t.addMember)),
      body: Form(
        key: form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
            controller: name,
            decoration: InputDecoration(labelText: t.fullName),
            validator: (v) => (v ?? '').trim().length < 2 ? t.required : null,
          ),
          const SizedBox(height: 12),
          PhoneField(code: dialCode, number: phone, onCode: (v) => setState(() => dialCode = v)),
          const SizedBox(height: 12),
          TextFormField(
              controller: area, decoration: InputDecoration(labelText: t.neighbourhood)),
          const SizedBox(height: 12),
          GenderField(gender, onChanged: (v) => setState(() => gender = v)),
          const SizedBox(height: 12),
          TextFormField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(labelText: t.emailOptional),
            validator: (v) {
              final s = (v ?? '').trim();
              return s.isEmpty || s.contains('@') ? null : t.badEmail;
            },
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(t.memberConsent),
            value: consent,
            onChanged: (v) => setState(() => consent = v ?? false),
          ),
          FilledButton(onPressed: busy || !consent ? null : submit, child: Text(t.add)),
        ]),
      ),
    );
  }
}

/// Le bureau règle, et au besoin fixe, la disponibilité d'un membre pour accueillir.
class HostingDialog extends StatefulWidget {
  const HostingDialog(this.member, {super.key});
  final Profile member;

  @override
  State<HostingDialog> createState() => _HostingDialogState();
}

class _HostingDialogState extends State<HostingDialog> {
  final address = TextEditingController();
  final blocked = <int>{};
  bool available = true, locked = false, ready = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final rows = await db.rpc('get_hosting', params: {'member': widget.member.id}) as List;
      if (rows.isNotEmpty) {
        final row = rows.first as Map;
        available = row['available'] as bool;
        locked = row['locked'] as bool;
        address.text = row['address'] as String;
        blocked.addAll(List<int>.from(row['blocked_months'] as List));
      }
      if (address.text.isEmpty) address.text = widget.member.neighbourhood;
      if (mounted) setState(() => ready = true);
    } catch (e) {
      debugPrint('$e');
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    return AlertDialog(
      title: Text(widget.member.fullName),
      content: !ready
          ? const LinearProgressIndicator()
          : SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(t.canHost),
                    value: available,
                    onChanged: (v) => setState(() => available = v),
                  ),
                  TextField(
                      controller: address, decoration: InputDecoration(labelText: t.address)),
                  const SizedBox(height: 12),
                  Text(t.blockedMonths),
                  Wrap(spacing: 8, children: [
                    for (var m = 1; m <= 12; m++)
                      FilterChip(
                        label: Text(monthName(m, lang)),
                        selected: blocked.contains(m),
                        onSelected: (v) =>
                            setState(() => v ? blocked.add(m) : blocked.remove(m)),
                      ),
                  ]),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(t.lockHosting),
                    value: locked,
                    onChanged: (v) => setState(() => locked = v),
                  ),
                ]),
              ),
            ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        FilledButton(
          onPressed: !ready
              ? null
              : () async {
                  final ok = await guard(
                      context,
                      () => db.rpc('set_hosting', params: {
                            'member': widget.member.id,
                            'is_available': available,
                            'months': blocked.toList()..sort(),
                            'host_address': address.text.trim(),
                            'is_locked': locked,
                          }));
                  if (ok && context.mounted) Navigator.pop(context);
                },
          child: Text(t.save),
        ),
      ],
    );
  }
}
