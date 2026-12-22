import 'package:flutter/material.dart';

import '../../services/notification_service.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  final _service = NotificationService.instance;
  bool _loading = true;
  bool _mealAddedNotif = true;
  final Map<String, MealReminderState> _states = {};

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final mealAdded = await _service.getMealAddedNotificationEnabled();
    final map = <String, MealReminderState>{};
    for (final config in NotificationService.reminders) {
      map[config.key] = await _service.getReminderState(config);
    }
    if (!mounted) return;
    setState(() {
      _mealAddedNotif = mealAdded;
      _states
        ..clear()
        ..addAll(map);
      _loading = false;
    });
  }

  Future<void> _toggleReminder(
    MealReminderConfig config,
    bool enabled,
  ) async {
    if (enabled) {
      await _service.requestPermission();
    }
    final current = _states[config.key] ??
        MealReminderState(
          enabled: false,
          time: TimeOfDay(
            hour: config.defaultHour,
            minute: config.defaultMinute,
          ),
        );
    await _service.saveAndApplyReminder(
      config,
      enabled: enabled,
      time: current.time,
    );
    if (!mounted) return;
    setState(() {
      _states[config.key] = MealReminderState(
        enabled: enabled,
        time: current.time,
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          enabled
              ? '${config.title} her gün ${_formatTime(current.time)} için kuruldu.'
              : '${config.title} kapatıldı.',
        ),
      ),
    );
  }

  Future<void> _pickTime(MealReminderConfig config) async {
    final current = _states[config.key] ??
        MealReminderState(
          enabled: false,
          time: TimeOfDay(
            hour: config.defaultHour,
            minute: config.defaultMinute,
          ),
        );
    final picked = await showTimePicker(
      context: context,
      initialTime: current.time,
    );
    if (picked == null) return;

    await _service.requestPermission();
    await _service.saveAndApplyReminder(
      config,
      enabled: true,
      time: picked,
    );
    if (!mounted) return;
    setState(() {
      _states[config.key] = MealReminderState(enabled: true, time: picked);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${config.title} saati ${_formatTime(picked)} olarak ayarlandı.',
        ),
      ),
    );
  }

  Future<void> _sendTestNotification() async {
    final granted = await _service.requestPermission();
    if (!_service.isSupported) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Yerel sistem bildirimleri Android ve iOS cihazlarda/emülatörlerde çalışır.',
          ),
        ),
      );
      return;
    }

    if (!granted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Bildirim izni verilmedi. Lütfen cihaz ayarlarından bildirimlere izin verin.',
          ),
        ),
      );
      return;
    }

    await _service.showInstantNotification(
      title: 'CaloriTrack Hatırlatıcısı 🔔',
      body:
          'Günlük kalori ve makro hedeflerini takip etmeyi unutma! Harika gidiyorsun.',
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Test bildirimi telefonun bildirim çubuğuna gönderildi!'),
      ),
    );
  }

  String _formatTime(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Bildirimler & Hatırlatıcılar',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: Colors.green.shade800,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: Colors.white24,
                              child: Icon(
                                Icons.notifications_active_outlined,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Akıllı Mobil Bildirimler',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Öğün saatlerinde ve besin eklediğinde cihazına anlık bildirim al.',
                                    style: TextStyle(
                                      color: Colors.green.shade100,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.green.shade900,
                          ),
                          onPressed: _sendTestNotification,
                          icon: const Icon(Icons.send_outlined),
                          label: const Text('Şimdi Test Bildirimi Gönder'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: SwitchListTile(
                    secondary: const Icon(
                      Icons.check_circle_outline,
                      color: Colors.green,
                    ),
                    title: const Text(
                      'Öğün Ekleme Bildirimi',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Yeni besin eklediğinde özet bildirim göster',
                    ),
                    value: _mealAddedNotif,
                    onChanged: (value) async {
                      if (value) {
                        await _service.requestPermission();
                      }
                      await _service.setMealAddedNotificationEnabled(value);
                      if (!mounted) return;
                      setState(() => _mealAddedNotif = value);
                    },
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Günlük Öğün & Su Hatırlatıcıları',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...NotificationService.reminders.map((config) {
                  final state = _states[config.key] ??
                      MealReminderState(
                        enabled: false,
                        time: TimeOfDay(
                          hour: config.defaultHour,
                          minute: config.defaultMinute,
                        ),
                      );
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.green.shade50,
                        child: Icon(config.icon, color: Colors.green.shade800),
                      ),
                      title: Text(
                        config.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: InkWell(
                        onTap: () => _pickTime(config),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.access_time, size: 15),
                              const SizedBox(width: 4),
                              Text(
                                'Saat: ${_formatTime(state.time)} (Değiştirmek için dokun)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.green.shade800,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      trailing: Switch(
                        value: state.enabled,
                        onChanged: (val) => _toggleReminder(config, val),
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
