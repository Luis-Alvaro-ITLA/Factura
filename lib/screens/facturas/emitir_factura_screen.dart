import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../services/gps_service.dart';
import '../../utils.dart';
import '../../widgets/selector_lista.dart';
import 'estado_factura_screen.dart';

class _Linea {
  final Map<String, dynamic> producto;
  int cantidad;
  _Linea(this.producto, this.cantidad);
}

class EmitirFacturaScreen extends StatefulWidget {
  const EmitirFacturaScreen({super.key});

  @override
  State<EmitirFacturaScreen> createState() => _EmitirFacturaScreenState();
}

class _EmitirFacturaScreenState extends State<EmitirFacturaScreen> {
  String _tipo = '32'; // 31 Credito Fiscal | 32 Consumo
  Map<String, dynamic>? _cliente;
  final _lineas = <_Linea>[];
  int _formaPago = 1;
  final _notas = TextEditingController();

  Map<String, dynamic>? _calculo;
  String? _errorCalculo;
  bool _calculando = false;
  bool _emitiendo = false;
  int _calcId = 0;

  // Identificador para evitar duplicados si se reintenta la misma factura.
  String _uid = _nuevoUid();
  static String _nuevoUid() => 'app${DateTime.now().millisecondsSinceEpoch}';

  List<Map<String, dynamic>> get _itemsBody => _lineas
      .map((l) => {'producto_id': l.producto['id'], 'cantidad': l.cantidad})
      .toList();

  @override
  void dispose() {
    _notas.dispose();
    super.dispose();
  }

  // ---------- Totales (POST /facturas/calcular) ----------

  Future<void> _recalcular() async {
    _uid = _nuevoUid(); // la factura cambio: nuevo identificador
    final id = ++_calcId;
    if (_lineas.isEmpty) {
      setState(() {
        _calculo = null;
        _errorCalculo = null;
        _calculando = false;
      });
      return;
    }
    setState(() => _calculando = true);
    try {
      final r = await ApiService.post('/facturas/calcular', body: {
        'tipo_ecf': _tipo,
        if (_cliente != null) 'cliente_id': _cliente!['id'],
        'items': _itemsBody,
      });
      if (!mounted || id != _calcId) return;
      setState(() {
        _calculo = Map<String, dynamic>.from(r['calculo'] as Map);
        _errorCalculo = null;
      });
    } catch (e) {
      if (mounted && id == _calcId) {
        setState(() {
          _calculo = null;
          _errorCalculo = e.toString();
        });
      }
    } finally {
      if (mounted && id == _calcId) setState(() => _calculando = false);
    }
  }

  // ---------- Seleccion ----------

  Future<void> _elegirCliente() async {
    final c = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => SelectorLista(
          titulo: 'Elegir cliente',
          ruta: '/clientes',
          claveLista: 'clientes',
          tituloItem: (c) => c['nombre']?.toString() ?? '',
          subtituloItem: (c) => (c['rnc'] ?? '').toString().isEmpty
              ? 'Sin RNC'
              : 'RNC: ${c['rnc']}',
        ),
      ),
    );
    if (c == null) return;
    setState(() => _cliente = c);
    _recalcular();
  }

  Future<void> _agregarProducto() async {
    final p = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => SelectorLista(
          titulo: 'Elegir producto',
          ruta: '/productos',
          claveLista: 'productos',
          filtros: const {'activo': 'true'},
          tituloItem: (p) => p['nombre']?.toString() ?? '',
          subtituloItem: (p) =>
              '${dinero(p['precio'] as num?)} · ITBIS ${p['tasa_itbis']}%',
        ),
      ),
    );
    if (p == null) return;
    final existente = _lineas.where((l) => l.producto['id'] == p['id']);
    setState(() {
      if (existente.isNotEmpty) {
        existente.first.cantidad++;
      } else {
        _lineas.add(_Linea(p, 1));
      }
    });
    _recalcular();
  }

  void _cambiarCantidad(_Linea l, int delta) {
    final nueva = l.cantidad + delta;
    if (nueva < 1) return;
    setState(() => l.cantidad = nueva);
    _recalcular();
  }

  void _quitar(_Linea l) {
    setState(() => _lineas.remove(l));
    _recalcular();
  }

  // ---------- Emitir ----------

  Future<void> _emitir() async {
    if (_lineas.isEmpty) {
      mensaje(context, 'Agrega al menos un producto.', error: true);
      return;
    }
    if (_tipo == '31' &&
        (_cliente == null || (_cliente!['rnc'] ?? '').toString().isEmpty)) {
      mensaje(context, 'El Credito Fiscal (31) requiere un cliente con RNC.',
          error: true);
      return;
    }
    if (_calculo != null && _calculo!['valida_para_emitir'] == false) {
      mensaje(context, 'Revisa los avisos antes de emitir.', error: true);
      return;
    }

    setState(() => _emitiendo = true);
    try {
      final pos = await obtenerPosicion();
      final r = await ApiService.post('/facturas', body: {
        'tipo_ecf': _tipo,
        if (_cliente != null) 'cliente_id': _cliente!['id'],
        'items': _itemsBody,
        'latitud': pos.latitude,
        'longitud': pos.longitude,
        'tipo_pago': 1,
        'forma_pago': _formaPago,
        if (_notas.text.trim().isNotEmpty) 'notas': _notas.text.trim(),
        'uid': _uid,
      });
      final factura = Map<String, dynamic>.from(r['factura'] as Map);
      if (!mounted) return;
      _uid = _nuevoUid();
      await Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => EstadoFacturaScreen(factura: factura)));
      if (!mounted) return;
      _limpiar();
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _emitiendo = false);
    }
  }

  void _limpiar() {
    setState(() {
      _lineas.clear();
      _cliente = null;
      _calculo = null;
      _errorCalculo = null;
      _notas.clear();
    });
  }

  // ---------- Pantalla ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Emitir factura')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _tipo,
            decoration: const InputDecoration(labelText: 'Tipo de comprobante'),
            items: const [
              DropdownMenuItem(
                  value: '32', child: Text('32 · Factura de Consumo')),
              DropdownMenuItem(
                  value: '31', child: Text('31 · Credito Fiscal (requiere RNC)')),
            ],
            onChanged: (v) {
              setState(() => _tipo = v ?? '32');
              _recalcular();
            },
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.person),
              title: Text(_cliente == null
                  ? (_tipo == '31'
                      ? 'Elige un cliente con RNC'
                      : 'Sin cliente (consumo final)')
                  : _cliente!['nombre'].toString()),
              subtitle: _cliente == null
                  ? null
                  : Text((_cliente!['rnc'] ?? '').toString().isEmpty
                      ? 'Sin RNC'
                      : 'RNC: ${_cliente!['rnc']}'),
              trailing: _cliente == null
                  ? const Icon(Icons.chevron_right)
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        setState(() => _cliente = null);
                        _recalcular();
                      },
                    ),
              onTap: _elegirCliente,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(
                  child: Text('Productos',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
              TextButton.icon(
                onPressed: _agregarProducto,
                icon: const Icon(Icons.add),
                label: const Text('Agregar'),
              ),
            ],
          ),
          if (_lineas.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: Text('Aun no hay productos.')),
            ),
          ..._lineas.map((l) => Card(
                child: ListTile(
                  title: Text(l.producto['nombre'].toString()),
                  subtitle: Text(
                      '${dinero(l.producto['precio'] as num?)} · ITBIS ${l.producto['tasa_itbis']}%'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => _cambiarCantidad(l, -1)),
                      Text('${l.cantidad}',
                          style: const TextStyle(fontSize: 16)),
                      IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () => _cambiarCantidad(l, 1)),
                      IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _quitar(l)),
                    ],
                  ),
                ),
              )),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            initialValue: _formaPago,
            decoration: const InputDecoration(labelText: 'Forma de pago'),
            items: const [
              DropdownMenuItem(value: 1, child: Text('Efectivo')),
              DropdownMenuItem(value: 2, child: Text('Cheque / transferencia')),
              DropdownMenuItem(value: 3, child: Text('Tarjeta de debito')),
              DropdownMenuItem(value: 4, child: Text('Tarjeta de credito')),
            ],
            onChanged: (v) => setState(() => _formaPago = v ?? 1),
          ),
          TextField(
            controller: _notas,
            decoration: const InputDecoration(labelText: 'Notas (opcional)'),
          ),
          const SizedBox(height: 16),
          _totales(),
          const SizedBox(height: 16),
          _emitiendo
              ? const Center(child: CircularProgressIndicator())
              : FilledButton(
                  onPressed: _emitir,
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Emitir factura'),
                  ),
                ),
          const SizedBox(height: 8),
          const Text(
            'Se enviara a DGII TesteCF con tu ubicacion actual.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _totales() {
    if (_calculando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorCalculo != null) {
      return Text(_errorCalculo!, style: const TextStyle(color: Colors.red));
    }
    final c = _calculo;
    if (c == null) return const SizedBox.shrink();
    final avisos = (c['avisos'] as List?) ?? [];
    Widget fila(String t, num? v, {bool negrita = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(t,
                  style: TextStyle(
                      fontWeight: negrita ? FontWeight.bold : null)),
              Text(dinero(v),
                  style: TextStyle(
                      fontWeight: negrita ? FontWeight.bold : null,
                      fontSize: negrita ? 18 : null)),
            ],
          ),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            fila('Subtotal', c['subtotal'] as num?),
            if (((c['descuentos'] as num?) ?? 0) > 0)
              fila('Descuentos', c['descuentos'] as num?),
            fila('ITBIS', c['total_itbis'] as num?),
            const Divider(),
            fila('TOTAL', c['total'] as num?, negrita: true),
            for (final a in avisos)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('⚠ $a',
                    style: const TextStyle(color: Colors.orange)),
              ),
          ],
        ),
      ),
    );
  }
}
