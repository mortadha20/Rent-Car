import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/car_model.dart';

class FirebaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 🔄 FONCTION DE MIGRATION (À appeler une fois pour corriger car5)
  // Cette fonction ajoute les champs manquants vus dans l'image image_2d339c.png
  Future<void> migrateExistingData() async {
    final snapshot = await _db.collection('cars').get();
    final batch = _db.batch();

    for (var doc in snapshot.docs) {
      final data = doc.data();
      // On ajoute les champs requis par le nouveau modèle s'ils n'existent pas
      batch.set(
          doc.reference,
          {
            'brand':
                data['brand'] ?? 'Hyundai', // Valeur par défaut pour l'exemple
            'pricePerDay': data['pricePerDay'] ?? 100.0,
            'year': data['year'] ?? 2023,
            'color': data['color'] ?? 'Gris',
            'qrCode': data['qrCode'] ?? Car.generateQrCode(doc.id),
            'createdAt': data['createdAt'] ?? FieldValue.serverTimestamp(),
            'rentedByUserId': data['rentedByUserId'] ?? '',
            'description':
                data['description'] ?? 'Véhicule disponible à la location',
          },
          SetOptions(
              merge:
                  true)); // merge: true permet de ne pas écraser lat/lng/photoUrl existants
    }
    await batch.commit();
    print("✅ Migration des données terminée !");
  }

  // 🚗 Initialise les voitures si la collection est vide (Version mise à jour)
  Future<void> initCarsIfNeeded() async {
    final snapshot = await _db.collection('cars').get();
    if (snapshot.docs.isEmpty) {
      final List<Car> demoCars = [
        Car(
          id: "car1",
          brand: "Toyota",
          model: "Camry 2024",
          plate: "123 TN 4567",
          photoUrl:
              "https://www.edmunds.com/assets/m/cs/blt95cf4db396c717b7/672bda61733622566a9c6cac/2024-toyota-camry-actf34.jpg",
          isRented: false,
          lat: 36.8065,
          lng: 10.1815,
          pricePerDay: 120,
          year: 2024,
          color: "White",
          qrCode: "CAR001-QR",
          createdAt: DateTime.now(),
        ),
        Car(
          id: "car2",
          brand: "Peugeot",
          model: "208",
          plate: "456 TN 7890",
          photoUrl:
              "https://www.peugeot.co.uk/content/dam/peugeot/master/b2c/our-range/showroom/208/2023-10-new-208/208-gt-hybrid-artense.png",
          isRented: false,
          lat: 36.8189,
          lng: 10.1658,
          pricePerDay: 100,
          year: 2024,
          color: "White",
          qrCode: "CAR002-QR",
          createdAt: DateTime.now(),
        ),
        Car(
          id: "car3",
          brand: "Renault",
          model: "Clio",
          plate: "789 TN 1122",
          photoUrl:
              "https://tse1.mm.bing.net/th/id/OIP.UkHozPvmOHeKNB3btkbMTQHaEK?r=0&w=1200&h=675&rs=1&pid=ImgDetMain&o=7&rm=3",
          isRented: false,
          lat: 36.795,
          lng: 10.19,
          pricePerDay: 80,
          year: 2022,
          color: "White",
          qrCode: "CAR003-QR",
          createdAt: DateTime.now(),
        ),
        Car(
          id: "car4",
          brand: "Kia",
          model: "Sportage",
          plate: "101 TN 3344",
          photoUrl:
              "https://tse1.mm.bing.net/th/id/OIP.aWjcyCuME7RVRHp8sXg8NQHaE8?r=0&rs=1&pid=ImgDetMain&o=7&rm=3",
          isRented: false,
          lat: 36.85,
          lng: 10.2,
          pricePerDay: 80,
          year: 2022,
          color: "White",
          qrCode: "CAR004-QR",
          createdAt: DateTime.now(),
        ),
        Car(
          id: "car5",
          brand: "Hyundai",
          model: "Tucson",
          plate: "202 TN 5566",
          photoUrl:
              "https://tse1.mm.bing.net/th/id/OIP.iTgC8RlyXNIE1kjr=0&rs=1&pid=ImgDetMain&o=7&rm=3",
          isRented: true,
          lat: 36.78,
          lng: 10.15,
          pricePerDay: 130,
          year: 2023,
          color: "Silver",
          qrCode: "CAR005-QR",
          createdAt: DateTime.now(),
        ),
      ];

      final WriteBatch batch = _db.batch();
      for (var car in demoCars) {
        batch.set(_db.collection('cars').doc(car.id), {
          ...car.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      print("✅ Voitures initialisées !");
    } else {
      // Si la collection existe, on lance la migration pour être sûr d'avoir tous les champs
      await migrateExistingData();
    }
  }

  // 📋 Récupérer toutes les voitures (Stream pour mise à jour temps réel)
  Stream<List<Car>> getAllCarsStream() {
    return _db
        .collection('cars')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Car.fromMap(doc.data(), doc.id))
            .toList());
  }

  // 🔑 Louer une voiture (Mise à jour pour inclure les nouveaux champs dans l'historique)
  Future<void> rentCar(String carId, String userId, {int days = 3}) async {
    final returnDate = DateTime.now().add(Duration(days: days));
    final car = await getCarById(carId);

    if (car != null && !car.isRented) {
      await _db.collection('cars').doc(carId).update({
        'isRented': true,
        'rentedByUserId': userId,
        'rentedUntil': Timestamp.fromDate(returnDate),
      });

      await _db.collection('rentals').add({
        'carId': carId,
        'userId': userId,
        'startDate': FieldValue.serverTimestamp(),
        'endDate': Timestamp.fromDate(returnDate),
        'carModel': car.model,
        'carBrand': car.brand, // Nouveau
        'plate': car.plate,
        'pricePerDay': car.pricePerDay, // Nouveau
        'totalPrice': car.pricePerDay * days, // Calcul pratique
      });
    }
  }

  // 🔍 Récupérer une voiture par ID
  Future<Car?> getCarById(String id) async {
    final doc = await _db.collection('cars').doc(id).get();
    if (doc.exists) return Car.fromMap(doc.data()!, doc.id);
    return null;
  }

  // 🔄 Retourner une voiture
  Future<void> returnCar(String carId) async {
    await _db.collection('cars').doc(carId).update({
      'isRented': false,
      'rentedByUserId': '',
      'rentedUntil': null,
    });
  }

  // 🗺️ Stream des voitures actuellement louées (pour la carte)
  Stream<List<Car>> streamRentedCars() {
    return _db
        .collection('cars')
        .where('isRented', isEqualTo: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Car.fromMap(doc.data(), doc.id))
            .toList());
  }

  // 👤 Récupérer les locations d'un utilisateur
  Stream<List<Map<String, dynamic>>> getUserRentals(String userId) {
    return _db
        .collection('rentals')
        .where('userId', isEqualTo: userId)
        .orderBy('startDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }
}
