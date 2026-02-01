import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';
import 'package:another_flushbar/flushbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PdfPreviewScreen extends StatefulWidget {
  final List<File> images;
  final String pageSize;
  final String orientation;
  final String quality;
  final double margin;
  const PdfPreviewScreen({
    super.key,
    required this.images,
    required this.pageSize,
    required this.orientation,
    required this.quality,
    required this.margin,
  });
  @override
  State<PdfPreviewScreen> createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends State<PdfPreviewScreen> {
  late String pageSize;
  late String orientation;
  late String quality;
  late double margin;
  late FlutterLocalNotificationsPlugin notificationsPlugin;
  @override
  void initState() {
    super.initState();
    pageSize = widget.pageSize;
    orientation = widget.orientation;
    quality = widget.quality;
    margin = widget.margin;
    notificationsPlugin = FlutterLocalNotificationsPlugin();
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    final InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    notificationsPlugin.initialize(initializationSettings);
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'pdf_channel',
      'PDF Notifications',
      description: 'Channel for PDF save notifications',
      importance: Importance.high,
    );
    notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
  }

  Future<void> requestNotificationPermission() async {
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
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

  Future<void> showPdfCompletedNotification(String name) async {
    await requestNotificationPermission();
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'pdf_channel',
          'PDF Notifications',
          importance: Importance.high,
          priority: Priority.high,
        );
    const NotificationDetails notifDetails = NotificationDetails(
      android: androidDetails,
    );
    await notificationsPlugin.show(
      0,
      'PDF Saved Successfully',
      'Your PDF "$name".pdf has been saved.',
      notifDetails,
    );
  }

  Future<Uint8List> generatePdf() async {
    final pdf = pw.Document();
    pw.PageTheme getTheme() {
      final format = pageSize == "A3"
          ? PdfPageFormat.a3
          : pageSize == "Letter"
          ? PdfPageFormat.letter
          : PdfPageFormat.a4;
      return pw.PageTheme(
        pageFormat: format,
        margin: pw.EdgeInsets.all(margin),
        orientation: orientation == "Landscape"
            ? pw.PageOrientation.landscape
            : pw.PageOrientation.portrait,
      );
    }

    final theme = getTheme();
    for (var img in widget.images) {
      final bytes = await img.readAsBytes();
      final memoryImage = pw.MemoryImage(bytes);
      pdf.addPage(
        pw.Page(
          pageTheme: theme,
          build: (context) =>
              pw.Center(child: pw.Image(memoryImage, fit: pw.BoxFit.contain)),
        ),
      );
    }
    return pdf.save();
  }

  void openSaveDialog() {
    TextEditingController nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Text("Save PDF"),
          content: TextField(
            controller: nameController,
            decoration: InputDecoration(
              hintText: "Enter file name",
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text("Cancel"),
            ),
            TextButton(
              onPressed: () async {
                String name = nameController.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(dialogContext);
                final pdfBytes = await generatePdf();
                final prefs = await SharedPreferences.getInstance();
                bool saveToPhone = prefs.getBool("save_to_phone") ?? true;
                bool notify = prefs.getBool("pdf_notify") ?? true;
                String filePath = "";
                if (saveToPhone) {
                  String? folder = prefs.getString("save_location");
                  if (folder == null || folder.isEmpty) {
                    folder = "/storage/emulated/0/Download";
                  }
                  var status = await Permission.manageExternalStorage.request();
                  if (!status.isGranted) {
                    if (!mounted) return;
                    _showFlushbar(
                      "Storage Permission Denied",
                      bgColor: Colors.red,
                    );
                    return;
                  }
                  final directory = Directory(folder);
                  if (!directory.existsSync()) {
                    directory.createSync(recursive: true);
                  }
                  final File file = File("$folder/$name.pdf");
                  await file.writeAsBytes(pdfBytes);
                  filePath = file.path;
                } else {
                  filePath = "RECENT_ONLY:$name";
                }
                List<String> list = prefs.getStringList("recent_pdfs") ?? [];
                final now = DateTime.now();
                final formattedDate =
                    "${now.day}-${now.month}-${now.year} ${now.hour}:${now.minute}";
                final map = {
                  "name": name,
                  "path": filePath,
                  "date": formattedDate,
                };
                list.insert(0, jsonEncode(map));
                if (list.length > 5) list = list.sublist(0, 5);
                await prefs.setStringList("recent_pdfs", list);
                if (notify) {
                  await showPdfCompletedNotification(name);
                }
                if (!mounted) return;
                Navigator.pop(context, {"name": name, "path": filePath});
                Navigator.popUntil(context, (route) => route.isFirst);
              },
              child: Text("OK", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("PDF Preview"),
        backgroundColor: Colors.blue,
        actions: [
          IconButton(icon: Icon(Icons.save), onPressed: openSaveDialog),
        ],
      ),
      body: PdfPreview(
        build: (format) => generatePdf(),
        canChangeOrientation: false,
        canChangePageFormat: false,
        allowSharing: false,
        allowPrinting: false,
        maxPageWidth: 900,
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.only(top: 6, bottom: 12),
        color: Colors.white,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navButton(Icons.print, "Print", () {
              Printing.layoutPdf(onLayout: (format) => generatePdf());
            }),
            _navButton(Icons.share, "Share", () async {
              final pdfBytes = await generatePdf();
              await Printing.sharePdf(
                bytes: pdfBytes,
                filename: "generated.pdf",
              );
            }),
            _navButton(Icons.crop_landscape, "Page Size", pickPageSize),
            _navButton(
              orientation == "Portrait"
                  ? Icons.stay_current_portrait
                  : Icons.stay_current_landscape,
              "Orientation",
              toggleOrientation,
            ),
            _navButton(Icons.border_style, "Margin", openMarginSlider),
          ],
        ),
      ),
    );
  }

  Widget _navButton(IconData icon, String label, VoidCallback onTap) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(icon: Icon(icon, size: 28), onPressed: onTap),
        Text(label, style: TextStyle(fontSize: 12)),
      ],
    );
  }

  void pickPageSize() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text("A4"),
            onTap: () {
              setState(() => pageSize = "A4");
              Navigator.pop(context);
            },
          ),
          ListTile(
            title: Text("A3"),
            onTap: () {
              setState(() => pageSize = "A3");
              Navigator.pop(context);
            },
          ),
          ListTile(
            title: Text("Letter"),
            onTap: () {
              setState(() => pageSize = "Letter");
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  void toggleOrientation() {
    setState(() {
      orientation = orientation == "Portrait" ? "Landscape" : "Portrait";
    });
  }

  void openMarginSlider() {
    showModalBottomSheet(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setStateBottom) => Container(
          padding: EdgeInsets.all(15),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("Page Margin", style: TextStyle(fontSize: 20)),
              Slider(
                min: 0,
                max: 100,
                value: margin,
                onChanged: (val) {
                  setStateBottom(() => margin = val);
                  setState(() => margin = val);
                },
              ),
              Text("${margin.toInt()} px"),
            ],
          ),
        ),
      ),
    );
  }
}
