import 'package:flutter/material.dart';
import 'localization.dart';
import 'theme.dart';

class AboutAppPage extends StatelessWidget {
  final L l;
  const AboutAppPage({super.key, required this.l});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(l.t('About', 'Acerca de'))),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 20),
        Center(
          child: Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: AppColors.surface2,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0x33C9A165)),
            ),
            child: const Icon(
              Icons.swap_horiz_rounded,
              size: 46,
              color: AppColors.brassStrong,
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Akmal Currency Exchange',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 24,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          l.t('Zaragoza · exchange bureau', 'Zaragoza · casa de cambio'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.dim),
        ),
        const SizedBox(height: 28),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(l.t('Version', 'Versión')),
                trailing: const Text(
                  '1.0.0 (1)',
                  style: TextStyle(color: AppColors.brassStrong),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.storage_outlined),
                title: Text(l.t('Data storage', 'Almacenamiento')),
                subtitle: Text(
                  l.t(
                    'Offline SQLite database on this device',
                    'Base SQLite sin conexión en este dispositivo',
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.language_outlined),
                title: Text(l.t('Languages', 'Idiomas')),
                subtitle: const Text('English · Español'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Text(
              l.t(
                'A private, offline-first ledger for customer records, currency exchanges, reports, receipts, printing, sharing, and protected backups.',
                'Un libro privado y sin conexión para clientes, cambios de divisa, informes, comprobantes, impresión, uso compartido y copias protegidas.',
              ),
              style: const TextStyle(color: AppColors.dim, height: 1.55),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          '© ${DateTime.now().year} Akmal Currency Exchange',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.dim, fontSize: 12),
        ),
      ],
    ),
  );
}
