import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils.dart';
import '../facturas/mis_facturas_screen.dart' show colorEstado;

const _meses = [
  'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
  'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'
];

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _d;
  bool _cargando = true;
  String? _error;
  int _dias = 0; // 0 = todo el historial

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  String _fecha(DateTime f) =>
      '${f.year}-${f.month.toString().padLeft(2, '0')}-${f.day.toString().padLeft(2, '0')}';

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await ApiService.get('/estadisticas', query: {
        if (_dias > 0)
          'desde': _fecha(DateTime.now().subtract(Duration(days: _dias))),
      });
      if (!mounted) return;
      setState(() => _d = r);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: _cargando && _d == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _d == null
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

  Widget _contenido() {
    final d = _d!;
    final resumen = (d['resumen'] as Map?) ?? {};
    final porMes = ((d['por_mes'] as List?) ?? []).cast<Map>();
    final porEstado = ((d['por_estado'] as Map?) ?? {}).cast<String, dynamic>();
    final topClientes = ((d['top_clientes'] as List?) ?? []).cast<Map>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('Todo')),
            ButtonSegment(value: 30, label: Text('Ultimos 30 dias')),
            ButtonSegment(value: 7, label: Text('7 dias')),
          ],
          selected: {_dias},
          onSelectionChanged: (s) {
            setState(() => _dias = s.first);
            _cargar();
          },
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _tarjeta('Facturas', '${resumen['facturas'] ?? 0}')),
            const SizedBox(width: 8),
            Expanded(child: _tarjeta('ITBIS', dinero(resumen['itbis'] as num?))),
          ],
        ),
        const SizedBox(height: 8),
        _tarjeta('Total facturado', dinero(resumen['total'] as num?), grande: true),
        const SizedBox(height: 24),
        const Text('Total por mes',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        _graficoMeses(porMes),
        const SizedBox(height: 24),
        const Text('Facturas por estado',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        _graficoEstados(porEstado),
        if (topClientes.isNotEmpty) ...[
          const SizedBox(height: 24),
          const Text('Mejores clientes',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          for (final c in topClientes)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(c['nombre']?.toString() ?? ''),
              subtitle: Text('${c['cantidad']} facturas'),
              trailing: Text(dinero(c['total'] as num?)),
            ),
        ],
      ],
    );
  }

  Widget _tarjeta(String titulo, String valor, {bool grande = false}) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(titulo),
              const SizedBox(height: 4),
              Text(valor,
                  style: TextStyle(
                      fontSize: grande ? 26 : 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      );

  Widget _graficoMeses(List<Map> porMes) {
    final hayDatos =
        porMes.any((m) => ((m['total'] as num?) ?? 0) > 0);
    if (!hayDatos) {
      return const SizedBox(
          height: 80, child: Center(child: Text('Sin datos todavia.')));
    }
    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= porMes.length) return const SizedBox();
                  final mes = int.tryParse(
                          porMes[i]['periodo'].toString().split('-').last) ??
                      1;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(_meses[(mes - 1).clamp(0, 11)],
                        style: const TextStyle(fontSize: 10)),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < porMes.length; i++)
              BarChartGroupData(x: i, barRods: [
                BarChartRodData(
                  toY: ((porMes[i]['total'] as num?) ?? 0).toDouble(),
                  width: 14,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ]),
          ],
        ),
      ),
    );
  }

  Widget _graficoEstados(Map<String, dynamic> porEstado) {
    final datos = porEstado.entries
        .where((e) => ((e.value as num?) ?? 0) > 0)
        .toList();
    if (datos.isEmpty) {
      return const SizedBox(
          height: 80, child: Center(child: Text('Sin datos todavia.')));
    }
    return Row(
      children: [
        SizedBox(
          width: 160,
          height: 160,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 28,
              sections: [
                for (final e in datos)
                  PieChartSectionData(
                    value: (e.value as num).toDouble(),
                    title: '${e.value}',
                    radius: 50,
                    color: colorEstado(e.key),
                    titleStyle: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 24),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final e in datos)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Container(width: 12, height: 12, color: colorEstado(e.key)),
                    const SizedBox(width: 8),
                    Text(e.key),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
