import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils.dart';

class TasasScreen extends StatefulWidget {
  const TasasScreen({super.key});

  @override
  State<TasasScreen> createState() => _TasasScreenState();
}

class _TasasScreenState extends State<TasasScreen> {
  final _monto = TextEditingController(text: '100');
  final _filtro = TextEditingController();
  List<Map<String, dynamic>> _tasas = [];
  String? _actualizado;
  String? _fuente;
  String _de = 'USD';
  String _a = 'DOP';
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _monto.dispose();
    _filtro.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await ApiService.get('/tasas', soloMatricula: true);
      if (!mounted) return;
      setState(() {
        _tasas = (r['tasas'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _actualizado = r['actualizado']?.toString();
        _fuente = r['fuente']?.toString();
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  // RD$ vale 1 unidad de la moneda [m]
  double? _dop(String m) {
    if (m == 'DOP') return 1;
    for (final t in _tasas) {
      if (t['moneda'] == m) return (t['dop_por_unidad'] as num?)?.toDouble();
    }
    return null;
  }

  List<String> get _monedas =>
      ['DOP', ..._tasas.map((t) => t['moneda'].toString()).where((m) => m != 'DOP')];

  double? get _resultado {
    final monto = double.tryParse(_monto.text.trim().replaceAll(',', '.'));
    final de = _dop(_de);
    final a = _dop(_a);
    if (monto == null || de == null || a == null || a == 0) return null;
    return monto * de / a;
  }

  double? get _tasaUnitaria {
    final de = _dop(_de);
    final a = _dop(_a);
    if (de == null || a == null || a == 0) return null;
    return de / a;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tasas de cambio')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      TextButton(
                          onPressed: _cargar, child: const Text('Reintentar')),
                    ],
                  ),
                )
              : RefreshIndicator(onRefresh: _cargar, child: _contenido()),
    );
  }

  Widget _selector(String valor, ValueChanged<String> alCambiar) =>
      DropdownButtonFormField<String>(
        initialValue: _monedas.contains(valor) ? valor : 'DOP',
        isExpanded: true,
        items: [
          for (final m in _monedas) DropdownMenuItem(value: m, child: Text(m)),
        ],
        onChanged: (v) {
          if (v != null) alCambiar(v);
        },
      );

  Widget _contenido() {
    final filtro = _filtro.text.trim().toLowerCase();
    final lista = _tasas.where((t) {
      if (filtro.isEmpty) return true;
      return t['moneda'].toString().toLowerCase().contains(filtro) ||
          (t['nombre'] ?? '').toString().toLowerCase().contains(filtro);
    }).toList();
    final res = _resultado;
    final tasa = _tasaUnitaria;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _monto,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Monto'),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _selector(_de, (v) => setState(() => _de = v))),
                    IconButton(
                      icon: const Icon(Icons.swap_horiz),
                      tooltip: 'Invertir',
                      onPressed: () => setState(() {
                        final t = _de;
                        _de = _a;
                        _a = t;
                      }),
                    ),
                    Expanded(child: _selector(_a, (v) => setState(() => _a = v))),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  res == null
                      ? 'Escribe un monto valido'
                      : '${_monto.text.trim()} $_de = ${res.toStringAsFixed(2)} $_a',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                if (tasa != null)
                  Text('1 $_de = ${tasa.toStringAsFixed(4)} $_a',
                      style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Tasas referenciales (no oficiales). Fuente: ${_fuente ?? '-'}. '
          'Actualizado: ${fechaCorta(_actualizado)}.',
          style: const TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _filtro,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Buscar moneda...',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        for (final t in lista)
          ListTile(
            dense: true,
            title: Text('${t['moneda']} · ${t['nombre'] ?? ''}'),
            trailing: Text('${(t['dop_por_unidad'] as num?)?.toStringAsFixed(2) ?? '-'} DOP'),
            onTap: () => setState(() {
              _de = t['moneda'].toString();
              _a = 'DOP';
            }),
          ),
        if (lista.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: Text('Sin resultados.')),
          ),
      ],
    );
  }
}
