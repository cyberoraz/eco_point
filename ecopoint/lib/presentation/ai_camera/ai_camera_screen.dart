import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/ai/ai_settings_store.dart';
import '../../core/di.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../common/widgets.dart';
import 'ai_camera_cubit.dart';
import 'ai_result_view.dart';
import 'ai_settings_sheet.dart';

/// AI Kamera sayfası: canlı kamera ile fotoğraf çeker, AI ile atıkları
/// tanır; doğada yok olma süresini ve çevresel zararını gösterir.
class AiCameraScreen extends StatelessWidget {
  const AiCameraScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AiCameraCubit(settings: sl<AiSettingsStore>()),
      child: const _AiCameraView(),
    );
  }
}

class _AiCameraView extends StatefulWidget {
  const _AiCameraView();

  @override
  State<_AiCameraView> createState() => _AiCameraViewState();
}

class _AiCameraViewState extends State<_AiCameraView>
    with WidgetsBindingObserver {
  late final AiSettingsStore _settings;

  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  int _cameraIndex = 0;
  int _initToken = 0;

  bool _initializing = true;
  bool _takingPicture = false;
  bool _flashOn = false;
  bool _settingsOpen = false;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    _settings = sl<AiSettingsStore>();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_initCamera());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _initToken++;
    _disposeController(_controller);
    _controller = null;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _releaseCamera();
    } else if (state == AppLifecycleState.resumed) {
      final status = context.read<AiCameraCubit>().state.status;
      if (status == AiCameraStatus.viewfinder && _controller == null) {
        unawaited(_initCamera());
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Kamera yönetimi
  // ---------------------------------------------------------------------------

  Future<void> _initCamera({int? cameraIndex}) async {
    final token = ++_initToken;
    final previous = _controller;
    _controller = null;
    _cameras = const [];
    _flashOn = false;
    await _disposeController(previous);
    if (!mounted || token != _initToken) return;

    setState(() {
      _initializing = true;
      _cameraError = null;
    });

    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (!mounted || token != _initToken) return;
      if (cameras.isEmpty) {
        setState(() {
          _initializing = false;
          _cameraError = tr('Cihazda kullanılabilir kamera bulunamadı.');
        });
        return;
      }

      final index = (cameraIndex ?? _cameraIndex).clamp(0, cameras.length - 1);
      controller = CameraController(
        cameras[index],
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      if (!mounted || token != _initToken) {
        unawaited(_disposeController(controller));
        return;
      }

      _cameras = cameras;
      _cameraIndex = index;
      _controller = controller;
      controller = null; // Artık state sahipleniyor.
      setState(() {
        _initializing = false;
        _cameraError = null;
      });
    } catch (error) {
      unawaited(_disposeController(controller));
      if (!mounted || token != _initToken) return;
      _controller = null;
      setState(() {
        _initializing = false;
        _cameraError = _cameraErrorMessage(error);
      });
    }
  }

  Future<void> _disposeController(CameraController? controller) async {
    if (controller == null) return;
    try {
      await controller.dispose();
    } catch (_) {
      // Kapatma hataları yok sayılır.
    }
  }

  void _releaseCamera() {
    _initToken++;
    final old = _controller;
    _controller = null;
    _cameras = const [];
    unawaited(_disposeController(old));
    if (mounted) {
      setState(() {
        _initializing = false;
        _takingPicture = false;
        _flashOn = false;
      });
    }
  }

  String _cameraErrorMessage(Object error) {
    if (error is CameraException) {
      final code = error.code.toLowerCase();
      if (code.contains('accessdenied') ||
          code.contains('denied') ||
          code.contains('restricted') ||
          code.contains('permission')) {
        return tr(
          'Kamera izni gerekli. Ayarlardan kamera iznini etkinleştirip tekrar dene.',
        );
      }
      if (code.contains('notfound') ||
          code.contains('nodevice') ||
          code.contains('nosensor')) {
        return tr('Cihazda kullanılabilir kamera bulunamadı.');
      }
    }
    return tr('Kamera başlatılamadı. Lütfen tekrar dene.');
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final next = !_flashOn;
    try {
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (!mounted) return;
      setState(() => _flashOn = next);
    } catch (_) {
      if (!mounted) return;
      showPointsSnack(
        context,
        message: tr('Fener bu cihazda kullanılamıyor.'),
        success: false,
      );
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _initializing || _takingPicture) return;
    final currentLens = _cameras[_cameraIndex].lensDirection;
    var next = (_cameraIndex + 1) % _cameras.length;
    for (var i = 0; i < _cameras.length; i++) {
      final candidate = (_cameraIndex + 1 + i) % _cameras.length;
      if (_cameras[candidate].lensDirection != currentLens) {
        next = candidate;
        break;
      }
    }
    await _initCamera(cameraIndex: next);
  }

  Future<void> _takePicture() async {
    if (_takingPicture) return;
    final cubit = context.read<AiCameraCubit>();
    if (cubit.state.isBusy) return;

    if (!_settings.settings.hasApiKey) {
      await _openSettings();
      return;
    }

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    setState(() => _takingPicture = true);
    try {
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        throw StateError('Fotoğraf boş.');
      }
      try {
        await controller.pausePreview();
      } catch (_) {
        // Önizleme duraklatılamazsa analiz yine de devam eder.
      }
      if (!mounted) return;
      setState(() => _takingPicture = false);
      await cubit.analyze(bytes);
    } catch (_) {
      if (!mounted) return;
      setState(() => _takingPicture = false);
      // Uygulama arka plana geçtiyse (kamera bırakıldıysa) hata gösterme.
      if (_controller != null) {
        showPointsSnack(
          context,
          message: tr('Fotoğraf çekilemedi. Lütfen tekrar dene.'),
          success: false,
        );
      }
    }
  }

  Future<void> _onRetake() async {
    final cubit = context.read<AiCameraCubit>();
    cubit.retake();
    final controller = _controller;
    if (controller != null && controller.value.isInitialized) {
      try {
        if (controller.value.isPreviewPaused) {
          await controller.resumePreview();
        }
        if (!mounted) return;
        setState(() {
          _cameraError = null;
          _initializing = false;
        });
        return;
      } catch (_) {
        // Aşağıda kamera yeniden başlatılır.
      }
    }
    if (mounted) {
      await _initCamera();
    }
  }

  Future<void> _openSettings() async {
    if (_settingsOpen) return;
    _settingsOpen = true;
    try {
      final saved = await showAiSettingsSheet(context, store: _settings);
      if (!mounted) return;
      setState(() {});
      if (saved == true) {
        showPointsSnack(context, message: tr('API anahtarı kaydedildi.'));
      }
    } finally {
      _settingsOpen = false;
    }
  }

  // ---------------------------------------------------------------------------
  // Görünüm
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AiCameraCubit, AiCameraState>(
      builder: (context, state) {
        switch (state.status) {
          case AiCameraStatus.viewfinder:
            return _buildViewfinder(context, state);
          case AiCameraStatus.analyzing:
            return _buildResultScaffold(AiAnalyzingView(state: state));
          case AiCameraStatus.success:
          case AiCameraStatus.failure:
            final cubit = context.read<AiCameraCubit>();
            final bytes = state.imageBytes;
            return _buildResultScaffold(
              AiResultView(
                state: state,
                onSelect: cubit.selectItem,
                onRetake: _onRetake,
                onRetry: bytes == null ? null : () => cubit.analyze(bytes),
                onOpenSettings: _openSettings,
              ),
            );
        }
      },
    );
  }

  Widget _buildResultScaffold(Widget body) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('AI Kamera')),
        actions: [
          IconButton(
            tooltip: tr('AI Ayarları'),
            onPressed: _openSettings,
            icon: const Icon(Icons.key_rounded, color: AppColors.textDark),
          ),
        ],
      ),
      body: SafeArea(top: false, child: body),
    );
  }

  Widget _buildViewfinder(BuildContext context, AiCameraState state) {
    final controller = _controller;
    final cameraReady =
        controller != null &&
        controller.value.isInitialized &&
        _cameraError == null;
    final hasKey = _settings.settings.hasApiKey;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          tr('AI Kamera'),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          if (cameraReady)
            IconButton(
              tooltip: tr('Feneri aç/kapat'),
              onPressed: _toggleFlash,
              icon: Icon(
                _flashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                color: _flashOn ? AppColors.warning : Colors.white,
              ),
            ),
          if (cameraReady && _cameras.length > 1)
            IconButton(
              tooltip: tr('Kamerayı değiştir'),
              onPressed: _switchCamera,
              icon: const Icon(Icons.cameraswitch_rounded, color: Colors.white),
            ),
          IconButton(
            tooltip: tr('AI Ayarları'),
            onPressed: _openSettings,
            icon: const Icon(Icons.key_rounded, color: Colors.white),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildPreview(),
          if (_cameraError == null) ...[
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _AiFramePainter(topFraction: hasKey ? 0.16 : 0.25),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _hintPill(),
                  if (!hasKey) ...[
                    const SizedBox(height: 10),
                    _missingKeyBanner(),
                  ],
                ],
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: 24,
                    right: 24,
                    bottom: 22,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _shutterButton(cameraReady: cameraReady),
                      const SizedBox(height: 10),
                      Text(
                        tr('Fotoğraf çek, AI atıkları analiz etsin'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          shadows: const [
                            Shadow(color: Colors.black54, blurRadius: 6),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPreview() {
    if (_cameraError != null) return _buildCameraError();

    final controller = _controller;
    if (_initializing ||
        controller == null ||
        !controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }

    final previewSize = controller.value.previewSize;
    if (previewSize == null) return const ColoredBox(color: Colors.black);

    // previewSize sensör yönündedir (yatay); dikeyde genişlik/yükseklik yer değiştirir.
    final portrait = MediaQuery.orientationOf(context) == Orientation.portrait;
    final width = portrait ? previewSize.height : previewSize.width;
    final height = portrait ? previewSize.width : previewSize.height;

    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: width,
          height: height,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  Widget _buildCameraError() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: EcoCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: AppColors.heartGreen,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  color: AppColors.primaryDark,
                  size: 34,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr('Kameraya erişilemiyor'),
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _cameraError!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _initCamera,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(tr('Tekrar Dene')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hintPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            color: AppColors.accent,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr('Atığı çerçeveye al ve fotoğraf çek'),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _missingKeyBanner() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      decoration: BoxDecoration(
        color: AppColors.warningContainer,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.key_rounded,
            color: AppColors.onWarningContainer,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr('AI analizi için API anahtarı gerekli'),
              style: const TextStyle(
                color: AppColors.onWarningContainer,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
                height: 1.25,
              ),
            ),
          ),
          const SizedBox(width: 4),
          TextButton(
            onPressed: _openSettings,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.onWarningContainer,
              backgroundColor: Colors.white.withValues(alpha: 0.72),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(0, 40),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12.5,
              ),
            ),
            child: Text(tr('API Anahtarı Ekle')),
          ),
        ],
      ),
    );
  }

  Widget _shutterButton({required bool cameraReady}) {
    final disabled = _takingPicture || !cameraReady || _initializing;
    return Tooltip(
      message: tr('Fotoğraf Çek'),
      child: Semantics(
        button: true,
        enabled: !disabled,
        label: tr('Fotoğraf Çek'),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: disabled ? null : _takePicture,
          child: Container(
            width: 84,
            height: 84,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.25),
              border: Border.all(
                color: Colors.white.withValues(alpha: disabled ? 0.45 : 1),
                width: 4,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: disabled
                    ? Colors.white.withValues(alpha: 0.3)
                    : AppColors.primary,
              ),
              child: _takingPicture
                  ? const Padding(
                      padding: EdgeInsets.all(19),
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white.withValues(alpha: disabled ? 0.7 : 1),
                      size: 29,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kamera önizlemesinin üzerine karartma, çerçeve ve köşe vurguları çizer.
class _AiFramePainter extends CustomPainter {
  const _AiFramePainter({required this.topFraction});

  final double topFraction;

  @override
  void paint(Canvas canvas, Size size) {
    const bottomFraction = 0.25;
    final available = (size.height * (1 - topFraction - bottomFraction)).clamp(
      160.0,
      1e6,
    );
    final frameWidth = size.width * 0.80;
    final frameHeight = math.min(frameWidth * 1.15, available);
    final centerY = size.height * topFraction + available / 2;
    final frame = Rect.fromCenter(
      center: Offset(size.width / 2, centerY),
      width: frameWidth,
      height: frameHeight,
    );
    final rrect = RRect.fromRectAndRadius(frame, const Radius.circular(28));

    // Çerçevenin dışını hafifçe karart.
    final overlay = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRRect(rrect),
    );
    canvas.drawPath(
      overlay,
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );

    // İnce beyaz çerçeve.
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.55),
    );

    // Köşelerde yeşil yay vurguları.
    final cornerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = AppColors.accent;
    const radius = 28.0;
    final arcs = <(Offset, double)>[
      (Offset(frame.left + radius, frame.top + radius), math.pi),
      (Offset(frame.right - radius, frame.top + radius), -math.pi / 2),
      (Offset(frame.right - radius, frame.bottom - radius), 0),
      (Offset(frame.left + radius, frame.bottom - radius), math.pi / 2),
    ];
    for (final (center, start) in arcs) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        math.pi / 2,
        false,
        cornerPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AiFramePainter oldDelegate) =>
      oldDelegate.topFraction != topFraction;
}
