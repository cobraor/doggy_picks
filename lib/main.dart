import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/splash_screen.dart'; // 引入我們等一下要寫的啟動頁

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget { 
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '小狗幫你選',
      debugShowCheckedModeBanner: false, // 去掉右上角的 Debug 標籤
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.yellow), // 設定主題色為黃色
        useMaterial3: true,
        // 設定全域字型為可愛風格 (如果支援中文會更好，這裡先用 Lato 示範)
        textTheme: GoogleFonts.latoTextTheme(),
      ),
      home: const SplashScreen(), // 設定首頁為啟動頁
    );
  }
}