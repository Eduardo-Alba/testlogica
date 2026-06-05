import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../services/budget_service.dart';

/// Tarjeta superior que muestra el estado general del presupuesto:
/// monto total, gastado, restante y barra de progreso visual.
class TarjetaResumenPresupuesto extends StatelessWidget {
  const TarjetaResumenPresupuesto({super.key});

  @override
  Widget build(BuildContext context) {
    final servicio = context.watch<BudgetService>();
    final formato = NumberFormat.currency(
      locale: 'es_DO',
      symbol: 'RD\$',
      decimalDigits: 2,
    );

    final porcentaje = servicio.porcentajePresupuestoUsado();
    final restante = servicio.presupuestoRestante();
    final excedido = porcentaje > 1.0;

    Color colorBarra;
    if (excedido) {
      colorBarra = Colors.red.shade400;
    } else if (porcentaje > 0.8) {
      colorBarra = Colors.orange.shade400;
    } else {
      colorBarra = Colors.green.shade400;
    }

    return Card(
      elevation: 4,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Presupuesto mensual',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Text(
                  formato.format(servicio.presupuestoMensual),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: porcentaje.clamp(0.0, 1.0),
                minHeight: 12,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(colorBarra),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Gastado', style: TextStyle(color: Colors.grey.shade600)),
                    Text(
                      formato.format(servicio.totalGastosMesActual()),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      excedido ? 'Excedido' : 'Disponible',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    Text(
                      formato.format(restante.abs()),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: excedido ? Colors.red.shade600 : Colors.green.shade700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _Indicador(
                  etiqueta: 'Ingresos',
                  monto: formato.format(servicio.totalIngresos),
                  color: Colors.green.shade600,
                  icono: Icons.arrow_upward,
                ),
                _Indicador(
                  etiqueta: 'Gastos',
                  monto: formato.format(servicio.totalGastos),
                  color: Colors.red.shade600,
                  icono: Icons.arrow_downward,
                ),
                _Indicador(
                  etiqueta: 'Balance',
                  monto: formato.format(servicio.balance),
                  color: servicio.balance >= 0
                      ? Colors.blue.shade700
                      : Colors.red.shade700,
                  icono: Icons.account_balance_wallet,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Indicador extends StatelessWidget {
  final String etiqueta;
  final String monto;
  final Color color;
  final IconData icono;

  const _Indicador({
    required this.etiqueta,
    required this.monto,
    required this.color,
    required this.icono,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icono, color: color, size: 20),
        const SizedBox(height: 4),
        Text(etiqueta, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        const SizedBox(height: 2),
        Text(
          monto,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
