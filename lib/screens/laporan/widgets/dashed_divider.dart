import 'package:flutter/material.dart';






// ==========================================
// DASHED DIVIDER
// ==========================================
class DashedDivider extends StatelessWidget {
  const DashedDivider({super.key});
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxWidth = constraints.constrainWidth();
        final dashCount = (boxWidth / (2 * 4.0)).floor();
        return Flex(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          direction: Axis.horizontal,
          children: List.generate(
            dashCount,
            (_) => const SizedBox(
              width: 4.0,
              height: 1.0,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.white24),
              ),
            ),
          ),
        );
      },
    );
  }
}
