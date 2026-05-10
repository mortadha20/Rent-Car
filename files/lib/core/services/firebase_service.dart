import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/car_model.dart';

class FirebaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 🚗 Initialise les voitures si la collection est vide
  Future<void> initCarsIfNeeded() async {
    final snapshot = await _db.collection('cars').get();
    if (snapshot.docs.isEmpty) {
      final List<Car> demoCars = [
        Car(id: "car1", model: "Toyota Camry 2024", plate: "123 TN 4567", photoUrl: "https://picsum.photos/id/1015/300/200", isRented: false, mileage: 12450, lat: 36.8065, lng: 10.1815),
        Car(id: "car2", model: "Peugeot 208", plate: "456 TN 7890", photoUrl: "https://picsum.photos/id/201/300/200", isRented: true, mileage: 8900, lat: 36.8189, lng: 10.1658),
        Car(id: "car3", model: "Renault Clio", plate: "789 TN 1122", photoUrl: "https://picsum.photos/id/301/300/200", isRented: false, mileage: 15600, lat: 36.7950, lng: 10.1900),
        Car(id: "car4", model: "Kia Sportage", plate: "101 TN 3344", photoUrl: "https://picsum.photos/id/401/300/200", isRented: false, mileage: 6700, lat: 36.8500, lng: 10.2000),
        Car(id: "car5", model: "Hyundai Tucson", plate: "202 TN 5566", photoUrl: "https://picsum.photos/id/501/300/200", isRented: true, mileage: 23400, lat: 36.7800, lng: 10.1500),
      ];

      for (var car in demoCars) {
        await _db.collection('cars').doc(car.id).set(car.toMap());
      }
      print("✅ Voitures initialisées dans Firestore !");
    } else {
      print("ℹ️ Collection 'cars' déjà existante (${snapshot.docs.length} voitures)");
    }
  }

  // 📋 Récupérer toutes les voitures
  Future<List<Car>> getAllCars() async {
    final snapshot = await _db.collection('cars').get();
    return snapshot.docs.map((doc) => Car.fromMap(doc.data(), doc.id)).toList();
  }

  // 🔍 Récupérer une voiture par ID
  Future<Car?> getCarById(String id) async {
    final doc = await _db.collection('cars').doc(id).get();
    if (doc.exists) return Car.fromMap(doc.data()!, doc.id);
    return null;
  }

  // 🔑 Louer une voiture
  Future<void> rentCar(String carId, String userId) async {
    await _db.collection('cars').doc(carId).update({
      'isRented': true,
      'rentedBy': userId,
    });
  }

  // 📍 Mettre à jour la position GPS
  Future<void> updateCarLocation(String carId, double lat, double lng) async {
    await _db.collection('cars').doc(carId).update({'lat': lat, 'lng': lng});
  }

  // 🔴 Stream des voitures louées (temps réel)
  Stream<List<Car>> streamRentedCars() {
    return _db
        .collection('cars')
        .where('isRented', isEqualTo: true)
        .snapshots()
        .map((snapshot) =>
        snapshot.docs.map((doc) => Car.fromMap(doc.data(), doc.id)).toList());
  }
}