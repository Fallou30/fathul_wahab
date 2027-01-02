import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import 'cells.dart';
import 'common.dart';
import 'edit_member.dart';
import 'member_admin.dart';
import 'profile.dart';

class MembersTab extends ConsumerStatefulWidget {
  const MembersTab({super.key});

  @override
  ConsumerState<MembersTab> createState() => _MembersTabState();
}

class _MembersTabState extends ConsumerState<MembersTab> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final me = ref.watch(profileProvider).valueOrNull;
    final admin = me?.can('manage_members') ?? false;
    final full = admin || (me?.has('dieuwrigne') ?? false);
    final provider = full ? allProfilesProvider : directoryProvider;
    final planner = (me?.can('manage_planning') ?? false) ||
        (ref.watch(commissionsProvider).valueOrNull ?? const <Commission>[]).any(
            (c) => c.key == 'organisation' && const ['head', 'deputy'].contains(c.roles[me?.id]));
    final cells = ref.watch(cellsProvider).valueOrNull ?? const <Cell>[];

    Future<void> decide(Profile p, String status, [String? reason]) async {
      await guard(
          context,
          () => db.rpc('decide_membership',
              params: {'member': p.id, 'new_status': status, 'reason': reason}));
      ref.invalidate(provider);
    }

    Future<void> reject(Profile p) async {
      final reason = await askText(context, t.reason);
      if (reason != null) await decide(p, 'rejected', reason);
    }

    Widget request(Profile p) => Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Avatar(p.photoPath, p.fullName),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(p.fullName, style: Theme.of(context).textTheme.titleMedium)),
              ]),
              for (final c in cells)
                if (c.id == p.wantedCell) Text('${t.wantedCell} : ${c.name}'),
              Text('${p.phone} · ${p.neighbourhood}'),
              Text(p.email),
              OverflowBar(alignment: MainAxisAlignment.end, spacing: 8, children: [
                TextButton(onPressed: () => reject(p), child: Text(t.reject)),
                FilledButton(onPressed: () => decide(p, 'accepted'), child: Text(t.accept)),
              ]),
            ]),
          ),
        );

    Widget row(Profile p) {
      final superAdmin = me?.isSuperAdmin ?? false;
      final manageable = admin && p.id != me!.id && (!p.isSuperAdmin || superAdmin);
      // Le super admin peut aussi se donner un rôle à lui-même.
      final editable = manageable || (superAdmin && p.accepted);
      return ListTile(
        leading: Avatar(p.photoPath, p.fullName),
        title: Text(p.fullName),
        subtitle: Text([
          p.neighbourhood,
          p.phone,
          if (full && p.email.isEmpty) t.noAccount,
          if (p.adminTitle != null) p.adminTitle!,
          if (p.status == 'suspended') t.suspendedTitle,
        ].where((s) => s.isNotEmpty).join(' · ')),
        trailing: !(editable || planner && p.accepted)
            ? null
            : PopupMenuButton<String>(
                onSelected: (action) async {
                  if (action == 'rights') {
                    await showDialog<void>(context: context, builder: (_) => RightsDialog(p));
                    ref.invalidate(provider);
                    ref.invalidate(profileProvider);
                  } else if (action == 'cell') {
                    await chooseCell(context, ref, p);
                    ref.invalidate(provider);
                  } else if (action == 'm' || action == 'f') {
                    await guard(
                        context,
                        () => db.rpc('set_gender', params: {'member': p.id, 'value': action}));
                    ref.invalidate(provider);
                  } else if (action == 'hosting') {
                    await showDialog<void>(context: context, builder: (_) => HostingDialog(p));
                  } else if (action == 'email') {
                    final email = await askText(context, t.email);
                    if (email == null || !context.mounted) return;
                    await guard(
                        context,
                        () => db.functions.invoke('members',
                            body: {'action': 'email', 'member': p.id, 'email': email}));
                    ref.invalidate(provider);
                  } else if (action == 'edit') {
                    await Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => EditMemberPage(p)));
                    ref.invalidate(provider);
                  } else if (action == 'delete') {
                    if (!await confirmAction(context, '${t.deleteMember} : ${p.fullName}') ||
                        !context.mounted) {
                      return;
                    }
                    await guard(context, () => db.rpc('delete_member', params: {'member': p.id}));
                    ref.invalidate(provider);
                  } else {
                    await decide(p, action);
                  }
                },
                itemBuilder: (_) => [
                  if (manageable && p.accepted)
                    PopupMenuItem(value: 'suspended', child: Text(t.suspend)),
                  if (manageable && !p.accepted)
                    PopupMenuItem(value: 'accepted', child: Text(t.reactivate)),
                  if (admin && p.accepted) PopupMenuItem(value: 'cell', child: Text(t.cell)),
                  if (admin && (!p.isSuperAdmin || p.id == me?.id))
                    PopupMenuItem(value: 'edit', child: Text(t.editProfile)),
                  if (p.accepted && superAdmin)
                    PopupMenuItem(value: 'rights', child: Text(t.adminRights)),
                  if (planner && p.accepted)
                    PopupMenuItem(value: 'hosting', child: Text(t.hostingAdmin)),
                  if (admin && p.accepted && p.email.isEmpty)
                    PopupMenuItem(value: 'email', child: Text(t.giveEmail)),
                  if (manageable) PopupMenuItem(value: 'delete', child: Text(t.deleteMember)),
                ],
              ),
      );
    }

    return Loaded<List<Profile>>(
      ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      (all) {
        final pending = all.where((p) => p.status == 'pending').toList();
        final others = all
            .where((p) => p.status == 'accepted' || p.status == 'suspended')
            .where((p) => p.fullName.toLowerCase().contains(query.toLowerCase()))
            .toList();
        final head = <Widget>[
          if (admin) ...[
            FilledButton.icon(
              icon: const Icon(Icons.person_add),
              label: Text(t.addMember),
              onPressed: () async {
                final added = await Navigator.of(context).push(MaterialPageRoute<bool>(
                    builder: (_) => const AddMemberDialog()));
                if (added == true) {
                  ref.invalidate(provider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(context.t.memberAdded)));
                  }
                }
              },
            ),
            const SizedBox(height: 12),
            Text(t.requests, style: Theme.of(context).textTheme.titleMedium),
            if (pending.isEmpty) Padding(padding: const EdgeInsets.all(8), child: Text(t.noRequests)),
            ...pending.map(request),
            const Divider(),
          ],
          TextField(
            decoration: InputDecoration(labelText: t.search, prefixIcon: const Icon(Icons.search)),
            onChanged: (v) => setState(() => query = v),
          ),
        ];
        return RefreshIndicator(
          onRefresh: () async => ref.refresh(provider.future),
          // Liste construite à la demande : reste fluide avec plus de 500 membres.
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: head.length + others.length,
            itemBuilder: (_, i) => i < head.length ? head[i] : row(others[i - head.length]),
          ),
        );
      },
    );
  }
}

/// Boîte de saisie d'un texte ; renvoie null si l'on annule.
Future<String?> askText(BuildContext context, String label, {String initial = ''}) {
  var value = initial;
  return showDialog<String>(
    context: context,
    builder: (dialog) => AlertDialog(
      content: TextFormField(
        initialValue: initial,
        autofocus: true,
        decoration: InputDecoration(labelText: label),
        onChanged: (v) => value = v,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialog), child: Text(context.t.cancel)),
        FilledButton(
            onPressed: () => Navigator.pop(dialog, value.trim()), child: Text(context.t.confirm)),
      ],
    ),
  );
}

class RightsDialog extends StatefulWidget {
  const RightsDialog(this.member, {super.key});
  final Profile member;

  @override
  State<RightsDialog> createState() => _RightsDialogState();
}

class _RightsDialogState extends State<RightsDialog> {
  late final title = TextEditingController(text: widget.member.adminTitle);
  late final rights = widget.member.permissions.toSet();
  late final duties = widget.member.duties.toSet();

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final labels = {
      'manage_members': t.manageMembers,
      'manage_commissions': t.manageCommissions,
      'manage_announcements': t.manageAnnouncements,
      'manage_planning': t.managePlanning,
      'manage_tasks': t.manageTasks,
    };
    return AlertDialog(
      title: Text(widget.member.fullName),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: InputDecoration(labelText: t.adminTitle)),
          for (final e in labels.entries)
            CheckboxListTile(
              value: rights.contains(e.key),
              title: Text(e.value),
              onChanged: (v) => setState(
                  () => v == true ? rights.add(e.key) : rights.remove(e.key)),
            ),
          const Divider(),
          for (final e in dutyLabels(context).entries)
            CheckboxListTile(
              value: duties.contains(e.key),
              title: Text(e.value),
              onChanged: (v) => setState(
                  () => v == true ? duties.add(e.key) : duties.remove(e.key)),
            ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t.cancel)),
        FilledButton(
          onPressed: () async {
            final ok = await guard(context, () async {
              await db.rpc('set_admin', params: {
                'member': widget.member.id,
                'title': title.text,
                'perms': rights.toList(),
              });
              await db.rpc('set_duties', params: {
                'member': widget.member.id,
                'new_duties': duties.toList(),
              });
            });
            if (ok && context.mounted) Navigator.pop(context);
          },
          child: Text(t.confirm),
        ),
      ],
    );
  }
}
