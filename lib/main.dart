import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'dart:io';

void main() {
  runApp(const PyUploaderApp());
}

class PyUploaderApp extends StatelessWidget {
  const PyUploaderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Py Uploader',
      debugShowCheckedModeBanner: false,
      // دعم اللغة العربية (RTL)
      locale: const Locale('ar', 'AE'),
      themeMode: ThemeMode.dark,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: Colors.blueAccent,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        useMaterial3: true,
        textTheme: GoogleFonts.cairoTextTheme(ThemeData.dark().textTheme),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _serverUrl;
  bool _isLoading = false;
  String _statusMessage = "جاهز للرفع";
  String? _selectedFileName;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _serverUrl = prefs.getString('server_url');
    });
  }

  Future<void> _saveServerUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server_url', url);
    setState(() => _serverUrl = url);
  }

  Future<void> _performUpload(String filePath, String fileName) async {
    if (_serverUrl == null || _serverUrl!.isEmpty) {
      _showSnackBar("يرجى إدخال رابط السيرفر أولاً!", Colors.orange);
      return;
    }

    setState(() => _isLoading = true);
    try {
      var request = http.MultipartRequest('POST', Uri.parse(_serverUrl!));
      request.files.add(await http.MultipartFile.fromPath('file', filePath));

      var response = await request.send();

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSnackBar("تم الرفع بنجاح! ✅", Colors.green);
        setState(() => _statusMessage = "آخر عملية: نجاح ($fileName)");
      } else {
        _showSnackBar("فشل الرفع: ${response.statusCode}", Colors.red);
        setState(() => _statusMessage = "فشل الرفع: ${response.statusCode}");
      }
    } catch (e) {
      _showSnackBar("خطأ في الاتصال: $e", Colors.red);
      setState(() => _statusMessage = "حدث خطأ أثناء الاتصال");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickAndUpload() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.any,
    );

    if (result != null && result.files.single.path != null) {
      String path = result.files.single.path!;
      String name = result.files.single.name;

      if (name.toLowerCase().endsWith('.py')) {
        setState(() {
          _selectedFileName = name;
          _statusMessage = "جاهز لرفع: $name";
        });
        await _performUpload(path, name);
      } else {
        _showSnackBar("يجب أن يكون الملف بصيغة .py", Colors.red);
      }
    }
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg, textDirection: TextDirection.rtl), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Python Uploader Pro"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showServerDialog,
          )
        ],
      ),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.blueAccent.withOpacity(0.3),
                    blurRadius: 20,
                    spreadRadius: 5,
                  )
                ],
              ),
              child: const Icon(Icons.cloud_upload_outlined, size: 80, color: Colors.blueAccent),
            ),
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                _statusMessage,
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(fontSize: 16, color: Colors.blueGrey),
              ),
            ),
            const SizedBox(height: 40),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                children: [
                  if (_isLoading)
                    const SpinKitThreeDotLoading(color: Colors.blueAccent)
                  else ...[
                    ElevatedButton.icon(
                      onPressed: _pickAndUpload,
                      icon: const Icon(Icons.file_open),
                      label: const Text("اختر ملف .py", style: TextStyle(fontSize: 18)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 55),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showServerDialog() {
    TextEditingController _controller = TextEditingController(text: _serverUrl ?? "");
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text("إعدادات السيرفر", style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: _controller,
          decoration: const InputDecoration(
            hintText: "http://192.168.1.5:5000/upload",
            hintStyle: TextStyle(color: Colors.grey),
            enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.blueAccent)),
          ),
          keyboardType: TextInputType.url,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("إلغاء", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              _saveServerUrl(_controller.text);
              Navigator.pop(context);
            },
            child: const Text("حفظ"),
          ),
        ],
      ),
    );
  }
}
