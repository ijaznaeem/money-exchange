import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'backup_service.dart';
import 'localization.dart';
import 'theme.dart';

class BackupPage extends StatefulWidget {
  final L l;
  final VoidCallback onRestored;
  const BackupPage({super.key, required this.l, required this.onRestored});
  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  Map<String, Object?> info = {'exists': false};
  int schedule = 24;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final values = await Future.wait([
      BackupService.latestBackup(),
      BackupService.localSchedule(),
    ]);
    if (!mounted) return;
    setState(() {
      info = values[0] as Map<String, Object?>;
      schedule = values[1] as int;
      loading = false;
    });
  }

  Future<void> _run(String message, Future<void> Function() action) async {
    setState(() => loading = true);
    try {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.l.t('Operation failed', 'La operación falló')),
          ),
        );
      }
    } finally {
      await _load();
    }
  }

  Future<void> _restore() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: AppColors.brassStrong,
        ),
        title: Text(
          widget.l.t('Restore local backup?', '¿Restaurar copia local?'),
        ),
        content: Text(
          widget.l.t(
            'Current local data will be replaced by the latest Documents backup. This cannot be undone.',
            'Los datos actuales serán reemplazados por la última copia de Documentos. Esta acción no se puede deshacer.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(widget.l.t('Cancel', 'Cancelar')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(widget.l.t('Restore', 'Restaurar')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(
      widget.l.t(
        'Backup restored successfully',
        'Copia restaurada correctamente',
      ),
      () async {
        if (!await BackupService.restoreLatest()) throw Exception('No backup');
        widget.onRestored();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final exists = info['exists'] == true;
    final modified = info['modified'] as int?;
    final size = info['size'] as int?;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.l.t('Backup & Restore', 'Copias y restauración')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _HeroCard(l: widget.l),
          const SizedBox(height: 16),
          _SectionTitle(
            widget.l.t('Local backup', 'Copia local'),
            Icons.folder_copy_outlined,
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: exists
                            ? const Color(0x267CAE91)
                            : AppColors.surface2,
                        child: Icon(
                          exists ? Icons.check_rounded : Icons.info_outline,
                          color: exists ? AppColors.green : AppColors.dim,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              exists
                                  ? widget.l.t(
                                      'Backup available',
                                      'Copia disponible',
                                    )
                                  : widget.l.t(
                                      'No backup found',
                                      'No se encontró copia',
                                    ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (exists)
                              Text(
                                modified == null
                                    ? '${info['path']}'
                                    : '${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.fromMillisecondsSinceEpoch(modified))} · ${((size ?? 0) / 1024).toStringAsFixed(1)} KB',
                                style: const TextStyle(
                                  color: AppColors.dim,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${widget.l.t('Folder', 'Carpeta')}: Documents/Akmal Currency Exchange',
                    style: const TextStyle(color: AppColors.dim, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: loading
                              ? null
                              : () => _run(
                                  widget.l.t(
                                    'Local backup created',
                                    'Copia local creada',
                                  ),
                                  () async => BackupService.createBackup(),
                                ),
                          icon: const Icon(Icons.backup_outlined),
                          label: Text(widget.l.t('Back up now', 'Crear copia')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: loading || !exists ? null : _restore,
                          icon: const Icon(Icons.settings_backup_restore),
                          label: Text(widget.l.t('Restore', 'Restaurar')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SectionTitle(
            widget.l.t('Local schedule', 'Programación local'),
            Icons.schedule_outlined,
          ),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.autorenew_rounded,
                color: AppColors.brassStrong,
              ),
              title: Text(
                widget.l.t('Automatic local backup', 'Copia local automática'),
              ),
              subtitle: Text(
                widget.l.t(
                  'Android runs scheduled work in the background.',
                  'Android ejecuta la tarea programada en segundo plano.',
                ),
              ),
              trailing: DropdownButton<int>(
                value: schedule,
                items: [
                  DropdownMenuItem(
                    value: 0,
                    child: Text(widget.l.t('Off', 'Desactivada')),
                  ),
                  DropdownMenuItem(
                    value: 24,
                    child: Text(widget.l.t('Daily', 'Diaria')),
                  ),
                  DropdownMenuItem(
                    value: 168,
                    child: Text(widget.l.t('Weekly', 'Semanal')),
                  ),
                ],
                onChanged: loading
                    ? null
                    : (value) async {
                        if (value == null) return;
                        setState(() => schedule = value);
                        await _run(
                          widget.l.t(
                            'Schedule updated',
                            'Programación actualizada',
                          ),
                          () => BackupService.setLocalSchedule(value),
                        );
                      },
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SectionTitle(
            widget.l.t('Android cloud backup', 'Copia en la nube de Android'),
            Icons.cloud_outlined,
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.cloud_done_outlined, color: AppColors.green),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Google Auto Backup / Device Transfer',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.l.t(
                      'The database is eligible for Android cloud backup and device transfer. Android controls timing, account, Wi-Fi, charging, and the 25 MB limit.',
                      'La base de datos puede incluirse en la copia en la nube y transferencia de Android. Android controla el horario, cuenta, Wi-Fi, carga y el límite de 25 MB.',
                    ),
                    style: const TextStyle(color: AppColors.dim, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: loading
                          ? null
                          : () => _run(
                              widget.l.t(
                                'Cloud backup requested from Android',
                                'Copia en la nube solicitada a Android',
                              ),
                              BackupService.requestCloudBackup,
                            ),
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label: Text(
                        widget.l.t(
                          'Request cloud backup',
                          'Solicitar copia en la nube',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final L l;
  const _HeroCard({required this.l});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.surface2, AppColors.surface],
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0x33C9A165)),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.shield_outlined,
          size: 42,
          color: AppColors.brassStrong,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.t(
                  'Keep your records protected',
                  'Mantén tus registros protegidos',
                ),
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                l.t(
                  'Use local and Android-managed backups together.',
                  'Usa juntas las copias locales y las gestionadas por Android.',
                ),
                style: const TextStyle(color: AppColors.dim),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionTitle(this.title, this.icon);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
    child: Row(
      children: [
        Icon(icon, size: 18, color: AppColors.brassStrong),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
