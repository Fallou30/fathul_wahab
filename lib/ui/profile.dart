import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data.dart';
import '../file_provider.dart';
import '../files.dart';
import 'common.dart';

/// Photo d'un membre, ou son initiale.
class Avatar extends ConsumerWidget {
  const Avatar(this.path, this.name, {super.key, this.radius = 20});
  final String? path;
  final String name;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes =
        path == null ? null : ref.watch(fileProvider(('avatars', path!))).valueOrNull;
    final circle = CircleAvatar(
      radius: radius,
      backgroundImage: bytes == null ? null : MemoryImage(bytes),
      child: bytes != null || name.isEmpty ? null : Text(name.substring(0, 1).toUpperCase()),
    );
    if (bytes == null) return circle;
    return GestureDetector(onTap: () => showPhoto(context, bytes, name), child: circle);
  }
}

/// Comme sur WhatsApp : la photo en grand, puis en plein écran (avec zoom).
void showPhoto(BuildContext context, Uint8List bytes, String name) {
  showDialog<void>(
    context: context,
    builder: (dialog) => Dialog(
      clipBehavior: Clip.antiAlias,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(padding: const EdgeInsets.all(12), child: Text(name)),
        GestureDetector(
          onTap: () => Navigator.of(dialog).push(MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                    backgroundColor: Colors.black,
                    appBar: AppBar(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        title: Text(name)),
                    body: Center(child: InteractiveViewer(child: Image.memory(bytes))),
                  ))),
          child: AspectRatio(aspectRatio: 1, child: Image.memory(bytes, fit: BoxFit.cover)),
        ),
      ]),
    ),
  );
}

/// Image réduite par le téléphone avant l'envoi.
Future<XFile?> pickPhoto() => ImagePicker()
    .pickImage(source: ImageSource.gallery, maxWidth: 512, maxHeight: 512, imageQuality: 70);

Future<void> uploadPhoto(XFile file) async {
  final id = db.auth.currentUser!.id;
  final path = '$id/${DateTime.now().millisecondsSinceEpoch}.jpg';
  final bytes = await file.readAsBytes();
  await keepFile('avatars', path, bytes);
  await db.storage.from('avatars').uploadBinary(path, bytes,
      fileOptions: FileOptions(contentType: file.mimeType ?? 'image/jpeg'));
  await db.from('profiles').update({'photo_path': path}).eq('id', id);
}

/// Dans les réglages : photo, nom, quartier, numéro visible.
class MyProfileCard extends ConsumerStatefulWidget {
  const MyProfileCard(this.me, {super.key});
  final Profile me;

  @override
  ConsumerState<MyProfileCard> createState() => _MyProfileCardState();
}

class _MyProfileCardState extends ConsumerState<MyProfileCard> {
  late final name = TextEditingController(text: widget.me.fullName);
  late final area = TextEditingController(text: widget.me.neighbourhood);
  late final phone = TextEditingController(text: widget.me.phone);

  @override
  void dispose() {
    name.dispose();
    area.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    await guard(context, action);
    if (mounted) ref.invalidate(profileProvider);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final me = widget.me;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Avatar(me.photoPath, me.fullName, radius: 44)),
          TextButton.icon(
            icon: const Icon(Icons.photo_camera),
            label: Text(t.photo),
            onPressed: () => run(() async {
              final file = await pickPhoto();
              if (file != null) await uploadPhoto(file);
            }),
          ),
          TextField(controller: name, decoration: InputDecoration(labelText: t.fullName)),
          const SizedBox(height: 12),
          TextField(controller: area, decoration: InputDecoration(labelText: t.neighbourhood)),
          TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: t.phone)),
          const SizedBox(height: 12),
          GenderField(me.gender,
              onChanged: (v) =>
                  run(() => db.from('profiles').update({'gender': v}).eq('id', me.id))),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t.phoneVisible),
            value: me.phoneVisible,
            onChanged: (v) => run(
                () => db.from('profiles').update({'phone_visible': v}).eq('id', me.id)),
          ),
          OutlinedButton(
            onPressed: () async {
              if (name.text.trim().length < 2) return;
              final messenger = ScaffoldMessenger.of(context);
              final saved = t.saved;
              final ok = await guard(
                  context,
                  () => db.from('profiles').update({
                        'full_name': name.text.trim(),
                        'neighbourhood': area.text.trim(),
                        'phone': phone.text.trim(),
                      }).eq('id', me.id));
              if (ok) messenger.showSnackBar(SnackBar(content: Text(saved)));
              if (mounted) ref.invalidate(profileProvider);
            },
            child: Text(t.save),
          ),
        ]),
      ),
    );
  }
}

/// Demande confirmation avant une action définitive.
Future<bool> confirmAction(BuildContext context, String title) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: Text(context.t.irreversible),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, false), child: Text(context.t.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(dialog, true), child: Text(context.t.confirm)),
        ],
      ),
    ) ??
    false;

Future<void> deleteMyAccount(BuildContext context) async {
  if (!await confirmAction(context, context.t.deleteAccount) || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final lastAdmin = context.t.lastSuperAdmin;
  final failed = context.t.error;
  try {
    await db.rpc('delete_my_account');
    await db.auth.signOut();
  } catch (e) {
    debugPrint('$e');
    messenger.showSnackBar(SnackBar(
        content: Text('$e'.contains('last_super_admin') ? lastAdmin : failed)));
  }
}

class GenderField extends StatelessWidget {
  const GenderField(this.value, {super.key, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        initialValue: value.isEmpty ? null : value,
        decoration: InputDecoration(labelText: context.t.gender),
        items: [
          DropdownMenuItem(value: 'm', child: Text(context.t.male)),
          DropdownMenuItem(value: 'f', child: Text(context.t.female)),
        ],
        onChanged: (v) => onChanged(v!),
      );
}
