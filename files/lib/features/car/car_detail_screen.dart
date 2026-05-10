import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/models/car_model.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/firebase_service.dart';

class CarDetailScreen extends StatelessWidget {
  final Car car;
  const CarDetailScreen({super.key, required this.car});

  @override
  Widget build(BuildContext context) {
    final auth = AuthService();
    final isLogged = auth.currentUser != null;

    return Scaffold(
      appBar: AppBar(title: Text(car.model)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.network(car.photoUrl, height: 200, fit: BoxFit.cover),
            const SizedBox(height: 20),
            Text('plate'.tr() + ": ${car.plate}", style: const TextStyle(fontSize: 20)),
            Text('mileage'.tr() + ": ${car.mileage} km"),
            Text(
              car.isRented ? 'rented'.tr() : 'available'.tr(),
              style: TextStyle(color: car.isRented ? Colors.red : Colors.green, fontSize: 18),
            ),
            const Spacer(),
            if (!car.isRented && isLogged)
              ElevatedButton(
                onPressed: () async {
                  await FirebaseService().rentCar(car.id, auth.currentUser!.uid);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('rental_success'.tr())));
                  Navigator.pop(context);
                },
                child: Text('rent_now'.tr()),
              ),
            if (!isLogged)
              Text('login_to_rent'.tr(), style: const TextStyle(color: Colors.red)),
          ],
        ),
      ),
    );
  }
}