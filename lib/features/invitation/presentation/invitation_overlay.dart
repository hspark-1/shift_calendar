// ignore_for_file: non_constant_identifier_names

import 'package:flutter/cupertino.dart';

import '../domain/invitation.dart';

/// Keeps invitation dialogs above the app's navigator, with their own history.
class InvitationOverlay extends StatefulWidget {
  const InvitationOverlay({super.key, required this.child});

  final Widget child;

  static InvitationOverlayState? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_InvitationOverlayScope>()
      ?.overlay;

  @override
  State<InvitationOverlay> createState() => InvitationOverlayState();
}

class InvitationOverlayState extends State<InvitationOverlay> {
  final _navigator_key = GlobalKey<NavigatorState>();
  Route<InvitationDetails>? _route;
  bool _app_can_handle_back = false;

  bool get canShow => _route == null && _navigator_key.currentState != null;

  Future<InvitationDetails?> show(
    CupertinoDialogRoute<InvitationDetails> route,
  ) async {
    assert(canShow);
    final navigator = _navigator_key.currentState!;
    final previous_focus = FocusManager.instance.primaryFocus;
    setState(() => _route = route);
    _notifyBackHandling();
    try {
      final result = await navigator.push(route);
      await route.completed;
      return result;
    } finally {
      if (mounted) {
        setState(() => _route = null);
        _notifyBackHandling();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted &&
              _route == null &&
              previous_focus?.context?.mounted == true) {
            previous_focus!.requestFocus();
          }
        });
      }
    }
  }

  Future<bool> handleBack() async {
    final route = _route;
    if (route == null) return false;
    if (route.isCurrent) await _navigator_key.currentState?.maybePop();
    return true;
  }

  void _notifyBackHandling() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        NavigationNotification(
          canHandlePop: _route != null || _app_can_handle_back,
        ).dispatch(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final showing = _route != null;
    return _InvitationOverlayScope(
      overlay: this,
      showing: showing,
      child: Stack(
        fit: StackFit.expand,
        children: [
          NotificationListener<NavigationNotification>(
            onNotification: (notification) {
              _app_can_handle_back = notification.canHandlePop;
              return showing;
            },
            child: ExcludeFocus(
              excluding: showing,
              child: ExcludeSemantics(excluding: showing, child: widget.child),
            ),
          ),
          NotificationListener<NavigationNotification>(
            onNotification: (_) => true,
            child: IgnorePointer(
              ignoring: !showing,
              child: HeroControllerScope.none(
                child: Navigator(
                  key: _navigator_key,
                  onGenerateRoute: (_) => PageRouteBuilder<void>(
                    opaque: false,
                    requestFocus: false,
                    transitionDuration: Duration.zero,
                    reverseTransitionDuration: Duration.zero,
                    pageBuilder: (_, _, _) => const SizedBox.shrink(),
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

class _InvitationOverlayScope extends InheritedWidget {
  const _InvitationOverlayScope({
    required this.overlay,
    required this.showing,
    required super.child,
  });

  final InvitationOverlayState overlay;
  final bool showing;

  @override
  bool updateShouldNotify(_InvitationOverlayScope oldWidget) =>
      showing != oldWidget.showing;
}
