import 'package:flutter/material.dart';
import 'package:cn_pocket_hr/ui/break_points.dart';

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
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Center(
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: TabletBreakePoint),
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
