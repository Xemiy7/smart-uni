class TransactionModel {
  final int? id;
  final int? senderId;
  final int? receiverId;
  final double amount;
  final String type;
  final String status;
  final DateTime? createdAt;

  const TransactionModel({
    this.id,
    this.senderId,
    this.receiverId,
    required this.amount,
    this.type = 'debit',
    this.status = 'completed',
    this.createdAt,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['txn_id'] != null ? int.tryParse(json['txn_id'].toString()) : (json['id'] != null ? int.tryParse(json['id'].toString()) : null),
      senderId: json['sender_id'] != null ? int.tryParse(json['sender_id'].toString()) : (json['senderId'] != null ? int.tryParse(json['senderId'].toString()) : null),
      receiverId: json['receiver_id'] != null ? int.tryParse(json['receiver_id'].toString()) : (json['receiverId'] != null ? int.tryParse(json['receiverId'].toString()) : null),
      amount: json['amount'] != null ? double.tryParse(json['amount'].toString()) ?? 0.0 : 0.0,
      type: (json['txn_type'] ?? json['type'] ?? 'debit').toString(),
      status: (json['status'] ?? 'completed').toString(),
      createdAt: json['timestamp'] != null ? DateTime.tryParse(json['timestamp'].toString()) : (json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'txn_id': id,
      if (senderId != null) 'sender_id': senderId,
      if (receiverId != null) 'receiver_id': receiverId,
      'amount': amount,
      'type': type,
      'status': status,
      if (createdAt != null) 'timestamp': createdAt!.toIso8601String(),
    };
  }
}
