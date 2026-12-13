// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

typedef AppDisplayMetrics = ({
  double? reference_density,
  double horizontal_scale,
  double vertical_scale,
});

const _display_channel = MethodChannel('shiftmate/display_metrics');

Future<AppDisplayMetrics?> readAppDisplayMetrics() async {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return null;
  }
  try {
    final metrics = await _display_channel.invokeMapMethod<String, num>(
      'getDisplayMetrics',
    );
    if (metrics == null) return null;
    final density = metrics['reference_density']?.toDouble();
    final horizontal = metrics['horizontal_scale']?.toDouble();
    final vertical = metrics['vertical_scale']?.toDouble();
    if (_isPositiveFinite(density)) {
      return (
        reference_density: density,
        horizontal_scale: 1.0,
        vertical_scale: 1.0,
      );
    }
    if (_isPositiveFinite(horizontal) && _isPositiveFinite(vertical)) {
      return (
        reference_density: null,
        horizontal_scale: horizontal!,
        vertical_scale: vertical!,
      );
    }
    return null;
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}

bool _isPositiveFinite(double? value) =>
    value != null && value.isFinite && value > 0;

/// Lays out Flutter content at the device's reference scale and maps it to
/// the current window, including touch coordinates and system insets.
class AppDisplayViewport extends StatefulWidget {
  const AppDisplayViewport({
    super.key,
    this.initial_metrics,
    required this.child,
  });

  final AppDisplayMetrics? initial_metrics;
  final Widget child;

  @override
  State<AppDisplayViewport> createState() => _AppDisplayViewportState();
}

class _AppDisplayViewportState extends State<AppDisplayViewport>
    with WidgetsBindingObserver {
  AppDisplayMetrics? _metrics;
  Size? _window_size;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _metrics = widget.initial_metrics;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final window_size = MediaQuery.sizeOf(context);
    final previous_size = _window_size;
    _window_size = window_size;
    if (window_size != previous_size &&
        (_metrics == null ||
            (previous_size != null &&
                defaultTargetPlatform == TargetPlatform.iOS))) {
      unawaited(_refreshMetrics());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refreshMetrics());
  }

  Future<void> _refreshMetrics() async {
    final request = ++_request;
    final metrics = await readAppDisplayMetrics();
    if (!mounted ||
        request != _request ||
        metrics == null ||
        metrics == _metrics) {
      return;
    }
    setState(() => _metrics = metrics);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final reference_density = _metrics?.reference_density;
    final horizontal = reference_density == null
        ? (_metrics?.horizontal_scale ?? 1.0)
        : reference_density / media.devicePixelRatio;
    final vertical = reference_density == null
        ? (_metrics?.vertical_scale ?? 1.0)
        : horizontal;

    return LayoutBuilder(
      builder: (context, constraints) {
        final window = constraints.biggest;
        final size = Size(
          _layoutExtent(window.width, horizontal),
          _layoutExtent(window.height, vertical),
        );
        EdgeInsets toLayoutInsets(EdgeInsets insets) => EdgeInsets.fromLTRB(
          insets.left / horizontal,
          insets.top / vertical,
          insets.right / horizontal,
          insets.bottom / vertical,
        );

        return FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.topLeft,
          child: SizedBox.fromSize(
            size: size,
            child: MediaQuery(
              data: media.copyWith(
                size: size,
                devicePixelRatio: media.devicePixelRatio * horizontal,
                textScaler: TextScaler.noScaling,
                padding: toLayoutInsets(media.padding),
                viewPadding: toLayoutInsets(media.viewPadding),
                viewInsets: toLayoutInsets(media.viewInsets),
                systemGestureInsets: toLayoutInsets(media.systemGestureInsets),
                gestureSettings: DeviceGestureSettings(
                  touchSlop: switch (media.gestureSettings.touchSlop) {
                    final slop? => slop / horizontal,
                    null => null,
                  },
                ),
                displayFeatures: [
                  for (final feature in media.displayFeatures)
                    ui.DisplayFeature(
                      bounds: Rect.fromLTRB(
                        feature.bounds.left / horizontal,
                        feature.bounds.top / vertical,
                        feature.bounds.right / horizontal,
                        feature.bounds.bottom / vertical,
                      ),
                      type: feature.type,
                      state: feature.state,
                    ),
                ],
              ),
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}

double _layoutExtent(double extent, double scale) {
  final value = extent / scale;
  final integral = value.roundToDouble();
  return (value - integral).abs() < precisionErrorTolerance ? integral : value;
}
