import 'package:flutter/material.dart';
import 'dart:io';

class DeviceUtils {

  /// Get responsive scale factor based on device screen size
  static double getScaleFactor(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final shortestSide = size.shortestSide;

    // Scale based on shortest side for consistency across orientations
    if (shortestSide < 350) {
      return 0.85; // iPhone SE, very small devices
    } else if (shortestSide < 375) {
      return 0.9; // iPhone 12 mini
    } else if (shortestSide < 390) {
      return 0.95; // iPhone 11, 12, 13
    } else if (shortestSide < 414) {
      return 1.0; // iPhone 13 Pro, 14, 15
    } else if (shortestSide < 430) {
      return 1.05; // iPhone 14 Plus, 15 Plus
    } else {
      return 1.1; // iPhone 14 Pro Max, 15 Pro Max
    }
  }

  /// Get responsive font size based on device and system settings
  static double getResponsiveFontSize(BuildContext context, double baseSize) {
    final scaleFactor = getScaleFactor(context);
    final textScaler = MediaQuery.of(context).textScaler;
    final textScaleFactor = textScaler.scale(1.0);

    // Clamp text scale factor to prevent extreme scaling
    final clampedTextScale = textScaleFactor.clamp(0.8, 1.3);

    return baseSize * scaleFactor * clampedTextScale;
  }

  /// Get responsive padding based on screen size
  static EdgeInsets getResponsivePadding(BuildContext context, {
    double base = 16.0,
    double? horizontal,
    double? vertical,
  }) {
    final scaleFactor = getScaleFactor(context);
    final horizontalPadding = (horizontal ?? base) * scaleFactor;
    final verticalPadding = (vertical ?? base) * scaleFactor;

    return EdgeInsets.symmetric(
      horizontal: horizontalPadding,
      vertical: verticalPadding,
    );
  }

  /// Get responsive size for UI elements (buttons, containers, spacing)
  /// Use this for elements that should scale proportionally with screen size
  static double getResponsiveSize(BuildContext context, double baseSize) {
    return baseSize * getScaleFactor(context);
  }

  /// Get icon size with minimal scaling for visual consistency
  /// Icons should remain nearly constant across devices for professional appearance
  /// Only apply subtle adjustments for very small or very large screens
  static double getIconSize(BuildContext context, double baseSize) {
    final size = MediaQuery.of(context).size;
    final shortestSide = size.shortestSide;

    // Use much more subtle scaling for icons
    // Icons should look consistent across all standard phones
    double iconScale;
    if (shortestSide < 350) {
      iconScale = 0.90; // Slightly smaller for very small devices
    } else if (shortestSide < 375) {
      iconScale = 0.95; // Minimal reduction for small devices
    } else if (shortestSide < 430) {
      iconScale = 1.0;  // Standard size for most devices (iPhone 11-15)
    } else {
      iconScale = 1.0;  // Keep same size for Pro Max (don't make bigger)
    }

    return baseSize * iconScale;
  }

  /// Check if device is considered small screen
  static bool isSmallScreen(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return size.shortestSide < 375 || size.height < 700;
  }

  /// Check if device is considered extra large screen
  static bool isLargeScreen(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return size.shortestSide > 414;
  }

  /// Get safe area adjusted height for content
  static double getContentHeight(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final padding = MediaQuery.of(context).viewPadding;
    return size.height - padding.top - padding.bottom;
  }

  /// Get device type string for debugging
  static String getDeviceType(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final shortestSide = size.shortestSide;

    if (Platform.isIOS) {
      if (shortestSide < 350) return 'iPhone SE';
      if (shortestSide < 375) return 'iPhone 12 mini';
      if (shortestSide < 390) return 'iPhone 11/12/13';
      if (shortestSide < 414) return 'iPhone 13 Pro/14/15';
      if (shortestSide < 430) return 'iPhone 14/15 Plus';
      return 'iPhone Pro Max';
    }

    return 'Unknown Device';
  }

  /// Calculate optimal spacing between UI elements
  static double getResponsiveSpacing(BuildContext context, double baseSpacing) {
    final scaleFactor = getScaleFactor(context);
    return baseSpacing * scaleFactor;
  }

  /// Get optimal PIN input box dimensions
  static Map<String, double> getPinBoxDimensions(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = isSmallScreen(context);

    // Calculate available width accounting for margins
    final availableWidth = screenWidth - 40; // 20px padding on each side
    final boxCount = 6;

    // Calculate optimal box width to fit screen
    final baseSpacing = isSmall ? 4.0 : 6.0;
    final totalSpacing = baseSpacing * (boxCount - 1) * 2; // spacing on both sides
    final maxBoxWidth = (availableWidth - totalSpacing) / boxCount;

    final baseWidth = isSmall ? 40.0 : 45.0;
    final width = maxBoxWidth.clamp(35.0, baseWidth);
    final height = isSmall ? 55.0 : 60.0;

    return {
      'width': width,
      'height': height,
      'spacing': baseSpacing,
    };
  }
}