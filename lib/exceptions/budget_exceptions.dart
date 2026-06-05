/// Excepciones personalizadas del dominio de la aplicacion.
///
/// Centraliza el manejo de errores de negocio para que la capa de UI
/// pueda capturarlos de forma especifica y mostrar mensajes claros al usuario.

/// Excepcion base para todos los errores de la logica de negocio.
abstract class BudgetException implements Exception {
  final String mensaje;
  const BudgetException(this.mensaje);

  @override
  String toString() => mensaje;
}

/// Se lanza cuando el monto ingresado no es valido (cero, negativo o no numerico).
class MontoInvalidoException extends BudgetException {
  const MontoInvalidoException([
    String mensaje = 'El monto debe ser un numero positivo mayor a cero.',
  ]) : super(mensaje);
}

/// Se lanza cuando la descripcion esta vacia o solo contiene espacios.
class DescripcionVaciaException extends BudgetException {
  const DescripcionVaciaException()
      : super('La descripcion no puede estar vacia.');
}

/// Se lanza cuando se intenta establecer un presupuesto invalido.
class PresupuestoInvalidoException extends BudgetException {
  const PresupuestoInvalidoException()
      : super('El presupuesto debe ser un numero positivo.');
}

/// Se lanza cuando una transaccion excederia el presupuesto disponible.
/// Es una excepcion de advertencia: la UI puede pedir confirmacion al usuario.
class PresupuestoExcedidoException extends BudgetException {
  final double excedente;
  PresupuestoExcedidoException(this.excedente)
      : super(
          'Esta transaccion excede el presupuesto mensual en '
          'RD\$${excedente.toStringAsFixed(2)}.',
        );
}

/// Se lanza cuando se intenta operar sobre una transaccion que no existe.
class TransaccionNoEncontradaException extends BudgetException {
  const TransaccionNoEncontradaException()
      : super('La transaccion solicitada no existe.');
}
