import 'package:flutter/material.dart';

import '../data.dart';
import 'common.dart';
import 'profile.dart';

/// Un admin corrige les informations personnelles d'un membre.
class EditMemberPage extends StatefulWidget {
  const EditMemberPage(this.member, {super.key});
  final Profile member;

  @override
  State<EditMemberPage> createState() => _EditMemberPageState();
}

class _EditMemberPageState extends State<EditMemberPage> {
  late final name = TextEditingController(text: widget.member.fullName);
  late final phone = TextEditingController(text: widget.member.phone);
  late final area = TextEditingController(text: widget.member.neighbourhood);
  late String gender = widget.member.gender;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    area.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final ok = await guard(
        context,
        () => db.rpc('admin_update_profile', params: {
              'p_member': widget.member.id,
              'p_full_name': name.text,
              'p_phone': phone.text,
              'p_neighbourhood': area.text,
              'p_gender': gender,
            }));
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
      appBar: AppBar(title: Text(t.editProfile)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: name, decoration: InputDecoration(labelText: t.fullName)),
        TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: t.phone)),
        TextField(controller: area, decoration: InputDecoration(labelText: t.neighbourhood)),
        GenderField(gender, onChanged: (v) => setState(() => gender = v)),
        const SizedBox(height: 24),
        FilledButton(onPressed: save, child: Text(t.save)),
      ]),
    );
  }
}
