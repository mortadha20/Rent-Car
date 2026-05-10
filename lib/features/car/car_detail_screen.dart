import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/models/car_model.dart';

class CarDetailScreen extends StatelessWidget {
  final Car car;
  const CarDetailScreen({super.key, required this.car});

  @override
  Widget build(BuildContext context) {
    final isRtl = context.locale.languageCode == 'ar';
    return Directionality(
      textDirection: isRtl ? ui.TextDirection.rtl : ui.TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F6FA),
        body: CustomScrollView(
          slivers: [
            _buildSliverAppBar(context),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatusBanner(context),
                    const SizedBox(height: 20),
                    _buildInfoCard(context),
                    const SizedBox(height: 20),
                    _buildQrSection(context),
                    const SizedBox(height: 30),
                    _buildRentButton(context),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 260,
      pinned: true,
      backgroundColor: const Color(0xFF1A1A2E),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            car.photoUrl.isNotEmpty
                ? Image.network(
                    car.photoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _placeholderHero(),
                  )
                : _placeholderHero(),
            // Gradient en bas
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Color(0xCC1A1A2E),
                  ],
                  stops: [0.5, 1.0],
                ),
              ),
            ),
            // Titre en bas de l'image
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${car.brand} ${car.model}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (car.year > 0)
                    Text(
                      car.year.toString(),
                      style: const TextStyle(
                        color: Color(0xFF4FC3F7),
                        fontSize: 14,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholderHero() {
    return Container(
      color: const Color(0xFF1A1A2E),
      child: const Icon(Icons.directions_car, size: 100, color: Colors.white24),
    );
  }

  Widget _buildStatusBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: car.isRented
            ? Colors.red.withOpacity(0.1)
            : const Color(0xFF2ECC71).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: car.isRented ? Colors.red : const Color(0xFF2ECC71),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            car.isRented ? Icons.lock : Icons.check_circle,
            color: car.isRented ? Colors.red : const Color(0xFF2ECC71),
          ),
          const SizedBox(width: 10),
          Text(
            car.isRented ? 'rented'.tr() : 'available'.tr(),
            style: TextStyle(
              color: car.isRented ? Colors.red : const Color(0xFF2ECC71),
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          if (car.isRented && car.rentedUntil != null) ...[
            const Spacer(),
            Text(
              DateFormat('dd/MM/yyyy').format(car.rentedUntil!),
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'car_info'.tr(),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Color(0xFF1A1A2E),
            ),
          ),
          const Divider(height: 20),
          _infoRow(Icons.directions_car, 'brand'.tr(), car.brand),
          _infoRow(Icons.car_crash_outlined, 'model'.tr(), car.model),
          _infoRow(Icons.confirmation_number_outlined, 'plate'.tr(), car.plate),
          if (car.year > 0)
            _infoRow(Icons.calendar_today_outlined, 'year'.tr(),
                car.year.toString()),
          if (car.mileage > 0)
            _infoRow(Icons.speed, 'mileage'.tr(), '${car.mileage} km'),
          if (car.color.isNotEmpty)
            _infoRow(Icons.color_lens_outlined, 'color'.tr(), car.color),
          if (car.pricePerDay > 0)
            _infoRow(
              Icons.attach_money,
              'price_per_day'.tr(),
              '${car.pricePerDay.toStringAsFixed(2)} DT',
            ),
          if (car.description.isNotEmpty) ...[
            const Divider(height: 20),
            Text(
              'description'.tr(),
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF555555),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              car.description,
              style: const TextStyle(color: Color(0xFF888888), fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF4FC3F7)),
          const SizedBox(width: 10),
          Text(
            '$label: ',
            style: const TextStyle(
              color: Color(0xFF888888),
              fontSize: 13,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Color(0xFF1A1A2E),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.qr_code_2, color: Color(0xFF4FC3F7), size: 40),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'qr_code'.tr(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  car.qrCode.isEmpty ? car.id : car.qrCode,
                  style: const TextStyle(
                    color: Color(0xFF4FC3F7),
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRentButton(BuildContext context) {
    if (car.isRented) {
      // Vérifier si l'utilisateur actuel est le loueur
      final currentUid = FirebaseAuth.instance.currentUser?.uid;
      if (currentUid == car.rentedByUserId) {
        return _ReturnCarButton(car: car);
      }
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Text(
            'not_available'.tr(),
            style: const TextStyle(
              color: Colors.grey,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
      );
    }

    return _RentCarButton(car: car);
  }
}

// ─── Bouton louer ─────────────────────────────────────────────────────────────
class _RentCarButton extends StatefulWidget {
  final Car car;
  const _RentCarButton({required this.car});

  @override
  State<_RentCarButton> createState() => _RentCarButtonState();
}

class _RentCarButtonState extends State<_RentCarButton> {
  bool _loading = false;

  Future<void> _rentCar() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _loading = true);
    try {
      // Date de retour par défaut : 3 jours
      final returnDate = DateTime.now().add(const Duration(days: 3));

      await FirebaseFirestore.instance
          .collection('cars')
          .doc(widget.car.id)
          .update({
        'isRented': true,
        'rentedByUserId': uid,
        'rentedUntil': Timestamp.fromDate(returnDate),
      });

      // Enregistrer la location dans l'historique utilisateur
      await FirebaseFirestore.instance.collection('rentals').add({
        'carId': widget.car.id,
        'userId': uid,
        'startDate': Timestamp.now(),
        'endDate': Timestamp.fromDate(returnDate),
        'carModel': widget.car.model,
        'carBrand': widget.car.brand,
        'plate': widget.car.plate,
        'pricePerDay': widget.car.pricePerDay,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('rent_success'.tr()),
            backgroundColor: const Color(0xFF2ECC71),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('rent_error'.tr()),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _loading ? null : _rentCar,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF4FC3F7), Color(0xFF0288D1)],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4FC3F7).withOpacity(0.4),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.car_rental, color: Colors.white),
                    const SizedBox(width: 8),
                    Text(
                      'rent_now'.tr(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

// ─── Bouton retourner ─────────────────────────────────────────────────────────
class _ReturnCarButton extends StatefulWidget {
  final Car car;
  const _ReturnCarButton({required this.car});

  @override
  State<_ReturnCarButton> createState() => _ReturnCarButtonState();
}

class _ReturnCarButtonState extends State<_ReturnCarButton> {
  bool _loading = false;

  Future<void> _returnCar() async {
    setState(() => _loading = true);
    try {
      await FirebaseFirestore.instance
          .collection('cars')
          .doc(widget.car.id)
          .update({
        'isRented': false,
        'rentedByUserId': '',
        'rentedUntil': null,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('return_success'.tr()),
            backgroundColor: const Color(0xFF2ECC71),
          ),
        );
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('return_error'.tr()),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _loading ? null : _returnCar,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.orange,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.assignment_return, color: Colors.white),
                    const SizedBox(width: 8),
                    Text(
                      'return_car'.tr(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
