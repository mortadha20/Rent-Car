import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data'; // Obligatoire pour le Web (Uint8List)

class ImageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  /// 1. Sélectionner une image depuis le navigateur
  Future<XFile?> pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery, // Ouvre l'explorateur de fichiers Windows
        maxWidth: 1200, // Optimise la taille
        imageQuality: 80, // Compresse légèrement
      );
      return image;
    } catch (e) {
      print("Erreur lors de la sélection : $e");
      return null;
    }
  }

  /// 2. Uploader l'image vers Firebase Storage (Version Web)
  Future<String?> uploadCarImage(XFile xFile, String carId) async {
    try {
      // Créer la référence dans Storage
      Reference ref = _storage.ref().child('cars/$carId.jpg');

      // SUR WEB : Lire les bytes via xFile.readAsBytes()
      Uint8List data = await xFile.readAsBytes();

      // Configurer les métadonnées pour que le navigateur sache que c'est une image
      SettableMetadata metadata = SettableMetadata(contentType: 'image/jpeg');

      // Upload avec putData (spécifique pour les bytes/Web)
      UploadTask uploadTask = ref.putData(data, metadata);

      // Attendre la fin du transfert
      TaskSnapshot snapshot = await uploadTask;

      // Récupérer l'URL publique
      String downloadUrl = await snapshot.ref.getDownloadURL();

      return downloadUrl;
    } catch (e) {
      print("Erreur lors de l'upload Firebase : $e");
      return null;
    }
  }
}
