import 'package:flutter/material.dart';

import 'database.dart';
import 'localization.dart';
import 'theme.dart';

class CurrenciesPage extends StatefulWidget {
  final L l;
  final VoidCallback onChanged;
  const CurrenciesPage({super.key, required this.l, required this.onChanged});

  @override
  State<CurrenciesPage> createState() => _CurrenciesPageState();
}

class _CurrenciesPageState extends State<CurrenciesPage> {
  String search = '';
  int revision = 0;

  void refresh() {
    widget.onChanged();
    setState(() => revision++);
  }

  Future<void> _edit([Map<String, Object?>? currency]) async {
    final code = TextEditingController(text: currency?['code'] as String?);
    final name = TextEditingController(text: currency?['name'] as String?);
    final symbol = TextEditingController(text: currency?['symbol'] as String?);
    final rate = TextEditingController(
      text: currency == null ? '' : (currency['rate'] as num).toString(),
    );
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          currency == null
              ? widget.l.t('Add currency', 'Añadir divisa')
              : widget.l.t('Edit currency', 'Editar divisa'),
        ),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: code,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 3,
                  decoration: InputDecoration(
                    labelText: widget.l.t('ISO code', 'Código ISO'),
                    hintText: 'USD',
                  ),
                  validator: (value) =>
                      RegExp(r'^[A-Za-z]{3}$').hasMatch(value?.trim() ?? '')
                      ? null
                      : widget.l.t(
                          'Enter a 3-letter code',
                          'Introduce un código de 3 letras',
                        ),
                ),
                TextFormField(
                  controller: name,
                  decoration: InputDecoration(
                    labelText: widget.l.t('Currency name', 'Nombre de divisa'),
                  ),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? widget.l.t('Required', 'Obligatorio')
                      : null,
                ),
                TextFormField(
                  controller: symbol,
                  decoration: InputDecoration(
                    labelText: widget.l.t('Symbol', 'Símbolo'),
                    hintText: r'$',
                  ),
                ),
                TextFormField(
                  controller: rate,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: widget.l.t('Rate per EUR', 'Tipo por 1 EUR'),
                  ),
                  validator: (value) => (double.tryParse(value ?? '') ?? 0) > 0
                      ? null
                      : widget.l.t(
                          'Enter a valid rate',
                          'Introduce un tipo válido',
                        ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(widget.l.t('Cancel', 'Cancelar')),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                await AppDatabase.instance.saveCurrency(
                  id: currency?['id'] as int?,
                  code: code.text,
                  name: name.text,
                  symbol: symbol.text,
                  rate: double.parse(rate.text),
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } catch (_) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      widget.l.t(
                        'Currency code already exists',
                        'El código de divisa ya existe',
                      ),
                    ),
                  ),
                );
              }
            },
            child: Text(widget.l.t('Save', 'Guardar')),
          ),
        ],
      ),
    );
    code.dispose();
    name.dispose();
    symbol.dispose();
    rate.dispose();
    if (saved == true) refresh();
  }

  Future<void> _delete(Map<String, Object?> currency) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(widget.l.t('Delete currency?', '¿Eliminar divisa?')),
        content: Text(
          widget.l.t(
            'Existing transactions will keep their recorded code and rate.',
            'Las transacciones existentes conservarán su código y tipo registrados.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(widget.l.t('Cancel', 'Cancelar')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(widget.l.t('Delete', 'Eliminar')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await AppDatabase.instance.deleteCurrency(currency['id'] as int);
    refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            const Icon(Icons.currency_exchange, color: AppColors.brassStrong),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                widget.l.t('Currencies', 'Divisas'),
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: _edit,
              icon: const Icon(Icons.add),
              label: Text(widget.l.t('Add', 'Añadir')),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          onChanged: (value) => setState(() => search = value),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: widget.l.t('Search currencies', 'Buscar divisas'),
          ),
        ),
        const SizedBox(height: 12),
        FutureBuilder(
          key: ValueKey('$revision-$search'),
          future: AppDatabase.instance.currencies(search: search),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final currencies = snapshot.data!;
            if (currencies.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    widget.l.t(
                      'No currencies found',
                      'No se encontraron divisas',
                    ),
                  ),
                ),
              );
            }
            return Column(
              children: currencies
                  .map(
                    (currency) => Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.surface2,
                          child: Text(
                            currency['symbol'] as String? ?? '',
                            style: const TextStyle(
                              color: AppColors.brassStrong,
                            ),
                          ),
                        ),
                        title: Text(
                          '${currency['code']} · ${currency['name']}',
                        ),
                        subtitle: Text(
                          '${widget.l.t('Rate per EUR', 'Tipo por 1 EUR')}: ${currency['rate']}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: widget.l.t('Edit', 'Editar'),
                              onPressed: () => _edit(currency),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: widget.l.t('Delete', 'Eliminar'),
                              onPressed: () => _delete(currency),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    ),
  );
}
