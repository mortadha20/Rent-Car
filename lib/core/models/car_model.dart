class Car {
  final String id;
  final String brand;
  final String model;
  final String plate;
  final String color;
  final String description;
  final String photoUrl;
  final String qrCode;
  final bool isRented;
  final String rentedByUserId;
  final DateTime? rentedUntil;
  final double pricePerDay;
  final int year;
  final double lat;
  final double lng;
  final int mileage;
  final DateTime? createdAt;
  final String? qrImageUrl;

  Car({
    required this.id,
    required this.brand,
    required this.model,
    required this.plate,
    this.color = '',
    this.mileage = 0,
    this.description = '',
    this.photoUrl = '',
    required this.qrCode, // Now required
    this.isRented = false,
    this.rentedByUserId = '',
    this.rentedUntil,
    this.pricePerDay = 0,
    this.year = 0,
    this.lat = 0.0,
    this.lng = 0.0,
    this.createdAt,
    this.qrImageUrl,
  });

  // Generate a unique QR code for a car
  static String generateQrCode(String carId) {
    return 'CAR-${carId.toUpperCase()}';
  }

  factory Car.fromMap(Map<String, dynamic> data, String id) {
    return Car(
      id: id,
      brand: data['brand'] ?? '',
      model: data['model'] ?? '',
      plate: data['plate'] ?? '',
      color: data['color'] ?? '',
      description: data['description'] ?? '',
      mileage: data['mileage'] ?? 0,
      photoUrl: data['photoUrl'] ?? '',
      qrCode: data['qrCode'] ?? '',
      isRented: data['isRented'] ?? false,
      rentedByUserId: data['rentedByUserId'] ?? '',
      rentedUntil: data['rentedUntil'] != null
          ? (data['rentedUntil'] as dynamic).toDate()
          : null,
      pricePerDay: (data['pricePerDay'] ?? 0).toDouble(),
      year: data['year'] ?? 0,
      lat: (data['lat'] ?? 0.0).toDouble(),
      lng: (data['lng'] ?? 0.0).toDouble(),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as dynamic).toDate()
          : null,
      qrImageUrl: data['qrImageUrl'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'brand': brand,
      'model': model,
      'plate': plate,
      'mileage': mileage,
      'color': color,
      'description': description,
      'photoUrl': photoUrl,
      'qrCode': qrCode,
      'isRented': isRented,
      'rentedByUserId': rentedByUserId,
      'rentedUntil': rentedUntil,
      'pricePerDay': pricePerDay,
      'year': year,
      'lat': lat,
      'lng': lng,
      'createdAt': createdAt,
      'qrImageUrl': qrImageUrl,
    };
  }
}
