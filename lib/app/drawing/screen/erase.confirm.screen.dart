import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../../../core/engine/canvas.engine.dart';
import '../../../core/ui/theme/app.colors.dart';
import '../../../core/ui/theme/app.typography.dart';
import '../../../state/drawing/drawing.view-model.dart';
import '../widgets/canva/workspace.painter.dart';

import 'package:kids_drawing_flutter/core/ui/button/pill.button.dart';
import 'package:kids_drawing_flutter/core/ui/button/press.sound.dart';
import 'package:kids_drawing_flutter/state/setting/setting.view-model.dart';
import 'package:provider/provider.dart';

class EraseConfirmScreen extends StatelessWidget {
  const EraseConfirmScreen({super.key, required this.viewModel});

  final DrawingViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<SettingViewModel>();
    return CupertinoPageScaffold(
      backgroundColor: AppColors.pageBackground,
      child: SafeArea(
        child: Center(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxH = constraints.maxHeight;
              final maxW = constraints.maxWidth;
              final previewSide = math.min(maxH * 0.5, maxW * 0.4);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '🧹',
                    style: TextStyle(fontSize: 40),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    vm.t('drawing.erase_title'),
                    style: AppTypography.boldStyle(
                      fontSize: 22,
                      color: AppColors.purple,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _DrawingPreview(
                    viewModel: viewModel,
                    side: previewSide,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PillButton(
                        label: vm.t('drawing.erase_no'),
                        color: AppColors.lavender,
                        textColor: AppColors.purple,
                        sound: PressSound.exit,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 16),
                      PillButton(
                        label: vm.t('drawing.erase_yes'),
                        color: const Color(0xFFE53935),
                        textColor: const Color(0xFFFFFFFF),
                        sound: PressSound.exit,
                        onPressed: () {
                          viewModel.clearAll();
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DrawingPreview extends StatelessWidget {
  const _DrawingPreview({required this.viewModel, required this.side});

  final DrawingViewModel viewModel;
  final double side;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: side,
      height: side,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        size: Size(side, side),
        painter: WorkspacePainter(
          viewModel: viewModel,
          view: () => CanvasViewTransform(
            pageRect: Rect.fromLTWH(0, 0, side, side),
            artworkSize: viewModel.layerManager!.artwork.size,
          ),
          repaint: viewModel,
        ),
      ),
    );
  }
}
