import 'package:intl/intl.dart';

/// Formatação pt-BR, igual à de web/src/lib/format.ts.
final _currency = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');
final _number = NumberFormat.decimalPattern('pt_BR');
final _decimal = NumberFormat('#,##0.###', 'pt_BR');
final _date = DateFormat('dd/MM/yyyy', 'pt_BR');
final _dateTime = DateFormat('dd/MM/yyyy, HH:mm', 'pt_BR');

String formatCurrency(num? value) => value == null ? '—' : _currency.format(value);
String formatNumber(num? value) => value == null ? '—' : _number.format(value);
String formatDecimal(num? value) => value == null ? '—' : _decimal.format(value);
String formatKm(num? value) => value == null ? '—' : '${_number.format(value)} km';
String formatPsi(num? value) => value == null ? '—' : '${_decimal.format(value)} PSI';
String formatDate(DateTime? value) => value == null ? '—' : _date.format(value);
String formatDateTime(DateTime? value) => value == null ? '—' : _dateTime.format(value);

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
}

/// Placa no formato de exibição: ABC-1234 (antiga) ou ABC1D23 (Mercosul).
String formatPlate(String plate) =>
    RegExp(r'^[A-Z]{3}\d{4}$').hasMatch(plate) ? '${plate.substring(0, 3)}-${plate.substring(3)}' : plate;

/// Máscara de CNPJ enquanto o usuário digita (00.000.000/0000-00).
String maskCnpj(String value) {
  final d = value.replaceAll(RegExp(r'\D'), '');
  final digits = d.length > 14 ? d.substring(0, 14) : d;
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i == 2 || i == 5) b.write('.');
    if (i == 8) b.write('/');
    if (i == 12) b.write('-');
    b.write(digits[i]);
  }
  return b.toString();
}

/// Converte o texto de um campo numérico (aceita vírgula decimal).
num? parseNumber(String? text) {
  final t = text?.trim().replaceAll(',', '.') ?? '';
  if (t.isEmpty) return null;
  return num.tryParse(t);
}
