class QrModel {
  final String? vendorId;
  final String? vendorName;
  final String qrData;
  final double? amount;

  const QrModel({
    this.vendorId,
    this.vendorName,
    required this.qrData,
    this.amount,
  });

  factory QrModel.fromJson(Map<String, dynamic> json) {
    return QrModel(
      vendorId: json['vendor_id']?.toString() ?? json['vendorId']?.toString(),
      vendorName: json['vendor_name']?.toString() ?? json['vendorName']?.toString(),
      qrData: (json['qr'] ?? json['qrCode'] ?? json['qrData'] ?? '').toString(),
      amount: json['amount'] != null ? double.tryParse(json['amount'].toString()) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (vendorId != null) 'vendor_id': vendorId,
      if (vendorName != null) 'vendor_name': vendorName,
      'qr': qrData,
      if (amount != null) 'amount': amount,
    };
  }
}
