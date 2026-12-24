class RoutinePage extends StatefulWidget {
  const RoutinePage({super.key});
  @override
  State<RoutinePage> createState() => _RoutinePageState();
}

class _RoutinePageState extends State<RoutinePage> {
  static const channel = MethodChannel('smart_alarm/routine');
  static const permissionChannel = MethodChannel('smart_alarm/routine_permissions');
  List<Map<String, dynamic>> tasks = [];
  bool notificationAllowed = true;
  bool exactAlarmAllowed = true;
  bool checkingPermissions = true;

  @override
  void initState() {
    super.initState();
    load();
    checkPermissions();
  }

  Future<void> checkPermissions() async {
    try {
      final status = await permissionChannel.invokeMapMethod<String, dynamic>('status');
      if (!mounted || status == null) return;
      setState(() {
        notificationAllowed = status['notifications'] == true;
        exactAlarmAllowed = status['exactAlarms'] == true;
        checkingPermissions = false;
      });
    } catch (_) {
      if (mounted) setState(() => checkingPermissions = false);
    }
  }

  Future<void> requestNotificationPermission() async {
    try { await permissionChannel.invokeMethod('requestNotifications'); } catch (_) {}
    await checkPermissions();
  }

  Future<void> openExactAlarmSettings() async {
    try { await permissionChannel.invokeMethod('openExactAlarmSettings'); } catch (_) {}
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await checkPermissions();
  }

  Future<void> load() async {
    try {
      final raw = await channel.invokeMethod<String>('load') ?? '[]';
      final decoded = (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map)).toList();
      if (mounted) setState(() => tasks = decoded);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load routines: $e')));
    }
  }

  Future<void> save() async {
    try {
      await channel.invokeMethod('save', jsonEncode(tasks));
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Routine could not be scheduled: $e')));
    }
  }

  Future<void> edit([int? index]) async {
    final old = index == null ? null : tasks[index];
    final controller = TextEditingController(text: old?['title'] ?? '');
    var time = TimeOfDay(hour: old?['hour'] ?? 8, minute: old?['minute'] ?? 0);
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
        title: Text(index == null ? 'Add daily task' : 'Edit task'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: controller, textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Task name')),
          TextButton(onPressed: () async {
            final picked = await showTimePicker(context: ctx, initialTime: time);
            if (picked != null) update(() => time = picked);
          }, child: Text('Time: ${time.format(ctx)}')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            if (controller.text.trim().isEmpty) return;
            Navigator.pop(ctx, <String, dynamic>{
              'id': old?['id'] ?? (DateTime.now().millisecondsSinceEpoch % 1000000000 + 1000),
              'title': controller.text.trim(), 'hour': time.hour,
              'minute': time.minute, 'done': false,
            });
          }, child: const Text('Save')),
        ],
      )),
    );
    controller.dispose();
    if (result == null || !mounted) return;
    setState(() {
      if (index == null) { tasks.add(result); } else { tasks[index] = result; }
    });
    await save();
    await checkPermissions();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Daily Routine')),
      floatingActionButton: FloatingActionButton(onPressed: () => edit(),
        child: const Icon(Icons.add)),
      body: Column(children: [
        if (!checkingPermissions && (!notificationAllowed || !exactAlarmAllowed))
          Material(
            color: cs.errorContainer,
            child: Padding(padding: const EdgeInsets.all(12), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Allow permissions for reliable reminders',
                  style: TextStyle(color: cs.onErrorContainer, fontWeight: FontWeight.bold)),
                if (!notificationAllowed) TextButton.icon(
                  onPressed: requestNotificationPermission,
                  icon: const Icon(Icons.notifications_active),
                  label: const Text('Allow notifications')),
                if (!exactAlarmAllowed) TextButton.icon(
                  onPressed: openExactAlarmSettings,
                  icon: const Icon(Icons.alarm),
                  label: const Text('Allow exact alarms')),
              ],
            )),
          ),
        Expanded(child: tasks.isEmpty
          ? const Center(child: Text('No daily routines yet. Tap + to add one.'))
          : ListView.builder(itemCount: tasks.length, itemBuilder: (context, i) {
              final task = tasks[i];
              return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                child: ListTile(
                  leading: Checkbox(value: task['done'] == true, onChanged: (v) async {
                    setState(() => task['done'] = v ?? false);
                    await save();
                  }),
                  title: Text(task['title']?.toString() ?? ''),
                  subtitle: Text(TimeOfDay(hour: task['hour'] ?? 8,
                    minute: task['minute'] ?? 0).format(context)),
                  onTap: () => edit(i),
                  trailing: IconButton(icon: const Icon(Icons.delete_outline),
                    onPressed: () async { setState(() => tasks.removeAt(i)); await save(); }),
                ));
            })),
      ]),
    );
  }
}
