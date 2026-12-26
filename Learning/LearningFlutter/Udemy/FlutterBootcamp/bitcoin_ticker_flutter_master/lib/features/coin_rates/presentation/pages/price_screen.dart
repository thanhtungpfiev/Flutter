import 'dart:async';
import 'dart:math';

import 'package:bitcoin_ticker/features/coin_rates/domain/constants/coin_constants.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/cubit/coin_rates_cubit.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/load_time_formatter.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/formatters/price_formatter.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/bottom_bar.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/crypto_card.dart';
import 'package:bitcoin_ticker/features/coin_rates/presentation/widgets/error_notice.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class PriceScreen extends StatefulWidget {
  const PriceScreen({super.key, this.gmtOffsetAt = machineGmtOffsetAt});

  /// The machine's time zone, injected so tests can fix it.
  final Duration Function(DateTime time) gmtOffsetAt;

  @override
  State<PriceScreen> createState() => _PriceScreenState();
}

class _PriceScreenState extends State<PriceScreen> {
  final _currencyFocus = FocusNode();
  final _refreshFocus = FocusNode();
  final _retryFocus = FocusNode();

  /// The control that lost the focus to the load running now.
  FocusNode? _focusAfterLoad;

  @override
  void dispose() {
    _currencyFocus.dispose();
    _refreshFocus.dispose();
    _retryFocus.dispose();
    super.dispose();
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
        return Scaffold(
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
                  ErrorNotice(
                    message: message,
                    layout: layout,
                    retryFocus: _retryFocus,
                    onRetry: () => _fetch(currency),
                  ),
                BottomBar(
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
                  onCurrencyPicked: _fetch,
                  // F8: no auto refresh while the user is choosing; a pick
                  // made during a load is dropped.
                  onCurrencyListOpened: () =>
                      context.read<CoinRatesCubit>().restartAutoRefresh(),
                  onRefresh: () => _fetch(state.currency),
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
                      padding: isWide
                          ? const EdgeInsets.all(20)
                          : EdgeInsets.fromLTRB(12, 12, 12, glass),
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
      },
    );
  }

  /// A load locks the controls, which drops the focus; give it back when the
  /// load ends, unless the user went elsewhere meanwhile.
  void _onState(BuildContext context, CoinRatesState state) {
    if (state is CoinRatesLoading) {
      // `??=`: a load emits Loading again when the saved prices arrive.
      _focusAfterLoad ??= _currencyFocus.hasFocus
          ? _currencyFocus
          // Retry goes away with the error, so Refresh stands in for it.
          : _refreshFocus.hasFocus || _retryFocus.hasFocus
          ? _refreshFocus
          : null;
      return;
    }
    final node = _focusAfterLoad;
    _focusAfterLoad = null;
    if (node != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && FocusScope.of(this.context).focusedChild == null) {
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
