import 'package:flutter/material.dart';

import '../core/constants.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({super.key, this.trailing});

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Row(
        children: [
          Image.asset(
            logoAssetPath,
            width: 180,
            height: 72,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => Container(
              width: 180,
              height: 72,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF0F1F33),
                borderRadius: BorderRadius.circular(4),
                border: const Border(
                  left: BorderSide(color: Color(0xFFF05A00), width: 4),
                ),
              ),
              child: const Text(
                'CTS',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Text(
              appName,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
