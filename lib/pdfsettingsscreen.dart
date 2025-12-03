import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdf_generator/pdfpreviewscreen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PdfSettingsScreen extends StatefulWidget {
  final List<File> selectedImages;
  const PdfSettingsScreen({super.key, required this.selectedImages});

  @override
  State<PdfSettingsScreen> createState() => _PdfSettingsScreenState();
}

class _PdfSettingsScreenState extends State<PdfSettingsScreen> {
  double margin = 10;
  String orientation = "Portrait";
  String pageSize = "A4";
  String quality = "High";

    @override
  void initState() {
    super.initState();
    loadDefaultSettings();
  }

  Future<void> loadDefaultSettings() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      pageSize = prefs.getString("page_size") ?? "A4";
      orientation = prefs.getString("pdf_orientation") ?? "Portrait";
      quality = prefs.getString("pdf_quality") ?? "High";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: Text(
          "PDF Settings",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 25),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: pageSize,
              decoration: InputDecoration(
                labelText: "Page Size",
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.grey),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: const Color.fromARGB(255, 0, 0, 0),
                    width: 1,
                  ),
                ),
                labelStyle: TextStyle(fontSize: 22, color: Colors.black),
              ),

              icon: Icon(Icons.arrow_drop_down_circle, color: Colors.blue),
              items: ["A4", "A3", "Letter"]
                  .map(
                    (e) => DropdownMenuItem(
                      value: e,
                      child: Text(e, style: TextStyle(color: Colors.black)),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() => pageSize = val!),
            ),
            SizedBox(height: 10),

            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: orientation,
              decoration: InputDecoration(
                labelText: "Orientation",
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.grey),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: const Color.fromARGB(255, 0, 0, 0),
                    width: 1,
                  ),
                ),
                labelStyle: TextStyle(fontSize: 22, color: Colors.black),
              ),

              icon: Icon(Icons.arrow_drop_down_circle, color: Colors.blue),
              items: ["Portrait", "Landscape"]
                  .map(
                    (e) => DropdownMenuItem(
                      value: e,
                      child: Text(e, style: TextStyle(color: Colors.black)),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() => orientation = val!),
            ),
            SizedBox(height: 10),

            // Quality
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: quality,
              decoration: InputDecoration(
                labelText: "Quality",
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.grey),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: const Color.fromARGB(255, 0, 0, 0),
                    width: 1,
                  ),
                ),
                labelStyle: TextStyle(fontSize: 22, color: Colors.black),
              ),

              icon: Icon(Icons.arrow_drop_down_circle, color: Colors.blue),
              items: ["High", "Medium", "Low"]
                  .map(
                    (e) => DropdownMenuItem(
                      value: e,
                      child: Text(e, style: TextStyle(color: Colors.black)),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() => quality = val!),
            ),
            SizedBox(height: 20),

            Text(
              "Margin: ${margin.toInt()} px",
              style: TextStyle(fontSize: 17, color: Colors.black),
            ),
            Slider(
              value: margin,
              min: 0,
              max: 100,
              thumbColor: Colors.blue,
              activeColor: Colors.blue,
              divisions: 100,
              label: "${margin.toInt()}",
              onChanged: (value) {
                setState(() {
                  margin = value;
                });
              },
            ),

            Spacer(),

            Center(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PdfPreviewScreen(
                        images: widget.selectedImages,
                        pageSize: pageSize,
                        orientation: orientation,
                        quality: quality,
                        margin: margin,
                      ),
                    ),
                  );
                },
                child: Text(
                  "Generate PDF",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
