import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../exceptions/budget_exceptions.dart';
import '../models/transaccion.dart';
import '../services/budget_service.dart';

/// Pantalla para registrar una nueva transaccion.
///
/// Demuestra el manejo de errores y excepciones de tres maneras:
/// 1. Validacion en el formulario (Form/TextFormField).
/// 2. Captura de excepciones especificas del dominio en try/catch.
/// 3. Dialogo de confirmacion cuando el negocio lanza una advertencia
///    (PresupuestoExcedidoException).
class AgregarTransaccionScreen extends StatefulWidget {
  const AgregarTransaccionScreen({super.key});

  @override
  State<AgregarTransaccionScreen> createState() =>
      _AgregarTransaccionScreenState();
}

class _AgregarTransaccionScreenState extends State<AgregarTransaccionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descripcionCtrl = TextEditingController();
  final _montoCtrl = TextEditingController();

  TipoTransaccion _tipo = TipoTransaccion.gasto;
  Categoria _categoria = Categoria.alimentacion;
  DateTime _fecha = DateTime.now();
  bool _guardando = false;

  @override
  void dispose() {
    _descripcionCtrl.dispose();
    _montoCtrl.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFecha() async {
    final fechaSeleccionada = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('es'),
    );
    if (fechaSeleccionada != null) {
      setState(() => _fecha = fechaSeleccionada);
    }
  }

  Future<void> _guardar({bool forzar = false}) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);

    final monto = double.parse(_montoCtrl.text.replaceAll(',', '.'));
    final servicio = context.read<BudgetService>();

    try {
      await servicio.agregarTransaccion(
        descripcion: _descripcionCtrl.text,
        monto: monto,
        tipo: _tipo,
        categoria: _categoria,
        fecha: _fecha,
        forzar: forzar,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaccion agregada correctamente'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      }
    } on PresupuestoExcedidoException catch (e) {
      // Caso especial: la excepcion es una advertencia. Le preguntamos al
      // usuario si quiere continuar de todas formas.
      setState(() => _guardando = false);
      if (!mounted) return;
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: Icon(Icons.warning_amber_rounded,
              color: Colors.orange.shade700, size: 48),
          title: const Text('Excede el presupuesto'),
          content: Text(
            '${e.mensaje}\n\n¿Deseas registrar la transaccion de todas formas?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Registrar igual'),
            ),
          ],
        ),
      );
      if (confirmar == true) {
        _guardar(forzar: true);
      }
    } on BudgetException catch (e) {
      // Cualquier otra excepcion del dominio: mostrar mensaje y continuar.
      setState(() => _guardando = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.mensaje),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    } catch (e) {
      // Excepcion no controlada: capturamos para que la app no se caiga.
      setState(() => _guardando = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error inesperado: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final esGasto = _tipo == TipoTransaccion.gasto;

    return Scaffold(
      appBar: AppBar(title: const Text('Nueva transaccion')),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Selector de tipo (ingreso / gasto).
            SegmentedButton<TipoTransaccion>(
              segments: const [
                ButtonSegment(
                  value: TipoTransaccion.gasto,
                  label: Text('Gasto'),
                  icon: Icon(Icons.arrow_downward),
                ),
                ButtonSegment(
                  value: TipoTransaccion.ingreso,
                  label: Text('Ingreso'),
                  icon: Icon(Icons.arrow_upward),
                ),
              ],
              selected: {_tipo},
              onSelectionChanged: (seleccion) {
                setState(() {
                  _tipo = seleccion.first;
                  // Cambiar a una categoria coherente con el tipo.
                  if (_tipo == TipoTransaccion.ingreso) {
                    _categoria = Categoria.salario;
                  } else {
                    _categoria = Categoria.alimentacion;
                  }
                });
              },
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _descripcionCtrl,
              decoration: const InputDecoration(
                labelText: 'Descripcion',
                hintText: 'Ej: Supermercado, Salario quincenal',
                prefixIcon: Icon(Icons.description),
                border: OutlineInputBorder(),
              ),
              maxLength: 60,
              validator: (valor) {
                if (valor == null || valor.trim().isEmpty) {
                  return 'Ingresa una descripcion';
                }
                if (valor.trim().length < 3) {
                  return 'La descripcion es muy corta';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _montoCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Monto',
                prefixText: 'RD\$ ',
                prefixIcon: Icon(Icons.attach_money),
                border: OutlineInputBorder(),
              ),
              validator: (valor) {
                if (valor == null || valor.trim().isEmpty) {
                  return 'Ingresa un monto';
                }
                final monto = double.tryParse(valor.replaceAll(',', '.'));
                if (monto == null) return 'Ingresa un numero valido';
                if (monto <= 0) return 'Debe ser mayor a cero';
                if (monto > 1000000000) return 'El monto es demasiado grande';
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<Categoria>(
              value: _categoria,
              decoration: const InputDecoration(
                labelText: 'Categoria',
                prefixIcon: Icon(Icons.category),
                border: OutlineInputBorder(),
              ),
              items: Categoria.values.map((c) {
                return DropdownMenuItem(
                  value: c,
                  child: Text('${c.icono}  ${c.etiqueta}'),
                );
              }).toList(),
              onChanged: (valor) {
                if (valor != null) setState(() => _categoria = valor);
              },
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _seleccionarFecha,
              borderRadius: BorderRadius.circular(4),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Fecha',
                  prefixIcon: Icon(Icons.calendar_today),
                  border: OutlineInputBorder(),
                ),
                child: Text(
                  DateFormat('EEEE, dd MMMM yyyy', 'es').format(_fecha),
                ),
              ),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _guardando ? null : () => _guardar(),
              icon: _guardando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save),
              label: Text(_guardando ? 'Guardando...' : 'Guardar transaccion'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: esGasto ? Colors.red.shade600 : Colors.green.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
