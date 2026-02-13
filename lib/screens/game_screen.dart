import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/memory_grid.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  int level = 1;
  int score = 0;
  int highScore = 0;

  int get rows {
    if (level < 2) return 3;
    if (level < 3) return 3;
    if (level < 4) return 4;
    if (level < 5) return 4;
    if (level < 6) return 5;
    if (level < 7) return 5;
    if (level <= 18) return 6; // Plateau at 6x6 until ~20 highlights
    return 7;
  }

  int get cols {
    if (level < 2) return 3;
    if (level < 3) return 4;
    if (level < 4) return 4;
    if (level < 5) return 5;
    if (level < 6) return 5;
    if (level < 7) return 6;
    if (level <= 18) return 6;
    return 7;
  }

  int get highlightCount => level + 2;

  List<int> pattern = [];
  List<int> fullPattern = [];
  List<int> userSelection = [];
  List<int> wrongSelections = [];

  bool showPattern = true;
  bool gameActive = false;
  bool showResult = false;
  bool wasCorrect = false;

  Timer? gameTimer;
  int totalTime = 0;
  int timeLeft = 0;
  int _gameGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      level = prefs.getInt('level') ?? 1;
      highScore = prefs.getInt('highScore') ?? 0;
    });
    startGame();
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('level', level);
    await prefs.setInt('highScore', highScore);
  }

  void startGame() {
    gameTimer?.cancel();
    pattern.clear();
    fullPattern.clear();
    userSelection.clear();
    wrongSelections.clear();
    _gameGeneration++;
    final int currentGen = _gameGeneration;

    // Clear state first
    setState(() {
      showPattern = false;
      gameActive = false;
      showResult = false;
    });

    final random = Random();

    while (fullPattern.length < highlightCount) {
      int index = random.nextInt(rows * cols);
      if (!fullPattern.contains(index)) {
        fullPattern.add(index);
      }
    }

    // Start Sequential Reveal
    revealPatternSequentially(currentGen);
  }

  void revealPatternSequentially(int generation) async {
    await Future.delayed(const Duration(milliseconds: 500)); // Initial pause
    if (_gameGeneration != generation) return;

    setState(() {
      showPattern = true; // Enable pattern view mode
    });

    for (int index in fullPattern) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted || _gameGeneration != generation) return;
      setState(() {
        pattern.add(index);
        HapticFeedback.selectionClick();
      });
    }

    // After full reveal, start memorization timer
    if (_gameGeneration != generation) return;
    setState(() {
      // MEMORIZE TIMER
      totalTime = 3 + (level ~/ 2);
      timeLeft = totalTime;
      startTimer();
    });
  }

  void startTimer() {
    gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (timeLeft > 0) {
          timeLeft--;
        } else {
          timer.cancel();
          showPattern = false;
          gameActive = true;
        }
      });
    });
  }

  void onCellTap(int index) {
    if (!gameActive) return;

    if (pattern.contains(index)) {
      if (!userSelection.contains(index)) {
        setState(() {
          userSelection.add(index);
          HapticFeedback.lightImpact();
        });
      }
    } else {
      if (!wrongSelections.contains(index)) {
        setState(() {
          wrongSelections.add(index);
          HapticFeedback.mediumImpact();
        });
      }
    }

    if (userSelection.length == highlightCount) {
      gameActive = false;
      Future.delayed(const Duration(milliseconds: 400), checkResult);
    } else if (wrongSelections.length >= 3) {
      gameActive = false;
      Future.delayed(const Duration(milliseconds: 400), checkResult);
    }
  }

  void checkResult() {
    gameTimer?.cancel();
    bool correct =
        userSelection.toSet().containsAll(pattern) &&
        pattern.toSet().containsAll(userSelection) &&
        wrongSelections.length < 3;

    setState(() {
      showResult = true;
      wasCorrect = correct;
    });

    // Clear board visually BEFORE the overlay disappears
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() {
        pattern.clear();
        userSelection.clear();
        wrongSelections.clear();
      });
    });

    Future.delayed(const Duration(milliseconds: 2000), () {
      if (!mounted) return;

      if (correct) {
        score += level * 10;
        level++;
        HapticFeedback.heavyImpact();
      } else {
        if (score > highScore) highScore = score;
        if (level > 1) {
          level--;
        } else {
          score = 0;
          level = 1;
        }
        HapticFeedback.vibrate();
      }

      _saveData();
      startGame();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // DARK BACKGROUND
          Positioned.fill(
            child: Container(color: const Color(0xFF212121)), // Deep Charcoal
          ),

          SafeArea(
            child: Column(
              children: [
                // HEADER
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // LEVEL
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "LEVEL",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                              letterSpacing: 1.5,
                            ),
                          ),
                          Text(
                            level.toString(),
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),

                      // LIVES (HEARTS)
                      if (gameActive)
                        Row(
                          children: List.generate(3, (index) {
                            return Icon(
                              index < (3 - wrongSelections.length)
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: const Color(0xFFE57373),
                              size: 28,
                            );
                          }),
                        ),

                      // TIMER / PHASE
                      if (showPattern)
                        Text(
                          "Memorize: $timeLeft",
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4DD0E1), // Cyan
                          ),
                        )
                      else if (gameActive)
                        const Text(
                          "Recall Pattern!",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),

                      // SCORE
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            "SCORE",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                              letterSpacing: 1.5,
                            ),
                          ),
                          Text(
                            score.toString(),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            "High $highScore",
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white60,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (showPattern)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: LinearProgressIndicator(
                      value: timeLeft / totalTime,
                      backgroundColor: Colors.white12,
                      valueColor: const AlwaysStoppedAnimation(
                        Color(0xFF4DD0E1),
                      ),
                    ),
                  ),

                const SizedBox(height: 20),

                // GRID CARD
                Expanded(
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2C2C2C),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.7),
                            blurRadius: 25,
                            offset: const Offset(0, 15),
                          ),
                        ],
                      ),
                      child: MemoryGrid(
                        rows: rows,
                        cols: cols,
                        pattern: pattern,
                        userSelection: userSelection,
                        wrongSelections: wrongSelections,
                        showPattern: showPattern,
                        showResult: showResult,
                        wasCorrect: wasCorrect,
                        onTap: onCellTap,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),

          // TRANSITION OVERLAY
          if (showResult)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.5),
                child: Center(
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 400),
                    scale: 1.0,
                    curve: Curves.elasticOut,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 20,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2C2C2C),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: wasCorrect
                              ? const Color(0xFF81C784)
                              : const Color(0xFFE57373),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            wasCorrect ? "Level Passed!" : "Game Over",
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: wasCorrect
                                  ? const Color(0xFF81C784)
                                  : const Color(0xFFE57373),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            wasCorrect
                                ? "Get Ready for Level ${level + 1}"
                                : "Try Again!",
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
