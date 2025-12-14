import 'package:flutter/material.dart';
import 'dart:async';
import 'home_page.dart'; // 引入主頁面

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // 設定 3 秒後跳轉到主頁 (HomePage)
    Timer(const Duration(seconds: 3), () {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const HomePage()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.yellow[50], // 溫暖的淺黃色背景
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 顯示小狗圖片 (如果 assets 裡沒有圖，這行會報錯，請確保圖片存在)
            // 如果還沒放圖片，可以先將下面這行 Image.asset 註解掉(//)，改用 Icon
            Image.asset('assets/dog_splash.png', width: 200), 
            
            const SizedBox(height: 20),
            const Text(
              "小狗幫你選",
              style: TextStyle(
                fontSize: 28, 
                fontWeight: FontWeight.bold,
                color: Colors.brown,
              ),
            ),
            const SizedBox(height: 10),
            const Text("正在聞哪裡有好吃的...", style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}