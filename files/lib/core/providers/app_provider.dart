import 'package:flutter/material.dart';
import '../models/car_model.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';

class AppProvider extends ChangeNotifier {
  final AuthService _auth = AuthService();
  final FirebaseService _firebase = FirebaseService();

  bool isAdmin = false;
  List<Car> cars = [];

  Future<void> initApp() async {
    await _firebase.initCarsIfNeeded(); // Ajoute les 5 voitures
    cars = await _firebase.getAllCars();
    notifyListeners();
  }

  Future<void> checkAdmin() async {
    final user = _auth.currentUser;
    isAdmin = user?.email == "admin@carental.tn"; // Change selon ton besoin
    notifyListeners();
  }
}