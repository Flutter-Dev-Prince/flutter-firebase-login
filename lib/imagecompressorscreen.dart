import 'dart:io';

import 'package:another_flushbar/flushbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ImageCompressor extends StatefulWidget {
  const ImageCompressor({super.key});

  @override
  State<ImageCompressor> createState() => _ImageCompressorState();
}

class _ImageCompressorState extends State<ImageCompressor> {
  File? _selectedImage;
  Uint8List? _compressedImage;
  int? originalSize;
  int? compressedSize;
  double qualityValue = 50;

  static const platform = MethodChannel('save_image_channel');

  late FlutterLocalNotificationsPlugin notificationsPlugin;

  @override
  void initState() {
    super.initState();

    notificationsPlugin = FlutterLocalNotificationsPlugin();
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    final InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    notificationsPlugin.initialize(initializationSettings);

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'image_channel',
      'Image Notifications',
      description: 'Notifications when image is saved',
      importance: Importance.high,
    );

    notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
  }

  Future<void> showImageSavedNotification(String name) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'image_channel',
          'Image Notifications',
          importance: Importance.high,
          priority: Priority.high,
        );

    const NotificationDetails notifDetails = NotificationDetails(
      android: androidDetails,
    );

    await notificationsPlugin.show(
      0,
      'Image Saved',
      'Your image has been saved to Gallery',
      notifDetails,
    );
  }

  Future<void> pickImage() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      File imgFile = File(image.path);
      setState(() {
        _selectedImage = imgFile;
        originalSize = imgFile.lengthSync();
        _compressedImage = null;
        compressedSize = null;
      });

      compressImage(50);
    }
  }

  Future<void> compressImage(double quality) async {
    if (_selectedImage == null) return;

    final compressed = await FlutterImageCompress.compressWithFile(
      _selectedImage!.path,
      quality: quality.toInt(),
    );

    setState(() {
      _compressedImage = Uint8List.fromList(compressed!);
      compressedSize = _compressedImage!.length;
    });
  }

  String formatKB(int bytes) {
    return "${(bytes / 1024).toStringAsFixed(2)} KB";
  }

  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      if (await Permission.storage.isGranted) return true;
      if (await Permission.storage.request().isGranted) return true;

      if (await Permission.photos.request().isGranted) return true;

      return false;
    }
    return true;
  }

  void showFlushbar(String message, {Color bgColor = Colors.blue}) {
    Flushbar(
      message: message,
      duration: const Duration(seconds: 3),
      flushbarPosition: FlushbarPosition.TOP,
      backgroundColor: bgColor,
      margin: const EdgeInsets.all(8),
      borderRadius: BorderRadius.circular(12),
      icon: Icon(
        bgColor == Colors.green ? Icons.check_circle : Icons.error,
        color: Colors.white,
      ),
    ).show(context);
  }

  Future<void> saveImages() async {
    if (_selectedImage == null || _compressedImage == null) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final notifyEnabled = prefs.getBool("pdf_notify") ?? true;

      final originalBytes = await _selectedImage!.readAsBytes();
      await platform.invokeMethod("saveImage", {
        "bytes": originalBytes,
        "name": "original_image",
      });

      await platform.invokeMethod("saveImage", {
        "bytes": _compressedImage,
        "name": "compressed_image",
      });

      if (notifyEnabled) {
        await showImageSavedNotification("original_image & compressed_image");
      }

      showFlushbar("Images saved in Gallery!", bgColor: Colors.green);
    } catch (e) {
      showFlushbar("Error: $e", bgColor: Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.blue,
        iconTheme: IconThemeData(color: Colors.white),
        title: const Text(
          "Image Compressor",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.photo), onPressed: pickImage),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _selectedImage == null
                  ? const Text(
                      "No Image Selected",
                      style: TextStyle(fontSize: 18),
                    )
                  : Column(
                      children: [
                        const Text(
                          "Original Image",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Image.file(
                          _selectedImage!,
                          width: 250,
                          height: 250,
                          fit: BoxFit.cover,
                        ),
                        const SizedBox(height: 10),
                        Text("Original Size: ${formatKB(originalSize!)}"),
                        const SizedBox(height: 25),
                        const Text(
                          "Slide to Reduce Size",
                          style: TextStyle(fontSize: 16),
                        ),
                        Slider(
                          value: qualityValue,
                          min: 1,
                          max: 100,
                          divisions: 100,
                          label: "${qualityValue.toInt()}%",
                          onChanged: (value) {
                            setState(() => qualityValue = value);
                            compressImage(value);
                          },
                        ),
                        const SizedBox(height: 20),
                        if (_compressedImage != null) ...[
                          const Text(
                            "Compressed Image",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Image.memory(
                            _compressedImage!,
                            width: 250,
                            height: 250,
                            fit: BoxFit.cover,
                          ),
                          const SizedBox(height: 10),
                          Text("Compressed Size: ${formatKB(compressedSize!)}"),
                          Text("Quality: ${qualityValue.toInt()}%"),
                        ],
                      ],
                    ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue,
        onPressed: saveImages,
        child: Icon(Icons.save, color: Colors.white),
      ),
    );
  }
}
