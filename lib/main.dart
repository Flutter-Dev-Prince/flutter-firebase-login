import 'dart:io';
import 'dart:convert';
import 'package:another_flushbar/flushbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_file/open_file.dart';
import 'package:pdf_generator/applockscreen.dart';
import 'package:pdf_generator/drawer.dart';
import 'package:pdf_generator/settings.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdf_generator/previewscreen.dart';
import 'package:pdf_generator/searchscreen.dart';
import 'package:pdf_generator/texteditingscreen.dart';

final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  String? savedPass = prefs.getString("app_lock_password");

  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initSettings = InitializationSettings(
    android: androidSettings,
  );

  await notificationsPlugin.initialize(initSettings);

  runApp(MyApp(showLock: savedPass != null && savedPass.isNotEmpty));
}

class MyApp extends StatefulWidget {
  final bool showLock;

  const MyApp({super.key, this.showLock = false});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool unlocked = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: widget.showLock && !unlocked
          ? AppLockScreen(
              onSuccess: () {
                setState(() => unlocked = true);
              },
            )
          : const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});
  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final ImagePicker picker = ImagePicker();
  List<File> capturedImages = [];
  List<Map<String, dynamic>> recentPdfs = [];

  bool isSelectionMode = false;
  Set<int> selectedIndices = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      requestNotificationPermissionOnce();
    });
    loadRecentPdfs();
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
        // ignore: use_build_context_synchronously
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

  Future<void> requestNotificationPermissionOnce() async {
    if (!Platform.isAndroid) return;

    final prefs = await SharedPreferences.getInstance();

    // already pooch chuke ho? to dobara mat poochna
    bool alreadyAsked = prefs.getBool("notif_permission_asked") ?? false;
    if (alreadyAsked) return;

    final status = await Permission.notification.status;

    if (!status.isGranted) {
      await Permission.notification.request();
    }

    await prefs.setBool("notif_permission_asked", true);
  }

  Future<void> showPdfCompletedNotification(String pdfName) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'pdf_channel',
          'PDF Notifications',
          importance: Importance.high,
          priority: Priority.high,
          ticker: 'ticker',
        );

    const NotificationDetails notifDetails = NotificationDetails(
      android: androidDetails,
    );

    await notificationsPlugin.show(
      0,
      'PDF Saved Successfully',
      'Your PDF "$pdfName" has been saved.',
      notifDetails,
    );
  }

  Future<void> loadRecentPdfs() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? savedList = prefs.getStringList("recent_pdfs");

    if (savedList != null) {
      recentPdfs = savedList.map((e) {
        return Map<String, dynamic>.from(jsonDecode(e));
      }).toList();
    } else {
      recentPdfs = [];
    }

    setState(() {});
  }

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

  void deleteSelectedPdfs() async {
    final prefs = await SharedPreferences.getInstance();
    List<Map<String, dynamic>> remaining = [];
    for (int i = 0; i < recentPdfs.length; i++) {
      if (!selectedIndices.contains(i)) {
        remaining.add(recentPdfs[i]);
      } else {
        File file = File(recentPdfs[i]['path']);
        if (await file.exists()) await file.delete();
      }
    }
    recentPdfs = remaining;
    selectedIndices.clear();
    isSelectionMode = false;

    await prefs.setStringList(
      "recent_pdfs",
      recentPdfs.map((e) => jsonEncode(e)).toList(),
    );
    setState(() {});
  }

  bool _isPickingImage = false; // class ke andar declare karna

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

  Future<void> pickFromGallery() async {
    if (_isPickingImage) return; 
    _isPickingImage = true;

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

    if (result != null && result.paths.isNotEmpty) {
      String? userPdfName = await showDialog<String>(
        // ignore: use_build_context_synchronously
        context: context,
        builder: (context) {
          TextEditingController controller = TextEditingController(
            text: "Merged PDF",
          );
          return AlertDialog(
            backgroundColor: Colors.white,
            title: Text("Enter PDF Name"),
            content: TextField(
              controller: controller,
              decoration: InputDecoration(hintText: "PDF Name"),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context), // Cancel
                child: Text("Cancel", style: TextStyle(color: Colors.black)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                onPressed: () {
                  if (controller.text.trim().isNotEmpty) {
                    Navigator.pop(context, controller.text.trim());
                  }
                },
                child: Text("Save", style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      );

      if (userPdfName != null && userPdfName.isNotEmpty) {
        List<Map<String, dynamic>> tempSelected = [];

        for (String path in result.paths.map((e) => e!).toList()) {
          tempSelected.add({
            "name": path.split('/').last,
            "path": path,
            "date": DateTime.now().toString(),
          });
        }

        final mergedPath = await mergeExternalPdfs(tempSelected, userPdfName);

        savePdfInfo(userPdfName, mergedPath);

        final prefs = await SharedPreferences.getInstance();
        bool notify = prefs.getBool("pdf_notify") ?? true;
        if (notify) {
          await showPdfCompletedNotification(userPdfName);
        }

        _showFlushbar("PDF saved successfully!", bgColor: Colors.green);
      }
    }
  }

  Future<String> mergeExternalPdfs(
    List<Map<String, dynamic>> pdfs,
    String pdfName,
  ) async {
    final PdfDocument targetPdf = PdfDocument();

    for (var pdf in pdfs) {
      File file = File(pdf['path']);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        final PdfDocument doc = PdfDocument(inputBytes: bytes);

        for (int i = 0; i < doc.pages.count; i++) {
          targetPdf.pages.add().graphics.drawPdfTemplate(
            doc.pages[i].createTemplate(),
            Offset(0, 0),
          );
        }
        doc.dispose();
      }
    }

    final prefs = await SharedPreferences.getInstance();

    String? folder = prefs.getString("save_location");

    if (folder == null || folder.isEmpty) {
      folder = "/storage/emulated/0/Download";
    }
    final directory = Directory(folder);
    if (!directory.existsSync()) {
      directory.createSync(recursive: true);
    }

    String path = "$folder/$pdfName.pdf";

    final file = File(path);
    final List<int> bytes = await targetPdf.save();
    await file.writeAsBytes(bytes, flush: true);

    return path;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      drawer: DrawerMenu(),
      appBar: AppBar(
        backgroundColor: Colors.blue,
        leading: isSelectionMode
            ? IconButton(
                icon: Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    isSelectionMode = false;
                    selectedIndices.clear();
                  });
                },
              )
            : Builder(
                builder: (context) => IconButton(
                  icon: Icon(Icons.menu),
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),

        titleSpacing: 0,
        title: Row(
          children: [
            Image.asset(
              'assets/images/pdf_generator-removebg-preview.png',
              cacheWidth: 30,
              cacheHeight: 30,
              color: Colors.white,
            ),
            Text(
              'Pdf Generator',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
            icon: Icon(Icons.settings, color: Colors.black),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 20),
        child: Column(
          children: [
            buildRow(
              firstIcon: Icons.camera_alt_outlined,
              firstText1: "Image",
              firstText2: "to PDF",
              firstTap: checkCameraPermissionBeforeOpen,
              secondIcon: Icons.photo_rounded,
              secondText1: "Gallery",
              secondText2: "to PDF",
              secondTap: checkGalleryPermissionBeforeOpen,
            ),
            buildRow(
              firstIcon: Icons.text_snippet_rounded,
              firstText1: "Text",
              firstText2: "to PDF",
              firstTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => TextEditorScreen()),
                );
              },
              secondIcon: Icons.note_add_sharp,
              secondText1: "Merge",
              secondText2: "PDFs",
              secondTap: pickPdfFromPhoneAndMerge,
            ),
            SizedBox(
              width: 360,
              height: 475,
              child: Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Color.fromARGB(255, 223, 223, 223)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(top: 15, left: 20, right: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Recently Created PDFs',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 22,
                            ),
                          ),
                          Row(
                            children: [
                              if (isSelectionMode)
                                IconButton(
                                  icon: Icon(Icons.delete, color: Colors.red),
                                  onPressed: selectedIndices.isEmpty
                                      ? null
                                      : () => deleteSelectedPdfs(),
                                ),
                              if (!isSelectionMode)
                                IconButton(
                                  icon: Icon(Icons.search, color: Colors.black),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => PdfSearchScreen(
                                          recentPdfs: recentPdfs,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                      SizedBox(height: 10),
                      Expanded(
                        child: RefreshIndicator(
                          backgroundColor: Colors.white,
                          color: Colors.blue,
                          onRefresh: () async {
                            await loadRecentPdfs();
                          },
                          child: recentPdfs.isEmpty
                              ? ListView(
                                  children: [
                                    SizedBox(
                                      height: 300,
                                      child: Center(child: Text("No PDFs yet")),
                                    ),
                                  ],
                                )
                              : ListView.builder(
                                  physics: AlwaysScrollableScrollPhysics(),
                                  itemCount: recentPdfs.length,
                                  itemBuilder: (context, index) {
                                    final pdf = recentPdfs[index];
                                    final isSelected = selectedIndices.contains(
                                      index,
                                    );

                                    return GestureDetector(
                                      onLongPress: () {
                                        setState(() {
                                          isSelectionMode = true;
                                          selectedIndices.add(index);
                                        });
                                      },
                                      onTap: () async {
                                        if (isSelectionMode) {
                                          setState(() {
                                            if (isSelected) {
                                              selectedIndices.remove(index);
                                            } else {
                                              selectedIndices.add(index);
                                            }

                                            if (selectedIndices.isEmpty) {
                                              isSelectionMode = false;
                                            }
                                          });
                                        } else {
                                          final filePath = pdf['path'];
                                          final result = await OpenFile.open(
                                            filePath,
                                          );
                                          if (result.type != ResultType.done) {
                                            _showFlushbar(
                                              "Could not open PDF",
                                              bgColor: Colors.red,
                                            );
                                          }
                                        }
                                      },
                                      child: Container(
                                        color: isSelected
                                            // ignore: deprecated_member_use
                                            ? Colors.blue.withOpacity(0.3)
                                            : Colors.transparent,
                                        child: ListTile(
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: 0,
                                          ),
                                          leading: Icon(
                                            Icons.picture_as_pdf,
                                            color: Colors.red,
                                          ),
                                          title: Text(
                                            pdf["name"],
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          subtitle: Text(
                                            "Date: ${pdf['date']}",
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildRow({
    required IconData firstIcon,
    required String firstText1,
    required String firstText2,
    required VoidCallback firstTap,
    required IconData secondIcon,
    required String secondText1,
    required String secondText2,
    required VoidCallback secondTap,
  }) {
    return Row(
      children: [
        Expanded(
          child: buildCard(
            icon: firstIcon,
            text1: firstText1,
            text2: firstText2,
            onTap: firstTap,
          ),
        ),
        Expanded(
          child: buildCard(
            icon: secondIcon,
            text1: secondText1,
            text2: secondText2,
            onTap: secondTap,
          ),
        ),
      ],
    );
  }

  Widget buildCard({
    required IconData icon,
    required String text1,
    required String text2,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: GestureDetector(
        onTap: onTap,
        child: Card(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Color.fromARGB(255, 223, 223, 223)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 10),
            height: 90,
            child: Row(
              children: [
                Icon(icon, size: 40, color: Colors.blue),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        text1,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 20,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        text2,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 20,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
