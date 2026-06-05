import 'dart:convert';

/// Tipo de transaccion: ingreso o gasto.
enum TipoTransaccion {
  ingreso('Ingreso'),
  gasto('Gasto');

  final String etiqueta;
  const TipoTransaccion(this.etiqueta);
}

/// Categorias predefinidas para clasificar transacciones.
enum Categoria {
  alimentacion('Alimentacion', '🍽️'),
  transporte('Transporte', '🚗'),
  vivienda('Vivienda', '🏠'),
  servicios('Servicios', '💡'),
  salud('Salud', '⚕️'),
  entretenimiento('Entretenimiento', '🎬'),
  educacion('Educacion', '📚'),
  salario('Salario', '💼'),
  otro('Otro', '📌');

  final String etiqueta;
  final String icono;
  const Categoria(this.etiqueta, this.icono);
}

/// Modelo inmutable que representa una transaccion financiera.
class Transaccion {
  final String id;
  final String descripcion;
  final double monto;
  final TipoTransaccion tipo;
  final Categoria categoria;
  final DateTime fecha;

  Transaccion({
    required this.id,
    required this.descripcion,
    required this.monto,
    required this.tipo,
    required this.categoria,
    required this.fecha,
  });

  /// Serializa la transaccion a un mapa JSON para persistencia.
  Map<String, dynamic> toJson() => {
        'id': id,
        'descripcion': descripcion,
        'monto': monto,
        'tipo': tipo.name,
        'categoria': categoria.name,
        'fecha': fecha.toIso8601String(),
      };

  /// Reconstruye una transaccion desde su representacion JSON.
  factory Transaccion.fromJson(Map<String, dynamic> json) => Transaccion(
        id: json['id'] as String,
        descripcion: json['descripcion'] as String,
        monto: (json['monto'] as num).toDouble(),
        tipo: TipoTransaccion.values.firstWhere(
          (e) => e.name == json['tipo'],
          orElse: () => TipoTransaccion.gasto,
        ),
        categoria: Categoria.values.firstWhere(
          (e) => e.name == json['categoria'],
          orElse: () => Categoria.otro,
        ),
        fecha: DateTime.parse(json['fecha'] as String),
      );

  /// Convierte una lista de transacciones a string JSON.
  static String listToJsonString(List<Transaccion> transacciones) =>
      jsonEncode(transacciones.map((t) => t.toJson()).toList());

  /// Reconstruye una lista de transacciones desde un string JSON.
  static List<Transaccion> listFromJsonString(String jsonString) {
    if (jsonString.isEmpty) return [];
    final List<dynamic> data = jsonDecode(jsonString) as List<dynamic>;
    return data
        .map((item) => Transaccion.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
