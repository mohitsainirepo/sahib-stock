enum UserRole {
  admin('Admin', 'Full access, manage users, approve all'),
  manager('Manager', 'Manage stock, start counts, approve variances'),
  storekeeper('Storekeeper', 'MRN, transfers, prod. issues & counts (assigned centres)'),
  auditor('Auditor', 'Read-only access to stock & audit logs');

  const UserRole(this.label, this.description);
  final String label;
  final String description;

  bool get canApprove => this == admin || this == manager;
  bool get canRecordMovement =>
      this == admin || this == manager || this == storekeeper;
  bool get canCountStock =>
      this == admin || this == manager || this == storekeeper;
  bool get canManageMasterData => this == admin || this == manager;
  bool get canViewAllLocations => this == admin || this == manager || this == auditor;
}

enum StockModule {
  rawMaterial('Raw Material'),
  bulk('Bulk'),
  system('System');

  const StockModule(this.label);
  final String label;
}

enum RawMaterialCategory {
  technical('Technical', 'TEC'),
  solvent('Solvent', 'SOL'),
  emulsifier('Emulsifier', 'EMU'),
  filler('Filler / Carrier', 'FIL'),
  additive('Additive', 'ADD'),
  packaging('Packaging', 'PKG');

  const RawMaterialCategory(this.label, this.shortCode);
  final String label;
  final String shortCode;
}

enum BulkContainerType {
  tank('Storage Tank', 'TNK'),
  ibc('IBC Tote', 'IBC'),
  drum('Drum', 'DRM'),
  silo('Silo', 'SLO'),
  loose('Loose / Stack', 'LSE');

  const BulkContainerType(this.label, this.shortCode);
  final String label;
  final String shortCode;
}

enum DocumentType {
  mrn('MRN'),
  transfer('Transfer'),
  productionIssue('Prod. Issue');

  const DocumentType(this.label);
  final String label;
}

enum MovementType {
  mrn('MRN'),
  transferOut('Transfer Out'),
  transferIn('Transfer In'),
  outward('Prod. Issue');

  const MovementType(this.label);
  final String label;

  bool get isAddition => this == mrn || this == transferIn;
}

enum MrnQcStatus {
  accepted('Accepted', 'Added to live stock immediately'),
  qcHold('QC Hold', 'Logged only — stock updates after QC release');

  const MrnQcStatus(this.label, this.description);
  final String label;
  final String description;
}

enum ApprovalStatus {
  pending('Pending'),
  approved('Approved'),
  rejected('Rejected');

  const ApprovalStatus(this.label);
  final String label;
}

enum SeriesType {
  rawSku('Raw Material SKU', 'Used when adding new Raw Materials'),
  bulkSku('Bulk Product SKU', 'Used when adding new Bulk Products / Tanks'),
  rawBatch('Raw Material Batch', 'Internal batch / lot number on Raw Mat. & MRN'),
  productionBatch('Production / Bulk Batch', 'Used for Bulk products & Prod. Issues'),
  mrn('MRN Voucher No.', 'Multi-item Material Receipt Notes'),
  transfer('Stock Transfer No.', 'Inter-centre Stock Transfer slips'),
  productionIssue('Prod. Issue Slip No.', 'Issues strictly for Production');

  const SeriesType(this.label, this.description);
  final String label;
  final String description;
}

enum SeriesMode {
  auto('Auto'),
  manual('Manual');

  const SeriesMode(this.label);
  final String label;
}

enum SeriesDateFormat {
  none('None', ''),
  yyyy('YYYY', '2026'),
  yyMm('YYMM', '2612'),
  yyMmDd('YYMMDD', '261226');

  const SeriesDateFormat(this.label, this.example);
  final String label;
  final String example;

  String format(DateTime dt) {
    final y4 = dt.year.toString().padLeft(4, '0');
    final y2 = (dt.year % 100).toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return switch (this) {
      none => '',
      yyyy => y4,
      yyMm => '$y2$m',
      yyMmDd => '$y2$m$d',
    };
  }
}
