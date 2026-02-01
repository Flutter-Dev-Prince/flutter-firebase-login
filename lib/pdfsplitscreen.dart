import 'dart:convert';
import 'dart:io';
import 'package:another_flushbar/flushbar.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdfx/pdfx.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class PdfSplitScreen extends StatefulWidget {
  const PdfSplitScreen({super.key});

  @override
  State<PdfSplitScreen> createState() => _PdfSplitScreenState();
}

class _PdfSplitScreenState extends State<PdfSplitScreen> {
  String? pdfPath;
  PdfDocument? document;
  List<PdfPageImage?> pageImages = [];
  Set<int> selectedPages = {};
  bool loading = false;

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
      'PDF Split Successfully',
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
      pdfPath = result.files.single.path;
      setState(() => loading = true);

      document = await PdfDocument.openFile(pdfPath!);
      pageImages.clear();

      for (int i = 1; i <= document!.pagesCount; i++) {
        final page = await document!.getPage(i);
        final img = await page.render(
          width: page.width,
          height: page.height,
          format: PdfPageImageFormat.jpeg,
        );
        pageImages.add(img);
        page.close();
      }

      setState(() => loading = false);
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

  Future<void> splitPdf() async {
    if (pdfPath == null || selectedPages.isEmpty) return;

    final pdf = pw.Document();

    for (int i = 0; i < pageImages.length; i++) {
      if (selectedPages.contains(i + 1)) {
        final img = pageImages[i];
        if (img != null) {
          pdf.addPage(
            pw.Page(
              build: (context) =>
                  pw.Center(child: pw.Image(pw.MemoryImage(img.bytes))),
            ),
          );
        }
      }
    }

    final prefs = await SharedPreferences.getInstance();
    String? folder = prefs.getString("save_location");

    if (folder == null || folder.isEmpty) {
      folder = "/storage/emulated/0/Download";
    }

    final directory = Directory(folder);
    if (!directory.existsSync()) directory.createSync(recursive: true);

    String originalName = pdfPath!.split('/').last;
    String baseName = originalName.replaceAll(".pdf", "");
    String fileName = "${baseName}_Split.pdf";

    String outputPath = "${directory.path}/$fileName";
    final file = File(outputPath);
    await file.writeAsBytes(await pdf.save());

    if (!mounted) return;

    _showFlushbar("Selected pages saved as $fileName", bgColor: Colors.green);

    List<String>? savedList = prefs.getStringList("recent_pdfs") ?? [];
    Map<String, dynamic> pdfInfo = {
      "name": fileName,
      "path": outputPath,
      "date": DateTime.now().toString(),
    };
    savedList.insert(0, jsonEncode(pdfInfo));
    if (savedList.length > 5) savedList = savedList.sublist(0, 5);
    await prefs.setStringList("recent_pdfs", savedList);

    setState(() => selectedPages.clear());
  }

  void openFullScreen(PdfPageImage img, int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text("Page ${index + 1}")),
          body: Center(
            child: InteractiveViewer(child: Image.memory(img.bytes)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.blue,
        iconTheme: const IconThemeData(color: Colors.white),
        automaticallyImplyLeading: selectedPages.isEmpty,
        title: Text(
          selectedPages.isEmpty
              ? "Split PDF"
              : "Selected: ${selectedPages.length}",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 25),
        ),
        actions: [
          if (selectedPages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close, size: 28, color: Colors.white),
              onPressed: () {
                setState(() {
                  selectedPages.clear();
                });
              },
            ),
        ],
      ),
      body: Column(
        children: [
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            onPressed: pickPdf,
            icon: const Icon(Icons.upload_file, color: Colors.white),
            label: Text(
              pdfPath == null
                  ? "Select PDF"
                  : "Selected: ${pdfPath!.split('/').last}",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 10),
          loading
              ? const CircularProgressIndicator()
              : pageImages.isEmpty
              ? const Center(
                  child: Text(
                    "No PDF selected",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                )
              : Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 0.7,
                        ),
                    itemCount: pageImages.length,
                    itemBuilder: (context, index) {
                      final img = pageImages[index];
                      bool isSelected = selectedPages.contains(index + 1);

                      return Stack(
                        children: [
                          GestureDetector(
                            onTap: () {
                              if (selectedPages.isEmpty) {
                                if (img != null) openFullScreen(img, index);
                              } else {
                                setState(() {
                                  if (isSelected) {
                                    selectedPages.remove(index + 1);
                                  } else {
                                    selectedPages.add(index + 1);
                                  }
                                });
                              }
                            },
                            onLongPress: () {
                              setState(() {
                                if (isSelected) {
                                  selectedPages.remove(index + 1);
                                } else {
                                  selectedPages.add(index + 1);
                                }
                              });
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: isSelected ? Colors.blue : Colors.grey,
                                  width: 2,
                                ),
                              ),
                              child: img != null
                                  ? Image.memory(img.bytes, fit: BoxFit.cover)
                                  : Container(),
                            ),
                          ),
                          if (isSelected)
                            Positioned(
                              top: 5,
                              left: 5,
                              child: GestureDetector(
                                onTap: () {
                                  if (img != null) openFullScreen(img, index);
                                },
                                child: const Icon(
                                  Icons.fullscreen,
                                  color: Colors.white,
                                  size: 25,
                                ),
                              ),
                            ),
                          if (isSelected)
                            const Positioned(
                              top: 5,
                              right: 5,
                              child: Icon(
                                Icons.check_circle,
                                color: Colors.blue,
                                size: 25,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            onPressed: splitPdf,
            icon: const Icon(Icons.call_split),
            label: const Text(
              "Save Selected Pages",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
