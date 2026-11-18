import 'package:flutter/widgets.dart';

import '../../core/api/api_client.dart';
import '../../design_system/widgets.dart';

/// Leva os erros de campo da API (400) para o formulário e mostra a mensagem geral em toast
/// (equivale ao applyApiErrors do client React).
Map<String, String> handleApiError(BuildContext context, Object error) {
  final apiError = ApiError.from(error);
  if (context.mounted) {
    showToast(context, apiError.fieldErrors.isNotEmpty ? 'Corrija os campos destacados.' : apiError.message, error: true);
  }
  return apiError.fieldErrors;
}
