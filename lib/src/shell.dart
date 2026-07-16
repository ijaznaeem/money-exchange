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
import 'database.dart';
import 'login_screen.dart';
import 'localization.dart';
import 'theme.dart';

const rates = {
  'USD': 1.16,
  'GBP': 0.87,
  'MAD': 10.75,
  'PKR': 350.0,
  'INR': 100.0,
  'CNY': 8.4,
  'CHF': 0.93,
  'TRY': 46.0,
  'JPY': 170.0,
};
final eur = NumberFormat.currency(locale: 'es_ES', symbol: '€');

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
  @override
  Widget build(BuildContext context) {
    final l = L(widget.language.value);
    final pages = [
      Dashboard(key: ValueKey('d$revision'), l: l),
      ExchangeForm(user: widget.user, onSaved: refresh, l: l),
      Customers(key: ValueKey('c$revision'), l: l),
      Reports(key: ValueKey('r$revision'), l: l),
    ];
    return Scaffold(
      appBar: AppBar(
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
                value: 'logout',
                child: Text(
                  '${l.t('Sign out', 'Cerrar sesión')} (${widget.user.username})',
                ),
              ),
            ],
            onSelected: (_) {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => LoginScreen(
                    language: widget.language,
                    onAuthenticated: (u) => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            AppShell(user: u, language: widget.language),
                      ),
                    ),
                  ),
                ),
                (r) => false,
              );
            },
          ),
        ],
      ),
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBar(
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
  }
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
                DateTime.parse(e['date'] as String).day == DateTime.now().day,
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
                  eur.format(volume),
                  Icons.payments_outlined,
                ),
                _Stat(
                  l.t('All-time total', 'Total histórico'),
                  eur.format(
                    tx.fold<double>(
                      0,
                      (a, e) => a + (e['euro_amount'] as num).toDouble(),
                    ),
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
                          '${(e['foreign_amount'] as num).toStringAsFixed(2)} ${e['currency']}',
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
    width: (MediaQuery.sizeOf(c).width - 42) / 2,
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
      amount = TextEditingController(),
      rate = TextEditingController(text: '1.16'),
      fee = TextEditingController(text: '0'),
      notes = TextEditingController();
  String currency = 'USD';
  double get payout =>
      (double.tryParse(amount.text) ?? 0) * (double.tryParse(rate.text) ?? 0);

  Future<void> save() async {
    if (!key.currentState!.validate()) return;
    final r = await AppDatabase.instance.saveExchange(
      user: widget.user,
      idNumber: id.text,
      name: name.text,
      address: address.text,
      currency: currency,
      euroAmount: double.parse(amount.text),
      rate: double.parse(rate.text),
      fee: double.tryParse(fee.text) ?? 0,
      notes: notes.text,
    );
    widget.onSaved();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReceiptPage(tx: r, l: widget.l),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _Title(
        widget.l.t('Register currency exchange', 'Registrar cambio de divisa'),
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
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: widget.l.t(
                      'Customer ID / passport no.',
                      'DNI / NIE del cliente',
                    ),
                  ),
                  validator: req,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: name,
                  decoration: InputDecoration(
                    labelText: widget.l.t('Full name', 'Nombre completo'),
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
                DropdownButtonFormField(
                  value: currency,
                  decoration: InputDecoration(
                    labelText: widget.l.t(
                      'Destination currency',
                      'Divisa de destino',
                    ),
                  ),
                  items: rates.keys
                      .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                      .toList(),
                  onChanged: (v) => setState(() {
                    currency = v!;
                    rate.text = rates[v]!.toString();
                  }),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: amount,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: widget.l.t(
                            'Amount in EUR',
                            'Importe en EUR',
                          ),
                        ),
                        validator: number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: rate,
                        keyboardType: const TextInputType.numberWithOptions(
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
                  controller: fee,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: widget.l.t('Fee (EUR)', 'Comisión (EUR)'),
                  ),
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
                  builder: (_, __) => Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Text(
                          widget.l.t('TOTAL TO DELIVER', 'TOTAL A ENTREGAR'),
                          style: const TextStyle(
                            color: AppColors.dim,
                            fontSize: 11,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${payout.toStringAsFixed(2)} $currency',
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
                    onPressed: save,
                    icon: const Icon(Icons.receipt_long),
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
      if (mounted)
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

  Future<void> _print() async {
    try {
      final document = pw.Document();
      final image = pw.MemoryImage(await _png());
      document.addPage(
        pw.Page(
          pageFormat: const PdfPageFormat(
            80 * PdfPageFormat.mm,
            180 * PdfPageFormat.mm,
            marginAll: 5 * PdfPageFormat.mm,
          ),
          build: (_) =>
              pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
        ),
      );
      await Printing.layoutPdf(
        name: 'receipt_${widget.tx['receipt_number']}.pdf',
        format: const PdfPageFormat(
          80 * PdfPageFormat.mm,
          180 * PdfPageFormat.mm,
        ),
        onLayout: (_) => document.save(),
      );
    } catch (_) {
      if (mounted)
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.l.t('Receipt', 'Comprobante'))),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: RepaintBoundary(
                key: receiptKey,
                child: ReceiptCard(tx: widget.tx, l: widget.l),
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
                    label: Text(widget.l.t('Print', 'Imprimir')),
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

class ReceiptCard extends StatelessWidget {
  final Map<String, Object?> tx;
  final L l;
  const ReceiptCard({super.key, required this.tx, required this.l});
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
          const Row(
            children: [
              Icon(Icons.swap_horiz, color: AppColors.ink),
              SizedBox(width: 8),
              Text(
                'AKMAL CURRENCY EXCHANGE',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const Divider(color: Color(0xFFB3A97E), height: 28),
          Text('${l.t('RECEIPT', 'RECIBO')}  ${tx['receipt_number']}'),
          const SizedBox(height: 10),
          Text('${tx['customer_name']} · ${tx['id_number']}'),
          if ((tx['address'] as String).isNotEmpty)
            Text(tx['address'] as String, style: const TextStyle(fontSize: 11)),
          const Divider(color: Color(0xFFB3A97E), height: 28),
          Text(
            '${l.t('Amount received', 'Importe recibido')}: ${eur.format(tx['euro_amount'])}',
          ),
          Text('${l.t('Rate', 'Cambio')}: ${tx['rate']} ${tx['currency']}'),
          Text('${l.t('Fee', 'Comisión')}: ${eur.format(tx['fee'])}'),
          const Divider(color: AppColors.ink, height: 28),
          Row(
            children: [
              Text(l.t('TOTAL DELIVERED', 'TOTAL ENTREGADO')),
              const Spacer(),
              Text(
                '${(tx['foreign_amount'] as num).toStringAsFixed(2)} ${tx['currency']}',
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              l.t(
                'Thank you for your trust · keep this receipt',
                'Gracias por su confianza · conserve este comprobante',
              ),
              style: const TextStyle(fontSize: 10, color: Color(0xFF7A7157)),
            ),
          ),
        ],
      ),
    ),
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
                                eur.format(e['volume']),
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
          if (!s.hasData)
            return const Center(child: CircularProgressIndicator());
          final tx = s.data!,
              total = tx.fold<double>(
                0,
                (a, e) => a + (e['euro_amount'] as num).toDouble(),
              ),
              fees = tx.fold<double>(
                0,
                (a, e) => a + (e['fee'] as num).toDouble(),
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
                    eur.format(total),
                    Icons.payments,
                  ),
                  _Stat(
                    widget.l.t('Fees', 'Comisiones'),
                    eur.format(fees),
                    Icons.trending_up,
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
                          eur.format(
                            (e['euro_amount'] as num) + (e['fee'] as num),
                          ),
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
