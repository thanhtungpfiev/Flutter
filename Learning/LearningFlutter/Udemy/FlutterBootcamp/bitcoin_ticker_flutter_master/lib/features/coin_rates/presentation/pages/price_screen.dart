import 'dart:async';
import 'dart:math';

import 'package:bitcoin_ticker/core/ui/dracula_colors.dart';
import 'package:bitcoin_ticker/core/utils/gmt_offset.dart';
import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/load_time_formatter.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/price_formatter.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/bottom_bar.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/currency_panel.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
import 'package:bitcoin_ticker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/console_level_panel.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/settings_button.dart';
import 'package:bitcoin_ticker/features/settings/presentation/widgets/settings_panel.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PriceScreen extends StatefulWidget {
  const PriceScreen({
    super.key,
    this.gmtOffsetAt = machineGmtOffsetAt,
    this.hasConsole = false,
  });

  /// The machine's time zone, injected so tests can fix it.
  final Duration Function(DateTime time) gmtOffsetAt;

  /// Whether the log has a console, which a release build has not (F16). Not
  /// read from [SettingsCubit]: that would create it on a key that does
  /// nothing, and it would write lines about its state from then on.
  final bool hasConsole;

  @override
  State<PriceScreen> createState() => _PriceScreenState();
}

/// The panels that lie in the middle of the window.
enum _SettingsSheet { settings, consoleLevel }

class _PriceScreenState extends State<PriceScreen> {
  final _currencyFocus = FocusNode();
  final _refreshFocus = FocusNode();
  final _retryFocus = FocusNode();
  final _gearFocus = FocusNode();

  /// The one of the two settings panels that is open.
  _SettingsSheet? _sheet;

  /// The control that lost the focus to the load running now.
  FocusNode? _focusAfterLoad;

  /// Whether the user moved the focus of the screen since a load took it:
  /// only then is a focus on the gear their doing.
  bool _movedSinceLock = false;

  /// Whether the currency panel is open is what this says, nothing else.
  final _panel = OverlayPortalController();

  /// Only then the currency button shows that it has the focus.
  bool _lastInputWasKey = false;

  /// The keys that use the screen; Alt+Tab is none of them.
  static final _screenKeys = {
    LogicalKeyboardKey.tab,
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.escape,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.pageUp,
    LogicalKeyboardKey.pageDown,
  };

  static final _traversalKeys = {
    LogicalKeyboardKey.tab,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
  };

  @override
  void initState() {
    super.initState();
    // Not `FocusManager.highlightMode`, which a mouse click leaves alone on
    // Windows.
    HardwareKeyboard.instance.addHandler(_onKey);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    _currencyFocus.dispose();
    _refreshFocus.dispose();
    _retryFocus.dispose();
    _gearFocus.dispose();
    super.dispose();
  }

  /// Never claims the key: it only watches.
  bool _onKey(KeyEvent event) {
    if (_screenKeys.contains(event.logicalKey)) _setLastInputWasKey(true);
    // Under the currency panel these keys move inside it, and the release of
    // one can come after the panel is closed.
    if (event is! KeyUpEvent &&
        !_panel.isShowing &&
        _traversalKeys.contains(event.logicalKey)) {
      _movedSinceLock = true;
    }
    final keyboard = HardwareKeyboard.instance;
    // A `KeyDownEvent` only: a held key repeats and would make the panel
    // flicker. Without Alt: AltGr arrives as Ctrl+Alt.
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.keyL &&
        keyboard.isControlPressed &&
        keyboard.isShiftPressed &&
        !keyboard.isAltPressed) {
      _toggleConsolePanel();
    }
    return false;
  }

  /// Ctrl+Shift+L, which does nothing in a release build (F16).
  void _toggleConsolePanel() {
    if (!widget.hasConsole) return;
    _setLastInputWasKey(true);
    if (_sheet == _SettingsSheet.consoleLevel) {
      _closeSheet();
    } else {
      _openSheet(_SettingsSheet.consoleLevel);
    }
  }

  /// One panel at a time. Opening one restarts no auto refresh and hides no
  /// error (F16).
  void _openSheet(_SettingsSheet sheet) {
    if (_panel.isShowing) _panel.hide();
    // The user went elsewhere: a load that ends must not take them back.
    _focusAfterLoad = null;
    // Before the panel is built, so it never shows the size of last time.
    if (sheet == _SettingsSheet.settings) {
      unawaited(context.read<SettingsCubit>().readLogSize());
    }
    setState(() => _sheet = sheet);
  }

  void _closeSheet() {
    setState(() => _sheet = null);
    _gearFocus.requestFocus();
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent) _setLastInputWasKey(false);
  }

  void _setLastInputWasKey(bool value) {
    if (value != _lastInputWasKey) setState(() => _lastInputWasKey = value);
  }

  void _openPanel() {
    // F8: no auto refresh while the user is choosing.
    context.read<CoinRatesCubit>().restartAutoRefresh();
    setState(_panel.show);
  }

  void _closePanel() {
    setState(_panel.hide);
    _currencyFocus.requestFocus();
  }

  void _pick(String code) {
    // An auto refresh can start under the open panel: the panel stays.
    if (context.read<CoinRatesCubit>().state is CoinRatesLoading) return;
    _closePanel();
    _fetch(code);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CoinRatesCubit, CoinRatesState>(
      listener: _onState,
      builder: (context, state) {
        final isLoading = state is CoinRatesLoading;
        final snapshot = state.snapshot;
        // F12: whether the latest load brought these prices.
        final isFresh = switch (state) {
          CoinRatesLoaded() => true,
          CoinRatesLoading(:final hasFreshPrices) => hasFreshPrices,
          _ => false,
        };
        final layout = _cardLayout(context);
        final isWide = layout == CryptoCardLayout.wide;
        final isSmall =
            layout == CryptoCardLayout.small ||
            layout == CryptoCardLayout.stacked;
        final margin = isWide ? 20.0 : 12.0;
        final screen = Scaffold(
          // The body reaches under the bar, and the Scaffold tells it, as
          // bottom padding, how much of it the bar and the error cover.
          extendBody: true,
          bottomNavigationBar: Padding(
            padding: EdgeInsets.fromLTRB(12, 0, 12, isWide ? 44 : 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: isWide ? 12 : 8,
              children: [
                // F8: a failed auto refresh is silent. F10: a new load
                // leaves this state, and the old error goes with it.
                if (state case CoinRatesError(
                  isSilent: false,
                  :final currency,
                  :final message,
                ))
                  // Under the open panel it keeps its place, so the cards keep
                  // their height.
                  ExcludeSemantics(
                    excluding: _panel.isShowing,
                    child: Visibility.maintain(
                      visible: !_panel.isShowing,
                      child: ErrorNotice(
                        message: message,
                        layout: layout,
                        retryFocus: _retryFocus,
                        onRetry: () => _fetch(currency),
                      ),
                    ),
                  ),
                OverlayPortal.overlayChildLayoutBuilder(
                  controller: _panel,
                  overlayChildBuilder: (context, info) {
                    final bar = MatrixUtils.transformRect(
                      info.childPaintTransform,
                      Offset.zero & info.childSize,
                    );
                    return Stack(
                      children: [
                        // Takes every click outside the panel, the button
                        // under it too: that one can only close.
                        // Not a ModalBarrier: that hides the bar from screen
                        // readers, and the panel hangs from the bar there.
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          excludeFromSemantics: true,
                          onTap: _closePanel,
                          onSecondaryTap: _closePanel,
                          onTertiaryTapUp: (_) => _closePanel(),
                        ),
                        Positioned.fill(
                          // The shadow of the panel would darken the bar.
                          child: ClipPath(
                            clipper: _AroundBar(bar),
                            child: Stack(
                              children: [
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom:
                                      info.overlaySize.height -
                                      bar.top +
                                      (isWide ? 12 : 8),
                                  child: Center(
                                    heightFactor: 1,
                                    child: CurrencyPanel(
                                      currency: state.currency,
                                      isLocked: isLoading,
                                      layout: layout,
                                      onPicked: _pick,
                                      onDismissed: _closePanel,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                  child: BottomBar(
                    currency: state.currency,
                    priceTime: snapshot == null
                        ? null
                        : formatPricesFrom(
                            snapshot.loadedAt,
                            gmtOffset: widget.gmtOffsetAt(snapshot.loadedAt),
                            twoLines: isSmall,
                          ),
                    isFresh: isFresh,
                    isLoading: isLoading,
                    layout: layout,
                    currencyFocus: _currencyFocus,
                    refreshFocus: _refreshFocus,
                    isPanelOpen: _panel.isShowing,
                    showsCurrencyRing: _lastInputWasKey,
                    // A screen reader can press the button under the panel.
                    onCurrencyPressed: _panel.isShowing
                        ? _closePanel
                        : _openPanel,
                    onRefresh: () => _fetch(state.currency),
                  ),
                ),
              ],
            ),
          ),
          body: Builder(
            builder: (context) {
              // What the bar and the error cover, plus a gap of 8.
              final glass = MediaQuery.paddingOf(context).bottom + 8;
              // In three columns the cards end 20 above the window and run
              // under the bar: 44 below it + 64 of bar - 20.
              const barOverlap = 88.0;
              // Fills the window; scrolls instead of overflowing when the
              // window is shorter.
              return CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    // No LayoutBuilder below here: the sliver asks for the
                    // natural height of its child, which it cannot give.
                    child: Padding(
                      // The top clears the gear: 12 or 8 below it.
                      padding: isWide
                          ? const EdgeInsets.fromLTRB(20, 76, 20, 20)
                          : EdgeInsets.fromLTRB(12, 64, 12, glass),
                      child: Flex(
                        direction: isWide ? Axis.horizontal : Axis.vertical,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: isWide ? 16 : 8,
                        children: [
                          for (final crypto in cryptoList)
                            Expanded(
                              child: CryptoCard(
                                cryptoCurrency: crypto,
                                price: _priceOf(state, crypto),
                                currency: state.currency,
                                layout: layout,
                                barOverlap: isWide ? barOverlap : 0,
                                // Only the error reaches higher than this: the
                                // screen then scrolls before it meets a text.
                                minSymbolHeight: isWide
                                    ? max(0, glass - 20 - barOverlap)
                                    : 0,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  // Three columns that scroll: room to bring the whole of the
                  // cards above the glass.
                  if (isWide)
                    SliverLayoutBuilder(
                      builder: (context, constraints) => SliverToBoxAdapter(
                        child: SizedBox(
                          height:
                              constraints.precedingScrollExtent >
                                  constraints.viewportMainAxisExtent
                              ? glass - 20
                              : 0,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        );
        // A Stack of its own, not an overlay or a route: the panels share the
        // focus and the shortcuts of this screen.
        return Stack(
          fit: StackFit.expand,
          children: [
            screen,
            // Pinned: the cards scroll under it when the window is too low.
            Positioned(
              top: margin,
              right: margin,
              child: SettingsButton(
                focusNode: _gearFocus,
                showsRing: _lastInputWasKey,
                onPressed: () => _openSheet(_SettingsSheet.settings),
              ),
            ),
            if (_sheet case final sheet?) ...[
              // Every click outside, of any mouse button, only closes. It also
              // dims all that is under the panel, the gear too (F18): one
              // layer for both panels, with no animation.
              ModalBarrier(
                color: DraculaColors.backgroundDarker.withValues(alpha: 0.6),
                onDismiss: _closeSheet,
              ),
              Center(
                child: switch (sheet) {
                  _SettingsSheet.settings => SettingsPanel(
                    isSmall: isSmall,
                    showsRing: _lastInputWasKey,
                    onClosed: _closeSheet,
                  ),
                  _SettingsSheet.consoleLevel => ConsoleLevelPanel(
                    isSmall: isSmall,
                    showsRing: _lastInputWasKey,
                    onClosed: _closeSheet,
                  ),
                },
              ),
            ],
          ],
        );
      },
    );
  }

  /// A load locks the controls, which drops the focus; give it back when the
  /// load ends, unless the user went elsewhere meanwhile.
  void _onState(BuildContext context, CoinRatesState state) {
    if (state is CoinRatesLoading) {
      // Not `hasFocus`, which is false for every control while the window is
      // in the background.
      final focused = FocusScope.of(this.context).focusedChild;
      if (_focusAfterLoad == null) _movedSinceLock = false;
      // `??=`: a load emits Loading again when the saved prices arrive.
      _focusAfterLoad ??= _panel.isShowing || focused == _currencyFocus
          ? _currencyFocus
          // Retry goes away with the error, so Refresh stands in for it.
          : focused == _refreshFocus || focused == _retryFocus
          ? _refreshFocus
          : null;
      // Flutter hands the focus of a button being locked to the one focused
      // before it, which would look like the user went there.
      if (!_panel.isShowing &&
          (focused == _currencyFocus ||
              focused == _refreshFocus ||
              focused == _retryFocus)) {
        focused!.unfocus();
      }
      return;
    }
    final node = _focusAfterLoad;
    _focusAfterLoad = null;
    if (node != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final focused = FocusScope.of(this.context).focusedChild;
        // The gear is never locked, so Flutter hands it the focus of a locked
        // button when it cannot drop it, as in a window in the background.
        if (focused == null || (focused == _gearFocus && !_movedSinceLock)) {
          node.requestFocus();
        }
      });
    }
    // Flutter ignores `liveRegion` on Windows, so the error is announced.
    if (state case CoinRatesError(isSilent: false, :final message)) {
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          message,
          TextDirection.ltr,
        ),
      );
    }
  }

  /// The widths are sums of measured parts, `S(x)` being `x` at the Windows
  /// text size:
  ///
  /// * three columns, from `212 + S(948)`: margins, gaps and card padding,
  ///   plus three of the longest price at 50 px;
  /// * small price, below `230 + S(310)`: margins, padding and the gap between
  ///   the two blocks of a row, plus `Ethereum` and the longest price at 36 px;
  /// * stacked card, below `72 + S(238)`: 24 of margins, 36 of padding and 12
  ///   between the blocks, plus `Ethereum` and the longest price at 26 px.
  CryptoCardLayout _cardLayout(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final textScaler = MediaQuery.textScalerOf(context);
    if (width >= 212 + textScaler.scale(948)) return CryptoCardLayout.wide;
    if (width < 72 + textScaler.scale(238)) return CryptoCardLayout.stacked;
    if (width < 230 + textScaler.scale(310)) return CryptoCardLayout.small;
    return CryptoCardLayout.medium;
  }

  void _fetch(String currency) =>
      context.read<CoinRatesCubit>().fetchRates(currency);

  String _priceOf(CoinRatesState state, String crypto) {
    final snapshot = state.snapshot;
    if (snapshot == null) return '?';
    final rate = snapshot.rates.firstWhere((rate) => rate.crypto == crypto);
    return formatPrice(rate.rate, state.currency);
  }
}

/// Everything but the shape of the bottom bar.
class _AroundBar extends CustomClipper<Path> {
  const _AroundBar(this.bar);

  final Rect bar;

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRRect(RRect.fromRectAndRadius(bar, const Radius.circular(32)));

  @override
  bool shouldReclip(_AroundBar oldClipper) => bar != oldClipper.bar;
}
