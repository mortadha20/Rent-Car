// lib/core/services/qr_service.dart

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import '../models/car_model.dart';

class QRService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Generate QR code data in JSON format for a car
  static String generateQrData(Map<String, dynamic> carData) {
    return carData['qrCode'] ?? carData['id'];
  }

  // Create a QR code widget for display
  static Widget generateQRWidget(String data, {double size = 200}) {
    return QrImageView(
      data: data,
      version: QrVersions.auto,
      size: size,
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
    );
  }

  // Generate QR code as image bytes
  static Future<Uint8List?> captureQRCode(String data) async {
    try {
      final qrPainter = QrPainter(
        data: data,
        version: QrVersions.auto,
        gapless: true,
        color: const Color(0xFF000000),
        emptyColor: const Color(0xFFFFFFFF),
      );

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      qrPainter.paint(canvas, const Size(512, 512));

      final picture = recorder.endRecording();
      final img = await picture.toImage(512, 512);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);

      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Error generating QR code: $e');
      return null;
    }
  }

  // Save QR code to local storage
  static Future<String?> saveQRToLocal(
      Uint8List imageBytes, String carId) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/qr_$carId.png');
      await file.writeAsBytes(imageBytes);
      return file.path;
    } catch (e) {
      debugPrint('Error saving QR code: $e');
      return null;
    }
  }

  // Share QR code
  static Future<void> shareQRCode(String data, String carInfo) async {
    try {
      final bytes = await captureQRCode(data);
      if (bytes != null) {
        final directory = await getTemporaryDirectory();
        final file = File('${directory.path}/qr_temp.png');
        await file.writeAsBytes(bytes);

        await Share.shareXFiles(
          [XFile(file.path)],
          text: 'QR Code for $carInfo',
        );
      }
    } catch (e) {
      debugPrint('Error sharing QR code: $e');
    }
  }

  // Assign QR code to a car in Firestore
  static Future<void> assignQRToCar(String carId) async {
    final qrCode = Car.generateQrCode(carId);

    await _db.collection('cars').doc(carId).update({
      'qrCode': qrCode,
    });
  }

  // Find car by QR code
  static Future<Map<String, dynamic>?> findCarByQR(String scannedData) async {
    try {
      // Search by QR code
      final qrSnapshot = await _db
          .collection('cars')
          .where('qrCode', isEqualTo: scannedData)
          .limit(1)
          .get();

      if (qrSnapshot.docs.isNotEmpty) {
        return {
          'car': qrSnapshot.docs.first.data(),
          'id': qrSnapshot.docs.first.id,
          'type': 'car',
        };
      }

      // If not found by QR code, try by car ID directly
      try {
        final idSnapshot = await _db.collection('cars').doc(scannedData).get();

        if (idSnapshot.exists) {
          return {
            'car': idSnapshot.data(),
            'id': idSnapshot.id,
            'type': 'car',
          };
        }
      } catch (e) {
        debugPrint('Not a valid car ID: $e');
      }

      return null;
    } catch (e) {
      debugPrint('Error finding car by QR: $e');
      return null;
    }
  }

  // Generate QR code for a car and update Firestore
  static Future<String> generateAndAssignQR(String carId) async {
    final qrCode = Car.generateQrCode(carId);

    await _db.collection('cars').doc(carId).update({
      'qrCode': qrCode,
    });

    return qrCode;
  }

  // Verify if QR code exists in database
  static Future<bool> verifyQRCode(String qrCode) async {
    try {
      final snapshot = await _db
          .collection('cars')
          .where('qrCode', isEqualTo: qrCode)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Error verifying QR code: $e');
      return false;
    }
  }

  // Get car info by QR code
  static Future<Car?> getCarByQR(String qrCode) async {
    try {
      final result = await findCarByQR(qrCode);
      if (result != null) {
        return Car.fromMap(
          result['car'] as Map<String, dynamic>,
          result['id'] as String,
        );
      }
      return null;
    } catch (e) {
      debugPrint('Error getting car by QR: $e');
      return null;
    }
  }
}
