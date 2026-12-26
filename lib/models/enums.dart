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
  technical('Technical'),
  solvent('Solvent'),
  emulsifier('Emulsifier'),
  filler('Filler / Carrier'),
  additive('Additive'),
  packaging('Packaging');

  const RawMaterialCategory(this.label);
  final String label;
}

enum BulkContainerType {
  tank('Storage Tank'),
  ibc('IBC Tote'),
  drum('Drum'),
  silo('Silo'),
  loose('Loose / Stack');

  const BulkContainerType(this.label);
  final String label;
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
