class Package {
  final int? id;
  final String trackingNumber;
  final String senderName;
  final String recipientName;
  final String recipientAddress;
  final String recipientPhone;
  final String description;
  final double weight;
  final String status; // Diproses, Dikirim, Diterima
  final String createdAt;

  Package({
    this.id,
    required this.trackingNumber,
    required this.senderName,
    required this.recipientName,
    required this.recipientAddress,
    required this.recipientPhone,
    required this.description,
    required this.weight,
    required this.status,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'trackingNumber': trackingNumber,
      'senderName': senderName,
      'recipientName': recipientName,
      'recipientAddress': recipientAddress,
      'recipientPhone': recipientPhone,
      'description': description,
      'weight': weight,
      'status': status,
      'createdAt': createdAt,
    };
  }

  factory Package.fromMap(Map<String, dynamic> map) {
    return Package(
      id: map['id'],
      trackingNumber: map['trackingNumber'],
      senderName: map['senderName'],
      recipientName: map['recipientName'],
      recipientAddress: map['recipientAddress'],
      recipientPhone: map['recipientPhone'],
      description: map['description'],
      weight: map['weight'],
      status: map['status'],
      createdAt: map['createdAt'],
    );
  }

  Package copyWith({
    int? id,
    String? trackingNumber,
    String? senderName,
    String? recipientName,
    String? recipientAddress,
    String? recipientPhone,
    String? description,
    double? weight,
    String? status,
    String? createdAt,
  }) {
    return Package(
      id: id ?? this.id,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      senderName: senderName ?? this.senderName,
      recipientName: recipientName ?? this.recipientName,
      recipientAddress: recipientAddress ?? this.recipientAddress,
      recipientPhone: recipientPhone ?? this.recipientPhone,
      description: description ?? this.description,
      weight: weight ?? this.weight,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}