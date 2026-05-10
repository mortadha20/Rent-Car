import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import '../../core/providers/app_provider.dart';
import '../../core/services/auth_service.dart';
import '../scan/qr_scan_screen.dart';
import '../map/tracking_map_screen.dart';
import 'package:qr_flutter/qr_flutter.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('RentaCar'.tr()),
        actions: [
          IconButton(
            icon: const Icon(Icons.map),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TrackingMapScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => AuthService().signOut(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Bouton Scan QR
          ElevatedButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QRScanScreen())),
            icon: const Icon(Icons.qr_code_scanner),
            label: Text('scan_qr'.tr()),
          ),
          // Liste des voitures (demo QR)
          Expanded(
            child: ListView.builder(
              itemCount: provider.cars.length,
              itemBuilder: (context, index) {
                final car = provider.cars[index];
                return ListTile(
                  leading: Image.network(car.photoUrl, width: 80),
                  title: Text(car.model),
                  subtitle: Text("${car.plate} - ${car.isRented ? 'rented'.tr() : 'available'.tr()}"),
                  trailing: IconButton(
                    icon: const Icon(Icons.qr_code),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: Text('qr_code_for'.tr() + car.model),
                          content: QrImageView(data: car.id, size: 200),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}