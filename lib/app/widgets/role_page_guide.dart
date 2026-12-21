import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/app/router/routes.dart';
import 'package:manufex/app/theme/app_colors.dart';
import 'package:manufex/features/auth/domain/entities/user_role.dart';

enum CoachmarkTooltipPosition { auto, top, bottom }

class CoachmarkStep {
  const CoachmarkStep({
    required this.title,
    required this.body,
    this.key,
    this.tooltipPosition = CoachmarkTooltipPosition.auto,
    this.targetRadius = 12,
    this.targetPadding = 8,
    this.scrollAlignment = 0.4,
    this.onActivate,
  });

  /// Target widget key (anchor). Null = no spotlight cutout.
  final GlobalKey? key;
  final String title;
  final String body;
  final CoachmarkTooltipPosition tooltipPosition;
  final double targetRadius;
  final double targetPadding;

  /// Posisi target di viewport saat auto-scroll (0 = atas, 0.5 = tengah).
  final double scrollAlignment;

  /// Optional: aktifkan dulu fitur/target (mis. pindah tab) sebelum difokus.
  final Future<void> Function()? onActivate;
}

/// Button that launches a coachmark tour for a page/role.
class RolePageGuide extends StatelessWidget {
  const RolePageGuide({
    super.key,
    required this.role,
    required this.route,
    this.steps,
  });

  final UserRole role;
  final String route;
  final List<CoachmarkStep>? steps;

  @override
  Widget build(BuildContext context) {
    if (route == AppRoutes.dashboard) return const SizedBox.shrink();
    final text = AppStrings.of(context);
    final resolved =
        steps ??
        _defaultSteps(role: role, route: route, indonesian: text.indonesian);
    if (resolved.isEmpty) return const SizedBox.shrink();
    final button = FilledButton.tonalIcon(
      onPressed: () => CoachmarkTour.show(context, steps: resolved),
      style: const ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(0, 36)),
        padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      icon: const Icon(Icons.help_outline_rounded, size: 18),
      label: Text(text.indonesian ? 'Panduan' : 'Guide'),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth) return button;
        return Align(alignment: Alignment.centerLeft, child: button);
      },
    );
  }

  static List<CoachmarkStep> _defaultSteps({
    required UserRole role,
    required String route,
    required bool indonesian,
  }) {
    String t(String id, String en) => indonesian ? id : en;
    switch (route) {
      case AppRoutes.production:
        if (role == UserRole.operator) {
          return [
            CoachmarkStep(
              title: t('Pilih WO & kemasan', 'Select WO & packaging'),
              body: t(
                'Pilih work order dan packaging sebelum mulai scan.',
                'Choose work order and packaging before scanning.',
              ),
            ),
            CoachmarkStep(
              title: t('Scan produk', 'Scan product'),
              body: t(
                'Scan/tekan tambah untuk mengisi box sampai penuh.',
                'Scan/tap add to fill box until full.',
              ),
            ),
            CoachmarkStep(
              title: t('Printer', 'Printer'),
              body: t(
                'Sambungkan printer sebelum box penuh agar QR tercetak.',
                'Connect printer before box is full so QR is printed.',
              ),
            ),
            CoachmarkStep(
              title: t('Repack QC', 'QC Repack'),
              body: t(
                'Buka menu Repack untuk seal QR baru dari task disposisi QC.',
                'Open Repack menu to seal new QR from QC disposition tasks.',
              ),
            ),
          ];
        }
        return [
          CoachmarkStep(
            title: t('Pantau produksi', 'Monitor production'),
            body: t(
              'Pantau progres dan status produksi sesuai peran.',
              'Monitor production progress and status by role.',
            ),
          ),
        ];
      case AppRoutes.repack:
        return [
          CoachmarkStep(
            title: t('Pilih task OK', 'Select OK tasks'),
            body: t(
              'Centang task repack OK dari QC. Gabungkan sampai total 12 pcs.',
              'Check QC OK repack tasks. Combine until total is 12 pcs.',
            ),
          ),
          CoachmarkStep(
            title: t('Hubungkan printer', 'Connect printer'),
            body: t(
              'Pastikan printer terhubung sebelum seal QR baru.',
              'Make sure printer is connected before sealing new QR.',
            ),
          ),
          CoachmarkStep(
            title: t('Seal QR baru', 'Seal new QR'),
            body: t(
              'Tekan Seal QR Baru. Sistem membuat QR baru dan mencetak label.',
              'Press Seal New QR. System creates and prints a new QR label.',
            ),
          ),
          CoachmarkStep(
            title: t('Repair', 'Repair'),
            body: t(
              'Untuk task repair selesai, pilih task repair lalu seal sebagai In-Transit.',
              'For completed repair tasks, select repair task and seal as In-Transit.',
            ),
          ),
        ];
      case AppRoutes.quality:
        return [
          CoachmarkStep(
            title: t('Pilih box', 'Select box'),
            body: t(
              'Pilih box In-Transit dari antrean atau scan/input QR box.',
              'Select In-Transit box from queue or scan/enter QR.',
            ),
          ),
          CoachmarkStep(
            title: t('Inspeksi', 'Inspect'),
            body: t(
              'Isi sample/passed/rework/rejected lalu submit hasil QC.',
              'Fill sample/passed/rework/rejected then submit QC result.',
            ),
          ),
          CoachmarkStep(
            title: t('Observasi', 'Observation'),
            body: t(
              'Jika ada masalah, tandai box ke Observasi dan isi alasan.',
              'If there is an issue, mark box to Observation and fill reason.',
            ),
          ),
          CoachmarkStep(
            title: t('Disposisi', 'Disposition'),
            body: t(
              'Isi Qty OK/Rework/Reject lalu simpan untuk membuat task.',
              'Fill OK/Rework/Reject qty then save to create tasks.',
            ),
          ),
        ];
      case AppRoutes.warehouse:
        return [
          CoachmarkStep(
            title: t('Scan inbound', 'Scan inbound'),
            body: t(
              'Scan QR box receivable (In-Transit/QC-Passed).',
              'Scan receivable box QR (In-Transit/QC-Passed).',
            ),
          ),
          CoachmarkStep(
            title: t('Konfirmasi', 'Confirm'),
            body: t(
              'Periksa data lalu konfirmasi penerimaan.',
              'Check data then confirm receipt.',
            ),
          ),
          CoachmarkStep(
            title: t('Blokir QC', 'QC hold'),
            body: t(
              'Box Locked/Observation/Dispositioned tidak bisa diterima.',
              'Locked/Observation/Dispositioned boxes cannot be received.',
            ),
          ),
        ];
      case AppRoutes.catalog:
        return [
          CoachmarkStep(
            title: t('Master produk', 'Product master'),
            body: t(
              'Daftarkan/edit barcode dan produk. Ini sumber barcode resmi.',
              'Register/edit barcode and products. This is the official barcode source.',
            ),
          ),
          CoachmarkStep(
            title: t('Formula/BOM', 'Formula/BOM'),
            body: t(
              'Atur formula, item master, dan stok untuk kebutuhan MRP.',
              'Manage formula, item master, and stock for MRP needs.',
            ),
          ),
        ];
      case AppRoutes.inventory:
        return [
          CoachmarkStep(
            title: t('Stok item', 'Item stock'),
            body: t(
              'Update stok master item/BOM di sini.',
              'Update BOM/item master stock here.',
            ),
          ),
          CoachmarkStep(
            title: t('Dampak MRP', 'MRP impact'),
            body: t(
              'Perubahan stok dipakai saat MRP dihitung ulang.',
              'Stock changes are used when MRP is recalculated.',
            ),
          ),
        ];
      case AppRoutes.sales:
        return [
          CoachmarkStep(
            title: t('Buat SO', 'Create SO'),
            body: t(
              'Isi data buyer/produk/qty/harga lalu simpan.',
              'Fill buyer/product/qty/price then save.',
            ),
          ),
          CoachmarkStep(
            title: t('Pantau', 'Track'),
            body: t(
              'Pantau status SO sampai diproses PPIC.',
              'Track SO status until processed by PPIC.',
            ),
          ),
        ];
      case AppRoutes.ppic:
        return [
          CoachmarkStep(
            title: t('Pilih produk', 'Select product'),
            body: t(
              'Pilih produk dari katalog admin (barcode otomatis).',
              'Select product from admin catalog (barcode auto-filled).',
            ),
          ),
          CoachmarkStep(
            title: t('MRP', 'MRP'),
            body: t(
              'Jalankan MRP, buat PR jika bahan kurang.',
              'Run MRP, create PR if materials are short.',
            ),
          ),
          CoachmarkStep(
            title: t('WO', 'WO'),
            body: t(
              'Buat WO lalu release saat stok cukup.',
              'Create WO then release when stock is sufficient.',
            ),
          ),
        ];
      default:
        return [];
    }
  }
}

/// Reusable interactive spotlight coachmark tour overlay.
class CoachmarkTour extends StatefulWidget {
  const CoachmarkTour({
    super.key,
    required this.steps,
    this.onFinish,
    this.anchorContext,
  });

  final List<CoachmarkStep> steps;
  final VoidCallback? onFinish;

  /// Context tombol "Panduan" di halaman. Dipakai untuk menemukan scroll view
  /// ketika target belum ter-build (lazy list) sehingga harus di-reveal dulu.
  final BuildContext? anchorContext;

  static Future<void> show(
    BuildContext context, {
    required List<CoachmarkStep> steps,
  }) {
    final anchor = context;
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'coachmark-tour',
      barrierColor: Colors.transparent,
      pageBuilder: (dialogContext, a1, a2) => CoachmarkTour(
        steps: steps,
        anchorContext: anchor,
        onFinish: () => Navigator.of(dialogContext).pop(),
      ),
    );
  }

  @override
  State<CoachmarkTour> createState() => _CoachmarkTourState();
}

class _CoachmarkTourState extends State<CoachmarkTour>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  var _index = 0;
  var _transitionToken = 0;
  var _exiting = false;
  var _suppressTracking = false;

  Rect? _fromRect;
  Rect? _toRect;

  late final AnimationController _entrance;
  late final AnimationController _tooltip;
  late final AnimationController _morph;
  late final AnimationController _pulse;
  late final AnimationController _exit;

  late final Animation<double> _entranceEase;
  late final Animation<double> _tooltipEase;
  late final Animation<double> _morphEase;
  late final Listenable _animations;
  late final Ticker _ticker;

  CoachmarkStep get _step => widget.steps[_index];

  Rect? get _displayRect {
    final from = _fromRect;
    final to = _toRect;
    if (from == null && to == null) return null;
    if (from == null) return to;
    if (to == null) return from;
    return Rect.lerp(from, to, _morphEase.value);
  }

  double get _backdropAlpha => 0.72 * _entranceEase.value * (1 - _exit.value);

  double get _spotlightScale => 1.2 - 0.2 * _entranceEase.value;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _tooltip = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 120),
    );
    _morph = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
      value: 1,
    );
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _exit = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _entranceEase = CurvedAnimation(parent: _entrance, curve: Curves.easeOut);
    _tooltipEase = CurvedAnimation(parent: _tooltip, curve: Curves.easeOut);
    _morphEase = CurvedAnimation(
      parent: _morph,
      curve: const _BezierCurve(0.22, 1, 0.36, 1),
    );
    _animations = Listenable.merge([
      _entrance,
      _tooltip,
      _morph,
      _pulse,
      _exit,
    ]);

    final initial = _resolveRect(_step);
    _fromRect = initial;
    _toRect = initial;

    _ticker = createTicker(_onTick)..start();
    _entrance.forward();

    // Auto-focus target pertama (scroll ke elemen jika belum terlihat).
    unawaited(_focusTarget(_step, suppressTracking: false));

    final entranceToken = _transitionToken;
    Future<void>.delayed(const Duration(milliseconds: 100), () {
      if (!mounted || _exiting || _transitionToken != entranceToken) return;
      _tooltip.forward();
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _entrance.dispose();
    _tooltip.dispose();
    _morph.dispose();
    _pulse.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    // Rotasi/ubah ukuran: fokus ulang target aktif, lalu perbarui spotlight.
    _refreshTargetRect();
    unawaited(
      _focusTarget(_step, suppressTracking: false, duration: Duration.zero),
    );
  }

  void _onTick(Duration elapsed) => _refreshTargetRect();

  Rect? _rectOf(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return null;
    final offset = box.localToGlobal(Offset.zero);
    return offset & box.size;
  }

  Rect? _resolveRect(CoachmarkStep step) {
    final ctx = step.key?.currentContext;
    if (ctx == null) return null;
    return _rectOf(ctx);
  }

  Future<BuildContext?> _waitForTarget(GlobalKey? key) async {
    for (var i = 0; i < 20; i++) {
      final ctx = key?.currentContext;
      if (ctx != null && ctx.mounted) return ctx;
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    return key?.currentContext;
  }

  /// Yield long enough for a layout frame without starting the scroll from a
  /// post-frame callback (which prevents Scrollable.ensureVisible from ticking).
  Future<void> _nextFrame() =>
      Future<void>.delayed(const Duration(milliseconds: 16));

  ScrollableState? _findPageScrollable() {
    final anchor = widget.anchorContext;
    if (anchor == null || !anchor.mounted) return null;

    // 1) Target/guide sudah berada di dalam scrollable yang sama.
    final direct = Scrollable.maybeOf(anchor);
    if (direct != null) return direct;

    // 2) Target berada di scrollable sibling (layout produksi: guide di atas,
    //    ListView konten di bawah). Naik sampai batas route lalu cari turun.
    ScrollableState? found;
    bool isVertical(ScrollableState state) {
      final axis = state.position.axis;
      return axis == Axis.vertical;
    }

    ScrollableState? search(Element element) {
      ScrollableState? result;
      void visit(Element el) {
        if (result != null) return;
        if (el is StatefulElement && el.state is ScrollableState) {
          final state = el.state as ScrollableState;
          if (state.position.hasPixels && isVertical(state)) {
            result = state;
            return;
          }
        }
        el.visitChildren(visit);
      }

      visit(element);
      return result;
    }

    anchor.visitAncestorElements((element) {
      found ??= search(element);
      return found == null && element.widget is! Navigator;
    });
    return found;
  }

  /// Reveal target that may not be built yet (lazy sliver/list). Scrolls the
  /// page scrollable (found from the guide button context) until the target
  /// key exists in the tree.
  Future<BuildContext?> _revealTarget(CoachmarkStep step) async {
    final existing = await _waitForTarget(step.key);
    if (existing != null && existing.mounted) return existing;

    final scrollable = _findPageScrollable();
    if (scrollable == null) return null;
    final position = scrollable.position;
    if (!position.hasPixels || !position.hasContentDimensions) return null;

    Future<BuildContext?> scan(int direction) async {
      for (var i = 0; i < 40; i++) {
        final limit = direction > 0
            ? position.maxScrollExtent
            : position.minScrollExtent;
        final current = position.pixels;
        final atEdge = direction > 0
            ? current >= limit - 0.5
            : current <= limit + 0.5;
        if (atEdge) break;
        final next = (current + direction * position.viewportDimension * 0.75)
            .clamp(position.minScrollExtent, position.maxScrollExtent)
            .toDouble();
        position.jumpTo(next);
        await _nextFrame();
        final found = step.key?.currentContext;
        if (found != null && found.mounted) return found;
      }
      return null;
    }

    return await scan(1) ?? await scan(-1) ?? step.key?.currentContext;
  }

  /// Pastikan target aktif TERLIHAT sebelum spotlight ditampilkan.
  Future<void> _focusTarget(
    CoachmarkStep step, {
    required bool suppressTracking,
    Duration duration = const Duration(milliseconds: 300),
  }) async {
    if (step.key == null) return;
    final token = _transitionToken;

    final activate = step.onActivate;
    if (activate != null) {
      await activate();
      await _nextFrame();
    }

    var ctx = await _revealTarget(step);
    if (!mounted ||
        !context.mounted ||
        ctx == null ||
        !ctx.mounted ||
        token != _transitionToken) {
      return;
    }

    // Selalu sejajarkan target ke posisi yang diharapkan, walaupun sebagian
    // sudah terlihat. Ini yang membuat spotlight tidak "hilang" ketika target
    // berada di bawah/atas viewport (mis. kartu progres di lini produksi).
    if (Scrollable.maybeOf(ctx) != null) {
      await Scrollable.ensureVisible(
        ctx,
        alignment: step.scrollAlignment,
        duration: duration,
        curve: Curves.easeOut,
        alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
      );
      await _nextFrame();
      if (!mounted || token != _transitionToken) return;
      ctx = step.key?.currentContext;
      if (ctx == null || !ctx.mounted) {
        if (!suppressTracking) _refreshTargetRect();
        return;
      }

      // Jika layout berubah saat scroll (kartu membesar/kecil), snap lagi agar
      // target benar-benar berada di viewport.
      final rect = _rectOf(ctx);
      final size = MediaQuery.sizeOf(context);
      if (rect != null && (rect.bottom <= 0 || rect.top >= size.height)) {
        await Scrollable.ensureVisible(
          ctx,
          alignment: step.scrollAlignment,
          duration: Duration.zero,
          alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
        );
      }
    }
    if (!suppressTracking) _refreshTargetRect();
  }

  bool _rectEquals(Rect? a, Rect? b) {
    if (a == null || b == null) return a == b;
    return a.left == b.left &&
        a.top == b.top &&
        a.width == b.width &&
        a.height == b.height;
  }

  void _refreshTargetRect() {
    if (!mounted || _suppressTracking) return;
    final next = _resolveRect(_step);
    if (_rectEquals(next, _toRect)) return;
    final current = _displayRect;
    setState(() {
      if (_morph.isAnimating && next != null) {
        _fromRect = current;
        _toRect = next;
        _morph.forward(from: 0);
      } else {
        _fromRect = next;
        _toRect = next;
        _morph.value = 1;
      }
    });
  }

  Future<void> _goTo(int next) async {
    if (_exiting || next == _index) return;
    if (next < 0 || next >= widget.steps.length) return;
    final token = ++_transitionToken;

    // Old tooltip fades out fast before the next target card appears.
    await _tooltip.reverse();
    if (!mounted || token != _transitionToken || _exiting) return;

    final oldRect = _displayRect;

    // Auto-scroll/aktifkan target baru. Spotlight ditahan dulu agar tidak
    // ikut terseret saat halaman di-scroll.
    setState(() => _suppressTracking = true);
    await _focusTarget(widget.steps[next], suppressTracking: true);
    if (!mounted || token != _transitionToken || _exiting) {
      if (mounted) setState(() => _suppressTracking = false);
      return;
    }

    final newRect = _resolveRect(widget.steps[next]);
    setState(() {
      _index = next;
      _suppressTracking = false;
      if (oldRect != null && newRect != null) {
        _fromRect = oldRect;
        _toRect = newRect;
      } else {
        _fromRect = newRect;
        _toRect = newRect;
      }
    });
    if (oldRect != null && newRect != null) {
      _morph.forward(from: 0);
    } else {
      _morph.value = 1;
    }

    // Show new tooltip once the spotlight is almost at its destination.
    await Future<void>.delayed(const Duration(milliseconds: 260));
    if (!mounted || token != _transitionToken || _exiting) return;
    _tooltip.forward();
  }

  void _back() => _goTo(_index - 1);

  void _next() {
    if (_index >= widget.steps.length - 1) {
      _finish();
      return;
    }
    _goTo(_index + 1);
  }

  void _finish() {
    if (_exiting) return;
    _exiting = true;
    _transitionToken++;
    _exit.forward().then((_) {
      if (mounted) widget.onFinish?.call();
    });
  }

  Rect? _focusedRect(Rect? rect, double scale) {
    if (rect == null) return null;
    final scaled = Rect.fromCenter(
      center: rect.center,
      width: rect.width * scale,
      height: rect.height * scale,
    );
    return scaled.inflate(_step.targetPadding);
  }

  bool _shouldShowAbove({
    required Size size,
    required Rect? spotlight,
    required CoachmarkTooltipPosition position,
  }) {
    if (position == CoachmarkTooltipPosition.top) return true;
    if (position == CoachmarkTooltipPosition.bottom) return false;
    if (spotlight == null) return false;
    final spaceBelow = size.height - spotlight.bottom;
    final spaceAbove = spotlight.top;
    return spaceBelow < 230 && spaceAbove > spaceBelow;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animations,
      builder: (context, _) {
        final text = AppStrings.of(context);
        final size = MediaQuery.sizeOf(context);
        final focusRect = _focusedRect(_displayRect, _spotlightScale);
        final showAbove = _shouldShowAbove(
          size: size,
          spotlight: focusRect,
          position: _step.tooltipPosition,
        );

        final safe = MediaQuery.paddingOf(context);
        final tooltipWidth = (size.width - safe.left - safe.right - 32)
            .clamp(280.0, 420.0)
            .toDouble();
        final minLeft = 16.0 + safe.left;
        final maxLeft = size.width - tooltipWidth - 16 - safe.right;
        final rawLeft =
            (focusRect?.center.dx ?? size.width / 2) - tooltipWidth / 2;
        final tooltipLeft = maxLeft < minLeft
            ? minLeft
            : rawLeft.clamp(minLeft, maxLeft).toDouble();

        final maxArrowLeft = tooltipWidth - 32;
        final rawArrowLeft =
            (focusRect?.center.dx ?? tooltipLeft) - tooltipLeft - 10;
        final arrowLeft = maxArrowLeft < 12
            ? 12.0
            : rawArrowLeft.clamp(12.0, maxArrowLeft).toDouble();

        final tooltipProgress = _tooltipEase.value;
        final exitProgress = _exit.value;
        final slide =
            (1 - tooltipProgress) * (showAbove && focusRect != null ? -8 : 8);

        return Material(
          color: Colors.transparent,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {}, // consume taps outside the tooltip
                  child: CustomPaint(
                    painter: _SpotlightPainter(
                      target: focusRect,
                      backdropAlpha: _backdropAlpha,
                      pulseProgress: _pulse.value,
                      pulseActive: _entranceEase.value >= 1 && !_exiting,
                      exitProgress: exitProgress,
                      radius: _step.targetRadius + _step.targetPadding / 2,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: tooltipProgress * (1 - exitProgress),
                  child: IgnorePointer(
                    ignoring: tooltipProgress < 0.05 || _exiting,
                    child: Transform.translate(
                      offset: Offset(0, slide),
                      // Posisi dihitung dari ukuran kartu yang sebenarnya,
                      // bukan perkiraan, agar beak selalu menempel di target.
                      child: CustomSingleChildLayout(
                        delegate: _TooltipPositionDelegate(
                          focus: focusRect,
                          screen: size,
                          safe: safe,
                          width: tooltipWidth,
                          left: tooltipLeft,
                          preferAbove: showAbove,
                        ),
                        child: Transform.scale(
                          scale: 0.95 + 0.05 * tooltipProgress,
                          alignment: showAbove
                              ? Alignment.bottomCenter
                              : Alignment.topCenter,
                          child: _TooltipCard(
                            index: _index,
                            total: widget.steps.length,
                            title: _step.title,
                            description: _step.body,
                            isLast: _index == widget.steps.length - 1,
                            showAbove: showAbove && focusRect != null,
                            hasTarget: focusRect != null,
                            arrowLeft: arrowLeft,
                            onSkip: _finish,
                            onBack: _index == 0 ? null : _back,
                            onNext: _next,
                            indonesian: text.indonesian,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Menempatkan kartu tooltip berdasarkan ukuran aslinya. Perkiraan tinggi
/// kartu membuat jarak ke spotlight tidak konsisten (terlalu jauh/dekat) dan
/// beak tidak mengarah tepat ke target.
class _TooltipPositionDelegate extends SingleChildLayoutDelegate {
  const _TooltipPositionDelegate({
    required this.focus,
    required this.screen,
    required this.safe,
    required this.width,
    required this.left,
    required this.preferAbove,
  });

  final Rect? focus;
  final Size screen;
  final EdgeInsets safe;
  final double width;
  final double left;
  final bool preferAbove;

  static const gap = 12.0;
  static const margin = 16.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final maxH = constraints.maxHeight.isFinite
        ? constraints.maxHeight
        : screen.height;
    return BoxConstraints(
      minWidth: width,
      maxWidth: width,
      minHeight: 0,
      maxHeight: maxH,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final topBound = margin + safe.top;
    final bottomBound = size.height - margin - safe.bottom;
    final maxTop = (bottomBound - childSize.height).clamp(
      topBound,
      double.infinity,
    );

    final target = focus;
    if (target == null) {
      final top = (preferAbove ? maxTop : topBound)
          .clamp(topBound, maxTop)
          .toDouble();
      return Offset(left.isFinite ? left : margin, top);
    }

    final aboveTop = target.top - gap - childSize.height;
    final belowTop = target.bottom + gap;
    final fitsAbove = aboveTop >= topBound;
    final fitsBelow = belowTop + childSize.height <= bottomBound;

    double top;
    if (preferAbove && fitsAbove) {
      top = aboveTop;
    } else if (!preferAbove && fitsBelow) {
      top = belowTop;
    } else if (fitsAbove && !fitsBelow) {
      top = aboveTop;
    } else if (fitsBelow && !fitsAbove) {
      top = belowTop;
    } else {
      final spaceAbove = target.top - topBound;
      final spaceBelow = bottomBound - target.bottom;
      top = spaceAbove >= spaceBelow ? aboveTop : belowTop;
    }
    top = top.clamp(topBound, maxTop).toDouble();
    if (!top.isFinite) top = topBound;
    final dx = left.isFinite ? left : margin;
    return Offset(dx, top);
  }

  @override
  bool shouldRelayout(covariant _TooltipPositionDelegate old) {
    return old.focus != focus ||
        old.screen != screen ||
        old.safe != safe ||
        old.width != width ||
        old.left != left ||
        old.preferAbove != preferAbove;
  }
}

class _TooltipCard extends StatelessWidget {
  const _TooltipCard({
    required this.index,
    required this.total,
    required this.title,
    required this.description,
    required this.isLast,
    required this.showAbove,
    required this.hasTarget,
    required this.arrowLeft,
    required this.onSkip,
    required this.onBack,
    required this.onNext,
    required this.indonesian,
  });

  final int index;
  final int total;
  final String title;
  final String description;
  final bool isLast;
  final bool showAbove;
  final bool hasTarget;
  final double arrowLeft;
  final VoidCallback onSkip;
  final VoidCallback? onBack;
  final VoidCallback onNext;
  final bool indonesian;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StepBadge(index: index, total: total, indonesian: indonesian),
              const Spacer(),
              TextButton(
                onPressed: onSkip,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF6B7280),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(indonesian ? 'Lewati' : 'Skip'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 18,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF6B7280),
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8,
            children: [
              if (index > 0)
                OutlinedButton(
                  onPressed: onBack,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF374151),
                    side: const BorderSide(color: Color(0xFFD1D5DB)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(indonesian ? 'Sebelumnya' : 'Previous'),
                )
              else
                const SizedBox.shrink(),
              FilledButton(
                onPressed: onNext,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.indigo,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  isLast
                      ? (indonesian ? 'Selesai' : 'Done')
                      : (indonesian ? 'Lanjut' : 'Next'),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (!hasTarget) return card;

    final arrow = CustomPaint(
      size: const Size(20, 10),
      painter: _ArrowPainter(color: Colors.white, pointsUp: !showAbove),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showAbove) ...[
          card,
          Padding(
            padding: EdgeInsets.only(left: arrowLeft),
            child: arrow,
          ),
        ] else ...[
          Padding(
            padding: EdgeInsets.only(left: arrowLeft),
            child: arrow,
          ),
          card,
        ],
      ],
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({
    required this.index,
    required this.total,
    required this.indonesian,
  });

  final int index;
  final int total;
  final bool indonesian;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2FF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        indonesian ? '${index + 1} dari $total' : '${index + 1} of $total',
        style: const TextStyle(
          color: AppColors.indigo,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Cubic-bezier curve implemented locally so no dart:ui export is required.
class _BezierCurve extends Curve {
  const _BezierCurve(this.x1, this.y1, this.x2, this.y2);

  final double x1;
  final double y1;
  final double x2;
  final double y2;

  @override
  double transform(double t) {
    if (t <= 0 || t >= 1) return t;
    var low = 0.0;
    var high = 1.0;
    for (var i = 0; i < 24; i++) {
      final mid = (low + high) / 2;
      if (_sample(mid, x1, x2) < t) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return _sample((low + high) / 2, y1, y2);
  }

  static double _sample(double t, double p1, double p2) {
    final inv = 1 - t;
    return 3 * inv * inv * t * p1 + 3 * inv * t * t * p2 + t * t * t;
  }
}

class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({
    required this.target,
    required this.backdropAlpha,
    required this.pulseProgress,
    required this.pulseActive,
    required this.exitProgress,
    required this.radius,
  });

  final Rect? target;
  final double backdropAlpha;
  final double pulseProgress;
  final bool pulseActive;
  final double exitProgress;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final overlay = Path()..addRect(Offset.zero & size);
    final backdrop = Paint()
      ..color = Color.fromRGBO(0, 0, 0, backdropAlpha.clamp(0.0, 0.72));

    final rect = target;
    if (rect == null) {
      canvas.drawPath(overlay, backdrop);
      return;
    }

    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final cutout = Path()..addRRect(rrect);
    final combined = Path.combine(PathOperation.difference, overlay, cutout);
    canvas.drawPath(combined, backdrop);

    final fade = 1 - exitProgress;
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.9 * fade),
    );

    if (pulseActive) {
      final ring = rrect.inflate(pulseProgress * 14);
      canvas.drawRRect(
        ring,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white.withValues(
            alpha: (1 - pulseProgress) * 0.55 * fade,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter old) {
    return old.target != target ||
        old.backdropAlpha != backdropAlpha ||
        old.pulseProgress != pulseProgress ||
        old.pulseActive != pulseActive ||
        old.exitProgress != exitProgress ||
        old.radius != radius;
  }
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter({required this.color, required this.pointsUp});

  final Color color;
  final bool pointsUp;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path();
    if (pointsUp) {
      path.moveTo(0, size.height);
      path.lineTo(size.width / 2, 0);
      path.lineTo(size.width, size.height);
    } else {
      path.moveTo(0, 0);
      path.lineTo(size.width / 2, size.height);
      path.lineTo(size.width, 0);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter old) {
    return old.color != color || old.pointsUp != pointsUp;
  }
}
