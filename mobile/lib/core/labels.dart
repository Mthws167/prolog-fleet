import 'api/models.dart';

/// Tons dos badges de status (mesmos do design system React).
enum Tone { primary, success, warning, danger, info, neutral }

typedef Labeled = ({String label, Tone tone});

const vehicleStatusLabels = <VehicleStatus, Labeled>{
  VehicleStatus.active: (label: 'Ativo', tone: Tone.success),
  VehicleStatus.inactive: (label: 'Inativo', tone: Tone.neutral),
};

const tireStatusLabels = <TireStatus, Labeled>{
  TireStatus.inUse: (label: 'Em uso', tone: Tone.primary),
  TireStatus.available: (label: 'Disponível', tone: Tone.success),
  TireStatus.underAnalysis: (label: 'Em análise', tone: Tone.warning),
  TireStatus.discarded: (label: 'Descartado', tone: Tone.neutral),
};

const serviceOrderStatusLabels = <ServiceOrderStatus, Labeled>{
  ServiceOrderStatus.open: (label: 'Aberta', tone: Tone.primary),
  ServiceOrderStatus.closed: (label: 'Fechada', tone: Tone.success),
};

const itemStatusLabels = <ItemStatus, Labeled>{
  ItemStatus.pending: (label: 'Pendente', tone: Tone.warning),
  ItemStatus.resolved: (label: 'Resolvido', tone: Tone.success),
};

const priorityLabels = <Priority, Labeled>{
  Priority.low: (label: 'Baixa', tone: Tone.neutral),
  Priority.medium: (label: 'Média', tone: Tone.info),
  Priority.high: (label: 'Alta', tone: Tone.danger),
};

const executionTypeLabels = {ExecutionType.internal: 'Interna', ExecutionType.external: 'Externa'};

const measurementUnitLabels = <MeasurementUnit, ({String label, String short})>{
  MeasurementUnit.unit: (label: 'Unidade', short: 'un'),
  MeasurementUnit.liter: (label: 'Litro', short: 'L'),
  MeasurementUnit.kilogram: (label: 'Quilograma', short: 'kg'),
  MeasurementUnit.meter: (label: 'Metro', short: 'm'),
};

const collaboratorRoleLabels = {
  CollaboratorRole.mechanic: 'Mecânico',
  CollaboratorRole.tireTechnician: 'Borracheiro',
  CollaboratorRole.painter: 'Pintor',
  CollaboratorRole.electrician: 'Eletricista',
  CollaboratorRole.other: 'Outro',
};

const axleTypeLabels = {AxleType.front: 'Dianteiro', AxleType.rear: 'Traseiro'};
const vehicleSideLabels = {VehicleSide.left: 'Esquerdo', VehicleSide.right: 'Direito'};

/// Destinos possíveis de um pneu que sai do veículo.
const unmountDestinations = <TireStatus, String>{
  TireStatus.available: 'Voltar ao estoque (disponível)',
  TireStatus.underAnalysis: 'Enviar para análise (recapadora)',
  TireStatus.discarded: 'Descartar',
};
