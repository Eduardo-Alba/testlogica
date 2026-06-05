import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../exceptions/budget_exceptions.dart';
import '../models/transaccion.dart';
import '../services/budget_service.dart';
import '../widgets/tarjeta_resumen.dart';
import 'agregar_transaccion_screen.dart';
import 'resumen_screen.dart';

/// Pantalla principal: muestra el resumen del presupuesto y la lista de
/// transacciones, con accesos para agregar nuevas o ver el resumen detallado.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _mostrarDialogoPresupuesto(BuildContext context) async {
    final controlador = TextEditingController(
      text: context.read<BudgetService>().presupuestoMensual > 0
          ? context.read<BudgetService>().presupuestoMensual.toStringAsFixed(2)
          : '',
    );
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Establecer presupuesto mensual'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controlador,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              prefixText: 'RD\$ ',
              labelText: 'Monto',
              border: OutlineInputBorder(),
            ),
            validator: (valor) {
              if (valor == null || valor.trim().isEmpty) {
                return 'Ingresa un monto';
              }
              final monto = double.tryParse(valor.replaceAll(',', '.'));
              if (monto == null) return 'Ingresa un numero valido';
              if (monto <= 0) return 'Debe ser mayor a cero';
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final monto = double.parse(controlador.text.replaceAll(',', '.'));
              try {
                await ctx.read<BudgetService>().establecerPresupuesto(monto);
                if (ctx.mounted) Navigator.of(ctx).pop();
              } on BudgetException catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text(e.mensaje)),
                  );
                }
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final servicio = context.watch<BudgetService>();
    final transacciones = servicio.transaccionesOrdenadas();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestor de Presupuesto'),
        actions: [
          IconButton(
            icon: const Icon(Icons.pie_chart),
            tooltip: 'Resumen por categoria',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ResumenScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Establecer presupuesto',
            onPressed: () => _mostrarDialogoPresupuesto(context),
          ),
        ],
      ),
      body: Column(
        children: [
          const TarjetaResumenPresupuesto(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Text(
                  'Transacciones recientes',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Text(
                  '${transacciones.length} en total',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: transacciones.isEmpty
                ? _EstadoVacio(
                    onAgregar: () => _abrirAgregar(context),
                    haPresupuesto: servicio.presupuestoMensual > 0,
                    onConfigurar: () => _mostrarDialogoPresupuesto(context),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80),
                    itemCount: transacciones.length,
                    itemBuilder: (ctx, i) => _ItemTransaccion(
                      transaccion: transacciones[i],
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirAgregar(context),
        icon: const Icon(Icons.add),
        label: const Text('Agregar'),
      ),
    );
  }

  void _abrirAgregar(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AgregarTransaccionScreen()),
    );
  }
}

class _EstadoVacio extends StatelessWidget {
  final VoidCallback onAgregar;
  final VoidCallback onConfigurar;
  final bool haPresupuesto;

  const _EstadoVacio({
    required this.onAgregar,
    required this.onConfigurar,
    required this.haPresupuesto,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text(
              'Aun no hay transacciones',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              haPresupuesto
                  ? 'Comienza agregando tu primer ingreso o gasto.'
                  : 'Primero establece tu presupuesto mensual y luego agrega transacciones.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            if (!haPresupuesto)
              OutlinedButton.icon(
                onPressed: onConfigurar,
                icon: const Icon(Icons.tune),
                label: const Text('Configurar presupuesto'),
              ),
          ],
        ),
      ),
    );
  }
}

class _ItemTransaccion extends StatelessWidget {
  final Transaccion transaccion;
  const _ItemTransaccion({required this.transaccion});

  @override
  Widget build(BuildContext context) {
    final formato = NumberFormat.currency(
      locale: 'es_DO',
      symbol: 'RD\$',
      decimalDigits: 2,
    );
    final esIngreso = transaccion.tipo == TipoTransaccion.ingreso;
    final color = esIngreso ? Colors.green.shade600 : Colors.red.shade600;
    final signo = esIngreso ? '+' : '-';

    return Dismissible(
      key: ValueKey(transaccion.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red.shade400,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Eliminar transaccion'),
                content: const Text(
                  '¿Estas seguro de eliminar esta transaccion?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('Eliminar'),
                  ),
                ],
              ),
            ) ??
            false;
      },
      onDismissed: (_) async {
        try {
          await context
              .read<BudgetService>()
              .eliminarTransaccion(transaccion.id);
        } on BudgetException catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(e.mensaje)),
            );
          }
        }
      },
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: color.withOpacity(0.15),
            child: Text(
              transaccion.categoria.icono,
              style: const TextStyle(fontSize: 18),
            ),
          ),
          title: Text(
            transaccion.descripcion,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '${transaccion.categoria.etiqueta} · '
            '${DateFormat('dd MMM yyyy', 'es').format(transaccion.fecha)}',
          ),
          trailing: Text(
            '$signo${formato.format(transaccion.monto)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}
