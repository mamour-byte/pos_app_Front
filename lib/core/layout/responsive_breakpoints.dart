import 'package:flutter/widgets.dart';

enum ResponsiveLayoutSize { mobile, tablet, desktop }

class ResponsiveBreakpoints {
  const ResponsiveBreakpoints._();

  static const double tablet = 600;
  static const double desktop = 1024;

  static ResponsiveLayoutSize ofWidth(double width) {
    if (width >= desktop) {
      return ResponsiveLayoutSize.desktop;
    }
    if (width >= tablet) {
      return ResponsiveLayoutSize.tablet;
    }
    return ResponsiveLayoutSize.mobile;
  }

  static bool isMobileWidth(double width) =>
      ofWidth(width) == ResponsiveLayoutSize.mobile;

  static bool isTabletWidth(double width) =>
      ofWidth(width) == ResponsiveLayoutSize.tablet;

  static bool isDesktopWidth(double width) =>
      ofWidth(width) == ResponsiveLayoutSize.desktop;

  static double contentMaxWidth(double width) {
    switch (ofWidth(width)) {
      case ResponsiveLayoutSize.mobile:
        return width;
      case ResponsiveLayoutSize.tablet:
        return 920;
      case ResponsiveLayoutSize.desktop:
        return 1240;
    }
  }

  static EdgeInsets pagePaddingForWidth(double width) {
    switch (ofWidth(width)) {
      case ResponsiveLayoutSize.mobile:
        return const EdgeInsets.symmetric(horizontal: 16, vertical: 16);
      case ResponsiveLayoutSize.tablet:
        return const EdgeInsets.symmetric(horizontal: 24, vertical: 20);
      case ResponsiveLayoutSize.desktop:
        return const EdgeInsets.symmetric(horizontal: 32, vertical: 24);
    }
  }
}

extension ResponsiveContextX on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  ResponsiveLayoutSize get responsiveSize =>
      ResponsiveBreakpoints.ofWidth(screenWidth);

  bool get isMobileLayout => responsiveSize == ResponsiveLayoutSize.mobile;

  bool get isTabletLayout => responsiveSize == ResponsiveLayoutSize.tablet;

  bool get isDesktopLayout => responsiveSize == ResponsiveLayoutSize.desktop;
}
