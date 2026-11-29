import 'package:flutter/cupertino.dart';
import 'package:kids_drawing_flutter/app/genre/screen/genre.screen.dart';
import 'package:kids_drawing_flutter/core/ui/theme/app.colors.dart';
import 'package:kids_drawing_flutter/core/ui/theme/app.typography.dart';
import 'package:kids_drawing_flutter/state/splash/splash.view-model.dart';
import 'package:provider/provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  /// Kept from initState: context lookups are unsafe once the screen is
  /// being disposed.
  late final SplashViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = context.read<SplashViewModel>();
    _vm.addListener(_onStateChanged);
    _vm.initialize();
  }

  void _onStateChanged() {
    if (!mounted) return;
    if (!_vm.isReady) return;
    _vm.removeListener(_onStateChanged);
    Navigator.of(context).pushReplacement(
      CupertinoPageRoute(builder: (_) => const GenreScreen()),
    );
  }

  @override
  void dispose() {
    _vm.removeListener(_onStateChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.pageBackground,
      child: SafeArea(
        child: Consumer<SplashViewModel>(
          builder: (context, vm, _) => Column(
            children: [
              const Spacer(flex: 2),
              _buildMascot(context),
              const SizedBox(height: 24),
              Text(
                'Kids Drawing',
                style: AppTypography.boldStyle(
                  fontSize: 28,
                  color: AppColors.purple,
                ),
              ),
              const Spacer(),
              _buildProgress(context, vm),
              if (vm.showOfflineOption) _buildOfflineButton(context, vm),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMascot(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.3;
    return Image.asset(
      'assets/png/pupply-hand-raised-flipped.png',
      height: height,
      fit: BoxFit.contain,
    );
  }

  Widget _buildProgress(BuildContext context, SplashViewModel vm) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 10,
              child: Stack(
                children: [
                  Container(color: AppColors.lavender),
                  AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 300),
                    widthFactor: vm.progress.clamp(0.0, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.purple,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            vm.statusMessage.isNotEmpty
                ? '${(vm.progress * 100).toInt()}%  ${vm.statusMessage}'
                : '',
            style: AppTypography.semiBoldStyle(
              fontSize: 13,
              color: const Color(0xFF999999),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineButton(BuildContext context, SplashViewModel vm) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: vm.playOffline,
        child: Text(
          'Play Offline',
          style: AppTypography.semiBoldStyle(
            fontSize: 14,
            color: AppColors.purple,
          ),
        ),
      ),
    );
  }
}

class AnimatedFractionallySizedBox extends ImplicitlyAnimatedWidget {
  final double widthFactor;
  final Widget child;

  const AnimatedFractionallySizedBox({
    super.key,
    required super.duration,
    required this.widthFactor,
    required this.child,
  });

  @override
  AnimatedFractionallySizedBoxState createState() =>
      AnimatedFractionallySizedBoxState();
}

class AnimatedFractionallySizedBoxState
    extends AnimatedWidgetBaseState<AnimatedFractionallySizedBox> {
  Tween<double>? _widthFactor;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _widthFactor = visitor(
      _widthFactor,
      widget.widthFactor,
      (dynamic value) => Tween<double>(begin: value as double),
    ) as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: _widthFactor?.evaluate(animation) ?? widget.widthFactor,
      child: widget.child,
    );
  }
}
