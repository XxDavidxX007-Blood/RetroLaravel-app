import 'package:intl/intl.dart';

final _miles = NumberFormat('#,##0', 'es_CO');

/// Pesos colombianos, p. ej. "$ 25.000".
String dinero(num? valor) => '\$ ${_miles.format(valor ?? 0)}';

String fechaHora(DateTime? d) => d == null ? '' : DateFormat('dd/MM/yyyy HH:mm').format(d.toLocal());

String fecha(DateTime? d) => d == null ? '' : DateFormat('dd/MM/yyyy').format(d.toLocal());

DateTime? parseFecha(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());

double toDouble(dynamic v) => v is num ? v.toDouble() : double.tryParse('${v ?? 0}') ?? 0;

int toInt(dynamic v) => v is int ? v : int.tryParse('${v ?? 0}') ?? 0;
