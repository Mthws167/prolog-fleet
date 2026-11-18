import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prolog_fleet/core/api/api_client.dart';
import 'package:prolog_fleet/core/api/endpoints.dart';
import 'package:prolog_fleet/core/api/models.dart';
import 'package:prolog_fleet/core/axle_rules.dart';
import 'package:prolog_fleet/core/format.dart';
import 'package:prolog_fleet/core/providers.dart';
import 'package:prolog_fleet/core/validation.dart';

import 'support/fake_api.dart';
import 'support/harness.dart';

VehicleDetails vehicleWith(Map<String, Map<String, dynamic>?> tiresByCode) {
  final positions = [
    for (final p in FakeApi.truckPositions()) {'position': p, 'tire': tiresByCode[p['code']], 'mountedAt': tiresByCode[p['code']] == null ? null : '2026-10-02T10:00:00Z'},
  ];
  return VehicleDetails.fromJson({
    'id': 1,
    'plate': 'ABC1234',
    'brand': 'VW',
    'model': 'X',
    'type': {'id': 1, 'name': 'Toco'},
    'manufactureYear': 2022,
    'modelYear': 2022,
    'odometerKm': 10,
    'status': 'ACTIVE',
    'createdAt': '2026-10-01T10:00:00Z',
    'mountedTires': tiresByCode.values.whereType<Map<String, dynamic>>().length,
    'positions': positions,
    'photos': <Object>[],
  });
}

void main() {
  setUpAll(setUpLocale);

  group('validações replicadas da API', () {
    test('placa no padrão antigo ou Mercosul', () {
      expect(plateRegex.hasMatch('ABC1234'), isTrue);
      expect(plateRegex.hasMatch('abc1d23'), isTrue);
      expect(plateRegex.hasMatch('ABC-1234'), isTrue);
      expect(plateRegex.hasMatch('AB12345'), isFalse);
    });

    test('CNPJ confere os dígitos verificadores', () {
      expect(isValidCnpj('11.222.333/0001-81'), isTrue);
      expect(isValidCnpj('11.222.333/0001-82'), isFalse);
      expect(isValidCnpj('11111111111111'), isFalse);
    });

    test('campo numérico: obrigatório, faixa, inteiro e casas decimais', () {
      final money = numberField(min: 0, minMessage: 'Não pode ser negativo', decimals: 2, decimalsMessage: 'Duas casas');
      expect(money(''), 'Campo obrigatório');
      expect(money('-1'), 'Não pode ser negativo');
      expect(money('10,555'), 'Duas casas');
      expect(money('10,55'), isNull);
      expect(numberField(integer: true)('1.5'), 'Use apenas números inteiros');
      expect(numberField(required: false)(''), isNull);
      expect(numberField(greaterThan: 0, greaterThanMessage: 'Maior que zero')('0'), 'Maior que zero');
    });
  });

  group('regras do eixo espelhadas no client', () {
    final pn = FakeApi.tire(1, 'PN1', status: 'IN_USE');
    final pn2 = FakeApi.tire(2, 'PN2', status: 'IN_USE');

    test('medida do eixo vem dos pneus já aplicados nele', () {
      final v = vehicleWith({'111': pn});
      final free121 = v.positions.firstWhere((s) => s.position.code == '121');
      final free211 = v.positions.firstWhere((s) => s.position.code == '211');
      expect(axleDimension(v, free121)?.label, '295/80 R22.5');
      expect(axleDimension(v, free211), isNull);
      // Na substituição o próprio pneu sai, então o único pneu do eixo não restringe a medida.
      final slot111 = v.positions.firstWhere((s) => s.position.code == '111');
      expect(axleDimension(v, slot111, ignoreSlotTire: true), isNull);
    });

    test('desvínculo bloqueado quando desbalanceia o eixo (1x1), liberado quando esvazia (1x0)', () {
      final full = vehicleWith({'111': pn, '121': pn2});
      expect(unmountUnbalancesAxle(full, full.positions.first), isTrue);
      final single = vehicleWith({'111': pn});
      expect(unmountUnbalancesAxle(single, single.positions.first), isFalse);
    });

    test('rodado duplo: tirar do lado com mais pneus é permitido (2x1)', () {
      final v = vehicleWith({'211': pn, '212': pn2, '221': FakeApi.tire(3, 'PN3', status: 'IN_USE')});
      expect(unmountUnbalancesAxle(v, v.positions.firstWhere((s) => s.position.code == '212')), isFalse);
      expect(unmountUnbalancesAxle(v, v.positions.firstWhere((s) => s.position.code == '221')), isTrue);
    });
  });

  group('formatação pt-BR', () {
    test('placa, CNPJ, moeda e quilometragem', () {
      expect(formatPlate('ABC1234'), 'ABC-1234');
      expect(formatPlate('ABC1D23'), 'ABC1D23');
      expect(maskCnpj('11222333000181'), '11.222.333/0001-81');
      expect(formatCurrency(1609.9), 'R\$ 1.609,90');
      expect(formatKm(240120), '240.120 km');
      expect(parseNumber('22,5'), 22.5);
    });
  });

  group('contrato com a API', () {
    test('enums usam os nomes da API', () {
      expect(TireStatus.underAnalysis.apiName, 'UNDER_ANALYSIS');
      expect(CollaboratorRole.tireTechnician.apiName, 'TIRE_TECHNICIAN');
      expect(cleanParams({'status': TireStatus.available, 'search': '', 'page': 0, 'x': null}), {'status': 'AVAILABLE', 'page': 0});
      expect(const ListQuery(order: 'plate,asc').params, {'page': 0, 'size': 20, 'sort': 'plate', 'direction': 'asc'});
    });

    test('ApiError lê o RFC 7807 com erros de campo e o código estável', () {
      final error = DioException(
        requestOptions: RequestOptions(),
        response: Response(
          requestOptions: RequestOptions(),
          statusCode: 400,
          data: {
            'status': 400,
            'code': 'VALIDATION_ERROR',
            'detail': 'Dados inválidos',
            'errors': [
              {'field': 'plate', 'message': 'Placa inválida'},
            ],
          },
        ),
      );
      final parsed = ApiError.from(error);
      expect(parsed.code, 'VALIDATION_ERROR');
      expect(parsed.fieldErrors, {'plate': 'Placa inválida'});
      expect(ApiError.from(DioException(requestOptions: RequestOptions())).message, contains('conectar'));
    });

    test('nova tentativa só para rede ou 5xx (4xx é definitivo)', () {
      DioException withStatus(int s) => DioException(requestOptions: RequestOptions(), response: Response(requestOptions: RequestOptions(), statusCode: s));
      expect(retryPolicy(0, withStatus(503)), isNotNull);
      expect(retryPolicy(0, withStatus(404)), isNull);
      expect(retryPolicy(2, withStatus(503)), isNull);
      expect(retryPolicy(0, StateError('bug')), isNull);
    });
  });
}
