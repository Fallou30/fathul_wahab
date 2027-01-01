import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data.dart';
import '../dates.dart';
import 'categories.dart';
import 'commissions_screen.dart';
import 'common.dart';
import 'profile.dart';

typedef Task = Map<String, dynamic>;

final tasksProvider = FutureProvider.autoDispose<List<Task>>((ref) async {
  return db
      .from('tasks')
      .select('*, task_assignees(member_id, status)')
      .order('due', ascending: true)
      .limit(200);
});

/// Mon avancement sur une tâche, ou null si elle ne m'est pas confiée.
String? myStatus(Task task, String? me) {
  for (final a in (task['task_assignees'] ?? const []) as List) {
    if (a['member_id'] == me) return a['status'] as String;
  }
  return null;
}

bool isLate(Task task) =>
    task['due'] != null && (task['due'] as String).compareTo(isoDay(DateTime.now())) < 0;

Map<String, String> statusLabels(BuildContext context) => {
      'todo': context.t.todo,
      'doing': context.t.doing,
      'done': context.t.done,
      'validated': context.t.validated,
    };

/// Sur l'accueil : ce qu'il me reste à faire, les retards en tête.
class MyTasksCard extends ConsumerWidget {
  const MyTasksCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final me = ref.watch(profileProvider).valueOrNull?.id;
    final open = (ref.watch(tasksProvider).valueOrNull ?? const <Task>[])
        .where((task) => const ['todo', 'doing'].contains(myStatus(task, me)))
        .toList();
    // Rien à faire : rien à montrer. La gestion des tâches est dans les réglages.
    if (open.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t.myTasks, style: Theme.of(context).textTheme.titleMedium),
      for (final task in open.take(5))
        Card(
          child: ListTile(
            title: Text(task['title'] as String),
            subtitle: task['due'] == null
                ? null
                : Text(
                    '${isLate(task) ? '${t.late} · ' : ''}'
                    '${formatDay(DateTime.parse(task['due'] as String), lang)}',
                    style: isLate(task)
                        ? TextStyle(color: Theme.of(context).colorScheme.error)
                        : null),
          ),
        ),
      OutlinedButton.icon(
        icon: const Icon(Icons.checklist),
        label: Text(t.allTasks),
        onPressed: () async {
          await Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (c) => Scaffold(appBar: AppBar(title: Text(c.t.tasks)), body: const TasksList())));
          ref.invalidate(tasksProvider);
        },
      ),
    ]);
  }
}

class TasksList extends ConsumerWidget {
  const TasksList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final me = ref.watch(profileProvider).valueOrNull;
    final manager = (me?.can('manage_tasks') ?? false) || (me?.has('dieuwrigne') ?? false);
    final commissions = ref.watch(commissionsProvider).valueOrNull ?? const <Commission>[];
    final cells = ref.watch(cellsProvider).valueOrNull ?? const <Cell>[];
    final creator = manager ||
        commissions.any((c) => const ['head', 'deputy'].contains(c.roles[me?.id])) ||
        cells.any((c) => c.leaderId == me?.id);
    final names = {
      for (final p in ref.watch(directoryProvider).valueOrNull ?? const <Profile>[])
        p.id: p.fullName,
    };
    final labels = statusLabels(context);
    final priorities = {'low': t.low, 'normal': t.normal, 'high': t.high};

    Future<void> run(Future<void> Function() action) async {
      await guard(context, action);
      ref.invalidate(tasksProvider);
    }

    Future<void> setStatus(Task task, String member, String status) => run(() => db.rpc(
        'set_task_status',
        params: {'task': task['id'], 'member': member, 'new_status': status}));

    return Scaffold(
      floatingActionButton: !creator
          ? null
          : FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: Text(t.newTask),
              onPressed: () async {
                await Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const TaskForm()));
                ref.invalidate(tasksProvider);
              },
            ),
      body: Loaded<List<Task>>(
        ref.watch(tasksProvider),
        onRetry: () => ref.invalidate(tasksProvider),
        (tasks) => RefreshIndicator(
          onRefresh: () async => ref.refresh(tasksProvider.future),
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 88), children: [
            if (tasks.isEmpty) Text(t.noTasks),
            for (final task in tasks)
              Builder(builder: (_) {
                final mine = myStatus(task, me?.id);
                final boss = manager || task['created_by'] == me?.id;
                final assignees = (task['task_assignees'] ?? const []) as List;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(task['title'] as String,
                          style: Theme.of(context).textTheme.titleMedium),
                      if ((task['details'] as String).isNotEmpty) Text(task['details'] as String),
                      Text([
                        '${t.priority} : ${priorities[task['priority']]}',
                        if (task['due'] != null)
                          formatDay(DateTime.parse(task['due'] as String), lang),
                        if (isLate(task) && (mine == 'todo' || mine == 'doing')) t.late,
                      ].join(' · ')),
                      if (mine == 'validated') Chip(label: Text(t.validated)),
                      if (mine != null && mine != 'validated')
                        Wrap(spacing: 8, children: [
                          for (final s in const ['todo', 'doing', 'done'])
                            ChoiceChip(
                              label: Text(labels[s]!),
                              selected: mine == s,
                              onSelected: (_) => setStatus(task, me!.id, s),
                            ),
                        ]),
                      if (boss)
                        ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: Text(
                              '${assignees.where((a) => a['status'] == 'done' || a['status'] == 'validated').length} / ${assignees.length} · ${t.done}'),
                          children: [
                            for (final a in assignees)
                              ListTile(
                                title: Text(names[a['member_id']] ?? '…'),
                                subtitle: Text(labels[a['status']]!),
                                trailing: a['status'] == 'done'
                                    ? FilledButton(
                                        onPressed: () => setStatus(
                                            task, a['member_id'] as String, 'validated'),
                                        child: Text(t.approve))
                                    : a['status'] == 'validated'
                                        ? TextButton(
                                            onPressed: () => setStatus(
                                                task, a['member_id'] as String, 'todo'),
                                            child: Text(t.reopen))
                                        : null,
                              ),
                            TextButton.icon(
                              icon: const Icon(Icons.delete_outline),
                              label: Text(t.delete),
                              onPressed: () async {
                                if (await confirmAction(context, t.delete)) {
                                  await run(() =>
                                      db.from('tasks').delete().eq('id', task['id'] as String));
                                }
                              },
                            ),
                          ],
                        ),
                    ]),
                  ),
                );
              }),
          ]),
        ),
      ),
    );
  }
}

class TaskForm extends ConsumerStatefulWidget {
  const TaskForm({super.key});

  @override
  ConsumerState<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends ConsumerState<TaskForm> {
  final title = TextEditingController();
  final details = TextEditingController();
  String priority = 'normal';
  DateTime? due;

  /// « type:identifiant » du destinataire.
  String? target;
  String? memberName;
  bool busy = false;

  @override
  void dispose() {
    title.dispose();
    details.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (title.text.trim().length < 2 || target == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t.required)));
      return;
    }
    setState(() => busy = true);
    final parts = target!.split(':');
    final ok = await guard(
        context,
        () => db.rpc('create_task', params: {
              'title': title.text.trim(),
              'details': details.text.trim(),
              'priority': priority,
              'due': due == null ? null : isoDay(due!),
              'target_kind': parts.first,
              'target': parts.last,
            }));
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = Localizations.localeOf(context).languageCode;
    final me = ref.watch(profileProvider).valueOrNull;
    final manager = (me?.can('manage_tasks') ?? false) || (me?.has('dieuwrigne') ?? false);
    final commissions = (ref.watch(commissionsProvider).valueOrNull ?? const <Commission>[])
        .where((c) => manager || const ['head', 'deputy'].contains(c.roles[me?.id]))
        .toList();
    final cells = (ref.watch(cellsProvider).valueOrNull ?? const <Cell>[])
        .where((c) => manager || c.leaderId == me?.id)
        .toList();
    final categories = manager
        ? ref.watch(categoriesProvider).valueOrNull ?? const <MemberCategory>[]
        : const <MemberCategory>[];
    final mine = <String>{
      for (final c in commissions) ...c.roles.keys,
      for (final m in ref.watch(myCellMembersProvider).valueOrNull ?? const []) m['id'] as String,
    };
    final people = (ref.watch(directoryProvider).valueOrNull ?? const <Profile>[])
        .where((p) => manager || mine.contains(p.id))
        .toList();
    final groups = <(String, String)>[
      for (final c in categories) ('category:${c.id}', '${t.categories} : ${c.name}'),
      for (final c in commissions) ('commission:${c.id}', c.label(lang)),
      for (final c in cells) ('cell:${c.id}', '${t.cell} : ${c.name}'),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(t.newTask)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: title, decoration: InputDecoration(labelText: t.title)),
        const SizedBox(height: 12),
        TextField(
            controller: details,
            minLines: 2,
            maxLines: 6,
            decoration: InputDecoration(labelText: t.details)),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: priority,
          decoration: InputDecoration(labelText: t.priority),
          items: [
            DropdownMenuItem(value: 'low', child: Text(t.low)),
            DropdownMenuItem(value: 'normal', child: Text(t.normal)),
            DropdownMenuItem(value: 'high', child: Text(t.high)),
          ],
          onChanged: (v) => setState(() => priority = v!),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.event),
          label: Text(due == null ? t.dueDate : formatDay(due!, lang)),
          onPressed: () async {
            final now = DateTime.now();
            final day = await showDatePicker(
                context: context,
                initialDate: now,
                firstDate: now,
                lastDate: now.add(const Duration(days: 730)));
            if (day != null && mounted) setState(() => due = day);
          },
        ),
        const SizedBox(height: 24),
        RadioGroup<String>(
          groupValue: target,
          onChanged: (v) => setState(() => target = v),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.assignTo, style: Theme.of(context).textTheme.titleMedium),
              for (final (value, label) in groups)
                RadioListTile<String>(
                  value: value,
                  title: Text(label),
                ),
            ],
          ),
        ),
        OutlinedButton.icon(
          icon: Icon(target?.startsWith('member:') ?? false ? Icons.check : Icons.person_search),
          label: Text((target?.startsWith('member:') ?? false) ? memberName! : t.chooseMember),
          onPressed: () async {
            final choice = await showDialog<(String, String)>(
              context: context,
              builder: (_) => PickMember(people, canChooseRole: false),
            );
            if (choice == null || !mounted) return;
            setState(() {
              target = 'member:${choice.$1}';
              memberName = people.firstWhere((p) => p.id == choice.$1).fullName;
            });
          },
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: busy ? null : save, child: Text(t.save)),
      ]),
    );
  }
}
