import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/models/car_model.dart';
import '../car/car_detail_screen.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _isProcessing = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onQrDetected(String qrCode) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      // Chercher la voiture par son qrCode ou par son id dans Firestore
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('cars')
          .where('qrCode', isEqualTo: qrCode)
          .limit(1)
          .get();

      // Fallback: chercher par document ID
      if (snapshot.docs.isEmpty) {
        try {
          final doc = await FirebaseFirestore.instance
              .collection('cars')
              .doc(qrCode)
              .get();
          if (doc.exists) {
            final car = Car.fromMap(doc.data() as Map<String, dynamic>, doc.id);
            if (mounted) {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CarDetailScreen(car: car)),
              );
            }
            setState(() => _isProcessing = false);
            return;
          }
        } catch (_) {}
      }

      if (snapshot.docs.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('car_not_found'.tr()),
              backgroundColor: Colors.red,
            ),
          );
        }
        await Future.delayed(const Duration(seconds: 2));
        setState(() => _isProcessing = false);
        return;
      }

      final doc = snapshot.docs.first;
      final car = Car.fromMap(doc.data() as Map<String, dynamic>, doc.id);

      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CarDetailScreen(car: car)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('error'.tr()),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    setState(() => _isProcessing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(
          'scan_qr'.tr(),
          style: const TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _torchOn ? Icons.flash_on : Icons.flash_off,
              color: _torchOn ? Colors.yellow : Colors.white,
            ),
            onPressed: () {
              _controller.toggleTorch();
              setState(() => _torchOn = !_torchOn);
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Caméra
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              final barcode = capture.barcodes.firstOrNull;
              if (barcode?.rawValue != null && !_isProcessing) {
                _onQrDetected(barcode!.rawValue!);
              }
            },
          ),
          // Overlay avec viseur
          _buildOverlay(context),
          // Indicateur chargement
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Color(0xFF4FC3F7)),
                    SizedBox(height: 16),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOverlay(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final scanAreaSize = size.width * 0.7;

    return Stack(
      children: [
        // Zone sombre autour du viseur
        ColorFiltered(
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.5),
            BlendMode.srcOut,
          ),
          child: Stack(
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: Colors.black,
                  backgroundBlendMode: BlendMode.dstOut,
                ),
              ),
              Center(
                child: Container(
                  width: scanAreaSize,
                  height: scanAreaSize,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Coins du viseur
        Center(
          child: SizedBox(
            width: scanAreaSize,
            height: scanAreaSize,
            child: CustomPaint(
              painter: _ScannerCornerPainter(),
            ),
          ),
        ),
        // Texte en bas
        Positioned(
          bottom: 80,
          left: 0,
          right: 0,
          child: Column(
            children: [
              Text(
                'point_camera_at_qr'.tr(),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Dessine les coins du scanner
class _ScannerCornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF4FC3F7)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const cornerLength = 30.0;
    const radius = 20.0;

    // Coin haut-gauche
    canvas.drawLine(
        const Offset(radius, 0), const Offset(cornerLength, 0), paint);
    canvas.drawLine(
        const Offset(0, radius), const Offset(0, cornerLength), paint);

    // Coin haut-droit
    canvas.drawLine(Offset(size.width - cornerLength, 0),
        Offset(size.width - radius, 0), paint);
    canvas.drawLine(
        Offset(size.width, radius), Offset(size.width, cornerLength), paint);

    // Coin bas-gauche
    canvas.drawLine(Offset(0, size.height - cornerLength),
        Offset(0, size.height - radius), paint);
    canvas.drawLine(
        Offset(radius, size.height), Offset(cornerLength, size.height), paint);

    // Coin bas-droit
    canvas.drawLine(Offset(size.width, size.height - cornerLength),
        Offset(size.width, size.height - radius), paint);
    canvas.drawLine(Offset(size.width - cornerLength, size.height),
        Offset(size.width - radius, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
