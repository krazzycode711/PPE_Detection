import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:ppe_prediction/constant.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "PPE Vision",
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const GeminiImageChat(),
    );
  }
}

class GeminiImageChat extends StatefulWidget {
  const GeminiImageChat({super.key});

  @override
  _GeminiImageChatState createState() => _GeminiImageChatState();
}

class _GeminiImageChatState extends State<GeminiImageChat> {
  File? _image;
  String _response = "";
  final picker = ImagePicker();
  final TextEditingController _promptController = TextEditingController();
  List<String> _items = [];
  List<String> ppeItems = [];

  /// pick image from gallery
  Future<void> _pickImage() async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });
    }
  }

  /// capture image from camera
  Future<void> _captureImage() async {
    final pickedFile = await picker.pickImage(source: ImageSource.camera);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });
    }
  }

  /// send to Gemini Vision via OpenRouter
  Future<void> _sendToGemini() async {
    if (_image == null || _promptController.text.isEmpty) return;

    setState(() {
      _response = "Loading...";
    });

    try {
      final bytes = await _image!.readAsBytes();
      final base64Image = base64Encode(bytes);

      final url = Uri.parse("https://openrouter.ai/api/v1/chat/completions");

      final response = await http.post(
        url,
        headers: {
          "Authorization": "Bearer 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", // <-- replace with your key
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "model": "google/gemini-2.5-flash",
          "max_tokens": 500,
          // "model": "google/gemini-pro-vision",
          "messages": [
            {
              "role": "user",
              "content": [
                {"type": "text", "text": Constant.promtData},
                {
                  "type": "image_url",
                  "image_url": {
                    "url": "data:image/jpeg;base64,$base64Image"
                  }
                }
              ]
            }
          ]
        }),
      );
      debugPrint("Gemini Response Add: ${response.body}");
      // if (response.statusCode == 200) {
      //   final data = jsonDecode(response.body);
      //
      //   final message = data["choices"][0]["message"];
      //   String rawResponse = "";
      //
      //   if (message["content"] is String) {
      //     print("check-1");
      //     rawResponse = message["content"];
      //   } else if (message["content"] is List) {
      //     print("check-2");
      //     rawResponse = message["content"]
      //         .map((part) => part["text"] ?? "")
      //         .join("\n");
      //   }
      //   print("Check Response :${response}");
      //
      //   List<String> items = rawResponse
      //       .split(RegExp(r'[,.]')) // split by comma or period
      //       .map((e) => e.trim())
      //       .where((e) => e.isNotEmpty)
      //       .toList();
      //
      //   setState(() {
      //     _response = rawResponse.trim();
      //     _items = items;
      //
      //     print("Check Response-1 :${response}");
      //   });
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _response = data["choices"][0]["message"]["content"];

          final regex = RegExp(r'\*\*(.*?)\*\*'); // extract bold words
          for (var match in regex.allMatches(_response)) {
            ppeItems.add(match.group(1)!);
          }
        });
      } else {
        setState(() {
          _response = "Error: ${response.statusCode}\n${response.body}";
          _items = [];
          print("Check Response-2 :${response.toString()}");
        });
      }
    } catch (e) {
      setState(() {
        _response = "Exception: $e";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Gradient AppBar with rounded bottom
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(80),
        child: AppBar(
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade400, Colors.purple.shade400],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(30),
            ),
          ),
          title: const Text(
            "PPE Safety",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          centerTitle: true,
          elevation: 4,
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Gallery & Camera buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                ElevatedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.photo, color: Colors.white),
                  label: const Text("Gallery"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 4,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _captureImage,
                  icon: const Icon(Icons.camera_alt, color: Colors.white),
                  label: const Text("Camera"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purpleAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 4,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Image preview
            if (_image != null)
              Container(
                height: 150,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(_image!, fit: BoxFit.cover),
                ),
              ),
            const SizedBox(height: 16),

            // Prompt TextField
            Visibility(
              visible: false,
              child: TextField(
                controller: _promptController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  labelText: "Enter your prompt",
                  prefixIcon: const Icon(Icons.text_snippet),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Send Button
            ElevatedButton.icon(
              onPressed: _sendToGemini,
              icon: const Icon(Icons.send),
              label: const Text("Send to Gemini"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 6,
              ),
            ),
            const SizedBox(height: 16),

            // PPE Items List
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: ppeItems.length,
                  itemBuilder: (context, index) {
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: const Icon(Icons.check_circle, color: Colors.green),
                        title: Text(ppeItems[index]),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

}


