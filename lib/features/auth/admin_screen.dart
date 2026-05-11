import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/models/car_model.dart';
import '../../core/services/Qr_service.dart';
import 'admin_map_screen.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  Future<void> _assignQRToAllCars(BuildContext context) async {
    final snapshot = await FirebaseFirestore.instance.collection('cars').get();

    for (final doc in snapshot.docs) {
      final data = doc.data();
      if (data['qrCode'] == null || data['qrCode'] == '') {
        await FirebaseFirestore.instance
            .collection('cars')
            .doc(doc.id)
            .update({'qrCode': 'CAR-${doc.id.toUpperCase()}'});
      }
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('QR codes assigned to all cars!'),
          backgroundColor: Color(0xFF2ECC71),
        ),
      );
    }
  }

  Future<void> _handleLogout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      if (context.mounted) {
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/login', (route) => false);
      }
    } catch (e) {
      debugPrint("Logout Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A2E),
        title: Text(
          'admin_panel'.tr(),
          style: const TextStyle(color: Colors.white),
        ),
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.map, color: Colors.white),
            tooltip: 'Track Cars on Map',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AdminMapScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.qr_code, color: Colors.white),
            tooltip: 'Assign QR to all cars',
            onPressed: () => _assignQRToAllCars(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF4FC3F7),
        icon: const Icon(Icons.add, color: Colors.white),
        label:
            Text('add_car'.tr(), style: const TextStyle(color: Colors.white)),
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => const _AddEditCarSheet(),
          );
        },
      ),
      drawer: Drawer(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(color: Color(0xFF1A1A2E)),
              accountName: Text('admin'.tr(),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              accountEmail:
                  Text(FirebaseAuth.instance.currentUser?.email ?? ""),
              currentAccountPicture: const CircleAvatar(
                backgroundColor: Color(0xFF4FC3F7),
                child: Icon(Icons.admin_panel_settings,
                    size: 40, color: Colors.white),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: Text('home_page'.tr()),
              onTap: () => Navigator.pushNamed(context, '/home'),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text('my_profile'.tr()),
              onTap: () => Navigator.pushNamed(context, '/profile'),
            ),
            const Spacer(),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: Text('logout'.tr(),
                  style: const TextStyle(color: Colors.red)),
              onTap: () => _handleLogout(context),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('cars').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('error'.tr()));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: Color(0xFF4FC3F7)));
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return Center(child: Text('no_cars_available'.tr()));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final car = Car.fromMap(
                  docs[index].data() as Map<String, dynamic>, docs[index].id);
              return _AdminCarTile(car: car);
            },
          );
        },
      ),
    );
  }
}

// ─── Tuile voiture admin ──────────────────────────────────────────────────────
class _AdminCarTile extends StatelessWidget {
  final Car car;
  const _AdminCarTile({required this.car});

  Future<void> _deleteCar(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('delete_car'.tr()),
        content: Text('delete_car_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child:
                Text('delete'.tr(), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseFirestore.instance.collection('cars').doc(car.id).delete();
    }
  }

  void _showQRDialog(BuildContext context) {
    final qrCode =
        car.qrCode.isNotEmpty ? car.qrCode : 'CAR-${car.id.toUpperCase()}';
    final carName = '${car.brand} ${car.model}';
    final GlobalKey _qrKey = GlobalKey();

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                carName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  car.plate,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF888888),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              RepaintBoundary(
                key: _qrKey,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 200,
                        height: 200,
                        child: QrImageView(
                          data: qrCode,
                          version: QrVersions.auto,
                          size: 200,
                          gapless: false,
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          errorCorrectionLevel: QrErrorCorrectLevel.M,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        qrCode,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: Color(0xFF1A1A2E),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _downloadQRCode(context, _qrKey, carName),
                      icon:
                          const Icon(Icons.download, color: Color(0xFF4FC3F7)),
                      label: Text(
                        'download'.tr(),
                        style: const TextStyle(color: Color(0xFF1A1A2E)),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      label: Text('close'.tr()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1A1A2E),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _downloadQRCode(
      BuildContext context, GlobalKey qrKey, String carName) async {
    try {
      final RenderRepaintBoundary boundary =
          qrKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);

      if (byteData != null) {
        final directory = await getApplicationDocumentsDirectory();
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final fileName = '${carName.replaceAll(' ', '_')}_$timestamp.png';
        final filePath = '${directory.path}/$fileName';
        final File file = File(filePath);

        await file.writeAsBytes(byteData.buffer.asUint8List());

        if (context.mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('QR Code Downloaded'),
              content: Text('Saved to: $fileName'),
              actions: [
                TextButton.icon(
                  onPressed: () async {
                    await Share.shareXFiles(
                      [XFile(filePath)],
                      text: 'QR Code for $carName',
                    );
                  },
                  icon: const Icon(Icons.share),
                  label: const Text('Share'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to download QR code: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _viewCarOnMap(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SingleCarAdminMapScreen(car: car),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: car.photoUrl.isNotEmpty
              ? Image.network(car.photoUrl,
                  width: 70,
                  height: 55,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.directions_car, size: 40))
              : const Icon(Icons.directions_car, size: 40),
        ),
        title: Text('${car.brand} ${car.model}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(car.plate, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: car.isRented ? Colors.red : const Color(0xFF2ECC71),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    car.isRented ? 'rented'.tr() : 'available'.tr(),
                    style: const TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ),
                const SizedBox(width: 8),
                if (car.lat != 0.0 || car.lng != 0.0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4FC3F7).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF4FC3F7).withOpacity(0.3),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.location_on,
                            size: 10, color: Color(0xFF4FC3F7)),
                        SizedBox(width: 2),
                        Text(
                          'Located',
                          style:
                              TextStyle(fontSize: 9, color: Color(0xFF4FC3F7)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.map, color: Color(0xFF4FC3F7)),
              tooltip: 'View on Map',
              onPressed: () => _viewCarOnMap(context),
            ),
            IconButton(
              icon: const Icon(Icons.qr_code_2, color: Color(0xFF4FC3F7)),
              onPressed: () => _showQRDialog(context),
            ),
            IconButton(
              icon: const Icon(Icons.edit, color: Color(0xFF4FC3F7)),
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => _AddEditCarSheet(car: car),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _deleteCar(context),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Sheet Ajout/Modif voiture AVEC lat/lng ───────────────────────────────────
class _AddEditCarSheet extends StatefulWidget {
  final Car? car;
  const _AddEditCarSheet({this.car});

  @override
  State<_AddEditCarSheet> createState() => _AddEditCarSheetState();
}

class _AddEditCarSheetState extends State<_AddEditCarSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _modelCtrl;
  late TextEditingController _brandCtrl;
  late TextEditingController _plateCtrl;
  late TextEditingController _priceCtrl;
  late TextEditingController _mileageCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _colorCtrl;
  late TextEditingController _yearCtrl;
  // NOUVEAUX contrôleurs pour lat/lng
  late TextEditingController _latCtrl;
  late TextEditingController _lngCtrl;

  XFile? _imageFile;
  String _photoUrl = '';
  bool _isLoading = false;
  bool _isRented = false;

  @override
  void initState() {
    super.initState();
    final c = widget.car;
    _modelCtrl = TextEditingController(text: c?.model ?? '');
    _brandCtrl = TextEditingController(text: c?.brand ?? '');
    _plateCtrl = TextEditingController(text: c?.plate ?? '');
    _priceCtrl = TextEditingController(text: c?.pricePerDay.toString() ?? '');
    _descCtrl = TextEditingController(text: c?.description ?? '');
    _colorCtrl = TextEditingController(text: c?.color ?? '');
    _yearCtrl = TextEditingController(text: c?.year.toString() ?? '');
    _mileageCtrl = TextEditingController(text: c?.mileage.toString() ?? '0');
    // Initialisation des champs lat/lng
    _latCtrl = TextEditingController(text: c?.lat.toString() ?? '0.0');
    _lngCtrl = TextEditingController(text: c?.lng.toString() ?? '0.0');
    _photoUrl = c?.photoUrl ?? '';
    _isRented = c?.isRented ?? false;
  }

  @override
  void dispose() {
    for (final c in [
      _modelCtrl,
      _brandCtrl,
      _plateCtrl,
      _priceCtrl,
      _descCtrl,
      _colorCtrl,
      _yearCtrl,
      _mileageCtrl,
      _latCtrl,
      _lngCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 40,
      maxWidth: 600,
      maxHeight: 400,
    );
    if (pickedFile != null) {
      setState(() => _imageFile = pickedFile);
    }
  }

  Future<String?> _uploadImage(XFile file) async {
    try {
      final bytes = await file.readAsBytes();
      final base64String = base64Encode(bytes);
      return 'data:image/jpeg;base64,$base64String';
    } catch (e) {
      debugPrint('❌ Encoding failed: $e');
      return null;
    }
  }

  void _showQRDialog(BuildContext context, String qrCode, String carName) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                carName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 220,
                height: 220,
                child: QrImageView(
                  data: qrCode,
                  version: QrVersions.auto,
                  size: 220,
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  qrCode,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.share, color: Color(0xFF4FC3F7)),
                    label: const Text('Partager',
                        style: TextStyle(color: Color(0xFF4FC3F7))),
                    onPressed: () async {
                      await QRService.shareQRCode(qrCode, carName);
                    },
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A1A2E),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child:
                        const Text('OK', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      String finalPhotoUrl = _photoUrl;
      if (_imageFile != null) {
        final url = await _uploadImage(_imageFile!);
        if (url != null) {
          finalPhotoUrl = url;
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content:
                    Text('⚠️ Photo upload failed. Car saved without image.'),
                backgroundColor: Colors.orange,
              ),
            );
          }
        }
      }

      // Récupérer les valeurs lat/lng
      final double lat = double.tryParse(_latCtrl.text.trim()) ?? 0.0;
      final double lng = double.tryParse(_lngCtrl.text.trim()) ?? 0.0;

      if (widget.car == null) {
        final docRef = FirebaseFirestore.instance.collection('cars').doc();
        final qrCode = 'CAR-${docRef.id.toUpperCase()}';

        await docRef.set({
          'model': _modelCtrl.text.trim(),
          'brand': _brandCtrl.text.trim(),
          'plate': _plateCtrl.text.trim(),
          'photoUrl': finalPhotoUrl,
          'isRented': _isRented,
          'pricePerDay': double.tryParse(_priceCtrl.text.trim()) ?? 0.0,
          'description': _descCtrl.text.trim(),
          'color': _colorCtrl.text.trim(),
          'year': int.tryParse(_yearCtrl.text.trim()) ?? 0,
          'mileage': int.tryParse(_mileageCtrl.text.trim()) ?? 0,
          'qrCode': qrCode,
          'lat': lat, // AJOUTÉ
          'lng': lng, // AJOUTÉ
        });

        if (mounted) {
          Navigator.pop(context);
          _showQRDialog(
            context,
            qrCode,
            '${_brandCtrl.text.trim()} ${_modelCtrl.text.trim()}',
          );
        }
      } else {
        await FirebaseFirestore.instance
            .collection('cars')
            .doc(widget.car!.id)
            .update({
          'model': _modelCtrl.text.trim(),
          'brand': _brandCtrl.text.trim(),
          'plate': _plateCtrl.text.trim(),
          'photoUrl': finalPhotoUrl,
          'isRented': _isRented,
          'pricePerDay': double.tryParse(_priceCtrl.text.trim()) ?? 0.0,
          'description': _descCtrl.text.trim(),
          'color': _colorCtrl.text.trim(),
          'year': int.tryParse(_yearCtrl.text.trim()) ?? 0,
          'mileage': int.tryParse(_mileageCtrl.text.trim()) ?? 0,
          'lat': lat, // AJOUTÉ
          'lng': lng, // AJOUTÉ
        });

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('car_updated'.tr()),
              backgroundColor: const Color(0xFF2ECC71),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('❌ Save error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('error'.tr()), backgroundColor: Colors.red),
        );
      }
    }

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.car == null ? 'add_car'.tr() : 'edit_car'.tr(),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 20),

              // Image picker
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 150,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F0F0),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                    image: _imageFile != null
                        ? DecorationImage(
                            image: FileImage(File(_imageFile!.path)),
                            fit: BoxFit.cover)
                        : (_photoUrl.isNotEmpty
                            ? DecorationImage(
                                image: NetworkImage(_photoUrl),
                                fit: BoxFit.cover)
                            : null),
                  ),
                  child: _imageFile == null && _photoUrl.isEmpty
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.add_photo_alternate,
                                size: 40, color: Colors.grey),
                            Text('add_photo'.tr(),
                                style: const TextStyle(color: Colors.grey)),
                          ],
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 16),

              // Fields de base
              _field(_brandCtrl, 'brand'.tr(), Icons.branding_watermark),
              _field(_modelCtrl, 'model'.tr(), Icons.directions_car),
              _field(_plateCtrl, 'plate'.tr(), Icons.confirmation_number),
              _field(_colorCtrl, 'color'.tr(), Icons.color_lens),
              _field(_yearCtrl, 'year'.tr(), Icons.calendar_today,
                  keyboardType: TextInputType.number),
              _field(_mileageCtrl, 'Mileage (km)', Icons.speed,
                  keyboardType: TextInputType.number),
              _field(_priceCtrl, 'price_per_day'.tr(), Icons.attach_money,
                  keyboardType: TextInputType.number),
              _field(_descCtrl, 'description'.tr(), Icons.description,
                  maxLines: 3, required: false),

              // NOUVEAUX champs GPS
              const SizedBox(height: 8),
              const Divider(color: Color(0xFF4FC3F7)),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.gps_fixed,
                      size: 16, color: Color(0xFF4FC3F7)),
                  const SizedBox(width: 8),
                  Text(
                    'gps_coordinates'.tr(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _field(_latCtrl, 'Latitude', Icons.gps_fixed,
                        keyboardType:
                            TextInputType.numberWithOptions(decimal: true),
                        required: false),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(_lngCtrl, 'Longitude', Icons.gps_not_fixed,
                        keyboardType:
                            TextInputType.numberWithOptions(decimal: true),
                        required: false),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        size: 16, color: Color(0xFF4FC3F7)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'gps_help'.tr(),
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFF555555)),
                      ),
                    ),
                  ],
                ),
              ),

              // Toggle rented
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('is_rented'.tr()),
                value: _isRented,
                onChanged: (v) => setState(() => _isRented = v),
                activeColor: const Color(0xFF4FC3F7),
              ),
              const SizedBox(height: 16),

              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A1A2E),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          'save'.tr(),
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool required = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: const Color(0xFF4FC3F7)),
          filled: true,
          fillColor: const Color(0xFFF5F6FA),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF4FC3F7), width: 2),
          ),
        ),
        validator: required
            ? (v) => v == null || v.isEmpty ? 'required_field'.tr() : null
            : null,
      ),
    );
  }
}
