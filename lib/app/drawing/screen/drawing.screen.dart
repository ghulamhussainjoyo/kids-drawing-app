import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:kids_drawing_flutter/app/drawing/metrics/tools.panel.metrics.dart';
import 'package:provider/provider.dart';
import 'package:kids_drawing_flutter/core/ui/theme/app.colors.dart';
import 'package:kids_drawing_flutter/app/drawing/screen/complete.screen.dart';
import 'package:kids_drawing_flutter/app/drawing/screen/erase.confirm.screen.dart';
import 'package:kids_drawing_flutter/app/drawing/widgets/actions/drawing.canvas.actions.dart';
import 'package:kids_drawing_flutter/app/drawing/widgets/controller/controller.tools.dart';
import 'package:kids_drawing_flutter/app/drawing/widgets/tools/drawing.tools.dart';
import 'package:kids_drawing_flutter/app/drawing/widgets/canva/workspace.canvas.dart';
import 'package:kids_drawing_flutter/state/drawing/drawing.view-model.dart';
import 'package:native_device_orientation/native_device_orientation.dart';

class DrawingScreen extends StatefulWidget {
  const DrawingScreen({super.key});

  @override
  State<DrawingScreen> createState() => _DrawingScreen();
}

class _DrawingScreen extends State<DrawingScreen> with WidgetsBindingObserver {
  static const int canvasFlex = 13;
  static const int controllerFlex = 4;

  void openEraseConfirm(DrawingViewModel viewModel) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => EraseConfirmScreen(viewModel: viewModel),
      ),
    );
  }

  Future<void> openComplete(DrawingViewModel viewModel) async {
    await viewModel.flushSave();
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (context) => CompleteScreen(viewModel: viewModel),
      ),
    );
  }

  List<double> getInsets(BuildContext context) {
    final orientation = NativeDeviceOrientationReader.orientation(context);
    final landscapeRight = NativeDeviceOrientation.landscapeRight;
    final notchOnRight = orientation == landscapeRight;
    final toolsFlex = 2.0;
    final rightInsets = MediaQuery.viewPaddingOf(context).right * 0.7;
    final notchInset = notchOnRight ? rightInsets : 0.0;
    return [toolsFlex, notchInset];
  }

  Rect getPageRect(BoxConstraints constraints) {
    final side = math.min(constraints.maxWidth, constraints.maxHeight);
    final x = (constraints.maxWidth - side) / 2;
    final y = (constraints.maxHeight - side) / 2;
    final pageRect = Rect.fromLTWH(x, y, side, side);
    return pageRect;
  }

  Future<void> flushAndPop(DrawingViewModel viewModel) async {
    await viewModel.flushSave();
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop();
  }

  bool isCanvasReady(DrawingViewModel viewModel) {
    if (!viewModel.hasOpenedArtwork || viewModel.layerManager == null) {
      return false;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isAppPaused = state == AppLifecycleState.paused;
    final isAppInactive = state == AppLifecycleState.inactive;
    final isAppDetached = state == AppLifecycleState.detached;
    if (isAppInactive || isAppPaused || isAppDetached) {
      final viewModel = Provider.of<DrawingViewModel>(context, listen: false);
      viewModel.flushSave();
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = Provider.of<DrawingViewModel>(context, listen: false);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) {
          return;
        }
        await flushAndPop(viewModel);
      },
      child: NativeDeviceOrientationReader(
        builder: (context) {
          final metrics = ToolsPanelMetrics.of(context);
          return CupertinoPageScaffold(
            backgroundColor: AppColors.pageBackground,
            child: ListenableBuilder(
              listenable: viewModel,
              builder: (context, child) {
                if (!isCanvasReady(viewModel)) {
                  return const Center(child: CupertinoActivityIndicator());
                }
                return ValueListenableBuilder<bool>(
                  valueListenable: viewModel.isDrawing,
                  builder: (context, drawing, _) => Row(
                    children: [
                      Flexible(
                        flex: controllerFlex,
                        fit: FlexFit.tight,
                        child: IgnorePointer(
                          ignoring: drawing,
                          child: ControllerTools(
                            density: viewModel.density,
                            brushColor: viewModel.sliderPreviewColor,
                            onDensityChanged: viewModel.setDensity,
                            selectedCategoryImage: viewModel.categoryImage,
                            onBack: () => flushAndPop(viewModel),
                            onEraser: () => openEraseConfirm(viewModel),
                            onUndo: viewModel.canUndo ? viewModel.undo : null,
                            onRedo: viewModel.canRedo ? viewModel.redo : null,
                          ),
                        ),
                      ),

                      Flexible(
                        flex: canvasFlex,
                        fit: FlexFit.tight,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: 16,
                            horizontal: 16,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    return WorkspaceCanvas(
                                      viewModel: viewModel,
                                      pageRect: getPageRect(constraints),
                                    );
                                  },
                                ),
                              ),
                              SizedBox(width: 8),

                              DrawingCanvasActions(
                                hasPaint: viewModel.strokes.isNotEmpty,
                                clipToRegions: viewModel.clipToRegions,
                                onComplete: () => openComplete(viewModel),
                                onToggleClip: viewModel.toggleClipToRegions,
                              ),
                            ],
                          ),
                        ),
                      ),
                      IgnorePointer(
                        ignoring: drawing,
                        child: DrawingTools(
                          metrics: metrics,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
