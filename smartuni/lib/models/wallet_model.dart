class WalletModel {
  final int? id;
  final int? userId;
  final double balance;
  final String currency;

  const WalletModel({
    this.id,
    this.userId,
    this.balance = 0.0,
    this.currency = 'NGN',
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      id: json['wallet_id'] != null ? int.tryParse(json['wallet_id'].toString()) : (json['id'] != null ? int.tryParse(json['id'].toString()) : null),
      userId: json['user_id'] != null ? int.tryParse(json['user_id'].toString()) : null,
      balance: json['balance'] != null ? double.tryParse(json['balance'].toString()) ?? 0.0 : 0.0,
      currency: (json['currency'] ?? 'NGN').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'wallet_id': id,
      if (userId != null) 'user_id': userId,
      'balance': balance,
      'currency': currency,
    };
  }
}
