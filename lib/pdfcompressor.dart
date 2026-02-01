import 'dart:convert';
import 'dart:io';
import 'package:another_flushbar/flushbar.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdfx/pdfx.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class PdfCompressorScreen extends StatefulWidget {
  const PdfCompressorScreen({super.key});

  @override
  State<PdfCompressorScreen> createState() => _PdfCompressorScreenState();
}

class _PdfCompressorScreenState extends State<PdfCompressorScreen> {
  String? selectedPdfPath;
  double compression = 50;
  int? originalSize;
  int? actualCompressedSize;
  bool calculatingSize = false;

  late FlutterLocalNotificationsPlugin notificationsPlugin;

  @override
  void initState() {
    super.initState();
    initializeNotifications();
  }

  void initializeNotifications() {
    notificationsPlugin = FlutterLocalNotificationsPlugin();
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    final InitializationSettings settings = InitializationSettings(
      android: androidSettings,
    );

    notificationsPlugin.initialize(settings);

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'pdf_channel',
      'PDF Notifications',
      description: 'Channel for PDF notifications',
      importance: Importance.high,
    );

    notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
  }

  Future<void> showPdfNotification(String message) async {
    final prefs = await SharedPreferences.getInstance();
    bool notify = prefs.getBool("pdf_notify") ?? true;
    if (!notify) return;

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'pdf_channel',
          'PDF Notifications',
          importance: Importance.high,
          priority: Priority.high,
        );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );

    await notificationsPlugin.show(
      0,
      'PDF Compressed Successfully',
      message,
      details,
    );
  }

  Future<void> pickPdf() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result != null) {
      File f = File(result.files.single.path!);
      setState(() {
        selectedPdfPath = f.path;
        originalSize = f.lengthSync();
        actualCompressedSize = null;
      });
      _updateCompressedSize();
    }
  }

  void _showFlushbar(String message, {Color bgColor = Colors.red}) {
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

  Future<void> _updateCompressedSize() async {
    if (selectedPdfPath == null) return;
    setState(() => calculatingSize = true);

    final document = await PdfDocument.openFile(selectedPdfPath!);
    List<int> bytes = [];

    for (int i = 1; i <= document.pagesCount; i++) {
      final page = await document.getPage(i);
      final img = await page.render(
        width: (page.width * compression / 100).toDouble(),
        height: (page.height * compression / 100).toDouble(),
        format: PdfPageImageFormat.jpeg,
      );
      if (img != null) bytes.addAll(img.bytes);
      page.close();
    }

    setState(() {
      actualCompressedSize = bytes.length;
      calculatingSize = false;
    });
  }

  Future<void> compressPdf() async {
    if (selectedPdfPath == null) return;

    File originalFile = File(selectedPdfPath!);
    String originalName = originalFile.uri.pathSegments.last;
    String baseName = originalName.replaceAll(".pdf", "");

    String folder =
        (await SharedPreferences.getInstance()).getString("save_location") ??
        "/storage/emulated/0/Download";

    final directory = Directory(folder);
    if (!directory.existsSync()) directory.createSync(recursive: true);

    final document = await PdfDocument.openFile(selectedPdfPath!);
    final pdf = pw.Document();

    for (int i = 1; i <= document.pagesCount; i++) {
      final page = await document.getPage(i);
      final img = await page.render(
        width: (page.width * compression / 100).toDouble(),
        height: (page.height * compression / 100).toDouble(),
        format: PdfPageImageFormat.jpeg,
      );
      if (img != null) {
        pdf.addPage(
          pw.Page(
            build: (context) =>
                pw.Center(child: pw.Image(pw.MemoryImage(img.bytes))),
          ),
        );
      }
      page.close();
    }

    String fileName = "${baseName}_compressed.pdf";
    String outputPath = "$folder/$fileName";

    File out = File(outputPath);
    await out.writeAsBytes(await pdf.save());

    if (!mounted) return;

    _showFlushbar("$fileName saved successfully!", bgColor: Colors.green);
    await showPdfNotification("Saved at: $outputPath");

    final prefs = await SharedPreferences.getInstance();
    List<String>? savedList = prefs.getStringList("recent_pdfs") ?? [];
    Map<String, dynamic> pdfInfo = {
      "name": fileName,
      "path": outputPath,
      "date": DateTime.now().toString(),
    };
    savedList.insert(0, jsonEncode(pdfInfo));
    if (savedList.length > 5) savedList = savedList.sublist(0, 5);
    await prefs.setStringList("recent_pdfs", savedList);

    // Update actual compressed size after save
    int size = await out.length();
    setState(() {
      actualCompressedSize = size;
    });
  }

  String formatBytes(int? bytes) {
    if (bytes == null) return "-";
    if (bytes < 1024) return "$bytes B";
    if (bytes < 1024 * 1024) return "${(bytes / 1024).toStringAsFixed(2)} KB";
    return "${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: Colors.blue,
        title: const Text(
          "PDF Compressor",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 25),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(36.0),
        child: Column(
          children: [
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              onPressed: pickPdf,
              icon: const Icon(Icons.upload_file, color: Colors.white),
              label: Text(
                selectedPdfPath == null
                    ? "Select PDF"
                    : "Selected: ${selectedPdfPath!.split('/').last}",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 40),
            Text(
              "Original Size: ${formatBytes(originalSize)}",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 20),
            calculatingSize
                ? const CircularProgressIndicator()
                : Text(
                    "Compressed Size: ${formatBytes(actualCompressedSize)}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
            const SizedBox(height: 20),
            Text(
              "Compression: ${compression.toInt()}%",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            Slider(
              thumbColor: Colors.blue,
              activeColor: Colors.blue,
              inactiveColor: const Color.fromARGB(255, 183, 183, 183),
              value: compression,
              min: 10,
              max: 100,
              divisions: 18,
              label: "${compression.toInt()}%",
              onChanged: (value) {
                setState(() {
                  compression = value;
                  if (selectedPdfPath != null) {
                    _updateCompressedSize();
                  }
                });
              },
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              onPressed: compressPdf,
              icon: const Icon(Icons.save, color: Colors.white),
              label: const Text(
                "Save Compressed PDF",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
