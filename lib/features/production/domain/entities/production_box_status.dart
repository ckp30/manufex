enum ProductionBoxStatus {
  inProduction,
  inTransit,
  completed,

  /// QC quarantine — warehouse must not receive.
  locked,

  /// QC passed — available for finished-goods putaway.
  qcPassed,

  /// QC observation hold — disposition pending, warehouse must not receive.
  observation,

  /// Observation/repack disposition finished; original box kept for audit only.
  dispositioned;

  String get storageValue => switch (this) {
    ProductionBoxStatus.inProduction => 'In-Production',
    ProductionBoxStatus.inTransit => 'In-Transit',
    ProductionBoxStatus.completed => 'Completed',
    ProductionBoxStatus.locked => 'Locked',
    ProductionBoxStatus.qcPassed => 'QC-Passed',
    ProductionBoxStatus.observation => 'Observation',
    ProductionBoxStatus.dispositioned => 'Dispositioned',
  };

  bool get isReceivableByWarehouse =>
      this == ProductionBoxStatus.inTransit ||
      this == ProductionBoxStatus.qcPassed;

  static ProductionBoxStatus fromStorage(String value) {
    return switch (value) {
      'In-Production' => ProductionBoxStatus.inProduction,
      'In-Transit' => ProductionBoxStatus.inTransit,
      'Completed' => ProductionBoxStatus.completed,
      'Locked' => ProductionBoxStatus.locked,
      'QC-Passed' => ProductionBoxStatus.qcPassed,
      'Observation' => ProductionBoxStatus.observation,
      'Dispositioned' => ProductionBoxStatus.dispositioned,
      _ => throw FormatException('Unknown production box status: $value'),
    };
  }
}
