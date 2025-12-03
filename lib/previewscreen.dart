import 'dart:io';
import 'package:another_flushbar/flushbar.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:pdf_generator/pdfsettingsscreen.dart';

class PreviewScreen extends StatefulWidget {
  final List<File> images;

  // ignore: use_key_in_widget_constructors
  const PreviewScreen({required this.images});

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  final ImagePicker picker = ImagePicker();
  Set<int> selectedIndexes = {};
  Future<void> captureMoreImages() async {
    final XFile? photo = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 50,
      maxWidth: 1080,
      maxHeight: 1080,
    );

    if (photo != null) {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: photo.path,
        aspectRatio: null,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Image',
            toolbarColor: Colors.black,
            toolbarWidgetColor: Colors.white,
            lockAspectRatio: false,
          ),
        ],
      );
      setState(() {
        widget.images.add(File(croppedFile?.path ?? photo.path));
      });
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

  Future<void> editImage(int index) async {
    final croppedFile = await ImageCropper().cropImage(
      sourcePath: widget.images[index].path,
      aspectRatio: null,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: "Edit Image",
          toolbarColor: Colors.black,
          toolbarWidgetColor: Colors.white,
        ),
      ],
    );

    if (croppedFile != null) {
      setState(() {
        widget.images[index] = File(croppedFile.path);
      });
      _showFlushbar("Image saved successfully!", bgColor: Colors.green);
    }
  }

  void toggleSelection(int index) {
    setState(() {
      if (selectedIndexes.contains(index)) {
        selectedIndexes.remove(index);
      } else {
        selectedIndexes.add(index);
      }
    });
  }

  Future<ImageProvider> getThumbnail(File file) async {
    return compute(_resizeImage, file.path);
  }

  static ImageProvider _resizeImage(String path) {
    return FileImage(File(path));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Captured Images"),
        backgroundColor: Colors.blue,
      ),
      body: GridView.builder(
        padding: EdgeInsets.all(10),
        itemCount: widget.images.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
        ),
        itemBuilder: (context, index) {
          bool isSelected = selectedIndexes.contains(index);

          return GestureDetector(
            onLongPress: () => toggleSelection(index),
            onTap: () {
              if (selectedIndexes.isNotEmpty) {
                toggleSelection(index);
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FullScreenImage(
                      image: widget.images[index],
                      onImageUpdated: (newImg) {
                        setState(() {
                          widget.images[index] = newImg;
                        });
                      },
                    ),
                  ),
                );
              }
            },
            child: Stack(
              children: [
                Positioned.fill(
                  child: FutureBuilder<ImageProvider>(
                    future: getThumbnail(widget.images[index]),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.done &&
                          snapshot.hasData) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            widget.images[index],
                            fit: BoxFit.cover,
                            cacheWidth: 200,
                            cacheHeight: 200,
                          ),
                        );
                      }
                      return Container(
                        color: Colors.grey[300],
                        child: Center(child: CircularProgressIndicator()),
                      );
                    },
                  ),
                ),
                if (isSelected)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black38,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue, width: 3),
                    ),
                    child: Icon(Icons.check, color: Colors.white, size: 40),
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: captureMoreImages,
        backgroundColor: Colors.blue,
        child: Icon(Icons.camera_alt, color: Colors.white),
      ),
      bottomNavigationBar: selectedIndexes.isNotEmpty
          ? Padding(
              padding: const EdgeInsets.only(bottom: 25, left: 80, right: 80),
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  iconColor: Colors.blue,
                  padding: EdgeInsets.symmetric(vertical: 10),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PdfSettingsScreen(
                        selectedImages: selectedIndexes
                            .map((i) => widget.images[i])
                            .toList(),
                      ),
                    ),
                  );
                },
                child: Text(
                  "Next to Generate PDF",
                  style: TextStyle(fontSize: 19, color: Colors.white),
                ),
              ),
            )
          : null,
    );
  }
}

class FullScreenImage extends StatelessWidget {
  final File image;
  final Function(File newImage) onImageUpdated;

  const FullScreenImage({
    super.key,
    required this.image,
    required this.onImageUpdated,
  });

  void _showFlushbar(
    BuildContext context,
    String message, {
    Color bgColor = Colors.red,
  }) {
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

  Future<void> editImage(BuildContext context) async {
    final croppedFile = await ImageCropper().cropImage(
      sourcePath: image.path,
      aspectRatio: null,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: "Edit Image",
          toolbarColor: Colors.black,
          toolbarWidgetColor: Colors.white,
        ),
      ],
    );

    if (croppedFile != null) {
      onImageUpdated(File(croppedFile.path));
      _showFlushbar(
        // ignore: use_build_context_synchronously
        context,
        "Image saved successfully!",
        bgColor: Colors.green,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Center(child: InteractiveViewer(child: Image.file(image))),
          Positioned(
            top: 40,
            right: 20,
            child: FloatingActionButton(
              mini: true,
              backgroundColor: Colors.blue,
              onPressed: () => editImage(context),
              child: Icon(Icons.edit, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
