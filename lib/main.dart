import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:lottie/lottie.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: FruitSlotGame(),
    );
  }
}

class FruitSlotGame extends StatefulWidget {
  @override
  _FruitSlotGameState createState() => _FruitSlotGameState();
}

class _FruitSlotGameState extends State<FruitSlotGame> {
  int userCoins = 500000000;
  int selectedCoin = 0;
  Set<String> selectedFruits = {};
  List<String> borderFruits = [];
  int timeRemaining = 30;
  bool isSelectionPhase = true;
  int currentAnimatingIndex = -1;
  int startAnimationIndex = 0;
  Timer? gameTimer;
  Timer? animationTimer;

  // Animation states for coin spread
  Map<String, bool> showCoinSpread = {};

  final List<int> coinValues = [100, 1000, 10000, 50000, 100000];
  final List<String> coinImages = [
    'assets/images/coin_100.png',
    'assets/images/coin_1k.png',
    'assets/images/coin_10k.png',
    'assets/images/coin_50k.png',
    'assets/images/coin_100k.png',
  ];

  final List<Map<String, dynamic>> paytableFruits = [
    {'name': 'strawberry', 'image': 'assets/images/strawberry_x38.jpg', 'multiplier': 38},
    {'name': 'mango', 'image': 'assets/images/mango_x28.jpg', 'multiplier': 28},
    {'name': 'guava', 'image': 'assets/images/guava_x18.jpg', 'multiplier': 18},
    {'name': 'grape', 'image': 'assets/images/grape_x10.jpg', 'multiplier': 10},
    {'name': 'orange', 'image': 'assets/images/orange_x5.jpg', 'multiplier': 5},
    {'name': 'lychee', 'image': 'assets/images/lychee_x5.jpg', 'multiplier': 5},
    {'name': 'watermelon', 'image': 'assets/images/watermelon_x5.jpg', 'multiplier': 5},
    {'name': 'pomegranate', 'image': 'assets/images/pomegranate_x5.jpg', 'multiplier': 5},
  ];

  final Map<String, String> fruitImages = {
    'strawberry': 'assets/images/strawberry.png',
    'mango': 'assets/images/mango.png',
    'guava': 'assets/images/guava.png',
    'grape': 'assets/images/grape.png',
    'pomegranate': 'assets/images/pomegranate.png',
    'lychee': 'assets/images/lychee.png',
    'watermelon': 'assets/images/watermelon.png',
    'orange': 'assets/images/orange.png',
  };

  @override
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    // Set audio player mode for short sound effects
    _audioPlayer.setReleaseMode(ReleaseMode.stop);
    startGameRound();
  }

  // Replace the playSound method with this:
  Future<void> playSound(String soundType) async {
    try {
      String soundFile;

      switch (soundType) {
        case 'game_start':
          soundFile = 'sounds/game_start.mp3';
          break;
        case 'tick':
          soundFile = 'sounds/tick.mp3';
          break;
        case 'stop':
          soundFile = 'sounds/stop.mp3';
          break;
        case 'win':
          soundFile = 'sounds/win.mp3';
          break;
        case 'lose':
          soundFile = 'sounds/lose.mp3';
          break;
        case 'coin_select':
          soundFile = 'sounds/coin_select.mp3';
          break;
        case 'coin_remove':
          soundFile = 'sounds/coin_remove.mp3';
          break;
        case 'coin_apply':
          soundFile = 'sounds/coin_apply.mp3';
          break;
        default:
          return;
      }

      await _audioPlayer.play(AssetSource(soundFile));
    } catch (e) {
      print('Error playing sound: $e');
    }
  }

  @override
  void dispose() {
    gameTimer?.cancel();
    animationTimer?.cancel();
    _audioPlayer.dispose();  // Add this line
    super.dispose();
  }

  void startGameRound() {
    setState(() {
      timeRemaining = 30;
      isSelectionPhase = true;
      selectedCoin = 0;
      selectedFruits.clear();
      borderFruits.clear();
      currentAnimatingIndex = -1;
      showCoinSpread.clear();
    });

    gameTimer?.cancel();
    gameTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      setState(() {
        timeRemaining--;

        if (timeRemaining == 20) {
          isSelectionPhase = false;
          generateBorderFruits();
          startAnimation();
          playSound('game_start');
        } else if (timeRemaining == 0) {
          calculateWinnings();
          timer.cancel();
          Future.delayed(Duration(seconds: 3), () {
            if (mounted) startGameRound();
          });
        }
      });
    });
  }

  void generateBorderFruits() {
    List<String> fruits = fruitImages.keys.toList();
    List<String> results = [];

    // Total 24 fruits (8 top + 4 right + 8 bottom + 4 left)
    Random rand = Random();

    // Generate fruits ensuring variety (not all same fruits together)
    for (int i = 0; i < 24; i++) {
      String fruit;
      do {
        fruit = fruits[rand.nextInt(fruits.length)];
      } while (results.length > 0 && results.last == fruit);
      results.add(fruit);
    }

    setState(() {
      borderFruits = results;
      // Random start index for animation
      startAnimationIndex = rand.nextInt(24);
    });
  }

  void startAnimation() {
    setState(() {
      currentAnimatingIndex = startAnimationIndex;
    });

    int totalFrames = 24;
    int animationDuration = 20; // 20 seconds animation
    int delayPerFrame = (animationDuration * 1000 / totalFrames).round();

    animationTimer?.cancel();
    int frameCount = 0;

    animationTimer = Timer.periodic(Duration(milliseconds: delayPerFrame), (timer) {
      if (frameCount < totalFrames) {
        setState(() {
          currentAnimatingIndex = (startAnimationIndex + frameCount) % 24;
        });
        frameCount++;
        // Play tick sound during animation
        if (frameCount % 3 == 0) {
          playSound('tick');
        }
      } else {
        timer.cancel();
        playSound('stop');
      }
    });
  }

  void calculateWinnings() {
    if (selectedCoin == 0 || selectedFruits.isEmpty || borderFruits.isEmpty) return;

    // Get the final fruit where animation stopped
    String winningFruit = borderFruits[currentAnimatingIndex];

    int totalWinnings = 0;

    // Check if user selected the winning fruit
    if (selectedFruits.contains(winningFruit)) {
      int multiplier = paytableFruits.firstWhere((f) => f['name'] == winningFruit)['multiplier'];
      totalWinnings = selectedCoin * multiplier;
    }

    setState(() {
      // Add winnings
      userCoins += totalWinnings;

      // Show result
      if (totalWinnings > 0) {
        playSound('win');
        showWinDialog(winningFruit, totalWinnings);
      } else {
        playSound('lose');
      }
    });
  }

  void showWinDialog(String fruit, int winnings) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFF3D5A3D),
        title: Text('🎉 Winner!',
          style: TextStyle(color: Colors.amber, fontSize: 28, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(fruitImages[fruit]!, width: 80, height: 80),
            SizedBox(height: 12),
            Text('You won!', style: TextStyle(color: Colors.white, fontSize: 18)),
            SizedBox(height: 8),
            Text('$winnings coins',
              style: TextStyle(color: Colors.amber, fontSize: 32, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK', style: TextStyle(color: Colors.amber, fontSize: 18)),
          ),
        ],
      ),
    );
  }



  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/bg.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with logo and timer
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.purple,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$timeRemaining',
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
                      ),
                    ),
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Colors.orange, Colors.pink, Colors.purple],
                        ),
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('MS', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                            Text('Live Stream', style: TextStyle(color: Colors.white, fontSize: 10)),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      child: Icon(Icons.close, color: Colors.white, size: 28),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 140,),
              // Main game area - Rectangular layout
              SizedBox(
                height: 400,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 20),
                  child: Container(
                    decoration: BoxDecoration(
                      color: !isSelectionPhase ? Colors.blue.withOpacity(0.6) : Colors.transparent,
                      borderRadius: BorderRadius.circular(40),
                      border: Border.all(
                        color: Colors.purple,
                        width: 5,
                      ),
                    ),
                    child: Stack(
                      children: [
                        // Top border fruits - 8 fruits
                        if (!isSelectionPhase && borderFruits.isNotEmpty)
                          Positioned(
                            top: 10,
                            left: 0,
                            right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: List.generate(8, (index) {
                                bool isAnimating = currentAnimatingIndex == index;
                                return buildBorderFruit(borderFruits[index], isAnimating);
                              }),
                            ),
                          ),

                        // Right border fruits - 4 fruits
                        if (!isSelectionPhase && borderFruits.isNotEmpty)
                          Positioned(
                            top: 70,
                            bottom: 70,
                            right: 0,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: List.generate(4, (index) {
                                bool isAnimating = currentAnimatingIndex == (8 + index);
                                return buildBorderFruit(borderFruits[8 + index], isAnimating);
                              }),
                            ),
                          ),

                        // Bottom border fruits - 8 fruits
                        if (!isSelectionPhase && borderFruits.isNotEmpty)
                          Positioned(
                            bottom: 10,
                            left: 0,
                            right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: List.generate(8, (index) {
                                bool isAnimating = currentAnimatingIndex == (12 + index);
                                return buildBorderFruit(borderFruits[12 + index], isAnimating);
                              }),
                            ),
                          ),

                        // Left border fruits - 4 fruits
                        if (!isSelectionPhase && borderFruits.isNotEmpty)
                          Positioned(
                            top: 70,
                            bottom: 70,
                            left: 0,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: List.generate(4, (index) {
                                bool isAnimating = currentAnimatingIndex == (20 + index);
                                return buildBorderFruit(borderFruits[20 + index], isAnimating);
                              }),
                            ),
                          ),

                        // Center paytable - 4x2 grid (rectangular cards)
                        Center(
                          child: Container(
                            width: screenWidth * 0.67,
                            height: screenHeight * 0.20,
                            padding: EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Color(0xFF8B7355),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Container(
                              padding: EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Color(0xFF6B9B6B),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Column(
                                children: [
                                  // First row - 4 fruits
                                  Expanded(
                                    child: Row(
                                      children: List.generate(4, (index) {
                                        String fruitName = paytableFruits[index]['name'];
                                        bool isSelected = selectedFruits.contains(fruitName);
                                        return Expanded(
                                          child: GestureDetector(
                                            onTap: () => toggleFruitSelection(fruitName),
                                            child: buildPaytableFruit(fruitName, index, isSelected),
                                          ),
                                        );
                                      }),
                                    ),
                                  ),
                                  // Second row - 4 fruits
                                  Expanded(
                                    child: Row(
                                      children: List.generate(4, (index) {
                                        int fruitIndex = index + 4;
                                        String fruitName = paytableFruits[fruitIndex]['name'];
                                        bool isSelected = selectedFruits.contains(fruitName);
                                        return Expanded(
                                          child: GestureDetector(
                                            onTap: () => toggleFruitSelection(fruitName),
                                            child: buildPaytableFruit(fruitName, fruitIndex, isSelected),
                                          ),
                                        );
                                      }),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              SizedBox(height: 8),

              // Result bar
              if (!isSelectionPhase && borderFruits.isNotEmpty)
                Container(
                  height: 70,
                  margin: EdgeInsets.symmetric(horizontal: 20),
                  padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(
                    color: Color(0xFF5A4A3A),
                    borderRadius: BorderRadius.circular(35),
                    border: Border.all(color: Colors.amber, width: 2),
                  ),
                  child: Row(
                    children: [
                      Text('Result:',
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(width: 16),
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.amber,
                          shape: BoxShape.circle,
                        ),
                        padding: EdgeInsets.all(6),
                        child: Image.asset(
                          fruitImages[borderFruits[currentAnimatingIndex]]!,
                          fit: BoxFit.contain,
                        ),
                      ),
                      Spacer(),
                      Text(
                        borderFruits[currentAnimatingIndex].toUpperCase(),
                        style: TextStyle(color: Colors.amber, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),

              SizedBox(height: 10),

              // Coin selection
              Container(
                height: 75,
                margin: EdgeInsets.symmetric(horizontal: 20),
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Color(0xFF5A4A3A),
                  borderRadius: BorderRadius.circular(40),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(5, (index) {
                    bool isSelected = selectedCoin == coinValues[index];
                    return GestureDetector(
                      onTap: () => selectCoin(coinValues[index]),
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: Colors.yellow, width: 4)
                              : null,
                        ),
                        child: Image.asset(coinImages[index], fit: BoxFit.contain),
                      ),
                    );
                  }),
                ),
              ),

              SizedBox(height: 10),

              // User coins and bet info
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      decoration: BoxDecoration(
                        color: Color(0xFF3D5A3D),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.monetization_on, color: Colors.amber, size: 26),
                          SizedBox(width: 8),
                          Text(
                            userCoins.toString(),
                            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    if (selectedFruits.isNotEmpty)
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Text(
                          'Use: ${selectedCoin * selectedFruits.length}',
                          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildPaytableFruit(String fruitName, int index, bool isSelected) {
    return Stack(
      children: [
        Container(
          margin: EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.pink.withOpacity(0.6),
            borderRadius: BorderRadius.circular(12),
            border: isSelected
                ? Border.all(color: Colors.purple, width: 4)
                : Border.all(color: Colors.white.withOpacity(0.3), width: 2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              paytableFruits[index]['image'],
              fit: BoxFit.fill,
            ),
          ),
        ),
        // Coin Lottie animation
        if (showCoinSpread[fruitName] == true)
          Positioned.fill(
            child: Container(
              margin: EdgeInsets.all(4),
              child: ClipRRect(
                child: Lottie.asset(
                  'assets/lottie/Coin.json',
                  fit: BoxFit.fill,
                  repeat: false,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget buildBorderFruit(String fruitName, bool isAnimating) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isAnimating ? Colors.yellow : Colors.transparent,
        border: Border.all(
          color: isAnimating ? Colors.amber : Colors.transparent,
          width: isAnimating ? 4 : 2,
        ),
        boxShadow: isAnimating ? [
          BoxShadow(
            color: Colors.yellow.withOpacity(0.6),
            blurRadius: 15,
            spreadRadius: 3,
          ),
        ] : null,
      ),
      padding: EdgeInsets.all(6),
      child: Image.asset(
        fruitImages[fruitName]!,
        fit: BoxFit.contain,
      ),
    );
  }

  void selectCoin(int value) {
    if (isSelectionPhase) {
      setState(() {
        selectedCoin = value;
      });
      playSound('coin_select');
    }
  }

  void toggleFruitSelection(String fruitName) {
    if (isSelectionPhase && selectedCoin > 0) {
      setState(() {
        if (selectedFruits.contains(fruitName)) {
          selectedFruits.remove(fruitName);
          userCoins += selectedCoin; // Refund
          playSound('coin_remove');
        } else {
          if (userCoins >= selectedCoin) {
            selectedFruits.add(fruitName);
            userCoins -= selectedCoin; // Deduct immediately
            playSound('coin_apply');

            // Show coin spread animation
            showCoinSpread[fruitName] = true;
            Future.delayed(Duration(milliseconds: 1200), () {
              if (mounted) {
                setState(() {
                  showCoinSpread[fruitName] = false;
                });
              }
            });
          }
        }
      });
    }
  }
}