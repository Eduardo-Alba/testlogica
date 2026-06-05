import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../exceptions/budget_exceptions.dart';
import '../models/transaccion.dart';

/// Servicio que encapsula toda la logica de negocio del gestor de presupuesto.
///
/// Extiende [ChangeNotifier] para que la UI se suscriba a cambios mediante
/// Provider. La capa de UI nunca manipula datos directamente: siempre invoca
/// metodos de este servicio, lo que mantiene la logica de negocio aislada y
/// testeable independientemente del framework grafico.
class BudgetService extends ChangeNotifier {
  static const String _kTransaccionesKey = 'transacciones';
  static const String _kPresupuestoKey = 'presupuesto_mensual';

  final List<Transaccion> _transacciones = [];
  double _presupuestoMensual = 0.0;
  bool _cargado = false;

  /// Lista inmutable de transacciones (la UI no puede modificarla directamente).
  List<Transaccion> get transacciones => List.unmodifiable(_transacciones);

  double get presupuestoMensual => _presupuestoMensual;
  bool get cargado => _cargado;

  /// Carga el estado persistido al iniciar la aplicacion.
  Future<void> cargarDatos() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_kTransaccionesKey) ?? '';
    _transacciones
      ..clear()
      ..addAll(Transaccion.listFromJsonString(jsonString));
    _presupuestoMensual = prefs.getDouble(_kPresupuestoKey) ?? 0.0;
    _cargado = true;
    notifyListeners();
  }

  Future<void> _persistir() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kTransaccionesKey,
      Transaccion.listToJsonString(_transacciones),
    );
    await prefs.setDouble(_kPresupuestoKey, _presupuestoMensual);
  }

  // ---------------------------------------------------------------------------
  // OPERACIONES DE NEGOCIO
  // ---------------------------------------------------------------------------

  /// Define el presupuesto mensual.
  /// Lanza [PresupuestoInvalidoException] si el monto es <= 0.
  Future<void> establecerPresupuesto(double monto) async {
    if (monto <= 0 || monto.isNaN || monto.isInfinite) {
      throw const PresupuestoInvalidoException();
    }
    _presupuestoMensual = monto;
    await _persistir();
    notifyListeners();
  }

  /// Agrega una nueva transaccion luego de validar sus datos.
  ///
  /// Si [forzar] es false (por defecto) y la transaccion es un gasto que
  /// excederia el presupuesto, se lanza [PresupuestoExcedidoException] para
  /// que la UI pueda pedir confirmacion al usuario antes de continuar.
  Future<void> agregarTransaccion({
    required String descripcion,
    required double monto,
    required TipoTransaccion tipo,
    required Categoria categoria,
    DateTime? fecha,
    bool forzar = false,
  }) async {
    // Validaciones de entrada.
    final descripcionLimpia = descripcion.trim();
    if (descripcionLimpia.isEmpty) {
      throw const DescripcionVaciaException();
    }
    if (monto <= 0 || monto.isNaN || monto.isInfinite) {
      throw const MontoInvalidoException();
    }

    // Validacion de regla de negocio: presupuesto excedido.
    if (!forzar && tipo == TipoTransaccion.gasto && _presupuestoMensual > 0) {
      final gastosActuales = totalGastosMesActual();
      final nuevoTotal = gastosActuales + monto;
      if (nuevoTotal > _presupuestoMensual) {
        throw PresupuestoExcedidoException(nuevoTotal - _presupuestoMensual);
      }
    }

    final transaccion = Transaccion(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      descripcion: descripcionLimpia,
      monto: monto,
      tipo: tipo,
      categoria: categoria,
      fecha: fecha ?? DateTime.now(),
    );

    _transacciones.add(transaccion);
    await _persistir();
    notifyListeners();
  }

  /// Elimina una transaccion por su id.
  /// Lanza [TransaccionNoEncontradaException] si no existe.
  Future<void> eliminarTransaccion(String id) async {
    final indice = _transacciones.indexWhere((t) => t.id == id);
    if (indice == -1) {
      throw const TransaccionNoEncontradaException();
    }
    _transacciones.removeAt(indice);
    await _persistir();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // CALCULOS / CONSULTAS
  // ---------------------------------------------------------------------------

  /// Suma de todos los ingresos registrados.
  double get totalIngresos => _transacciones
      .where((t) => t.tipo == TipoTransaccion.ingreso)
      .fold(0.0, (sum, t) => sum + t.monto);

  /// Suma de todos los gastos registrados.
  double get totalGastos => _transacciones
      .where((t) => t.tipo == TipoTransaccion.gasto)
      .fold(0.0, (sum, t) => sum + t.monto);

  /// Balance disponible: ingresos menos gastos.
  double get balance => totalIngresos - totalGastos;

  /// Suma de gastos del mes calendario actual.
  double totalGastosMesActual() {
    final ahora = DateTime.now();
    return _transacciones
        .where((t) =>
            t.tipo == TipoTransaccion.gasto &&
            t.fecha.year == ahora.year &&
            t.fecha.month == ahora.month)
        .fold(0.0, (sum, t) => sum + t.monto);
  }

  /// Porcentaje del presupuesto consumido en el mes actual (0.0 a 1.0+).
  /// Retorna 0 si no hay presupuesto definido.
  double porcentajePresupuestoUsado() {
    if (_presupuestoMensual <= 0) return 0.0;
    return totalGastosMesActual() / _presupuestoMensual;
  }

  /// Monto restante del presupuesto del mes actual.
  /// Puede ser negativo si se excedio.
  double presupuestoRestante() =>
      _presupuestoMensual - totalGastosMesActual();

  /// Agrupa los gastos por categoria y retorna un mapa
  /// { categoria: monto_total }.
  Map<Categoria, double> gastosPorCategoria() {
    final mapa = <Categoria, double>{};
    for (final t in _transacciones) {
      if (t.tipo == TipoTransaccion.gasto) {
        mapa[t.categoria] = (mapa[t.categoria] ?? 0.0) + t.monto;
      }
    }
    return mapa;
  }

  /// Transacciones ordenadas de mas reciente a mas antigua.
  List<Transaccion> transaccionesOrdenadas() {
    final copia = List<Transaccion>.from(_transacciones);
    copia.sort((a, b) => b.fecha.compareTo(a.fecha));
    return copia;
  }
}
