import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../core/models/car_model.dart';
import '../../core/providers/app_provider.dart';
import '../../core/services/firebase_service.dart';

class TrackingMapScreen extends StatelessWidget {
  const TrackingMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('live_tracking'.tr())),
      body: StreamBuilder<List<Car>>(
        stream: FirebaseService().streamRentedCars(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final cars = snapshot.data!;
          return FlutterMap(
            options: const MapOptions(
              initialCenter: LatLng(36.8065, 10.1815),
              initialZoom: 13,
            ),
            children: [
              TileLayer(
                urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                userAgentPackageName: 'com.example.car_rental_qr',
              ),
              MarkerLayer(
                markers: cars.map((car) {
                  return Marker(
                    point: LatLng(car.lat, car.lng),
                    child: const Icon(Icons.location_pin, color: Colors.red, size: 40),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}