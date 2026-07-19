import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'backup_service.dart';
import 'backup_page.dart';
import 'about_page.dart';
import 'currencies_page.dart';
import 'database.dart';
import 'login_screen.dart';
import 'localization.dart';
import 'session_service.dart';
import 'theme.dart';

String formatEur(Object? value, L l) => NumberFormat.currency(
  locale: l.language == 'en' ? 'en_IE' : 'es_ES',
  symbol: '€',
).format(value ?? 0);

String formatAmount(Object? value, L l) => NumberFormat(
  '#,##0.00',
  l.language == 'en' ? 'en_US' : 'es_ES',
).format(value ?? 0);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class AppShell extends StatefulWidget {
  final AppUser user;
  final LanguageController language;
  const AppShell({super.key, required this.user, required this.language});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;
  int revision = 0;
  void refresh() => setState(() => revision++);

  void _selectTab(int value) {
    Navigator.pop(context);
    setState(() => index = value);
  }

  void _selectDesktopTab(int value) => setState(() => index = value);

  void _openBackup(L l, {bool closeDrawer = false}) {
    if (closeDrawer) Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BackupPage(l: l, onRestored: refresh),
      ),
    );
  }

  void _openAbout(L l, {bool closeDrawer = false}) {
    if (closeDrawer) Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AboutAppPage(l: l)),
    );
  }

  Future<void> _logout() async {
    await SessionService.clear();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          language: widget.language,
          onAuthenticated: (u) async {
            await SessionService.save(u);
            if (!mounted) return;
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => AppShell(user: u, language: widget.language),
              ),
            );
          },
        ),
      ),
      (route) => false,
    );
  }

  Future<void> _backupNow(L l) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 18),
            Expanded(
              child: Text(
                l.t('Creating local backup…', 'Creando copia local…'),
              ),
            ),
          ],
        ),
      ),
    );
    try {
      final path = await BackupService.createBackup();
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${l.t('Backup saved to', 'Copia guardada en')} $path'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.t('Backup failed', 'Error al crear la copia')),
        ),
      );
    }
  }

  Future<void> _showBackupStatus(L l) async {
    final info = await BackupService.latestBackup();
    if (!mounted) return;
    final exists = info['exists'] == true;
    final modified = info['modified'] as int?;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l.t('Backup status', 'Estado de copia')),
        content: Text(
          exists
              ? '${l.t('Latest backup', 'Última copia')}: ${modified == null ? '—' : DateFormat('dd/MM/yyyy HH:mm').format(DateTime.fromMillisecondsSinceEpoch(modified))}\n${info['path']}\n\n${l.t('Daily automatic backup is enabled.', 'La copia automática diaria está activada.')}'
              : l.t(
                  'No local backup found. Daily automatic backup is enabled.',
                  'No se encontró una copia local. La copia automática diaria está activada.',
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.t('Close', 'Cerrar')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L(widget.language.value);
    final pages = [
      Dashboard(key: ValueKey('d$revision'), l: l),
      ExchangeForm(
        key: ValueKey('e$revision'),
        user: widget.user,
        onSaved: refresh,
        l: l,
      ),
      Customers(key: ValueKey('c$revision'), l: l),
      Reports(key: ValueKey('r$revision'), l: l),
      CurrenciesPage(l: l, onChanged: refresh),
    ];
    final appBar = AppBar(
      titleSpacing: 16,
      title: const Row(
        children: [
          Icon(Icons.swap_horiz_rounded, color: AppColors.brassStrong),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Akmal Currency Exchange',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Zaragoza · casa de cambio',
                  style: TextStyle(fontSize: 10, color: AppColors.dim),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        LanguageToggle(controller: widget.language),
        PopupMenuButton(
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'backup',
              child: ListTile(
                leading: const Icon(Icons.backup_outlined),
                title: Text(l.t('Back up now', 'Crear copia ahora')),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: 'backup_status',
              child: ListTile(
                leading: const Icon(Icons.cloud_done_outlined),
                title: Text(l.t('Backup status', 'Estado de copia')),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: 'logout',
              child: Text(
                '${l.t('Sign out', 'Cerrar sesión')} (${widget.user.username})',
              ),
            ),
          ],
          onSelected: (value) {
            if (value == 'backup') {
              _backupNow(l);
              return;
            }
            if (value == 'backup_status') {
              _showBackupStatus(l);
              return;
            }
            _logout();
          },
        ),
      ],
    );
    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1400),
        child: IndexedStack(index: index, children: pages),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 1000;
        final drawer = _AppDrawer(
          user: widget.user,
          l: l,
          selectedIndex: index,
          onSelectTab: desktop ? _selectDesktopTab : _selectTab,
          onBackup: () => _openBackup(l, closeDrawer: !desktop),
          onAbout: () => _openAbout(l, closeDrawer: !desktop),
          onLogout: _logout,
          embedded: desktop,
        );
        return Scaffold(
          drawer: desktop ? null : drawer,
          appBar: appBar,
          body: desktop
              ? Row(
                  children: [
                    SizedBox(width: 270, child: drawer),
                    const VerticalDivider(width: 1),
                    Expanded(child: content),
                  ],
                )
              : content,
          bottomNavigationBar: desktop || index > 3
              ? null
              : NavigationBar(
                  selectedIndex: index,
                  onDestinationSelected: (v) => setState(() => index = v),
                  destinations: [
                    NavigationDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(Icons.dashboard),
                      label: l.t('Dashboard', 'Panel'),
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.add_circle_outline),
                      selectedIcon: Icon(Icons.add_circle),
                      label: l.t('New exchange', 'Nuevo cambio'),
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.people_outline),
                      selectedIcon: Icon(Icons.people),
                      label: l.t('Customers', 'Clientes'),
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.receipt_long_outlined),
                      selectedIcon: Icon(Icons.receipt_long),
                      label: l.t('Reports', 'Informes'),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _AppDrawer extends StatelessWidget {
  final AppUser user;
  final L l;
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onBackup, onAbout, onLogout;
  final bool embedded;
  const _AppDrawer({
    required this.user,
    required this.l,
    required this.selectedIndex,
    required this.onSelectTab,
    required this.onBackup,
    required this.onAbout,
    required this.onLogout,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = SafeArea(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.surface2, AppColors.surface],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: const Color(0x33C9A165)),
                  ),
                  child: const Icon(
                    Icons.swap_horiz_rounded,
                    color: AppColors.brassStrong,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Akmal Currency Exchange',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  l.t(
                    'Zaragoza · exchange bureau',
                    'Zaragoza · casa de cambio',
                  ),
                  style: const TextStyle(color: AppColors.dim, fontSize: 12),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                l.t('WORKSPACE', 'ESPACIO DE TRABAJO'),
                style: const TextStyle(
                  color: AppColors.dim,
                  fontSize: 10,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
          _DrawerItem(
            icon: Icons.dashboard_outlined,
            selectedIcon: Icons.dashboard,
            label: l.t('Dashboard', 'Panel'),
            selected: selectedIndex == 0,
            onTap: () => onSelectTab(0),
          ),
          _DrawerItem(
            icon: Icons.add_circle_outline,
            selectedIcon: Icons.add_circle,
            label: l.t('New exchange', 'Nuevo cambio'),
            selected: selectedIndex == 1,
            onTap: () => onSelectTab(1),
          ),
          _DrawerItem(
            icon: Icons.people_outline,
            selectedIcon: Icons.people,
            label: l.t('Customers', 'Clientes'),
            selected: selectedIndex == 2,
            onTap: () => onSelectTab(2),
          ),
          _DrawerItem(
            icon: Icons.receipt_long_outlined,
            selectedIcon: Icons.receipt_long,
            label: l.t('Reports', 'Informes'),
            selected: selectedIndex == 3,
            onTap: () => onSelectTab(3),
          ),
          _DrawerItem(
            icon: Icons.currency_exchange_outlined,
            selectedIcon: Icons.currency_exchange,
            label: l.t('Currencies', 'Divisas'),
            selected: selectedIndex == 4,
            onTap: () => onSelectTab(4),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Divider(),
          ),
          _DrawerItem(
            icon: Icons.shield_outlined,
            label: l.t('Backup & Restore', 'Copias y restauración'),
            onTap: onBackup,
          ),
          _DrawerItem(
            icon: Icons.info_outline,
            label: l.t('About app', 'Acerca de la app'),
            onTap: onAbout,
          ),
          const Spacer(),
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.surface2,
                  child: Text(
                    user.name.isEmpty ? 'A' : user.name[0].toUpperCase(),
                    style: const TextStyle(color: AppColors.brassStrong),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '@${user.username}',
                        style: const TextStyle(
                          color: AppColors.dim,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l.t('Sign out', 'Cerrar sesión'),
                  onPressed: onLogout,
                  icon: const Icon(Icons.logout_rounded, color: AppColors.dim),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (embedded) {
      return Material(color: AppColors.bg, child: content);
    }
    return Drawer(backgroundColor: AppColors.bg, child: content);
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final IconData? selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _DrawerItem({
    required this.icon,
    this.selectedIcon,
    required this.label,
    this.selected = false,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    child: ListTile(
      selected: selected,
      selectedTileColor: AppColors.brass,
      selectedColor: AppColors.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      leading: Icon(selected ? (selectedIcon ?? icon) : icon),
      title: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      onTap: onTap,
    ),
  );
}

class Dashboard extends StatelessWidget {
  final L l;
  const Dashboard({super.key, required this.l});
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: AppDatabase.instance.transactions(),
    builder: (context, s) {
      if (!s.hasData) return const Center(child: CircularProgressIndicator());
      final tx = s.data!;
      final today = tx
          .where(
            (e) =>
                isSameDay(DateTime.parse(e['date'] as String), DateTime.now()),
          )
          .toList();
      final volume = today.fold<double>(
        0,
        (a, e) => a + (e['euro_amount'] as num).toDouble(),
      );
      return RefreshIndicator(
        onRefresh: () async => (context as Element).markNeedsBuild(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _Stat(
                  l.t('Exchanges today', 'Cambios hoy'),
                  '${today.length}',
                  Icons.receipt_outlined,
                ),
                _Stat(
                  l.t('EUR exchanged today', 'EUR cambiados hoy'),
                  formatEur(volume, l),
                  Icons.payments_outlined,
                ),
                _Stat(
                  l.t('All-time total', 'Total histórico'),
                  formatEur(
                    tx.fold<double>(
                      0,
                      (a, e) => a + (e['euro_amount'] as num).toDouble(),
                    ),
                    l,
                  ),
                  Icons.trending_up,
                ),
              ],
            ),
            const SizedBox(height: 18),
            _Title(
              l.t('Recent transactions', 'Últimos movimientos'),
              Icons.schedule,
            ),
            if (tx.isEmpty)
              Card(
                child: Padding(
                  padding: EdgeInsets.all(22),
                  child: Text(
                    l.t(
                      'Log your first exchange from New exchange.',
                      'Registra tu primer cambio desde Nuevo cambio.',
                    ),
                    style: const TextStyle(color: AppColors.dim),
                  ),
                ),
              )
            else
              ...tx
                  .take(10)
                  .map(
                    (e) => Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.surface2,
                          child: Text(
                            _initials(e['customer_name'] as String),
                            style: const TextStyle(
                              color: AppColors.brassStrong,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        title: Text(e['customer_name'] as String),
                        subtitle: Text(
                          '${e['receipt_number']} · ${DateFormat('dd/MM/yy HH:mm').format(DateTime.parse(e['date'] as String))}',
                        ),
                        trailing: Text(
                          '${formatAmount(e['foreign_amount'], l)} ${e['currency']}',
                          style: const TextStyle(
                            color: AppColors.brassStrong,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      );
    },
  );
}

class _Stat extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const _Stat(this.label, this.value, this.icon);
  @override
  Widget build(BuildContext c) => SizedBox(
    width: MediaQuery.sizeOf(c).width >= 1000
        ? 300
        : (MediaQuery.sizeOf(c).width - 42) / 2,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.brassStrong),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontFamily: 'serif',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    label,
                    style: const TextStyle(color: AppColors.dim, fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Title extends StatelessWidget {
  final String text;
  final IconData icon;
  const _Title(this.text, this.icon);
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Text(
          text,
          style: const TextStyle(
            fontFamily: 'serif',
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        const Spacer(),
        Icon(icon, color: AppColors.dim, size: 18),
      ],
    ),
  );
}

String _initials(String n) => n
    .split(' ')
    .where((x) => x.isNotEmpty)
    .take(2)
    .map((x) => x[0].toUpperCase())
    .join();

class ExchangeForm extends StatefulWidget {
  final AppUser user;
  final VoidCallback onSaved;
  final L l;
  const ExchangeForm({
    super.key,
    required this.user,
    required this.onSaved,
    required this.l,
  });
  @override
  State<ExchangeForm> createState() => _ExchangeFormState();
}

class _ExchangeFormState extends State<ExchangeForm> {
  final key = GlobalKey<FormState>();
  final id = TextEditingController(),
      name = TextEditingController(),
      address = TextEditingController(),
      phone = TextEditingController(),
      amount = TextEditingController(),
      rate = TextEditingController(text: '1.16'),
      notes = TextEditingController();
  String currency = 'USD';
  List<Map<String, Object?>> currencies = const [];
  bool saving = false;
  double get payout {
    final exchangeRate = double.tryParse(rate.text) ?? 0;
    return exchangeRate <= 0
        ? 0
        : (double.tryParse(amount.text) ?? 0) / exchangeRate;
  }

  @override
  void initState() {
    super.initState();
    _loadCurrencies();
  }

  Future<void> _loadCurrencies() async {
    final loaded = await AppDatabase.instance.currencies();
    if (!mounted) return;
    setState(() {
      currencies = loaded;
      if (loaded.isNotEmpty) {
        final selected = loaded.where((item) => item['code'] == currency);
        final current = selected.isEmpty ? loaded.first : selected.first;
        currency = current['code'] as String;
        rate.text = (current['rate'] as num).toString();
      }
    });
  }

  Future<void> _loadCustomer() async {
    final customer = await AppDatabase.instance.customerByIdNumber(id.text);
    if (!mounted || customer == null) return;
    setState(() {
      name.text = customer['name'] as String;
      address.text = customer['address'] as String;
      phone.text = (customer['phone'] as String?) ?? '';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.l.t('Existing customer loaded', 'Cliente existente cargado'),
        ),
      ),
    );
  }

  void _resetForm() {
    key.currentState?.reset();
    id.clear();
    name.clear();
    address.clear();
    phone.clear();
    amount.clear();
    notes.clear();
    final selected = currencies.where((item) => item['code'] == currency);
    if (selected.isNotEmpty) {
      rate.text = (selected.first['rate'] as num).toString();
    }
  }

  Future<void> save() async {
    if (saving || !key.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      final r = await AppDatabase.instance.saveExchange(
        user: widget.user,
        idNumber: id.text,
        name: name.text.trim(),
        address: address.text.trim(),
        phone: phone.text.trim(),
        currency: currency,
        foreignAmount: double.parse(amount.text),
        rate: double.parse(rate.text),
        notes: notes.text.trim(),
      );
      widget.onSaved();
      if (!mounted) return;
      _resetForm();
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ReceiptPage(tx: r, l: widget.l),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.l.t(
                'Could not save the exchange',
                'No se pudo guardar el cambio',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => currencies.isEmpty
      ? const Center(child: CircularProgressIndicator())
      : Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: ListView(
              padding: EdgeInsets.all(
                MediaQuery.sizeOf(context).width >= 1000 ? 28 : 16,
              ),
              children: [
                _Title(
                  widget.l.t(
                    'Register currency exchange',
                    'Registrar cambio de divisa',
                  ),
                  Icons.currency_exchange,
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: key,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: id,
                            textInputAction: TextInputAction.next,
                            onFieldSubmitted: (_) => _loadCustomer(),
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              labelText: widget.l.t(
                                'Customer ID / passport no.',
                                'DNI / NIE del cliente',
                              ),
                              suffixIcon: IconButton(
                                tooltip: widget.l.t(
                                  'Find customer',
                                  'Buscar cliente',
                                ),
                                onPressed: _loadCustomer,
                                icon: const Icon(Icons.person_search_outlined),
                              ),
                            ),
                            validator: req,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: name,
                            decoration: InputDecoration(
                              labelText: widget.l.t(
                                'Full name',
                                'Nombre completo',
                              ),
                            ),
                            validator: req,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: address,
                            decoration: InputDecoration(
                              labelText: widget.l.t('Address', 'Dirección'),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: phone,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: widget.l.t(
                                'Customer phone (optional)',
                                'Teléfono del cliente (opcional)',
                              ),
                              prefixIcon: const Icon(Icons.phone_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField(
                            initialValue: currency,
                            decoration: InputDecoration(
                              labelText: widget.l.t(
                                'Received currency',
                                'Divisa recibida',
                              ),
                            ),
                            items: currencies
                                .map(
                                  (item) => DropdownMenuItem(
                                    value: item['code'] as String,
                                    child: Text(
                                      '${item['code']} · ${item['name']}',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) => setState(() {
                              currency = v!;
                              rate.text =
                                  (currencies.firstWhere(
                                            (item) => item['code'] == v,
                                          )['rate']
                                          as num)
                                      .toString();
                            }),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: amount,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: InputDecoration(
                                    labelText: widget.l.t(
                                      'Total received ($currency)',
                                      'Total recibido ($currency)',
                                    ),
                                  ),
                                  validator: number,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: rate,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: InputDecoration(
                                    labelText: widget.l.t(
                                      'Rate per EUR',
                                      'Tipo por 1 EUR',
                                    ),
                                  ),
                                  validator: number,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: notes,
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: widget.l.t(
                                'Notes (optional)',
                                'Notas (opcional)',
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ListenableBuilder(
                            listenable: Listenable.merge([amount, rate]),
                            builder: (context, child) => Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.surface2,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    widget.l.t(
                                      'TOTAL TO DELIVER',
                                      'TOTAL A ENTREGAR EN EUROS',
                                    ),
                                    style: const TextStyle(
                                      color: AppColors.dim,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    formatEur(payout, widget.l),
                                    style: const TextStyle(
                                      color: AppColors.brassStrong,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: saving ? null : save,
                              icon: saving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.receipt_long),
                              label: Padding(
                                padding: const EdgeInsets.all(13),
                                child: Text(
                                  widget.l.t(
                                    'Confirm and issue receipt',
                                    'Confirmar y emitir recibo',
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
}

String? req(String? v) => (v ?? '').trim().isEmpty ? 'Required' : null;
String? number(String? v) =>
    (double.tryParse(v ?? '') ?? 0) <= 0 ? 'Enter a valid amount' : null;

class ReceiptPage extends StatefulWidget {
  final Map<String, Object?> tx;
  final L l;
  const ReceiptPage({super.key, required this.tx, required this.l});
  @override
  State<ReceiptPage> createState() => _ReceiptPageState();
}

class _ReceiptPageState extends State<ReceiptPage> {
  final receiptKey = GlobalKey();
  late String terms;

  String get _termsKey => 'receipt_terms_and_conditions_${widget.l.language}';
  String get _defaultTerms => widget.l.t(
    'The customer confirms that the transaction details and amount received are correct. Completed currency exchange transactions are final, subject to applicable law.',
    'El cliente confirma que los datos de la operación y el importe recibido son correctos. Las operaciones de cambio completadas son definitivas, de acuerdo con la legislación aplicable.',
  );

  @override
  void initState() {
    super.initState();
    terms = _defaultTerms;
    _loadTerms();
  }

  Future<void> _loadTerms() async {
    final saved = (await SharedPreferences.getInstance()).getString(_termsKey);
    if (saved != null && saved.trim().isNotEmpty && mounted) {
      setState(() => terms = saved);
    }
  }

  Future<void> _editTerms() async {
    final controller = TextEditingController(text: terms);
    final updated = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          widget.l.t('Terms and conditions', 'Términos y condiciones'),
        ),
        content: SizedBox(
          width: 520,
          child: TextField(
            controller: controller,
            autofocus: true,
            minLines: 5,
            maxLines: 10,
            decoration: InputDecoration(
              hintText: widget.l.t(
                'Enter the terms shown on receipts',
                'Introduzca los términos que aparecen en los recibos',
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(widget.l.t('Cancel', 'Cancelar')),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: Text(widget.l.t('Save', 'Guardar')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated == null || updated.isEmpty) return;
    await (await SharedPreferences.getInstance()).setString(_termsKey, updated);
    if (mounted) setState(() => terms = updated);
  }

  Future<Uint8List> _png() async {
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        receiptKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  }

  Future<void> _share() async {
    try {
      final bytes = await _png();
      final number = widget.tx['receipt_number'];
      final file = File(
        '${(await getTemporaryDirectory()).path}/receipt_$number.png',
      );
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: widget.l.t(
            'Currency exchange receipt $number',
            'Comprobante de cambio $number',
          ),
          subject: widget.l.t('Exchange receipt', 'Comprobante de cambio'),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.l.t(
                'Could not share the receipt',
                'No se pudo compartir el comprobante',
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _print() async {
    try {
      final document = pw.Document();
      final image = pw.MemoryImage(await _png());
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(18),
          build: (_) =>
              pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
        ),
      );
      await Printing.layoutPdf(
        name: 'receipt_${widget.tx['receipt_number']}.pdf',
        format: PdfPageFormat.a4,
        onLayout: (_) => document.save(),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.l.t(
                'Could not print the receipt',
                'No se pudo imprimir el comprobante',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.l.t('Receipt', 'Comprobante')),
      actions: [
        IconButton(
          onPressed: _editTerms,
          tooltip: widget.l.t(
            'Edit terms and conditions',
            'Editar términos y condiciones',
          ),
          icon: const Icon(Icons.gavel_outlined),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: RepaintBoundary(
                  key: receiptKey,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 794),
                    child: A4ReceiptSheet(
                      tx: widget.tx,
                      l: widget.l,
                      terms: terms,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: Color(0x22EAE6D6))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _print,
                    icon: const Icon(Icons.print_outlined),
                    label: Text(
                      widget.l.t(
                        'Print A4 · 2 copies',
                        'Imprimir A4 · 2 copias',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _share,
                    icon: const Icon(Icons.share_outlined),
                    label: Text(widget.l.t('Share image', 'Compartir imagen')),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class A4ReceiptSheet extends StatelessWidget {
  final Map<String, Object?> tx;
  final L l;
  final String terms;
  const A4ReceiptSheet({
    super.key,
    required this.tx,
    required this.l,
    required this.terms,
  });

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.paper,
    padding: const EdgeInsets.all(14),
    child: Column(
      children: [
        _copy(
          l.t('AGENCY COPY', 'COPIA PARA LA AGENCIA'),
          Icons.business_outlined,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              const Expanded(
                child: Divider(color: Color(0xFF8D846B), thickness: 1),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  l.t('CUT HERE', 'CORTAR AQUÍ'),
                  style: const TextStyle(
                    color: Color(0xFF7A7157),
                    fontSize: 8,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const Expanded(
                child: Divider(color: Color(0xFF8D846B), thickness: 1),
              ),
            ],
          ),
        ),
        _copy(
          l.t('CUSTOMER COPY', 'COPIA PARA EL CLIENTE'),
          Icons.person_outline,
        ),
      ],
    ),
  );

  Widget _copy(String label, IconData icon) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Icon(icon, color: AppColors.ink, size: 14),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
      ReceiptCard(tx: tx, l: l, terms: terms),
    ],
  );
}

class ReceiptCard extends StatelessWidget {
  final Map<String, Object?> tx;
  final L l;
  final String terms;
  const ReceiptCard({
    super.key,
    required this.tx,
    required this.l,
    required this.terms,
  });
  @override
  Widget build(BuildContext c) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 8),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.paper,
      borderRadius: BorderRadius.circular(4),
    ),
    child: DefaultTextStyle(
      style: const TextStyle(color: AppColors.ink),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Text(
              'LAHORE MART\n'
              'MUHAMMAD AKMAL ZIA\n'
              'CIF: Y3978328D\n'
              'AVENIDA SAN JOSE 106\n'
              '50008 ZARAGOZA\n'
              '876652492\n'
              '632823504',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'serif',
                fontWeight: FontWeight.bold,
                height: 1.25,
              ),
            ),
          ),
          const Divider(color: Color(0xFFB3A97E), height: 28),
          Text('${l.t('RECEIPT', 'RECIBO')}  ${tx['receipt_number']}'),
          const SizedBox(height: 10),
          Text('${tx['customer_name']} · ${tx['id_number']}'),
          if ((tx['address'] as String).isNotEmpty)
            Text(tx['address'] as String, style: const TextStyle(fontSize: 11)),
          if (((tx['phone'] as String?) ?? '').isNotEmpty)
            Text(
              '${l.t('Customer phone no.', 'Teléfono del cliente')}: ${tx['phone']}',
              style: const TextStyle(fontSize: 11),
            ),
          const Divider(color: Color(0xFFB3A97E), height: 28),
          Text(
            '${l.t('TOTAL RECEIVED', 'TOTAL RECIBIDO')}: ${formatAmount(tx['foreign_amount'], l)} ${tx['currency']}',
          ),
          Text('${l.t('Rate', 'Cambio')}: ${tx['rate']} ${tx['currency']}'),
          const Divider(color: AppColors.ink, height: 28),
          Row(
            children: [
              Text(
                l.t(
                  'DELIVERED CURRENCY',
                  'DIVISA ENTREGADA',
                ),
              ),
              const Spacer(),
              Text(
                formatEur(tx['euro_amount'], l),
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            l.t('TERMS AND CONDITIONS', 'TÉRMINOS Y CONDICIONES'),
            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(terms, style: const TextStyle(fontSize: 8, height: 1.3)),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: _SignatureLine(
                  label: l.t('Client signature', 'Firma del cliente'),
                ),
              ),
              const SizedBox(width: 28),
              Expanded(
                child: _SignatureLine(
                  label: l.t('Agency signature', 'Firma de la agencia'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              l.t(
                'Thank you for your visit - Keep this receipt',
                'Gracias por su visita - Guarda este comprobante',
              ),
              style: const TextStyle(fontSize: 10, color: Color(0xFF7A7157)),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SignatureLine extends StatelessWidget {
  final String label;
  const _SignatureLine({required this.label});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Divider(color: AppColors.ink, height: 1),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(fontSize: 8)),
    ],
  );
}

class Customers extends StatefulWidget {
  final L l;
  const Customers({super.key, required this.l});
  @override
  State<Customers> createState() => _CustomersState();
}

class _CustomersState extends State<Customers> {
  String search = '';
  @override
  Widget build(BuildContext c) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _Title(
        widget.l.t('Customer directory', 'Directorio de clientes'),
        Icons.people_outline,
      ),
      TextField(
        onChanged: (v) => setState(() => search = v),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: widget.l.t(
            'Search by name or ID number',
            'Buscar por nombre o DNI/NIE',
          ),
        ),
      ),
      const SizedBox(height: 10),
      FutureBuilder(
        future: AppDatabase.instance.customers(search: search),
        builder: (_, s) => !s.hasData
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: s.data!
                    .map(
                      (e) => Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.surface2,
                            child: Text(
                              _initials(e['name'] as String),
                              style: const TextStyle(
                                color: AppColors.brassStrong,
                              ),
                            ),
                          ),
                          title: Text(e['name'] as String),
                          subtitle: Text('${e['id_number']} · ${e['address']}'),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${e['tx_count']} ${widget.l.t('exchanges', 'cambios')}',
                              ),
                              Text(
                                formatEur(e['volume'], widget.l),
                                style: const TextStyle(
                                  color: AppColors.brassStrong,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
      ),
    ],
  );
}

class Reports extends StatefulWidget {
  final L l;
  const Reports({super.key, required this.l});
  @override
  State<Reports> createState() => _ReportsState();
}

class _ReportsState extends State<Reports> {
  String search = '';
  @override
  Widget build(BuildContext c) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _Title(
        widget.l.t('Transaction report', 'Informe de transacciones'),
        Icons.receipt_long_outlined,
      ),
      TextField(
        onChanged: (v) => setState(() => search = v),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: widget.l.t(
            'Customer, ID, receipt or currency',
            'Cliente, DNI/NIE, recibo o divisa',
          ),
        ),
      ),
      const SizedBox(height: 12),
      FutureBuilder(
        future: AppDatabase.instance.transactions(search: search),
        builder: (_, s) {
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final tx = s.data!,
              total = tx.fold<double>(
                0,
                (a, e) => a + (e['euro_amount'] as num).toDouble(),
              );
          return Column(
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _Stat(
                    widget.l.t('Transactions', 'Transacciones'),
                    '${tx.length}',
                    Icons.receipt,
                  ),
                  _Stat(
                    widget.l.t('EUR exchanged', 'EUR cambiados'),
                    formatEur(total, widget.l),
                    Icons.payments,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...tx.map(
                (e) => Card(
                  child: ListTile(
                    onTap: () => Navigator.of(c).push(
                      MaterialPageRoute(
                        builder: (_) => ReceiptPage(tx: e, l: widget.l),
                      ),
                    ),
                    title: Text('${e['foreign_amount']} ${e['currency']}'),
                    subtitle: Text(
                      '${e['customer_name']}\n${e['receipt_number']} · ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(e['date'] as String))}',
                    ),
                    isThreeLine: true,
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatEur(e['euro_amount'], widget.l),
                          style: const TextStyle(color: AppColors.brassStrong),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.receipt_long_outlined,
                              size: 15,
                              color: AppColors.dim,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              widget.l.t('View receipt', 'Ver comprobante'),
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.dim,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ],
  );
}
