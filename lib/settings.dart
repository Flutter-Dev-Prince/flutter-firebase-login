import 'dart:io';
// ignore: unnecessary_import
import 'dart:typed_data';

import 'package:another_flushbar/flushbar.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool pdfNotification = true;
  bool saveToPhoneStorage = true;
  bool cameraAllowed = false;

  String selectedTheme = "system";
  String selectedPageSize = "A4";

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  void loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    pdfNotification = prefs.getBool("pdf_notify") ?? true;
    saveToPhoneStorage = prefs.getBool("save_to_phone") ?? true;
    selectedTheme = prefs.getString("theme") ?? "system";
    selectedPageSize = prefs.getString("page_size") ?? "A4";
    cameraAllowed = prefs.getBool("camera_allowed") ?? false;

    setState(() {});
  }

  void _openPageSizeDialog(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    selectedPageSize = prefs.getString("page_size") ?? "A4";

    showDialog(
      // ignore: use_build_context_synchronously
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            "Choose Page Size",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: StatefulBuilder(
            builder: (context, setStateDialog) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  radioItem("A4", setStateDialog),
                  radioItem("Letter", setStateDialog),
                  radioItem("A3", setStateDialog),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget radioItem(String value, Function setStateDialog) {
    return RadioListTile(
      value: value,
      // ignore: deprecated_member_use
      groupValue: selectedPageSize,
      title: Text(value),
      // ignore: deprecated_member_use
      onChanged: (val) async {
        setStateDialog(() {
          selectedPageSize = val!;
        });

        final prefs = await SharedPreferences.getInstance();
        prefs.setString("page_size", val!);

        setState(() {});
        // ignore: use_build_context_synchronously
        Navigator.pop(context);
      },
    );
  }

  Future<bool> requestStoragePermission() async {
    var status = await Permission.storage.request();
    return status.isGranted;
  }

  Future<void> savePdf(Uint8List pdfBytes) async {
    final prefs = await SharedPreferences.getInstance();

    String? folder = prefs.getString("save_location");

    if (folder == null || folder.isEmpty) {
      final dir = await getApplicationDocumentsDirectory();
      folder = dir.path;
    }

    final directory = Directory(folder);
    if (!directory.existsSync()) {
      directory.createSync(recursive: true);
    }

    final filePath = "$folder/myfile.pdf";

    final file = File(filePath);
    await file.writeAsBytes(pdfBytes);

    if (kDebugMode) {
      print("PDF Saved At: $filePath");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        iconTheme: IconThemeData(color: Colors.white),
        backgroundColor: Colors.blue,
        title: const Text(
          "Settings",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
      body: ListView(
        children: [
          sectionHeader("General"),
          settingsTile(
            icon: Icons.folder_open,
            title: "Default Save Location",
            onTap: () => openPage(context, const SaveLocationPage()),
          ),
          settingsTile(
            icon: Icons.picture_as_pdf,
            title: "Default Page Size",
            onTap: () => _openPageSizeDialog(context),
          ),
          sectionHeader("PDF Settings"),
          settingsTile(
            icon: Icons.lock_outline,
            title: "App Lock",
            onTap: () => openPage(context, const PasswordSettingsPage()),
          ),
          sectionHeader("Notifications"),
          SwitchListTile(
            title: const Text("Notification"),
            value: pdfNotification,
            secondary: const Icon(Icons.notifications_active_outlined),
            onChanged: (val) async {
              setState(() => pdfNotification = val);
              final prefs = await SharedPreferences.getInstance();
              prefs.setBool("pdf_notify", val);
            },
          ),
          sectionHeader("Permissions"),
          SwitchListTile(
            title: const Text("Storage Permission"),
            value: saveToPhoneStorage,
            secondary: const Icon(Icons.save),
            onChanged: (val) async {
              setState(() => saveToPhoneStorage = val);
              final prefs = await SharedPreferences.getInstance();
              prefs.setBool("save_to_phone", val);
            },
          ),
          SwitchListTile(
            title: const Text("Camera Permission"),
            subtitle: const Text("Required for taking pictures."),
            secondary: const Icon(Icons.camera_alt_outlined),
            value: cameraAllowed,
            onChanged: (val) async {
              setState(() => cameraAllowed = val);

              final prefs = await SharedPreferences.getInstance();
              prefs.setBool("camera_allowed", val);
            },
          ),

          sectionHeader("App Info"),

          settingsTile(
            icon: Icons.share_outlined,
            title: "Share App",
            onTap: () async {
              const String appLink =
                  "https://play.google.com/store/apps/details?id=com.example.pdfgenerator";

              // ignore: deprecated_member_use
              await Share.share(
                "Hey! Check out this PDF Generator app: $appLink",
                subject: "PDF Generator App",
              );
            },
          ),

          ListTile(
            leading: const Icon(Icons.phone_android),
            title: const Text("App Version"),
            trailing: const Text("v1.0.0"),
          ),
        ],
      ),
    );
  }

  Widget sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget settingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  void openPage(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }
}

class SaveLocationPage extends StatefulWidget {
  const SaveLocationPage({super.key});

  @override
  State<SaveLocationPage> createState() => _SaveLocationPageState();
}

class _SaveLocationPageState extends State<SaveLocationPage> {
  String selectedFolder = "/Documents/PDF Generator/";

  @override
  void initState() {
    super.initState();
    loadSavedFolder();
  }

  Future<void> loadSavedFolder() async {
    final prefs = await SharedPreferences.getInstance();
    String? folder = prefs.getString("save_location");

    if (folder != null) {
      setState(() {
        selectedFolder = folder;
      });
    }
  }

  Future<void> pickFolder() async {
    String? result = await FilePicker.platform.getDirectoryPath();

    if (result != null) {
      setState(() {
        selectedFolder = result;
      });

      final prefs = await SharedPreferences.getInstance();
      prefs.setString("save_location", result);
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
          "Default Save Location",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              "Selected Folder:",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.blue),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(selectedFolder),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: pickFolder,
              icon: const Icon(Icons.folder_open, color: Colors.white),
              label: const Text(
                "Choose Folder",
                style: TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 20,
                ),
                backgroundColor: Colors.blue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PasswordSettingsPage extends StatefulWidget {
  const PasswordSettingsPage({super.key});

  @override
  State<PasswordSettingsPage> createState() => _PasswordSettingsPageState();
}

class _PasswordSettingsPageState extends State<PasswordSettingsPage> {
  TextEditingController pass = TextEditingController();
  String savedPass = "";

  @override
  void initState() {
    super.initState();
    loadPass();
  }

  loadPass() async {
    final prefs = await SharedPreferences.getInstance();
    savedPass = prefs.getString("app_lock_password") ?? "";
    setState(() {});
  }

  showFlushbar(String message, {Color bgColor = Colors.red}) {
    Flushbar(
      message: message,
      duration: Duration(seconds: 3),
      flushbarPosition: FlushbarPosition.TOP,
      backgroundColor: bgColor,
      margin: EdgeInsets.all(8),
      borderRadius: BorderRadius.circular(12),
      icon: Icon(
        bgColor == Colors.green ? Icons.check_circle : Icons.error,
        color: Colors.white,
      ),
    ).show(context);
  }

  saveNewPass() async {
    if (pass.text.isEmpty) {
      showFlushbar("Please enter a password");
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("app_lock_password", pass.text);

    showFlushbar("Password Saved Successfully", bgColor: Colors.green);
    Future.delayed(Duration(milliseconds: 1200), () {
      // ignore: use_build_context_synchronously
      Navigator.popUntil(context, (route) => route.isFirst);
    });
  }

  removePassword() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove("app_lock_password");

    showFlushbar("App Lock Disabled", bgColor: Colors.red);
    Future.delayed(Duration(milliseconds: 1200), () {
      // ignore: use_build_context_synchronously
      Navigator.popUntil(context, (route) => route.isFirst);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        iconTheme: IconThemeData(color: Colors.white),
        backgroundColor: Colors.blue,
        title: const Text(
          "App Lock",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            TextField(
              controller: pass,
              obscureText: true,
              decoration: InputDecoration(
                labelText: "Enter New Password",
                labelStyle: TextStyle(color: Colors.blue),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide(color: Colors.blue),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(30)),
                  borderSide: BorderSide(color: Colors.blue, width: 2),
                ),

                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(30)),
                  borderSide: BorderSide(color: Colors.blue, width: 2.5),
                ),
              ),
            ),

            SizedBox(height: 20),

            if (savedPass.isNotEmpty) ...[
              Text(
                "Current Password: Enabled",
                style: TextStyle(fontSize: 16, color: Colors.green),
              ),
              SizedBox(height: 10),
            ],

            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              onPressed: saveNewPass,
              child: Text(
                "Save Password",
                style: TextStyle(color: Colors.white),
              ),
            ),

            SizedBox(height: 20),

            if (savedPass.isNotEmpty)
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                onPressed: removePassword,
                child: Text(
                  "Remove Password",
                  style: TextStyle(color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
