import 'package:flutter/material.dart';

class MemoryGrid extends StatelessWidget {
  final int rows;
  final int cols;
  final List<int> pattern;
  final List<int> userSelection;
  final List<int> wrongSelections;
  final bool showPattern;
  final bool showResult;
  final bool wasCorrect;
  final Function(int) onTap;

  const MemoryGrid({
    super.key,
    required this.rows,
    required this.cols,
    required this.pattern,
    required this.userSelection,
    required this.wrongSelections,
    required this.showPattern,
    required this.showResult,
    required this.wasCorrect,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AspectRatio(
        aspectRatio: cols / rows,
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          itemCount: rows * cols,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
          ),
          itemBuilder: (context, index) {
            Color tileColor;

            if (showPattern && pattern.contains(index)) {
              tileColor = const Color(0xFF4DD0E1); // Soft Cyan
            } else if (showResult) {
              if (pattern.contains(index)) {
                tileColor = wasCorrect
                    ? const Color(0xFF81C784) // Soft Sage Green
                    : const Color(0xFFE57373); // Soft Salmon
              } else {
                tileColor = const Color(0xFF424242); // Darker Grey
              }
            } else if (userSelection.contains(index)) {
              tileColor = const Color(0xFF81C784); // Soft Sage Green
            } else if (wrongSelections.contains(index)) {
              tileColor = const Color(0xFFE57373); // Soft Salmon
            } else {
              tileColor = const Color(0xFF424242); // Darker Grey
            }

            return GestureDetector(
              onTap: () => onTap(index),
              child: AnimatedScale(
                duration: const Duration(milliseconds: 120),
                scale: userSelection.contains(index)
                    ? 0.95
                    : wrongSelections.contains(index)
                    ? 0.95
                    : 1.0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  decoration: BoxDecoration(
                    color: tileColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.black.withOpacity(0.3),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
