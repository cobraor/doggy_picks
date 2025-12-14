import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // --- 設定變數 ---
  String selectedType = '餐廳';
  String selectedFood = '飯類';
  String locationMessage = "定位中...";
  List<dynamic> shopList = [];
  bool isLoading = false;

  // ⚠️ 你的 API Key (請注意：因為你貼在網路上了，建議之後去 Google Cloud Console 換一個新的比較安全)
  final String googleApiKey = "AIzaSyBFxhP2sQe2uKSsy0TbZWFrVWMDocx2ysg"; 

  // --- 縣市選擇變數 ---
  String selectedCity = '目前位置';

  // --- 縣市中心點座標 ---
  final Map<String, Map<String, double>> cityCoordinates = {
    '台北市': {'lat': 25.0478, 'lng': 121.5170},
    '新北市': {'lat': 25.0124, 'lng': 121.4657},
    '桃園市': {'lat': 24.9892, 'lng': 121.3135},
    '台中市': {'lat': 24.1374, 'lng': 120.6869},
    '台南市': {'lat': 22.9971, 'lng': 120.2126},
    '高雄市': {'lat': 22.6397, 'lng': 120.3025},
    '宜蘭縣': {'lat': 24.7570, 'lng': 121.7530},
  };

  @override
  void initState() {
    super.initState();
    _determinePosition();
  }

  // 1. 獲取定位權限與位置
  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => locationMessage = "請開啟定位功能");
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => locationMessage = "定位權限被拒絕");
        return;
      }
    }

    // 只有選「目前位置」時才需要真的抓 GPS，這裡只是先確認權限
    if (selectedCity == '目前位置') {
      Position position = await Geolocator.getCurrentPosition();
      setState(() {
        locationMessage = "已取得目前位置";
      });
    }
  }

  // 🗺️ 統一的開啟地圖函式 (修正網址錯誤)
  Future<void> _openMap(double lat, double lng) async {
    // 🔥 修正：使用正確的 Google Maps 搜尋網址，帶入經緯度
    final Uri googleMapsUrl = Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$lng");

    try {
      if (await canLaunchUrl(googleMapsUrl)) {
        await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
      } else {
        // 如果外部無法開啟，試著用瀏覽器開
        await launchUrl(googleMapsUrl); 
      }
    } catch (e) {
      print("開啟地圖錯誤: $e");
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("無法開啟地圖 App")));
      }
    }
  }

  // 2. 搜尋附近美食
  Future<void> searchNearbyFood() async {
    setState(() {
      isLoading = true;
      shopList = [];
      locationMessage = "正在搜尋 $selectedCity 附近...";
    });

    try {
      double lat;
      double lng;

      if (selectedCity == '目前位置') {
        Position position = await Geolocator.getCurrentPosition();
        lat = position.latitude;
        lng = position.longitude;
      } else {
        lat = cityCoordinates[selectedCity]!['lat']!;
        lng = cityCoordinates[selectedCity]!['lng']!;
      }

      String typeKeyword = (selectedType == "早午餐") ? "brunch" : (selectedType == "咖啡廳" ? "cafe" : "restaurant");
      String foodKeyword = (selectedFood == "麵類") ? "noodle|ramen" : "rice|meal";
      String keyword = "$foodKeyword $typeKeyword";
      
      String location = "$lat,$lng";

      String url = 
          "https://maps.googleapis.com/maps/api/place/nearbysearch/json?location=$location&radius=1500&keyword=$keyword&language=zh-TW&opennow=true&key=$googleApiKey";
      
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK' || data['status'] == 'ZERO_RESULTS') {
          var results = data['results'] as List;
          setState(() {
            shopList = results.map((place) {
              var rating = place['rating'];
              double finalRating = (rating != null) ? (rating is int ? rating.toDouble() : rating) : 0.0;
              return {
                'name': place['name'] ?? '未知名稱',
                'rating': finalRating,
                'user_ratings_total': place['user_ratings_total'] ?? 0,
                'vicinity': place['vicinity'] ?? '未知地址',
                'geometry': place['geometry'],
              };
            }).toList();
            isLoading = false;
          });

          if (shopList.isNotEmpty) {
            _showRandomPickDialog();
          } else {
            setState(() => locationMessage = "哎呀，$selectedCity 這附近沒搜到符合的店！");
          }
        } else {
          print("API Error: ${data['status']}");
          setState(() { isLoading = false; locationMessage = "API 錯誤: ${data['status']}"; });
        }
      } else {
        throw Exception('網路請求失敗');
      }
    } catch (e) {
      print(e);
      setState(() { isLoading = false; locationMessage = "發生錯誤，請檢查網路或 GPS"; });
    }
  }

  // 3. 隨機抽出一間店並顯示
  void _showRandomPickDialog() {
    if (shopList.isEmpty) return;

    final random = Random();
    var pickedShop = shopList[random.nextInt(shopList.length)]; // 這裡變數叫 pickedShop
    
    var name = pickedShop['name'];
    var rating = pickedShop['rating'] ?? 0.0;
    var userRatingsTotal = pickedShop['user_ratings_total'] ?? 0;
    // 這裡我們不需要先抓 lat/lng，等按下按鈕再從 pickedShop 抓就好

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("🐶 狗狗幫你選好了！"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.restaurant, size: 50, color: Colors.orange),
            const SizedBox(height: 10),
            Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Text("⭐ $rating ($userRatingsTotal 則評論)"),
            const SizedBox(height: 20),
            const Text("就吃這家吧！汪！"),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("再選一次"),
          ),
          ElevatedButton(
            onPressed: () {
              // 🔥 修正變數名稱：這裡原本寫 selectedShop 會閃退，改成 pickedShop
              var location = pickedShop['geometry']['location'];
              double lat = location['lat'];
              double lng = location['lng'];

              // 呼叫統一的開啟地圖函式
              _openMap(lat, lng);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
            child: const Text("導航去這家"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("小狗幫你選餐 🐶"),
        backgroundColor: Colors.yellow[300],
      ),
      body: Column(
        children: [
          // 上半部：篩選區
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.yellow[50],
            child: Column(
              children: [
                Text("📍 $locationMessage", style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 10),
                // 縣市選擇器
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange, width: 1),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedCity,
                      icon: const Icon(Icons.arrow_drop_down, color: Colors.orange),
                      items: [
                        const DropdownMenuItem(value: '目前位置', child: Text('📍 目前位置')),
                        ...cityCoordinates.keys.map((String city) {
                          return DropdownMenuItem(value: city, child: Text(city));
                        }),
                      ],
                      onChanged: (String? newValue) {
                        setState(() {
                          selectedCity = newValue!;
                        });
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 10),
                // 類型選擇
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: ['早午餐', '咖啡廳', '餐廳'].map((type) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(type),
                          selected: selectedType == type,
                          onSelected: (bool selected) {
                            setState(() => selectedType = type);
                          },
                          selectedColor: Colors.orangeAccent,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),
                // 食物選擇
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: ['麵類', '飯類'].map((food) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(food),
                        selected: selectedFood == food,
                        onSelected: (bool selected) {
                          setState(() => selectedFood = food);
                        },
                        selectedColor: Colors.lightGreenAccent,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: isLoading ? null : searchNearbyFood,
                    icon: isLoading 
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) 
                      : const Icon(Icons.pets),
                    label: Text(isLoading ? "狗狗正在聞..." : "讓狗狗幫我選！", style: const TextStyle(fontSize: 18)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.brown,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // 下半部：列表顯示
          Expanded(
            child: shopList.isEmpty
                ? const Center(child: Text("還沒有搜尋，或是附近沒有符合的店喔\n試試看按上面的按鈕！", textAlign: TextAlign.center))
                : ListView.builder(
                    itemCount: shopList.length,
                    itemBuilder: (context, index) {
                      var place = shopList[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.orange[100],
                            child: const Icon(Icons.restaurant, color: Colors.brown),
                          ),
                          title: Text(place['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text("⭐ ${place['rating'] ?? 0}  |  📍 ${place['vicinity']}"),
                          onTap: () {
                             // 使用統一的 _openMap
                             var lat = place['geometry']['location']['lat'];
                             var lng = place['geometry']['location']['lng'];
                             _openMap(lat, lng);
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}