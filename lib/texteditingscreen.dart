import 'dart:io';
import 'dart:ui';
import 'dart:ui' as ui;
import 'package:another_flushbar/flushbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:pdf_generator/previewscreen.dart';

class TextEditorScreen extends StatefulWidget {
  const TextEditorScreen({super.key});

  @override
  // ignore: library_private_types_in_public_api
  _TextEditorScreenState createState() => _TextEditorScreenState();
}

class _TextEditorScreenState extends State<TextEditorScreen> {
  final TextEditingController controller = TextEditingController();
  double fontSize = 16;
  bool isBold = false;
  bool isItalic = false;
  bool isUnderline = false;
  TextAlign textAlign = TextAlign.left;
  Color textColor = Colors.black;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: Text(
          "Text Editor",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 25),
        ),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.grey.shade200,
            padding: EdgeInsets.symmetric(horizontal: 4),
            height: 80,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Column(
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: BoxConstraints(),
                        icon: Icon(
                          Icons.format_bold,
                          size: 20,
                          color: isBold ? Colors.blue : Colors.black,
                        ),
                        onPressed: () => setState(() => isBold = !isBold),
                      ),
                      Text("Bold", style: TextStyle(fontSize: 10)),
                    ],
                  ),
                  Column(
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: BoxConstraints(),
                        icon: Icon(
                          Icons.format_italic,
                          size: 20,
                          color: isItalic ? Colors.blue : Colors.black,
                        ),
                        onPressed: () => setState(() => isItalic = !isItalic),
                      ),
                      Text("Italic", style: TextStyle(fontSize: 10)),
                    ],
                  ),
                  Column(
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: BoxConstraints(),
                        icon: Icon(
                          Icons.format_underline,
                          size: 20,
                          color: isUnderline ? Colors.blue : Colors.black,
                        ),
                        onPressed: () =>
                            setState(() => isUnderline = !isUnderline),
                      ),
                      Text("Underline", style: TextStyle(fontSize: 10)),
                    ],
                  ),
                  Column(
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: BoxConstraints(),
                        icon: Icon(
                          Icons.format_align_left,
                          size: 20,
                          color: textAlign == TextAlign.left
                              ? Colors.blue
                              : Colors.black,
                        ),
                        onPressed: () =>
                            setState(() => textAlign = TextAlign.left),
                      ),
                      Text("Align", style: TextStyle(fontSize: 10)),
                      Text("Left", style: TextStyle(fontSize: 10)),
                    ],
                  ),
                  Column(
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: BoxConstraints(),
                        icon: Icon(
                          Icons.format_align_center,
                          size: 20,
                          color: textAlign == TextAlign.center
                              ? Colors.blue
                              : Colors.black,
                        ),
                        onPressed: () =>
                            setState(() => textAlign = TextAlign.center),
                      ),
                      Text("Align", style: TextStyle(fontSize: 10)),
                      Text("Center", style: TextStyle(fontSize: 10)),
                    ],
                  ),
                  Column(
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: BoxConstraints(),
                        icon: Icon(
                          Icons.format_align_right,
                          size: 20,
                          color: textAlign == TextAlign.right
                              ? Colors.blue
                              : Colors.black,
                        ),
                        onPressed: () =>
                            setState(() => textAlign = TextAlign.right),
                      ),
                      Text("Align", style: TextStyle(fontSize: 10)),
                      Text("Right", style: TextStyle(fontSize: 10)),
                    ],
                  ),
                  Column(
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: BoxConstraints(),
                        icon: Icon(
                          Icons.color_lens,
                          size: 20,
                          color: textColor,
                        ),
                        onPressed: () async {
                          Color? picked = await showDialog(
                            context: context,
                            builder: (context) {
                              Color tempColor = textColor;
                              return AlertDialog(
                                title: Text("Pick Text Color"),
                                content: SingleChildScrollView(
                                  child: BlockPicker(
                                    pickerColor: textColor,
                                    onColorChanged: (color) =>
                                        tempColor = color,
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, null),
                                    child: Text("Cancel"),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, tempColor),
                                    child: Text("Select"),
                                  ),
                                ],
                              );
                            },
                          );
                          if (picked != null) {
                            setState(() => textColor = picked);
                          }
                        },
                      ),
                      Text("Color", style: TextStyle(fontSize: 10)),
                    ],
                  ),
                  Column(
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: BoxConstraints(),
                        icon: Icon(Icons.add, size: 20),
                        onPressed: () => setState(() => fontSize += 1),
                      ),
                      Text("Font +", style: TextStyle(fontSize: 10)),
                    ],
                  ),
                  Text(
                    fontSize.toInt().toString(),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  Column(
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: BoxConstraints(),
                        icon: Icon(Icons.remove, size: 20),
                        onPressed: () {
                          if (fontSize > 8) setState(() => fontSize -= 1);
                        },
                      ),
                      Text("Font -", style: TextStyle(fontSize: 10)),
                    ],
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: Container(
                      width: 595,
                      height: 842,
                      padding: EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black),
                        color: Colors.white,
                      ),
                      child: TextField(
                        controller: controller,
                        maxLines: null,
                        textAlign: textAlign,
                        style: TextStyle(
                          fontSize: fontSize,
                          color: textColor,
                          fontWeight: isBold
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontStyle: isItalic
                              ? FontStyle.italic
                              : FontStyle.normal,
                          decoration: isUnderline
                              ? TextDecoration.underline
                              : null,
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: "Start writing your text...",
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(20),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 40,
                      ),
                    ),
                    onPressed: goToPreview,
                    child: Text(
                      "Next to Generate PDF",
                      style: TextStyle(fontSize: 18, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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

  Future<void> goToPreview() async {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final size = Size(595, 842);
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);

    final paragraphStyle = ParagraphStyle(
      textAlign: textAlign,
      fontSize: fontSize,
    );
    final textStyle = ui.TextStyle(
      color: textColor,
      fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
      decoration: isUnderline ? TextDecoration.underline : TextDecoration.none,
    );

    final builder = ParagraphBuilder(paragraphStyle)
      ..pushStyle(textStyle)
      ..addText(controller.text);
    final paragraph = builder.build();
    paragraph.layout(ParagraphConstraints(width: size.width - 40));
    canvas.drawParagraph(paragraph, Offset(20, 20));

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.width.toInt(), size.height.toInt());
    final byteData = await img.toByteData(format: ImageByteFormat.png);

    final dir = await getTemporaryDirectory();
    final file = File(
      "${dir.path}/text_image_${DateTime.now().millisecondsSinceEpoch}.png",
    );
    await file.writeAsBytes(byteData!.buffer.asUint8List());

    Navigator.push(
      // ignore: use_build_context_synchronously
      context,
      MaterialPageRoute(builder: (_) => PreviewScreen(images: [file])),
    );
  }

  Future<void> generatePDF() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Text(
            controller.text,
            style: pw.TextStyle(
              fontSize: fontSize,
              // ignore: deprecated_member_use
              color: PdfColor.fromInt(textColor.value),
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
              fontStyle: isItalic ? pw.FontStyle.italic : pw.FontStyle.normal,
              decoration: isUnderline
                  ? pw.TextDecoration.underline
                  : pw.TextDecoration.none,
            ),
            textAlign: textAlign == TextAlign.left
                ? pw.TextAlign.left
                : textAlign == TextAlign.center
                ? pw.TextAlign.center
                : pw.TextAlign.right,
          );
        },
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File(
      "${dir.path}/text_pdf_${DateTime.now().millisecondsSinceEpoch}.pdf",
    );
    await file.writeAsBytes(await pdf.save());

    _showFlushbar("PDF saved successfully!", bgColor: Colors.green);
  }
}
