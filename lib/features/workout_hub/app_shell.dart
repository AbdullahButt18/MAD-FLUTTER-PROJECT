import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'profile_tab.dart';
import 'progress_tab.dart';
import 'today_tab.dart';
import 'train_tab.dart';

class AppShell extends StatefulWidget {
  final String name;
  const AppShell({super.key, required this.name});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  static const _items = <(IconData, IconData, String)>[
    (Icons.today_outlined, Icons.today, 'Today'),
    (Icons.fitness_center_outlined, Icons.fitness_center, 'Train'),
    (Icons.show_chart, Icons.show_chart, 'Progress'),
    (Icons.person_outline, Icons.person, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _index,
            children: [
              TodayTab(name: widget.name),
              const TrainTab(),
              const ProgressTab(),
              ProfileTab(name: widget.name),
            ],
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 18,
            child: _NavBar(
              index: _index,
              items: _items,
              onTap: (i) => setState(() => _index = i),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  final int index;
  final List<(IconData, IconData, String)> items;
  final ValueChanged<int> onTap;
  const _NavBar(
      {required this.index, required this.items, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < items.length; i++)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: EdgeInsets.symmetric(
                    horizontal: i == index ? 18 : 14, vertical: 12),
                decoration: BoxDecoration(
                  color: i == index ? AppColors.lime : Colors.transparent,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      i == index ? items[i].$2 : items[i].$1,
                      size: 22,
                      color: i == index ? AppColors.navy : Colors.white70,
                    ),
                    if (i == index) ...[
                      const SizedBox(width: 8),
                      Text(items[i].$3,
                          style: const TextStyle(
                              color: AppColors.navy,
                              fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}