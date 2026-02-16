import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';

// =======================================================================
// 🟢 CONFIGURATION & API KEYS
// =======================================================================
// ใส่คีย์ที่นี่ (ระบบจะสุ่มใช้เพื่อป้องกัน Quota เต็ม)
const List<String> geminiKeyPool = [
  "AIzaSyBEPeTEWF0gUShrO3fJoA5sCvMpryZzTOI",
  "AIzaSyAn15VmcQhQBKlevcuEmANZsMWquxtUBGw",
  "AIzaSyBjm44Rzt2XaETu1ycOAXhGjcH4tpwgX0g",
];

// ใส่คีย์ OpenWeatherMap
const String weatherApiKey = "2845c66f996a7e833b400742d3ea594a";

// =======================================================================
// 🚀 MAIN APP ENTRY POINT
// =======================================================================
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartStylistApp());
}

class SmartStylistApp extends StatelessWidget {
  const SmartStylistApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Stylist Ultimate',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
        ),
        textTheme: GoogleFonts.promptTextTheme(
          Theme.of(context).textTheme,
        ),
        appBarTheme: AppBarTheme(
          centerTitle: true,
          titleTextStyle: GoogleFonts.prompt(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black87),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
      ),
      // เริ่มต้นที่หน้า Splash Screen
      home: const SplashScreen(),
    );
  }
}

// =======================================================================
// 🌊 SPLASH SCREEN (หน้าจอโหลดตอนเริ่ม)
// =======================================================================
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  
  // 1. (เพิ่มตัวแปรนี้) เอาไว้โชว์ข้อความสถานะ
  String _statusText = "กำลังเตรียมห้องแต่งตัว...";

  @override
  void initState() {
    super.initState();
    
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );

    // 2. (เปลี่ยนตรงนี้) จากเดิมที่เป็น Future.delayed ให้เรียกฟังก์ชันนี้แทน
    _initializeApp();
  }

  // 3. (เพิ่มฟังก์ชันนี้) สำหรับขออนุญาต
  Future<void> _initializeApp() async {
    // รออนิเมชั่นแป๊บนึง
    await Future.delayed(const Duration(seconds: 2));

    // เปลี่ยนข้อความแจ้งผู้ใช้
    if (mounted) setState(() => _statusText = "กำลังขออนุญาตเข้าถึงระบบ...");
    
    // คำสั่งขออนุญาต (กล้อง, พิกัด, รูปภาพ)
    Map<Permission, PermissionStatus> statuses = await [
      Permission.camera,
      Permission.location,
      Permission.photos,
      Permission.storage,
    ].request();

    // เช็คผลลัพธ์ (แค่เปลี่ยนข้อความโชว์ ไม่ได้บล็อกการเข้าใช้งาน)
    if (mounted) {
      if (statuses[Permission.camera]!.isGranted && statuses[Permission.location]!.isGranted) {
        setState(() => _statusText = "พร้อมใช้งาน!");
      } else {
        setState(() => _statusText = "เข้าใช้งานระบบ...");
      }
    }

    // ไปหน้าถัดไป
    await Future.delayed(const Duration(seconds: 1));
    final prefs = await SharedPreferences.getInstance();
    final bool seenOnboarding = prefs.getBool('seenOnboarding') ?? false;

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => seenOnboarding ? const MainScreen() : const OnboardingScreen(),
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _animation,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.deepPurple.shade50,
                ),
                child: const Icon(
                  Icons.checkroom,
                  size: 100,
                  color: Colors.deepPurple,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              "Smart Stylist AI",
              style: GoogleFonts.prompt(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 10),
            
            Text(
              _statusText, 
              style: GoogleFonts.prompt(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            
            const SizedBox(height: 40),
            const CircularProgressIndicator(color: Colors.deepPurple),
          ],
        ),
      ),
    );
  }
}

// =======================================================================
// 📖 ONBOARDING SCREEN (หน้าแนะนำการใช้งาน)
// =======================================================================
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, String>> _onboardingData = [
    {
      "title": "สแกนเสื้อผ้า",
      "desc": "ถ่ายรูปเสื้อผ้าของคุณเก็บเข้าตู้\nAI จะช่วยจำแนกประเภทให้โดยอัตโนมัติ",
      "icon": "camera",
    },
    {
      "title": "ตู้เสื้อผ้าอัจฉริยะ",
      "desc": "จัดการเสื้อผ้าในตู้ของคุณได้ง่ายๆ\nดูรายการทั้งหมดได้ในที่เดียว",
      "icon": "wardrobe",
    },
    {
      "title": "AI ช่วยเลือกชุด",
      "desc": "ไม่รู้จะใส่อะไรดี?\nให้ AI ช่วยเลือกชุดตามสภาพอากาศและโอกาส",
      "icon": "ai",
    },
  ];

  Future<void> _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seenOnboarding', true);
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (value) => setState(() => _currentPage = value),
                itemCount: _onboardingData.length,
                itemBuilder: (context, index) => _buildPageContent(
                  _onboardingData[index],
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _onboardingData.length,
                (index) => _buildDot(index),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _currentPage == _onboardingData.length - 1
                      ? _finishOnboarding
                      : () {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.ease,
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    _currentPage == _onboardingData.length - 1
                        ? "เริ่มต้นใช้งาน"
                        : "ถัดไป",
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPageContent(Map<String, String> data) {
    IconData iconData;
    if (data['icon'] == "camera") iconData = Icons.camera_alt;
    else if (data['icon'] == "wardrobe") iconData = Icons.checkroom;
    else iconData = Icons.auto_awesome;

    return Padding(
      padding: const EdgeInsets.all(40.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: Colors.deepPurple.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(iconData, size: 100, color: Colors.deepPurple),
          ),
          const SizedBox(height: 40),
          Text(
            data['title']!,
            style: GoogleFonts.prompt(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            data['desc']!,
            textAlign: TextAlign.center,
            style: GoogleFonts.prompt(
              fontSize: 16,
              color: Colors.grey,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDot(int index) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(right: 5),
      height: 6,
      width: _currentPage == index ? 20 : 6,
      decoration: BoxDecoration(
        color: _currentPage == index ? Colors.deepPurple : Colors.grey.shade300,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}

// =======================================================================
// 🏠 MAIN SCREEN (ตัวควบคุมหน้าหลัก Navigation)
// =======================================================================
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  List<Map<String, dynamic>> _wardrobe = [];

  // Helper เพื่อสุ่ม Key API
  String get _currentKey {
    if (geminiKeyPool.isEmpty) return "";
    return geminiKeyPool[Random().nextInt(geminiKeyPool.length)];
  }

  @override
  void initState() {
    super.initState();
    _loadWardrobe();
  }

  // โหลดข้อมูลตู้เสื้อผ้าจาก Memory
  Future<void> _loadWardrobe() async {
    final prefs = await SharedPreferences.getInstance();
    final String? wardrobeJson = prefs.getString('saved_wardrobe');
    if (wardrobeJson != null) {
      final List<dynamic> decodedList = jsonDecode(wardrobeJson);
      setState(() {
        _wardrobe = decodedList.map((item) {
          return {
            'image': File(item['path']),
            'description': item['description'],
            'date': DateTime.parse(item['date']),
          };
        }).toList();
      });
    }
  }

  // บันทึกข้อมูลลง Memory
  Future<void> _saveWardrobe() async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedData = jsonEncode(_wardrobe.map((item) {
      return {
        'path': (item['image'] as File).path,
        'description': item['description'],
        'date': item['date'].toIso8601String(),
      };
    }).toList());
    await prefs.setString('saved_wardrobe', encodedData);
  }

  // ฟังก์ชันเพิ่มเสื้อผ้า (ส่งไปให้หน้า Home เรียกใช้)
  void _addToWardrobe(File image, String description) {
    setState(() {
      _wardrobe.insert(0, {
        'image': image,
        'description': description,
        'date': DateTime.now(),
      });
      // เพิ่มเสร็จแล้วสลับไปหน้าตู้เสื้อผ้าทันที
      _currentIndex = 1;
    });
    _saveWardrobe();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("บันทึกเสื้อผ้าลงตู้เรียบร้อย!"),
        backgroundColor: Colors.green,
      ),
    );
  }

  // ฟังก์ชันลบเสื้อผ้า
  void _removeFromWardrobe(Map<String, dynamic> item) {
    setState(() {
      _wardrobe.remove(item);
    });
    _saveWardrobe();
    // ถ้าอยู่ในหน้า Detail ให้ถอยกลับมา
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    // รายชื่อหน้าทั้งหมด
    final List<Widget> pages = [
      HomePage(
        onSave: _addToWardrobe,
        getApiKey: () => _currentKey,
      ),
      WardrobePage(
        wardrobeItems: _wardrobe,
        onDelete: _removeFromWardrobe,
        getApiKey: () => _currentKey,
      ),
      RecommendPage(
        wardrobeItems: _wardrobe,
        getApiKey: () => _currentKey,
        weatherApiKey: weatherApiKey,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          ['สแกนเสื้อผ้า', 'ตู้เสื้อผ้าของฉัน', 'AI จัดชุดให้'][_currentIndex],
        ),
        actions: [
          if (_currentIndex == 1) // ถ้าอยู่หน้าตู้เสื้อผ้า ให้โชว์จำนวนชิ้น
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Center(
                child: Text(
                  "${_wardrobe.length} ชิ้น",
                  style: const TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold),
                ),
              ),
            )
        ],
      ),
      body: pages[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) => setState(() => _currentIndex = index),
          backgroundColor: Colors.white,
          indicatorColor: Colors.deepPurple.shade100,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.camera_alt_outlined),
              selectedIcon: Icon(Icons.camera_alt, color: Colors.deepPurple),
              label: 'สแกน',
            ),
            NavigationDestination(
              icon: Icon(Icons.checkroom_outlined),
              selectedIcon: Icon(Icons.checkroom, color: Colors.deepPurple),
              label: 'ตู้เสื้อผ้า',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              selectedIcon: Icon(Icons.auto_awesome, color: Colors.deepPurple),
              label: 'แนะนำชุด',
            ),
          ],
        ),
      ),
    );
  }
}

// =======================================================================
// 📸 1. PAGE: HOME (สแกนเสื้อผ้า)
// =======================================================================
class HomePage extends StatefulWidget {
  final Function(File, String) onSave;
  final String Function() getApiKey;
  const HomePage({super.key, required this.onSave, required this.getApiKey});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  File? _image;
  String _result = "";
  bool _loading = false;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 85,
      );
      
      if (photo != null) {
        final file = File(photo.path);
        setState(() {
          _image = file;
          _result = "";
        });
        _identifyItem(file);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("เกิดข้อผิดพลาดในการเลือกรูป: $e")),
      );
    }
  }

  Future<void> _identifyItem(File imageFile) async {
    setState(() {
      _loading = true;
      _result = "AI กำลังวิเคราะห์...";
    });

    try {
      final model = GenerativeModel(
        model: 'gemini-2.5-flash-lite',
        apiKey: widget.getApiKey(),
      );
      final bytes = await imageFile.readAsBytes();
      
      final content = [
        Content.multi([
          TextPart("นี่คือเสื้อผ้าอะไร? สีอะไร? ตอบสั้นๆ ภาษาไทย (เช่น เสื้อยืดสีดำ, กางเกงยีนส์ขายาว)"),
          DataPart('image/jpeg', bytes)
        ])
      ];

      final response = await model.generateContent(content);
      
      setState(() {
        _result = response.text ?? "ไม่สามารถระบุได้";
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _result = "เกิดข้อผิดพลาดในการเชื่อมต่อ AI";
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // พื้นที่แสดงรูปภาพ
          Container(
            height: 350,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: _image != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.file(_image!, fit: BoxFit.cover),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo_outlined, 
                          size: 60, color: Colors.grey.shade400),
                      const SizedBox(height: 10),
                      Text("แตะปุ่มด้านล่างเพื่อถ่ายรูป", 
                          style: TextStyle(color: Colors.grey.shade500)),
                    ],
                  ),
          ),
          const SizedBox(height: 25),

          // ปุ่มเลือกรูป
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text("ถ่ายรูป"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple.shade50,
                    foregroundColor: Colors.deepPurple,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text("อัลบั้ม"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple.shade50,
                    foregroundColor: Colors.deepPurple,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 25),

          // ส่วนแสดงผลลัพธ์จาก AI
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_result.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
                border: Border.all(color: Colors.green.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _result,
                          style: GoogleFonts.prompt(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => widget.onSave(_image!, _result),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text("บันทึกเข้าตู้เสื้อผ้า"),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// =======================================================================
// 🧥 2. PAGE: WARDROBE (ตู้เสื้อผ้า)
// =======================================================================
class WardrobePage extends StatelessWidget {
  final List<Map<String, dynamic>> wardrobeItems;
  final Function(Map<String, dynamic>) onDelete;
  final String Function() getApiKey;
  
  const WardrobePage({
    super.key, 
    required this.wardrobeItems, 
    required this.onDelete,
    required this.getApiKey,
  });

  @override
  Widget build(BuildContext context) {
    if (wardrobeItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.checkroom_outlined, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 15),
            Text(
              "ตู้เสื้อผ้าว่างเปล่า",
              style: GoogleFonts.prompt(fontSize: 18, color: Colors.grey),
            ),
            Text(
              "ไปหน้า 'สแกน' เพื่อเพิ่มเสื้อผ้ากันเถอะ",
              style: GoogleFonts.prompt(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(15),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
        crossAxisSpacing: 15,
        mainAxisSpacing: 15,
      ),
      itemCount: wardrobeItems.length,
      itemBuilder: (context, index) {
        final item = wardrobeItems[index];
        return GestureDetector(
          onTap: () {
            // กดแล้วไปหน้า Detail เพื่อแต่งตัวตามธีม
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ClothingDetailScreen(
                  item: item,
                  getApiKey: getApiKey,
                  onDelete: () => onDelete(item),
                ),
              ),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.15),
                  blurRadius: 5,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Hero(
                    tag: item['date'].toString(),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                      child: Image.file(
                        item['image'],
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['description'],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.prompt(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        DateFormat('dd/MM/yy').format(item['date']),
                        style: TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// -----------------------------------------------------------------------
// 👕 CLOTHING DETAIL SCREEN (หน้าเลือกธีมแต่งตัวสำหรับเสื้อชิ้นนั้น)
// -----------------------------------------------------------------------
class ClothingDetailScreen extends StatefulWidget {
  final Map<String, dynamic> item;
  final String Function() getApiKey;
  final VoidCallback onDelete;

  const ClothingDetailScreen({
    super.key,
    required this.item,
    required this.getApiKey,
    required this.onDelete,
  });

  @override
  State<ClothingDetailScreen> createState() => _ClothingDetailScreenState();
}

class _ClothingDetailScreenState extends State<ClothingDetailScreen> {
  String _stylingAdvice = "";
  bool _isLoading = false;
  String _selectedTheme = "";

  // รายการธีมที่มีให้เลือก
  final List<Map<String, dynamic>> _themes = [
    {"name": "Street", "icon": Icons.skateboarding},
    {"name": "Korean", "icon": Icons.star},
    {"name": "Hip-hop", "icon": Icons.music_note},
    {"name": "Minimal", "icon": Icons.circle_outlined},
    {"name": "Vintage", "icon": Icons.watch},
    {"name": "Formal", "icon": Icons.business},
    {"name": "Y2K", "icon": Icons.games},
    {"name": "Sporty", "icon": Icons.sports_basketball},
  ];

  Future<void> _askAiStyling(String theme) async {
    setState(() {
      _isLoading = true;
      _stylingAdvice = "";
      _selectedTheme = theme;
    });

    try {
      final model = GenerativeModel(
        model: 'gemini-2.5-flash-lite',
        apiKey: widget.getApiKey(),
      );
      
      final bytes = await (widget.item['image'] as File).readAsBytes();
      final itemName = widget.item['description'];

      final prompt = """
      ฉันมีเสื้อผ้าชิ้นนี้: "$itemName" (ตามรูปภาพ)
      
      โจทย์:
      1. ช่วยแนะนำวิธีการแต่งตัวโดยใช้เสื้อผ้าชิ้นนี้ ให้เป็นสไตล์ "$theme"
      2. ต้องหาอะไรมาใส่คู่บ้าง? (กางเกง, รองเท้า, Accessories)
      3. ขอคำแนะนำสั้นๆ กระชับ เข้าใจง่าย เป็นข้อๆ
      """;
      
      final content = [
        Content.multi([TextPart(prompt), DataPart('image/jpeg', bytes)])
      ];

      final response = await model.generateContent(content);
      
      setState(() {
        _stylingAdvice = response.text ?? "AI ไม่สามารถตอบกลับได้";
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _stylingAdvice = "เกิดข้อผิดพลาด: $e";
        _isLoading = false;
      });
    }
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("ยืนยันการลบ"),
        content: const Text("คุณต้องการลบเสื้อผ้าชิ้นนี้ออกจากตู้หรือไม่?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("ยกเลิก"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              widget.onDelete();
            },
            child: const Text("ลบ", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Design Your Look"),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // รูปภาพขนาดใหญ่
            Hero(
              tag: widget.item['date'].toString(),
              child: Container(
                width: double.infinity,
                height: 300,
                color: Colors.grey.shade100,
                child: Image.file(widget.item['image'], fit: BoxFit.contain),
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.item['description'],
                    style: GoogleFonts.prompt(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "วันที่เพิ่ม: ${DateFormat('dd MMMM yyyy').format(widget.item['date'])}",
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 25),
                  
                  // ส่วนเลือกธีม
                  Row(
                    children: [
                      const Icon(Icons.style, color: Colors.deepPurple),
                      const SizedBox(width: 10),
                      Text("เลือกสไตล์ที่คุณอยากแต่ง:", style: GoogleFonts.prompt(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 15),
                  
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _themes.map((theme) {
                      final bool isSelected = _selectedTheme == theme['name'];
                      return ChoiceChip(
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(theme['icon'], size: 16, color: isSelected ? Colors.white : Colors.black87),
                            const SizedBox(width: 5),
                            Text(theme['name']),
                          ],
                        ),
                        selected: isSelected,
                        selectedColor: Colors.deepPurple,
                        labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black87),
                        onSelected: (bool selected) {
                          if (selected) _askAiStyling(theme['name']);
                        },
                      );
                    }).toList(),
                  ),
                  
                  const SizedBox(height: 30),
                  
                  // ส่วนแสดงผลลัพธ์
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (_stylingAdvice.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.deepPurple.shade100),
                        boxShadow: [
                          BoxShadow(color: Colors.deepPurple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5)),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.auto_awesome, color: Colors.amber),
                              const SizedBox(width: 10),
                              Text("Stylist AI แนะนำ ($_selectedTheme):", style: GoogleFonts.prompt(fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const Divider(height: 20),
                          MarkdownBody(
                            data: _stylingAdvice,
                            styleSheet: MarkdownStyleSheet(
                              p: GoogleFonts.prompt(fontSize: 15, height: 1.6),
                              listBullet: GoogleFonts.prompt(fontSize: 15),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =======================================================================
// ☁️ 3. PAGE: RECOMMEND (หน้าแนะนำชุดตามสภาพอากาศ + โอกาส)
// =======================================================================
class RecommendPage extends StatefulWidget {
  final List<Map<String, dynamic>> wardrobeItems;
  final String Function() getApiKey;
  final String weatherApiKey;

  const RecommendPage({
    super.key,
    required this.wardrobeItems,
    required this.getApiKey,
    required this.weatherApiKey,
  });

  @override
  State<RecommendPage> createState() => _RecommendPageState();
}

class _RecommendPageState extends State<RecommendPage> {
  String _weatherInfo = "กำลังโหลดสภาพอากาศ...";
  String _aiSuggestion = "";
  bool _loadingWeather = true;
  bool _loadingAi = false;
  IconData _weatherIcon = Icons.cloud_download;
  
  // ตัวแปรเลือกโอกาส
  String _selectedOccasion = "";
  final List<String> _occasions = [
    "ไปเรียน", "ทำงาน", "คาเฟ่", "เดท", 
    "งานแต่ง", "ปาร์ตี้", "ออกกำลังกาย", "วัด/ทำบุญ"
  ];

  @override
  void initState() {
    super.initState();
    // โหลดสภาพอากาศทันทีที่เข้าหน้านี้
    _fetchRealtimeWeather();
  }

  // ฟังก์ชันดึงสภาพอากาศจริง
  Future<void> _fetchRealtimeWeather() async {
    setState(() {
      _loadingWeather = true;
    });

    try {
      // 1. ขอสิทธิ์ GPS
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw "ไม่ได้รับอนุญาตให้เข้าถึงตำแหน่ง";
        }
      }

      // 2. ดึงพิกัด
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // 3. ยิง API OpenWeatherMap
      final url = Uri.parse(
          'https://api.openweathermap.org/data/2.5/weather?lat=${position.latitude}&lon=${position.longitude}&appid=${widget.weatherApiKey}&units=metric&lang=th');
      
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final temp = data['main']['temp'];
        final desc = data['weather'][0]['description'];
        final city = data['name'];
        final main = data['weather'][0]['main']; // Rain, Clear, Clouds

        IconData icon;
        if (main == 'Clear') icon = Icons.wb_sunny;
        else if (main == 'Rain') icon = Icons.thunderstorm;
        else if (main == 'Clouds') icon = Icons.cloud;
        else icon = Icons.wb_cloudy;

        setState(() {
          _weatherInfo = "$city\n$desc, ${temp.toStringAsFixed(1)}°C";
          _weatherIcon = icon;
          _loadingWeather = false;
        });
      } else {
        throw "เชื่อมต่อ API ไม่สำเร็จ";
      }
    } catch (e) {
      setState(() {
        _weatherInfo = "ไม่สามารถโหลดสภาพอากาศได้\n(แตะเพื่อลองใหม่)";
        _weatherIcon = Icons.error_outline;
        _loadingWeather = false;
      });
    }
  }

  // ฟังก์ชันถาม AI ให้จัดชุด
  Future<void> _askAiForOutfit(String occasion) async {
    if (widget.wardrobeItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("ตู้เสื้อผ้าว่างเปล่า! เพิ่มรูปก่อนนะ")),
      );
      return;
    }

    setState(() {
      _selectedOccasion = occasion;
      _loadingAi = true;
      _aiSuggestion = "";
    });

    try {
      final model = GenerativeModel(
        model: 'gemini-2.5-flash-lite',
        apiKey: widget.getApiKey(),
      );

      // เตรียมรายชื่อเสื้อผ้าส่งให้ AI
      List<String> items = widget.wardrobeItems
          .map((e) => "- ${e['description']}")
          .toList();

      // Prompt สั่งงาน
      String prompt = """
      สถานการณ์:
      1. สภาพอากาศตอนนี้: "$_weatherInfo"
      2. โอกาสที่จะไป: "$occasion"
      
      ตู้เสื้อผ้าของฉันมีรายการดังนี้:
      ${items.join("\n")}
      
      โจทย์:
      1. เลือก "คู่ชุดที่ดีที่สุด" (Mix & Match) จากรายการข้างบนมา 1 ชุด
      2. บอกเหตุผลว่าทำไมถึงเหมาะกับโอกาสและอากาศนี้
      3. ถ้ามีอะไรขาดไป แนะนำให้หาเพิ่มได้
      4. ใช้ภาษาที่เป็นกันเอง เหมือนเพื่อนแนะนำเพื่อน
      """;

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      setState(() {
        _aiSuggestion = response.text ?? "AI ไม่ตอบกลับ";
        _loadingAi = false;
      });
    } catch (e) {
      setState(() {
        _aiSuggestion = "เกิดข้อผิดพลาด: $e";
        _loadingAi = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ☁️ 1. ส่วนแสดงสภาพอากาศ
          GestureDetector(
            onTap: _fetchRealtimeWeather,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blue.shade400, Colors.blue.shade700],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(_weatherIcon, size: 50, color: Colors.white),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "สภาพอากาศตอนนี้",
                          style: GoogleFonts.prompt(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 5),
                        _loadingWeather
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                _weatherInfo,
                                style: GoogleFonts.prompt(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ],
                    ),
                  ),
                  const Icon(Icons.refresh, color: Colors.white70),
                ],
              ),
            ),
          ),

          const SizedBox(height: 30),

          // 🎯 2. ส่วนเลือกโอกาส
          Text(
            "วันนี้คุณจะไปไหน?",
            style: GoogleFonts.prompt(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 15),
          
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _occasions.map((occasion) {
              final bool isSelected = _selectedOccasion == occasion;
              return ElevatedButton(
                onPressed: _loadingAi ? null : () => _askAiForOutfit(occasion),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isSelected ? Colors.deepPurple : Colors.white,
                  foregroundColor: isSelected ? Colors.white : Colors.black87,
                  elevation: isSelected ? 5 : 1,
                  side: BorderSide(
                    color: isSelected ? Colors.deepPurple : Colors.grey.shade300,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                child: Text(occasion),
              );
            }).toList(),
          ),

          const SizedBox(height: 30),

          // ✨ 3. ส่วนผลลัพธ์จาก AI
          if (_loadingAi)
            Center(
              child: Column(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 15),
                  Text("Stylist AI กำลังค้นหาชุดที่เหมาะที่สุด...", 
                      style: TextStyle(color: Colors.grey.shade600)),
                ],
              ),
            )
          else if (_aiSuggestion.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.deepPurple.shade100),
                boxShadow: [
                  BoxShadow(
                    color: Colors.deepPurple.withOpacity(0.05),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade100,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.star, color: Colors.amber),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Text(
                          "แนะนำชุดสำหรับ: $_selectedOccasion",
                          style: GoogleFonts.prompt(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 30),
                  MarkdownBody(
                    data: _aiSuggestion,
                    styleSheet: MarkdownStyleSheet(
                      p: GoogleFonts.prompt(fontSize: 15, height: 1.6, color: Colors.black87),
                      listBullet: GoogleFonts.prompt(fontSize: 15, color: Colors.black87),
                    ),
                  ),
                ],
              ),
            )
          else
            // State ว่าง (ยังไม่กดเลือก)
            Center(
              child: Column(
                children: [
                  Icon(Icons.touch_app, size: 60, color: Colors.grey.shade300),
                  const SizedBox(height: 10),
                  Text(
                    "กดเลือกโอกาสด้านบน\nเพื่อให้ AI ช่วยจัดชุดให้",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade400),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}