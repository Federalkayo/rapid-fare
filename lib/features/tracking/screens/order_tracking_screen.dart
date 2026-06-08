import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';

// ── Order status steps ─────────────────────────────────────────────────────────
enum _OrderStep { placed, preparing, onTheWay, delivered }

// Simulates live status — in production read from Firestore /orders/{id}
final _orderStepProvider = StateProvider<_OrderStep>(
    (ref) => _OrderStep.onTheWay);

// Simulates countdown — in production derive from estimated arrival timestamp
final _minutesAwayProvider =
    StateProvider<int>((ref) => 12);

// ── Screen ─────────────────────────────────────────────────────────────────────
class OrderTrackingScreen extends ConsumerStatefulWidget {
  const OrderTrackingScreen({super.key});

  @override
  ConsumerState<OrderTrackingScreen> createState() =>
      _OrderTrackingScreenState();
}

class _OrderTrackingScreenState
    extends ConsumerState<OrderTrackingScreen>
    with SingleTickerProviderStateMixin {

  // Rider dot pulse animation
  late final AnimationController _pulseController;
  late final Animation<double>    _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.9, end: 1.1)
        .animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Column(
        children: [
          // ── App bar ──────────────────────────────────────────────
          SafeArea(
            bottom: false,
            child: _AppBar(),
          ),

          // ── Scrollable body ──────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Map area
                  _MapArea(pulseAnim: _pulseAnim),

                  // Bottom sheet content
                  _TrackingSheet(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── App bar ────────────────────────────────────────────────────────────────────
class _AppBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceSm,
        vertical: AppTheme.spaceXs,
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            color: AppTheme.onSurface,
            onPressed: () => context.go(AppRoutes.home),
          ),
          Text(
            'Crave',
            style: AppTheme.headlineLgMobile.copyWith(
              color: AppTheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          const Icon(Icons.notifications_outlined,
              color: AppTheme.primary, size: 24),
          const SizedBox(width: AppTheme.spaceMd),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.secondaryContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person_rounded,
                size: 20,
                color: AppTheme.onSecondaryContainer),
          ),
          const SizedBox(width: AppTheme.spaceSm),
        ],
      ),
    );
  }
}

// ── Map area (static placeholder — swap for google_maps_flutter later) ─────────
class _MapArea extends ConsumerWidget {
  final Animation<double> pulseAnim;
  const _MapArea({required this.pulseAnim});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final minutes = ref.watch(_minutesAwayProvider);

    return SizedBox(
      height: 380,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Map background — grid pattern to suggest a map
          CustomPaint(painter: _MapGridPainter()),

          // Rider dot in the centre
          Center(
            child: ScaleTransition(
              scale: pulseAnim,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      shape: BoxShape.circle,
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x44A04100),
                            blurRadius: 12,
                            offset: Offset(0, 4)),
                      ],
                    ),
                    child: const Icon(
                        Icons.directions_bike_rounded,
                        color: AppTheme.onPrimary,
                        size: 24),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.onSurface,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text('Driver',
                        style: AppTheme.labelSm.copyWith(
                          color: AppTheme.background,
                          letterSpacing: 0.8,
                        )),
                  ),
                ],
              ),
            ),
          ),

          // Home pin — top right quadrant
          Positioned(
            top: 90,
            right: 80,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppTheme.onSurface,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.home_rounded,
                  color: AppTheme.background, size: 18),
            ),
          ),

          // ETA card pinned at the bottom of the map
          Positioned(
            bottom: AppTheme.spaceMd,
            left: AppTheme.marginMobile,
            right: AppTheme.marginMobile,
            child: _EtaCard(minutes: minutes),
          ),
        ],
      ),
    );
  }
}

// ── Simple grid CustomPainter (replaces real map) ─────────────────────────────
class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFFE8EBF0);
    canvas.drawRect(Offset.zero & size, bg);

    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 6;

    // Horizontal roads
    for (double y = 40; y < size.height; y += 60) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), road);
    }
    // Vertical roads
    for (double x = 40; x < size.width; x += 80) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), road);
    }

    // Park/block fills
    final block = Paint()..color = const Color(0xFFD4E8C4);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(120, 80, 80, 60),
            const Radius.circular(4)),
        block);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(240, 160, 60, 80),
            const Radius.circular(4)),
        block);
  }

  @override
  bool shouldRepaint(_MapGridPainter old) => false;
}

// ── ETA card ───────────────────────────────────────────────────────────────────
class _EtaCard extends StatelessWidget {
  final int minutes;
  const _EtaCard({required this.minutes});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: AppTheme.spaceSm + 2,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(230),
        borderRadius:
            BorderRadius.circular(AppTheme.radiusLg),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Estimated Arrival',
                style: AppTheme.labelSm.copyWith(
                  color: AppTheme.onSurfaceVariant,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '12:45 PM',
                style: AppTheme.headlineLgMobile.copyWith(
                    color: AppTheme.primary),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$minutes mins away',
                style: AppTheme.titleMd
                    .copyWith(color: AppTheme.onSurface),
              ),
              Text(
                'Rapid Fare Delivery',
                style: AppTheme.labelSm.copyWith(
                    color: AppTheme.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Bottom tracking sheet ──────────────────────────────────────────────────────
class _TrackingSheet extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final step = ref.watch(_orderStepProvider);

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
              color: Color(0x12000000),
              blurRadius: 16,
              offset: Offset(0, -4)),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(
        AppTheme.marginMobile,
        AppTheme.spaceLg,
        AppTheme.marginMobile,
        AppTheme.spaceLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Driver card
          _DriverCard(),

          const SizedBox(height: AppTheme.spaceXl),

          // Order steps
          _OrderSteps(currentStep: step),

          const SizedBox(height: AppTheme.spaceXl),

          // Order info grid
          _OrderInfoGrid(),

          const SizedBox(height: AppTheme.spaceLg),

          // Back to home button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () => context.go(AppRoutes.home),
              child: const Text('Back to Home'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Driver card ────────────────────────────────────────────────────────────────
class _DriverCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLow,
        borderRadius:
            BorderRadius.circular(AppTheme.radiusLg),
      ),
      child: Row(
        children: [
          // Avatar with verified badge
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppTheme.secondaryContainer,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Colors.white, width: 2),
                ),
                child: const Center(
                  child: Text('MC',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: AppTheme.onSecondaryContainer)),
                ),
              ),
              Positioned(
                bottom: -2,
                right: -2,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: AppTheme.tertiaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.verified_rounded,
                      size: 13, color: AppTheme.onPrimary),
                ),
              ),
            ],
          ),

          const SizedBox(width: AppTheme.spaceMd),

          // Name + rating
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Marcus Chen',
                    style: AppTheme.titleMd
                        .copyWith(color: AppTheme.onSurface)),
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        size: 14, color: AppTheme.primary),
                    const SizedBox(width: 3),
                    Text('4.9',
                        style: AppTheme.labelLg
                            .copyWith(color: AppTheme.primary)),
                    Text(' • Honda Ruckus (White)',
                        style: AppTheme.labelSm
                            .copyWith(
                                color:
                                    AppTheme.onSurfaceVariant)),
                  ],
                ),
              ],
            ),
          ),

          // Contact button
          GestureDetector(
            onTap: () {},
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spaceMd,
                  vertical: AppTheme.spaceXs + 2),
              decoration: BoxDecoration(
                color: AppTheme.primaryContainer,
                borderRadius: BorderRadius.circular(
                    AppTheme.radiusFull),
              ),
              child: Text('Contact',
                  style: AppTheme.labelLg
                      .copyWith(color: AppTheme.onPrimary)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Order progress steps ───────────────────────────────────────────────────────
class _OrderSteps extends StatelessWidget {
  final _OrderStep currentStep;
  const _OrderSteps({required this.currentStep});

  static const _steps = [
    _StepData(
      icon:     Icons.check_circle_outline_rounded,
      label:    'Order Placed',
      subtitle: '12:15 PM',
      step:     _OrderStep.placed,
    ),
    _StepData(
      icon:     Icons.restaurant_rounded,
      label:    'Preparing your meal',
      subtitle: 'Burger Bistro is finishing up',
      step:     _OrderStep.preparing,
    ),
    _StepData(
      icon:     Icons.delivery_dining_rounded,
      label:    'On the Way',
      subtitle: 'Driver is 2.4 miles away',
      step:     _OrderStep.onTheWay,
    ),
    _StepData(
      icon:     Icons.home_rounded,
      label:    'Delivered',
      subtitle: 'Estimated 12:45 PM',
      step:     _OrderStep.delivered,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(_steps.length, (i) {
        final s        = _steps[i];
        final isDone   = s.step.index < currentStep.index;
        final isActive = s.step == currentStep;
        final isLast   = i == _steps.length - 1;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Timeline column
              SizedBox(
                width: 28,
                child: Column(
                  children: [
                    // Step dot
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: isDone
                            ? AppTheme.tertiary
                            : isActive
                                ? AppTheme.primary
                                : AppTheme.surfaceContainerHigh,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isDone ? Icons.check_rounded : s.icon,
                        size: 14,
                        color: (isDone || isActive)
                            ? AppTheme.onPrimary
                            : AppTheme.onSurfaceVariant,
                      ),
                    ),

                    // Connecting line
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: isDone
                              ? AppTheme.tertiary
                                  .withAlpha(76)
                              : AppTheme.surfaceContainerHigh,
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(width: AppTheme.spaceMd),

              // Step text
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                      bottom: isLast ? 0 : AppTheme.spaceLg),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.label,
                        style: AppTheme.titleMd.copyWith(
                          color: isActive
                              ? AppTheme.onSurface
                              : isDone
                                  ? AppTheme.onSurfaceVariant
                                  : AppTheme.onSurfaceVariant,
                          fontWeight: isActive
                              ? FontWeight.w700
                              : FontWeight.w400,
                          decoration: isDone
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.subtitle,
                        style: AppTheme.labelSm.copyWith(
                          color: isActive
                              ? AppTheme.primary
                              : AppTheme.onSurfaceVariant,
                          fontWeight: isActive
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _StepData {
  final IconData    icon;
  final String      label;
  final String      subtitle;
  final _OrderStep  step;
  const _StepData(
      {required this.icon,
      required this.label,
      required this.subtitle,
      required this.step});
}

// ── Order info grid ────────────────────────────────────────────────────────────
class _OrderInfoGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _InfoCard(
              label: 'Order ID', value: '#RF-88219'),
        ),
        const SizedBox(width: AppTheme.gutterMobile),
        Expanded(
          child:
              _InfoCard(label: 'Items', value: '3 Items'),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String label;
  final String value;
  const _InfoCard(
      {required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLow,
        borderRadius:
            BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(
            color: AppTheme.outlineVariant.withAlpha(76)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: AppTheme.labelSm.copyWith(
              color: AppTheme.onSurfaceVariant,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          Text(value,
              style: AppTheme.titleMd
                  .copyWith(color: AppTheme.onSurface)),
        ],
      ),
    );
  }
}