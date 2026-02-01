import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf_generator/aboutscreen.dart';
import 'package:pdf_generator/imagecompressorscreen.dart';
import 'package:pdf_generator/pdfcompressor.dart';
import 'package:pdf_generator/pdfsplitscreen.dart';
import 'package:pdf_generator/previewscreen.dart';
import 'package:pdf_generator/privacypolicyscreen.dart';
import 'package:pdf_generator/texteditingscreen.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;

class DrawerMenu extends StatefulWidget {
  const DrawerMenu({super.key});

  @override
  State<DrawerMenu> createState() => _DrawerMenuState();
}

class _DrawerMenuState extends State<DrawerMenu> {
  final ImagePicker picker = ImagePicker();
  List<File> capturedImages = [];
  List<Map<String, dynamic>> recentPdfs = [];

  Future<void> savePdfInfo(String name, String path) async {
    final prefs = await SharedPreferences.getInstance();
    recentPdfs.insert(0, {
      "name": name,
      "path": path,
      "date": DateTime.now().toString(),
    });
    if (recentPdfs.length > 5) recentPdfs = recentPdfs.sublist(0, 5);
    await prefs.setStringList(
      "recent_pdfs",
      recentPdfs.map((e) => jsonEncode(e)).toList(),
    );
    setState(() {});
  }

  bool _isPickingImage = false;

  Future<void> pickFromCamera() async {
    if (_isPickingImage) return; // agar already open hai, exit
    _isPickingImage = true; // lock

    try {
      final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 50,
        maxWidth: 1080,
        maxHeight: 1080,
      );

      if (photo == null) return; // user ne cancel kar diya

      final croppedFile = await ImageCropper().cropImage(
        sourcePath: photo.path,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Image',
            toolbarColor: Colors.black,
            toolbarWidgetColor: Colors.white,
            lockAspectRatio: false,
            hideBottomControls: false,
          ),
        ],
      );

      File imageFile = croppedFile != null
          ? File(croppedFile.path)
          : File(photo.path);

      setState(() {
        capturedImages.add(imageFile);
      });

      // PDF preview screen
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PreviewScreen(images: capturedImages),
        ),
      );

      if (result != null && result is Map<String, dynamic>) {
        await savePdfInfo(result["name"], result["path"]);
        setState(() {}); // UI update
      }
    } catch (e) {
      debugPrint("Camera error: $e"); // debugging ke liye
    } finally {
      _isPickingImage = false; // unlock
    }
  }

  Future<void> checkGalleryPermissionBeforeOpen() async {
    PermissionStatus status;

    if (Platform.isAndroid) {
      status = await Permission.photos.request();
    } else {
      status = await Permission.storage.request();
    }

    if (status.isGranted) {
      pickFromGallery();
    } else if (status.isDenied) {
      showDialog(
        // ignore: use_build_context_synchronously
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text("Gallery Permission Required"),
          content: const Text(
            "Please allow gallery permission to select images.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                openAppSettings();
              },
              child: const Text("Open Settings"),
            ),
          ],
        ),
      );
    }
  }

  Future<void> checkCameraPermissionBeforeOpen() async {
    PermissionStatus status = await Permission.camera.status;

    if (status.isGranted) {
      pickFromCamera();
      return;
    }

    status = await Permission.camera.request();

    if (status.isGranted) {
      pickFromCamera();
    } else if (status.isDenied) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text("Camera Permission Required"),
          content: const Text(
            "Please allow camera permission to capture images.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                openAppSettings();
              },
              child: const Text("Open Settings"),
            ),
          ],
        ),
      );
    } else if (status.isPermanentlyDenied) {
      openAppSettings();
    }
  }

  Future<void> pickFromGallery() async {
    if (_isPickingImage) return; // agar already picker open hai, exit
    _isPickingImage = true; // lock

    try {
      final List<XFile>? photos = await picker.pickMultiImage(
        imageQuality: 50,
        maxWidth: 1080,
        maxHeight: 1080,
      );

      if (photos == null || photos.isEmpty) return; // user ne cancel kar diya

      List<File> imageFiles = photos.map((e) => File(e.path)).toList();

      setState(() {
        capturedImages.addAll(imageFiles);
      });

      // PDF preview screen
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PreviewScreen(images: imageFiles),
        ),
      );

      if (result != null && result is Map<String, dynamic>) {
        await savePdfInfo(result["name"], result["path"]);
        setState(() {}); // UI update
      }
    } catch (e) {
      debugPrint("Gallery error: $e"); // debugging ke liye
    } finally {
      _isPickingImage = false; // unlock
    }
  }

  Future<void> pickPdfFromPhoneAndMerge() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: true,
    );

    if (result != null) {
      List<Map<String, dynamic>> tempSelected = [];

      for (String path in result.paths.map((e) => e!).toList()) {
        tempSelected.add({
          "name": path.split('/').last,
          "path": path,
          "date": DateTime.now().toString(),
        });
      }

      final mergedPath = await mergeExternalPdfs(tempSelected);

      String? userPdfName = await showDialog<String>(
        // ignore: use_build_context_synchronously
        context: context,
        builder: (context) {
          TextEditingController controller = TextEditingController(
            text: "Merged PDF",
          );
          return AlertDialog(
            title: Text("Enter PDF Name"),
            content: TextField(controller: controller),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () {
                  if (controller.text.trim().isNotEmpty) {
                    Navigator.pop(context, controller.text.trim());
                  }
                },
                child: Text("Save"),
              ),
            ],
          );
        },
      );

      if (userPdfName != null && userPdfName.isNotEmpty) {
        savePdfInfo(userPdfName, mergedPath);
      }
    }
  }

  Future<String> mergeExternalPdfs(List<Map<String, dynamic>> pdfs) async {
    final sf.PdfDocument targetPdf = sf.PdfDocument();

    for (var pdf in pdfs) {
      File file = File(pdf['path']);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        final sf.PdfDocument doc = sf.PdfDocument(inputBytes: bytes);

        for (int i = 0; i < doc.pages.count; i++) {
          targetPdf.pages.add().graphics.drawPdfTemplate(
            doc.pages[i].createTemplate(),
            Offset(0, 0),
          );
        }
        doc.dispose();
      }
    }

    final directory = await getApplicationDocumentsDirectory();
    final path =
        '${directory.path}/MergedExternal_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final file = File(path);

    final List<int> bytes = await targetPdf.save();
    await file.writeAsBytes(bytes, flush: true);
    targetPdf.dispose();

    return path;
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: Colors.blue),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.picture_as_pdf, size: 60, color: Colors.white),
                SizedBox(height: 10),
                Text(
                  "PDF Generator",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.camera_alt_outlined,
                      fontWeight: FontWeight.bold,
                    ),
                    title: Text(
                      "Image to Pdf",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onTap: () => checkCameraPermissionBeforeOpen(),
                  ),
                  ListTile(
                    leading: Icon(Icons.image, fontWeight: FontWeight.bold),
                    title: Text(
                      "Gallery to Pdf",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onTap: () => checkGalleryPermissionBeforeOpen(),
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.text_snippet_sharp,
                      fontWeight: FontWeight.bold,
                    ),
                    title: Text(
                      "Text to Pdf",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TextEditorScreen(),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.note_add_rounded,
                      fontWeight: FontWeight.bold,
                    ),
                    title: Text(
                      "Merge Pdfs",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onTap: () => pickPdfFromPhoneAndMerge(),
                  ),
                  Divider(thickness: 1),
                  ListTile(
                    leading: Icon(
                      Icons.compare_rounded,
                      fontWeight: FontWeight.bold,
                    ),
                    title: Text(
                      "Pdf Compresser",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PdfCompressorScreen(),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.compress, fontWeight: FontWeight.bold),
                    title: Text(
                      "Image Compresser",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ImageCompressor(),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.cut_outlined,
                      fontWeight: FontWeight.bold,
                    ),
                    title: Text(
                      "Split Pdf",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PdfSplitScreen(),
                        ),
                      );
                    },
                  ),

                  Divider(thickness: 1),

                  ListTile(
                    leading: Icon(
                      Icons.privacy_tip,
                      fontWeight: FontWeight.bold,
                    ),
                    title: Text(
                      "Privacy Policy",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PrivacyPolicyPage(),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.info, fontWeight: FontWeight.bold),
                    title: Text(
                      "About",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AboutPage(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(15.0),
            child: Text("Version 1.0.0", style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }
}
