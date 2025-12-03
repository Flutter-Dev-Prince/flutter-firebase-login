import 'package:another_flushbar/flushbar.dart';
import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';

class PdfSearchScreen extends StatefulWidget {
  final List<Map<String, dynamic>> recentPdfs;
  const PdfSearchScreen({super.key, required this.recentPdfs});

  @override
  State<PdfSearchScreen> createState() => _PdfSearchScreenState();
}

class _PdfSearchScreenState extends State<PdfSearchScreen> {
  List<Map<String, dynamic>> filteredPdfs = [];
  TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    filteredPdfs = widget.recentPdfs;
    searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    final query = searchController.text.toLowerCase();
    setState(() {
      filteredPdfs = widget.recentPdfs
          .where((pdf) => pdf["name"].toLowerCase().contains(query))
          .toList();
    });
  }

  @override
  void dispose() {
    searchController.removeListener(_onSearchChanged);
    searchController.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        iconTheme: IconThemeData(color: Colors.white),
        title: TextField(
          controller: searchController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: "Search PDFs...",
            hintStyle: TextStyle(color: Colors.white),
            border: InputBorder.none,
            icon: Icon(Icons.search, color: Colors.white),
          ),
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
        backgroundColor: Colors.blue,
      ),
      body: ListView.builder(
        itemCount: filteredPdfs.length,
        itemBuilder: (context, index) {
          final pdf = filteredPdfs[index];
          return ListTile(
            leading: Icon(Icons.picture_as_pdf, color: Colors.red),
            title: Text(pdf["name"]),
            subtitle: Text(pdf["path"]),
            onTap: () async {
              final filePath = pdf['path'];
              final result = await OpenFile.open(filePath);
              if (result.type != ResultType.done) {
                _showFlushbar("Could not open PDF", bgColor: Colors.red);
              }
            },
          );
        },
      ),
    );
  }
}
