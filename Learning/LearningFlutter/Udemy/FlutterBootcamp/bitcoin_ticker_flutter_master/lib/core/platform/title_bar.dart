import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps the title bar of Windows as dark or as light as the theme around it
/// (F14).
class TitleBarSync extends StatefulWidget {
  const TitleBarSync({super.key, required this.child});

  final Widget child;

  @override
  State<TitleBarSync> createState() => _TitleBarSyncState();
}

class _TitleBarSyncState extends State<TitleBarSync> {
  // The window listens on this name, in windows/runner/flutter_window.cpp.
  static const _channel = MethodChannel('bitcoin_ticker/title_bar');

  bool? _sentDark;

  // Runs before the first build, so the message of the first frame reaches the
  // window before it is shown.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark == _sentDark) return;
    _sentDark = dark;
    // A window that refuses or does not listen keeps the title bar Windows
    // draws: the user sees that, and there is nothing to do about it.
    // `.ignore()`, not `unawaited`, which would log it as an uncaught error.
    _channel.invokeMethod<void>('setDark', dark).ignore();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
