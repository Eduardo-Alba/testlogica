import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/transaccion.dart';
import '../services/budget_service.dart';

/// Pantalla que muestra un desglose visual de los gastos por categoria.
/// Permite ver donde se esta yendo el dinero y comparar contra el total.
class ResumenScreen extends StatelessWidget {
  const ResumenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final servicio = context.watch<BudgetService>();
    final gastosPorCategoria = servicio.gastosPorCategoria();
    final totalGastos = servicio.totalGastos;
    final formato = NumberFormat.currency(
      locale: 'es_DO',
      symbol: 'RD\$',
      decimalDigits: 2,
    );

    // Ordenar categorias por monto descendente.
    final entradas = gastosPorCategoria.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(title: const Text('Resumen por categoria')),
      body: entradas.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.pie_chart_outline,
                      size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    'No hay gastos registrados aun',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          'Total de gastos',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          formato.format(totalGastos),
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.red.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ...entradas.map((entrada) {
                  final porcentaje =
                      totalGastos > 0 ? entrada.value / totalGastos : 0.0;
                  return _BarraCategoria(
                    categoria: entrada.key,
                    monto: entrada.value,
                    porcentaje: porcentaje,
                    formato: formato,
                  );
                }),
              ],
            ),
    );
  }
}

class _BarraCategoria extends StatelessWidget {
  final Categoria categoria;
  final double monto;
  final double porcentaje;
  final NumberFormat formato;

  const _BarraCategoria({
    required this.categoria,
    required this.monto,
    required this.porcentaje,
    required this.formato,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(categoria.icono, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 8),
                Text(
                  categoria.etiqueta,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  formato.format(monto),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: porcentaje,
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${(porcentaje * 100).toStringAsFixed(1)}% del total',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
