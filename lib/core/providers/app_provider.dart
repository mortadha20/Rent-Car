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
    await _firebase.initCarsIfNeeded();
    _firebase.getAllCarsStream().listen((updatedCars) {
      cars = updatedCars;
      notifyListeners();
    });
    notifyListeners();
  }

  Future<void> checkAdmin() async {
    final user = _auth.currentUser;
    isAdmin = user?.email == "mortadhaboufeden17@gmail.com";
    notifyListeners();
  }
}
