class Car {
  final String id;
  final String model;
  final String plate;
  final String photoUrl;
  final bool isRented;
  final int mileage;
  final double lat;
  final double lng;

  Car({
    required this.id,
    required this.model,
    required this.plate,
    required this.photoUrl,
    required this.isRented,
    required this.mileage,
    required this.lat,
    required this.lng,
  });

  // 🔼 Flutter → Firestore
  Map<String, dynamic> toMap() {
    return {
      'model': model,
      'plate': plate,
      'photoUrl': photoUrl,
      'isRented': isRented,
      'mileage': mileage,
      'lat': lat,
      'lng': lng,
    };
  }

  // 🔽 Firestore → Flutter
  factory Car.fromMap(Map<String, dynamic> map, String id) {
    return Car(
      id: id,
      model: map['model'] ?? '',
      plate: map['plate'] ?? '',
      photoUrl: map['photoUrl'] ?? '',
      isRented: map['isRented'] ?? false,
      mileage: map['mileage'] ?? 0,
      lat: (map['lat'] ?? 0).toDouble(),
      lng: (map['lng'] ?? 0).toDouble(),
    );
  }
}