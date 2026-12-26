import 'enums.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.role,
    required this.assignedLocationIds,
  });

  final String id;
  final String name;
  final String email;
  final String password;
  final UserRole role;
  final List<String> assignedLocationIds;

  bool canAccessLocation(String locationId) {
    if (role.canViewAllLocations) return true;
    return assignedLocationIds.contains(locationId);
  }

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  AppUser copyWith({
    String? name,
    String? email,
    String? password,
    UserRole? role,
    List<String>? assignedLocationIds,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      password: password ?? this.password,
      role: role ?? this.role,
      assignedLocationIds: assignedLocationIds ?? this.assignedLocationIds,
    );
  }
}

class StockLocation {
  const StockLocation({
    required this.id,
    required this.name,
    required this.code,
    required this.type,
    required this.city,
  });

  final String id;
  final String name;
  final String code;
  final String type;
  final String city;

  StockLocation copyWith({
    String? name,
    String? code,
    String? type,
    String? city,
  }) {
    return StockLocation(
      id: id,
      name: name ?? this.name,
      code: code ?? this.code,
      type: type ?? this.type,
      city: city ?? this.city,
    );
  }
}

/// Vendor / Supplier master record with optional GST metadata.
class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    this.tradeName = '',
    this.gstin = '',
    this.pan = '',
    this.stateCode = '',
    this.stateName = '',
    this.address = '',
    this.city = '',
    this.pincode = '',
    this.contactPerson = '',
    this.phone = '',
    this.email = '',
    this.notes = '',
    this.isGstVerified = false,
  });

  final String id;
  final String name;
  final String tradeName;
  final String gstin;
  final String pan;
  final String stateCode;
  final String stateName;
  final String address;
  final String city;
  final String pincode;
  final String contactPerson;
  final String phone;
  final String email;
  final String notes;
  final bool isGstVerified;

  bool get hasGstin => gstin.trim().isNotEmpty;

  String get displaySubtitle {
    final parts = <String>[];
    if (city.trim().isNotEmpty) parts.add(city.trim());
    if (stateName.trim().isNotEmpty &&
        !city.toLowerCase().contains(stateName.toLowerCase())) {
      parts.add(stateName.trim());
    }
    if (contactPerson.trim().isNotEmpty) parts.add(contactPerson.trim());
    return parts.isEmpty ? 'No location details' : parts.join(' · ');
  }

  Supplier copyWith({
    String? name,
    String? tradeName,
    String? gstin,
    String? pan,
    String? stateCode,
    String? stateName,
    String? address,
    String? city,
    String? pincode,
    String? contactPerson,
    String? phone,
    String? email,
    String? notes,
    bool? isGstVerified,
  }) {
    return Supplier(
      id: id,
      name: name ?? this.name,
      tradeName: tradeName ?? this.tradeName,
      gstin: gstin ?? this.gstin,
      pan: pan ?? this.pan,
      stateCode: stateCode ?? this.stateCode,
      stateName: stateName ?? this.stateName,
      address: address ?? this.address,
      city: city ?? this.city,
      pincode: pincode ?? this.pincode,
      contactPerson: contactPerson ?? this.contactPerson,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      notes: notes ?? this.notes,
      isGstVerified: isGstVerified ?? this.isGstVerified,
    );
  }
}

/// Configuration for automatic / manual numbering series (SKU, Batch, Vouchers).
class NumberSeriesConfig {
  const NumberSeriesConfig({
    required this.type,
    required this.mode,
    required this.prefix,
    this.separator = '-',
    this.includeTag = false,
    this.dateFormat = SeriesDateFormat.none,
    required this.nextSequence,
    this.padding = 3,
    this.suffix = '',
    this.allowOverride = true,
  });

  final SeriesType type;
  final SeriesMode mode;
  final String prefix;
  final String separator;
  final bool includeTag;
  final SeriesDateFormat dateFormat;
  final int nextSequence;
  final int padding;
  final String suffix;
  final bool allowOverride;

  String formatNumber({String? tag, DateTime? date, int? sequence}) {
    final dt = date ?? DateTime.now();
    final seqNum = sequence ?? nextSequence;
    final parts = <String>[];

    final cleanPrefix = prefix.trim().toUpperCase();
    if (cleanPrefix.isNotEmpty) parts.add(cleanPrefix);

    if (includeTag && tag != null && tag.trim().isNotEmpty) {
      parts.add(tag.trim().toUpperCase());
    }

    final datePart = dateFormat.format(dt);
    if (datePart.isNotEmpty) parts.add(datePart);

    parts.add(seqNum.toString().padLeft(padding.clamp(2, 6), '0'));

    final cleanSuffix = suffix.trim().toUpperCase();
    if (cleanSuffix.isNotEmpty) parts.add(cleanSuffix);

    return parts.join(separator);
  }

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'mode': mode.name,
        'prefix': prefix,
        'separator': separator,
        'includeTag': includeTag,
        'dateFormat': dateFormat.name,
        'nextSequence': nextSequence,
        'padding': padding,
        'suffix': suffix,
        'allowOverride': allowOverride,
      };

  factory NumberSeriesConfig.fromJson(Map<String, dynamic> json) {
    final typeName = json['type']?.toString() ?? '';
    final type = SeriesType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => SeriesType.rawSku,
    );
    final modeName = json['mode']?.toString() ?? '';
    final mode = SeriesMode.values.firstWhere(
      (e) => e.name == modeName,
      orElse: () => SeriesMode.auto,
    );
    final dateName = json['dateFormat']?.toString() ?? '';
    final dateFmt = SeriesDateFormat.values.firstWhere(
      (e) => e.name == dateName,
      orElse: () => SeriesDateFormat.none,
    );
    return NumberSeriesConfig(
      type: type,
      mode: mode,
      prefix: json['prefix']?.toString() ?? 'ID',
      separator: json['separator']?.toString() ?? '-',
      includeTag: json['includeTag'] == true,
      dateFormat: dateFmt,
      nextSequence: (json['nextSequence'] as num?)?.toInt() ?? 1,
      padding: ((json['padding'] as num?)?.toInt() ?? 3).clamp(2, 6),
      suffix: json['suffix']?.toString() ?? '',
      allowOverride: json['allowOverride'] != false,
    );
  }

  NumberSeriesConfig copyWith({
    SeriesMode? mode,
    String? prefix,
    String? separator,
    bool? includeTag,
    SeriesDateFormat? dateFormat,
    int? nextSequence,
    int? padding,
    String? suffix,
    bool? allowOverride,
  }) {
    return NumberSeriesConfig(
      type: type,
      mode: mode ?? this.mode,
      prefix: prefix ?? this.prefix,
      separator: separator ?? this.separator,
      includeTag: includeTag ?? this.includeTag,
      dateFormat: dateFormat ?? this.dateFormat,
      nextSequence: nextSequence ?? this.nextSequence,
      padding: padding ?? this.padding,
      suffix: suffix ?? this.suffix,
      allowOverride: allowOverride ?? this.allowOverride,
    );
  }
}

class DipPoint {
  const DipPoint({required this.cm, required this.liters});

  final double cm;
  final double liters;
}

/// Separate master item model for Raw Materials (Technical, Solvent, Emulsifier, etc.).
class RawMaterialItem {
  const RawMaterialItem({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    required this.locationId,
    required this.unit,
    required this.defaultPackSize,
    required this.defaultTareKg,
    required this.minStock,
    required this.systemStock,
    required this.batchNo,
    required this.supplier,
    this.expiryDate,
    this.lastCountedAt,
  });

  final String id;
  final String code;
  final String name;
  final RawMaterialCategory category;
  final String locationId;
  final String unit;
  final double defaultPackSize;
  final double defaultTareKg;
  final double minStock;
  final double systemStock;
  final String batchNo;
  final String supplier;
  final DateTime? expiryDate;
  final DateTime? lastCountedAt;

  bool get isLowStock => systemStock <= minStock;

  RawMaterialItem copyWith({
    double? systemStock,
    DateTime? lastCountedAt,
    String? batchNo,
  }) {
    return RawMaterialItem(
      id: id,
      code: code,
      name: name,
      category: category,
      locationId: locationId,
      unit: unit,
      defaultPackSize: defaultPackSize,
      defaultTareKg: defaultTareKg,
      minStock: minStock,
      systemStock: systemStock ?? this.systemStock,
      batchNo: batchNo ?? this.batchNo,
      supplier: supplier,
      expiryDate: expiryDate,
      lastCountedAt: lastCountedAt ?? this.lastCountedAt,
    );
  }
}

/// Separate master item model for Bulk Formulations / Tanks / IBCs / Drums.
class BulkItem {
  const BulkItem({
    required this.id,
    required this.code,
    required this.name,
    required this.tankOrBayCode,
    required this.containerType,
    required this.locationId,
    required this.unit,
    required this.capacity,
    required this.densityKgPerL,
    required this.litersPerCm,
    required this.dipChart,
    required this.defaultContainerSize,
    required this.minStock,
    required this.systemStock,
    required this.batchNo,
    this.expiryDate,
    this.lastCountedAt,
  });

  final String id;
  final String code;
  final String name;
  final String tankOrBayCode;
  final BulkContainerType containerType;
  final String locationId;
  final String unit; // Usually 'L' or 'kg'
  final double capacity;
  final double densityKgPerL; // Specific gravity for L <-> kg conversion
  final double litersPerCm;
  final List<DipPoint> dipChart;
  final double defaultContainerSize;
  final double minStock;
  final double systemStock;
  final String batchNo;
  final DateTime? expiryDate;
  final DateTime? lastCountedAt;

  bool get isLowStock => systemStock <= minStock;
  double get fillFraction =>
      capacity <= 0 ? 0 : (systemStock / capacity).clamp(0.0, 1.0);

  BulkItem copyWith({
    double? systemStock,
    DateTime? lastCountedAt,
    String? batchNo,
  }) {
    return BulkItem(
      id: id,
      code: code,
      name: name,
      tankOrBayCode: tankOrBayCode,
      containerType: containerType,
      locationId: locationId,
      unit: unit,
      capacity: capacity,
      densityKgPerL: densityKgPerL,
      litersPerCm: litersPerCm,
      dipChart: dipChart,
      defaultContainerSize: defaultContainerSize,
      minStock: minStock,
      systemStock: systemStock ?? this.systemStock,
      batchNo: batchNo ?? this.batchNo,
      expiryDate: expiryDate,
      lastCountedAt: lastCountedAt ?? this.lastCountedAt,
    );
  }
}

class StockMovement {
  const StockMovement({
    required this.id,
    required this.module,
    required this.type,
    required this.locationId,
    required this.itemId,
    required this.itemName,
    required this.quantity,
    required this.unit,
    required this.partyOrTarget,
    required this.referenceNo,
    required this.batchNo,
    required this.notes,
    required this.createdByName,
    required this.createdByRole,
    required this.createdAt,
    this.invoiceNo,
    this.vehicleNo,
    this.qcStatus,
    this.counterpartLocationId,
  });

  final String id;
  final StockModule module;
  final MovementType type;
  final String locationId;
  final String itemId;
  final String itemName;
  final double quantity;
  final String unit;
  final String partyOrTarget;
  final String referenceNo;
  final String batchNo;
  final String notes;
  final String createdByName;
  final String createdByRole;
  final DateTime createdAt;
  final String? invoiceNo;
  final String? vehicleNo;
  final MrnQcStatus? qcStatus;
  final String? counterpartLocationId;
}

class DocumentLineItem {
  const DocumentLineItem({
    required this.itemId,
    required this.itemCode,
    required this.itemName,
    required this.module,
    required this.quantity,
    required this.unit,
    required this.batchNo,
    this.beforeQty,
    this.afterQty,
  });

  final String itemId;
  final String itemCode;
  final String itemName;
  final StockModule module;
  final double quantity;
  final String unit;
  final String batchNo;
  final double? beforeQty;
  final double? afterQty;
}

class StockDocument {
  const StockDocument({
    required this.id,
    required this.type,
    required this.docNumber,
    required this.locationId,
    required this.partyOrLine,
    required this.items,
    required this.notes,
    required this.createdByName,
    required this.createdByRole,
    required this.createdAt,
    this.destinationLocationId,
    this.invoiceNo,
    this.vehicleNo,
    this.productionBatchNo,
    this.qcStatus,
  });

  final String id;
  final DocumentType type;
  final String docNumber;
  final String locationId;
  final String? destinationLocationId;
  final String partyOrLine;
  final String? invoiceNo;
  final String? vehicleNo;
  final String? productionBatchNo;
  final MrnQcStatus? qcStatus;
  final List<DocumentLineItem> items;
  final String notes;
  final String createdByName;
  final String createdByRole;
  final DateTime createdAt;

  bool get hasRawMaterial =>
      items.any((e) => e.module == StockModule.rawMaterial);
  bool get hasBulk => items.any((e) => e.module == StockModule.bulk);
}

class ApprovalRequest {
  const ApprovalRequest({
    required this.id,
    required this.module,
    required this.locationId,
    required this.itemId,
    required this.itemName,
    required this.unit,
    required this.systemQty,
    required this.physicalQty,
    required this.calcBreakdown,
    required this.reason,
    required this.requestedByName,
    required this.requestedByRole,
    required this.requestedAt,
    required this.status,
    this.reviewedByName,
    this.reviewedAt,
    this.reviewNote,
  });

  final String id;
  final StockModule module;
  final String locationId;
  final String itemId;
  final String itemName;
  final String unit;
  final double systemQty;
  final double physicalQty;
  final List<String> calcBreakdown;
  final String reason;
  final String requestedByName;
  final String requestedByRole;
  final DateTime requestedAt;
  final ApprovalStatus status;
  final String? reviewedByName;
  final DateTime? reviewedAt;
  final String? reviewNote;

  double get variance => physicalQty - systemQty;

  ApprovalRequest copyWith({
    ApprovalStatus? status,
    String? reviewedByName,
    DateTime? reviewedAt,
    String? reviewNote,
  }) {
    return ApprovalRequest(
      id: id,
      module: module,
      locationId: locationId,
      itemId: itemId,
      itemName: itemName,
      unit: unit,
      systemQty: systemQty,
      physicalQty: physicalQty,
      calcBreakdown: calcBreakdown,
      reason: reason,
      requestedByName: requestedByName,
      requestedByRole: requestedByRole,
      requestedAt: requestedAt,
      status: status ?? this.status,
      reviewedByName: reviewedByName ?? this.reviewedByName,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewNote: reviewNote ?? this.reviewNote,
    );
  }
}

/// Immutable append-only audit log record.
class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.module,
    required this.locationId,
    required this.action,
    required this.targetName,
    required this.beforeValue,
    required this.afterValue,
    required this.reason,
    required this.userName,
    required this.userRole,
    required this.timestamp,
  });

  final String id;
  final StockModule module;
  final String locationId;
  final String action;
  final String targetName;
  final String beforeValue;
  final String afterValue;
  final String reason;
  final String userName;
  final String userRole;
  final DateTime timestamp;
}
