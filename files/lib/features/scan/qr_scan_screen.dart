import 'package:camera/camera.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:provider/provider.dart';
import '../../core/providers/app_provider.dart';
import '../../core/services/firebase_service.dart';
import '../car/car_detail_screen.dart';

class QRScanScreen extends StatefulWidget {
  const QRScanScreen({super.key});

  @override
  State<QRScanScreen> createState() => _QRScanScreenState();
}

class _QRScanScreenState extends State<QRScanScreen> {
  CameraController? _controller;
  final BarcodeScanner _barcodeScanner = BarcodeScanner(); // Créé une seule fois
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No camera available')),
        );
        return;
      }

      _controller = CameraController(
        cameras[0], // Camera arrière
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _controller!.initialize();
      if (mounted) {
        setState(() {});
        _startScanning();
      }
    } catch (e) {
      print("Camera initialization error: $e");
    }
  }

  void _startScanning() {
    _controller?.startImageStream((CameraImage image) async {
      if (_isProcessing) return;
      _isProcessing = true;

      try {
        // Création de l'InputImage à partir de la CameraImage
        final InputImage inputImage = InputImage.fromBytes(
          bytes: image.planes[0].bytes,
          metadata: InputImageMetadata(
            size: Size(image.width.toDouble(), image.height.toDouble()),
            rotation: InputImageRotation.rotation0deg, // Change selon l'orientation si besoin
            format: InputImageFormat.nv21,
            bytesPerRow: image.planes[0].bytesPerRow,
          ),
        );

        // ←←← Correction ici : processImage au lieu de process
        final List<Barcode> barcodes = await _barcodeScanner.processImage(inputImage);

        for (var barcode in barcodes) {
          if (barcode.rawValue != null && barcode.rawValue!.isNotEmpty) {
            await _controller?.stopImageStream();

            final car = await FirebaseService().getCarById(barcode.rawValue!);

            if (car != null && mounted) {
              Navigator.pop(context); // Ferme l'écran de scan
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CarDetailScreen(car: car),
                ),
              );
            }
            return;
          }
        }
      } catch (e) {
        print("Barcode processing error: $e");
      } finally {
        _isProcessing = false;
      }
    });
  }

  @override
  void dispose() {
    _barcodeScanner.close();        // Important : libérer les ressources
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null || !_controller!.value.isInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('scan_qr'.tr())),
      body: CameraPreview(_controller!),
    );
  }
}