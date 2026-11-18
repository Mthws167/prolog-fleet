import 'format.dart';

/// Validações replicadas no client para feedback imediato (mesmas de web/src/lib/validation.ts).
/// A fonte da verdade continua sendo a API, que valida tudo de novo.
final plateRegex = RegExp(r'^[A-Za-z]{3}-?[0-9][A-Za-z0-9][0-9]{2}$');
final fireNumberRegex = RegExp(r'^[A-Za-z0-9-]+$');

typedef Validator = String? Function(String?);

Validator requiredText(String message, {int? max}) => (v) {
      final t = v?.trim() ?? '';
      if (t.isEmpty) return message;
      if (max != null && t.length > max) return 'Máximo de $max caracteres';
      return null;
    };

Validator optionalText({required int max}) => (v) => (v?.length ?? 0) > max ? 'Máximo de $max caracteres' : null;

/// Campo numérico com regras de faixa, inteiro e casas decimais.
Validator numberField({
  bool required = true,
  String requiredMessage = 'Campo obrigatório',
  bool integer = false,
  String integerMessage = 'Use apenas números inteiros',
  num? min,
  String? minMessage,
  num? greaterThan,
  String? greaterThanMessage,
  num? max,
  String? maxMessage,
  int? decimals,
  String? decimalsMessage,
  String? Function(num value)? extra,
}) =>
    (text) {
      final raw = text?.trim() ?? '';
      if (raw.isEmpty) return required ? requiredMessage : null;
      final n = parseNumber(raw);
      if (n == null) return 'Número inválido';
      if (integer && n != n.truncate()) return integerMessage;
      if (min != null && n < min) return minMessage ?? 'Mínimo $min';
      if (greaterThan != null && n <= greaterThan) return greaterThanMessage ?? 'Deve ser maior que $greaterThan';
      if (max != null && n > max) return maxMessage ?? 'Máximo $max';
      if (decimals != null && !hasMaxDecimals(n, decimals)) return decimalsMessage ?? 'Use no máximo $decimals casas decimais';
      return extra?.call(n);
    };

/// No máximo [places] casas decimais.
bool hasMaxDecimals(num n, int places) {
  final factor = _pow10(places);
  return ((n * factor).round() - n * factor).abs() < 1e-9;
}

num _pow10(int p) => [1, 10, 100, 1000, 10000][p];

bool isValidCnpj(String value) {
  final digits = value.replaceAll(RegExp(r'\D'), '');
  if (digits.length != 14 || RegExp(r'^(\d)\1{13}$').hasMatch(digits)) return false;
  int calc(int length) {
    final weights = length == 12 ? [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2] : [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
    var sum = 0;
    for (var i = 0; i < weights.length; i++) {
      sum += int.parse(digits[i]) * weights[i];
    }
    final rest = sum % 11;
    return rest < 2 ? 0 : 11 - rest;
  }

  return calc(12) == int.parse(digits[12]) && calc(13) == int.parse(digits[13]);
}
