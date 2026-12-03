import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/ui/break_points.dart';
import 'package:flutter/material.dart';

class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    Key? key,
    required this.mobileBody,
    this.tabletBody,
    this.allowFullTabletWidth = false,
  }) : super(key: key);

  final Widget mobileBody;
  final Widget? tabletBody;

  /// When true, [mobileBody] handles Medium (`>= 600dp`) and Expanded (`>= 840dp`)
  /// adaptive layouts internally and receives the full tablet width without being
  /// boxed into a `600dp` centered phone column.
  final bool allowFullTabletWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= TabletBreakePoint) {
          if (tabletBody != null) {
            return tabletBody!;
          }
          if (allowFullTabletWidth) {
            return mobileBody;
          }
          final mediaQuery = MediaQuery.of(context);
          final constrainedWidth =
              constraints.maxWidth.clamp(0.0, TabletBreakePoint);
          final constrainedHeight = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : mediaQuery.size.height;

          return ColoredBox(
            color: HRColors.backgroundColor,
            child: Center(
              child: Container(
                constraints:
                    const BoxConstraints(maxWidth: TabletBreakePoint),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  border: Border.symmetric(
                    vertical: BorderSide(
                      color: HRColors.brandBorder.withValues(alpha: 0.8),
                      width: 1,
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: HRColors.brandPrimary.withValues(alpha: 0.06),
                      blurRadius: 24,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: MediaQuery(
                  data: mediaQuery.copyWith(
                    size: Size(constrainedWidth, constrainedHeight),
                  ),
                  child: mobileBody,
                ),
              ),
            ),
          );
        }
        return mobileBody;
      },
    );
  }
}
