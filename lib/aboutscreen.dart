import 'package:flutter/material.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.blue,
        iconTheme: IconThemeData(color: Colors.white),
        title: const Text(
          "About App",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Center(
              child: CircleAvatar(
                radius: 50,
                backgroundColor: Colors.blue,
                child: Icon(
                  Icons.picture_as_pdf,
                  size: 55,
                  color: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 20),

            Text(
              "PDF Generator App",
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Text(
              "Fast • Secure • Offline",
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
            ),

            const SizedBox(height: 30),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "About This App",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 10),

            Text(
              "This app allows users to easily generate PDFs from images, text, "
              "and documents. Designed to work fully offline, the app ensures "
              "that your data remains secure on your device without any internet usage.\n\n"
              "With a simple and user-friendly interface, PDF Generator helps you "
              "create high-quality PDFs in just a few taps.",
              style: bodyStyle(),
            ),

            const SizedBox(height: 30),

            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Key Features",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),

            const SizedBox(height: 15),

            featureTile(Icons.picture_as_pdf, "Convert images to PDF"),
            featureTile(
              Icons.lock,
              "App Lock – Secure the app with a password",
            ),
            featureTile(Icons.folder_open, "Choose custom save location"),
            featureTile(Icons.bolt, "Fast & optimized performance"),
            featureTile(Icons.offline_bolt, "100% Offline – No data sharing"),
            featureTile(Icons.color_lens, "Light, Dark & System themes"),
            featureTile(Icons.format_size, "Choose PDF page sizes"),

            featureTile(
              Icons.compress,
              "Image Compressor – Reduce image size without losing quality",
            ),
            featureTile(
              Icons.picture_as_pdf,
              "PDF Compressor – Compress PDF files to smaller size",
            ),
            featureTile(
              Icons.content_cut,
              "Split PDF – Split large PDF into multiple pages",
            ),

            const SizedBox(height: 30),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Developer",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),

            const SizedBox(height: 10),

            Text(
              "👨‍💻 Developed By: **Prince Saini**\n"
              "A passionate Flutter developer dedicated to creating fast, secure, "
              "and user-friendly apps.",
              style: bodyStyle(),
            ),

            const SizedBox(height: 15),

            Text(
              "📧 Email: princesaini916@gmail.com",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),

            const SizedBox(height: 40),

            Text("Version 1.0.0", style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 5),
            Text(
              "© ${DateTime.now().year} PDF Generator App",
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget featureTile(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 26),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: TextStyle(fontSize: 16))),
        ],
      ),
    );
  }

  TextStyle bodyStyle() {
    return const TextStyle(fontSize: 16, height: 1.5, color: Colors.black87);
  }
}
