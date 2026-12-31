import 'package:flutter/material.dart';

import '../data.dart';
import '../phone.dart';
import 'common.dart';

/// Indicatif + numéro. [code] vide signifie « autre pays ».
class PhoneField extends StatelessWidget {
  const PhoneField(
      {super.key, required this.code, required this.number, required this.onCode});
  final String code;
  final TextEditingController number;
  final ValueChanged<String> onCode;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    return Column(children: [
      DropdownButtonFormField<String>(
        initialValue: code,
        isExpanded: true,
        decoration: InputDecoration(labelText: t.country),
        items: [
          for (final c in countries)
            DropdownMenuItem(value: c.code, child: Text('${c.name(lang)} (${c.code})')),
          DropdownMenuItem(value: '', child: Text(t.otherCountry)),
        ],
        onChanged: (v) => onCode(v!),
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: number,
        keyboardType: TextInputType.phone,
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(
          labelText: t.phone,
          prefixText: code.isEmpty ? null : '$code ',
          helperText: code.isEmpty ? t.otherCountryHelp : null,
        ),
        validator: (v) {
          if (v == null || v.trim().isEmpty) return t.required;
          return internationalNumber(code, v) == null ? t.badPhone : null;
        },
      ),
    ]);
  }
}

/// Dans les réglages : corriger son numéro.
class MyPhoneCard extends StatefulWidget {
  const MyPhoneCard(this.current, {super.key});
  final String current;

  @override
  State<MyPhoneCard> createState() => _MyPhoneCardState();
}

class _MyPhoneCardState extends State<MyPhoneCard> {
  final form = GlobalKey<FormState>();
  late String code = splitNumber(widget.current).$1;
  late final number = TextEditingController(text: splitNumber(widget.current).$2);

  @override
  void dispose() {
    number.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Form(
          key: form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PhoneField(code: code, number: number, onCode: (v) => setState(() => code = v)),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () async {
                if (!form.currentState!.validate()) return;
                final messenger = ScaffoldMessenger.of(context);
                final saved = t.saved;
                final ok = await guard(
                    context,
                    () => db.from('profiles').update({
                          'phone': internationalNumber(code, number.text),
                        }).eq('id', db.auth.currentUser!.id));
                if (ok) messenger.showSnackBar(SnackBar(content: Text(saved)));
              },
              child: Text(t.save),
            ),
          ]),
        ),
      ),
    );
  }
}
