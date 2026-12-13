import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../database/database_helper.dart';
import '../../models/disease_catalog.dart';
import '../../models/diagnosis_history_model.dart';
import '../../models/plant_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/plant_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../../providers/treatment_provider.dart';
import '../../services/disease_classifier.dart';
import '../../services/image_storage.dart';
import '../../services/notification_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/mytimo_bottom_nav.dart';
import '../../widgets/stored_image.dart';
import '../treatment/add_treatment_screen.dart';

class PhotoPreviewScreen extends StatefulWidget {
  final String? imagePath;
  final String? plantName;
  final String? leafConditionNotes;

  const PhotoPreviewScreen({
    super.key,
    this.imagePath,
    this.plantName,
    this.leafConditionNotes,
  });

  @override
  State<PhotoPreviewScreen> createState() => _PhotoPreviewScreenState();
}

class _PhotoPreviewScreenState extends State<PhotoPreviewScreen> {
  late String _selectedPlantName;
  late final TextEditingController _notesController;
  bool _isProcessing = false;
  DiseasePrediction? _prediction;
  LeafValidationResult? _leafValidation;
  ({String plantId, String? scanId})? _persistedResult;

  String get _diseaseLabel => _prediction?.displayName ?? 'Early Blight';
  double get _confidence => _prediction?.confidence ?? 94.2;

  @override
  void initState() {
    super.initState();
    _selectedPlantName = widget.plantName ?? 'Tomat Cherry Blok A';
    _notesController = TextEditingController(
      text: widget.leafConditionNotes ??
          (widget.imagePath == null
              ? 'Bercak cincin kecokelatan di daun bawah ke-3'
              : ''),
    );
    _validatePreviewFile();
  }

  Future<void> _validatePreviewFile() async {
    final path = widget.imagePath;
    if (path == null || path.startsWith('assets/') || !File(path).existsSync()) {
      return;
    }
    try {
      final result = await DiseaseClassifier.instance.validateFile(path);
      if (!mounted) return;
      setState(() => _leafValidation = result);
    } catch (_) {}
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    final canExitDirectly =
        !_isProcessing && (widget.imagePath == null || _persistedResult != null);

    return PopScope(
      canPop: canExitDirectly,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isProcessing) {
          _handleExitAttempt();
        }
      },
      child: Scaffold(
      backgroundColor: const Color(0xFFF3F5F0),
      body: Stack(
        children: [
          AbsorbPointer(
            absorbing: _isProcessing,
            child: Column(
              children: [
                _buildHeader(topInset),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLeafPhotoCard(),
                        const SizedBox(height: 12),

                        _buildImageQualityCard(),
                        const SizedBox(height: 16),

                        _buildPlantSelectorSection(),
                        const SizedBox(height: 18),

                        _buildLeafNotesSection(),
                        const SizedBox(height: 24),

                        _buildActionButtons(),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_isProcessing)
            Positioned.fill(
              child: AbsorbPointer(
                absorbing: true,
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.45),
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 36),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 24,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33002600),
                            blurRadius: 20,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 42,
                            height: 42,
                            child: CircularProgressIndicator(
                              strokeWidth: 3.5,
                              color: Color(0xFF178401),
                            ),
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Sedang menganalisis tanaman...',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: Color(0xFF1F2937),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: const MyTimoBottomNav(activeIndex: 2),
      ),
    );
  }

  Widget _buildHeader(double topInset) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF599151),
            Color(0xFF2C961B),
            Color(0xFF6FBD5F),
          ],
          stops: [0.0, 0.55, 1.0],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x24002600),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(left: 20, right: 24, top: 12, bottom: 20),
          child: Row(
            children: [
              GestureDetector(
                onTap: _handleExitAttempt,
                child: Container(
                  width: 36,
                  height: 36,
                  color: Colors.transparent,
                  alignment: Alignment.centerLeft,
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 8),

              const Expanded(
                child: Text(
                  'Pratinjau Foto Daun',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeafPhotoCard() {
    final imageAsset = widget.imagePath ?? 'assets/images/hero_tomatoes.webp';

    return Container(
      width: double.infinity,
      height: 190,
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A002600),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          StoredImage(
            path: imageAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Image.asset(
              'assets/images/hero_tomatoes.webp',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: const Color(0xFF2E7D32),
                child: const Center(
                  child: Icon(
                    Icons.image_outlined,
                    color: Colors.white70,
                    size: 48,
                  ),
                ),
              ),
            ),
          ),

          Positioned(
            top: 20,
            left: 20,
            child: _buildCornerBracket(isTop: true, isLeft: true),
          ),
          Positioned(
            top: 20,
            right: 20,
            child: _buildCornerBracket(isTop: true, isLeft: false),
          ),
          Positioned(
            bottom: 20,
            left: 20,
            child: _buildCornerBracket(isTop: false, isLeft: true),
          ),
          Positioned(
            bottom: 20,
            right: 20,
            child: _buildCornerBracket(isTop: false, isLeft: false),
          ),
        ],
      ),
    );
  }

  Widget _buildCornerBracket({required bool isTop, required bool isLeft}) {
    const double size = 30.0;
    const double borderWidth = 3.5;
    const Color borderColor = Colors.white;
    const Radius radius = Radius.circular(8.0);

    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: isTop
                ? const BorderSide(color: borderColor, width: borderWidth)
                : BorderSide.none,
            bottom: !isTop
                ? const BorderSide(color: borderColor, width: borderWidth)
                : BorderSide.none,
            left: isLeft
                ? const BorderSide(color: borderColor, width: borderWidth)
                : BorderSide.none,
            right: !isLeft
                ? const BorderSide(color: borderColor, width: borderWidth)
                : BorderSide.none,
          ),
          borderRadius: BorderRadius.only(
            topLeft: (isTop && isLeft) ? radius : Radius.zero,
            topRight: (isTop && !isLeft) ? radius : Radius.zero,
            bottomLeft: (!isTop && isLeft) ? radius : Radius.zero,
            bottomRight: (!isTop && !isLeft) ? radius : Radius.zero,
          ),
        ),
      ),
    );
  }

  Widget _buildImageQualityCard() {
    final validation = _leafValidation;
    final isInvalidLeaf = validation != null && !validation.isValid;
    final title = isInvalidLeaf
        ? 'Objek Daun Tomat Tidak Terdeteksi'
        : 'Kualitas Citra Memenuhi Syarat';
    final subtitle = validation == null
        ? 'Resolusi 1080×1080 • Format JPEG • Fokus Daun Baik'
        : isInvalidLeaf
            ? (validation.reason ??
                'Foto tidak menampilkan daun tomat yang jelas. Silakan foto ulang.')
            : 'Resolusi ${validation.width}×${validation.height} • Daun Tomat Terdeteksi';

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 66),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isInvalidLeaf ? const Color(0xFFFFF4E5) : const Color(0xFFEAF9E7),
        border: Border.all(
          color: isInvalidLeaf ? const Color(0xFFF6C37A) : const Color(0xFFBFE8B9),
          width: 1.0,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isInvalidLeaf
                    ? const [Color(0xFFF59E0B), Color(0xFFD97706)]
                    : const [Color(0xFF389D33), Color(0xFF178401)],
              ),
            ),
            child: Center(
              child: Icon(
                isInvalidLeaf ? Icons.warning_amber_rounded : Icons.check_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isInvalidLeaf
                        ? const Color(0xFFB45309)
                        : const Color(0xFF178401),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: isInvalidLeaf
                        ? const Color(0xFF92400E)
                        : const Color(0xFF106804),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlantSelectorSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Hubungkan ke Tanaman *',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 8),

        GestureDetector(
          onTap: _showPlantPickerModal,
          child: Container(
            width: double.infinity,
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFDF4B2C), width: 1.0),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0D002600),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Image.asset(
                  'assets/custom_assets/icons/ic_sprout.png',
                  width: 18,
                  height: 18,
                  color: const Color(0xFF8E8E8E),
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.eco_outlined,
                    size: 18,
                    color: Color(0xFF8E8E8E),
                  ),
                ),
                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    _selectedPlantName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                      fontSize: 14,
                      color: Colors.black,
                    ),
                  ),
                ),

                const SizedBox(width: 8),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 22,
                  color: Color(0xFF8E8E8E),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showPlantPickerModal() {
    final plantProvider = Provider.of<PlantProvider>(context, listen: false);
    final List<PlantModel> plants = plantProvider.plants;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pilih Tanaman Terhubung',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 12),
                if (plants.isEmpty) ...[
                  _buildPlantOptionItem('Tomat Cherry Blok A', ctx),
                  _buildPlantOptionItem('Tomat Beef Blok B', ctx),
                  _buildPlantOptionItem('Tomat Roma Blok D', ctx),
                ] else ...[
                  ...plants.map((p) => _buildPlantOptionItem(p.name, ctx)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlantOptionItem(String name, BuildContext ctx) {
    final isSelected = _selectedPlantName == name;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFEAF9E7)
              : const Color(0xFFF3F5F0),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.eco_outlined,
          color: isSelected ? const Color(0xFF178401) : const Color(0xFF8E8E8E),
          size: 20,
        ),
      ),
      title: Text(
        name,
        style: TextStyle(
          fontFamily: 'Inter',
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          fontSize: 14,
          color: isSelected ? const Color(0xFF178401) : Colors.black,
        ),
      ),
      trailing: isSelected
          ? const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF178401),
              size: 20,
            )
          : null,
      onTap: () {
        setState(() {
          _selectedPlantName = name;
        });
        Navigator.pop(ctx);
      },
    );
  }

  Widget _buildLeafNotesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Catatan Kondisi Daun',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 8),

        Container(
          width: double.infinity,
          height: 89,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFDF4B2C), width: 1.0),
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D002600),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: _notesController,
            maxLines: 3,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w400,
              fontSize: 13,
              height: 1.46,
              color: Colors.black,
            ),
            decoration: const InputDecoration(
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
              hintText: 'Tulis catatan kondisi daun di sini...',
              hintStyle: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: Color(0xFF8E8E8E),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        SizedBox(
          width: 130,
          height: 52,
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).maybePop(),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFF389D33), width: 1.0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 1,
              shadowColor: const Color(0x0F002600),
              padding: EdgeInsets.zero,
            ),
            child: const Text(
              'Foto Ulang',
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: Color(0xFF178401),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),

        Expanded(
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF389D33), Color(0xFF178401)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x38002600),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _isProcessing ? null : _onLanjutDiagnosis,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_isProcessing) ...[
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    const Flexible(
                      child: Text(
                        'Lanjut Diagnosis AI',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _onLanjutDiagnosis() {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
      _persistedResult = null;
    });
    if (widget.imagePath == null) {
      _finishDemoDiagnosis();
      return;
    }
    _runClassification();
  }

  Future<void> _finishDemoDiagnosis() async {
    try {
      await _persistDiagnosisResult();
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
      });
      _showDiagnosisResultModal();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
      });
      AppToast.showError(
        context,
        title: 'Analisis Gagal',
        subtitle: 'Gagal menyimpan hasil diagnosis: $e',
      );
    }
  }

  Future<void> _runClassification() async {
    final path = widget.imagePath;
    DiseasePrediction? result;
    String? nonLeafMessage;
    String? error;
    if (path != null && !path.startsWith('assets/') && File(path).existsSync()) {
      try {
        result = await DiseaseClassifier.instance.classifyFile(path);
      } on InvalidLeafImageException catch (e) {
        nonLeafMessage = e.message;
      } catch (e) {
        error = 'Gagal menganalisis gambar: $e';
      }
    } else {
      error = 'Ambil atau pilih foto daun terlebih dahulu.';
    }
    if (!mounted) return;
    if (nonLeafMessage != null) {
      setState(() {
        _isProcessing = false;
        _prediction = null;
      });
      _showInvalidLeafDialog(nonLeafMessage);
      return;
    }
    if (result == null) {
      setState(() {
        _isProcessing = false;
        _prediction = null;
      });
      AppToast.showError(
        context,
        title: 'Analisis Gagal',
        subtitle: error ?? 'Diagnosis gagal. Silakan coba lagi.',
      );
      return;
    }

    _prediction = result;
    try {
      final saved = await _persistDiagnosisResult();
      final isLowConf = _confidence < 60;
      await NotificationService.instance.showInstantNotification(
        userId: _resolveActiveUserId(),
        module: 'modul_2',
        entityId: saved.scanId ?? 'diag_${DateTime.now().millisecondsSinceEpoch}',
        plantId: saved.plantId,
        title: isLowConf
            ? 'Diagnosis Perlu Pindai Ulang'
            : 'Diagnosis Selesai: $_diseaseLabel',
        body: isLowConf
            ? '$_selectedPlantName • Keyakinan rendah (${_confidence.toStringAsFixed(1)}%). Ketuk untuk pindai ulang.'
            : '$_selectedPlantName • Keyakinan ${_confidence.toStringAsFixed(1)}%. Ketuk untuk lihat hasil.',
        targetRoute: '/scan/history-detail',
        extraPayload: {
          'plantName': _selectedPlantName,
          'confidence': _confidence,
          'imagePath': widget.imagePath ?? '',
          'notes': _notesController.text.trim(),
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
      });
      AppToast.showError(
        context,
        title: 'Gagal Menyimpan Diagnosis',
        subtitle: 'Hasil analisis gagal disimpan ke database: $e',
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _prediction = result;
    });
    _showDiagnosisResultModal();
  }

  void _showInvalidLeafDialog(String reason) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Bukan Foto Daun Tomat',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          '$reason\n\nDiagnosis tidak dapat dilanjutkan jika objek bukan daun tomat.',
          style: const TextStyle(fontFamily: 'Inter', fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF178401),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).pop(false);
            },
            child: const Text('Foto Ulang'),
          ),
        ],
      ),
    );
  }

  void _showDiagnosisResultModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(ctx).padding.bottom + 24,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFFF3F5F0),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(30),
              topRight: Radius.circular(30),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFDF64),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFBA6900),
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _prediction?.isHealthy == true
                            ? 'Tanaman Sehat'
                            : 'Penyakit Terdeteksi: $_diseaseLabel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: Color(0xFFBA6900),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Text(
                'Hasil Diagnosis $_selectedPlantName',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Keyakinan Model AI: ${_confidence.toStringAsFixed(1)}% • $_diseaseLabel',
                textAlign: TextAlign.center,
                style: const TextStyle(

                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: Color(0xFF7E7E7E),
                ),
              ),
              const SizedBox(height: 16),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0D000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_confidence < 60) ...[
                      Text(
                        '⚠ Keyakinan rendah (${_confidence.toStringAsFixed(1)}%). Coba foto ulang daun dengan pencahayaan baik dan fokus jelas.',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                          fontSize: 11.5,
                          height: 1.4,
                          color: Color(0xFFBA6900),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const Text(
                      'Rekomendasi Penanganan:',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: Color(0xFF106804),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      (_prediction?.recommendations ?? const [
                        'Pangkas dan buang daun bawah yang bergejala.',
                        'Kurangi kelembapan dan hindari menyiram dari atas tajuk.',
                      ]).map((e) => '• $e').join('\n'),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        height: 1.4,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        if (_confidence < 60 && mounted) {
                          Navigator.pop(context, false);
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        side: BorderSide(
                          color: _confidence < 60
                              ? const Color(0xFFDF4B2C)
                              : const Color(0xFF178401),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                      child: Text(
                        _confidence < 60 ? 'Pindai Ulang' : 'Tutup',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: _confidence < 60
                              ? const Color(0xFFDF4B2C)
                              : const Color(0xFF178401),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF389D33), Color(0xFF178401)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(23),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33178401),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(23),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(23),
                          onTap: () async {
                            await _persistDiagnosisResult();
                            if (!ctx.mounted || !mounted) return;
                            Navigator.pop(ctx);
                            Navigator.pop(context, true);
                          },
                          child: const Center(
                            child: Text(
                              'Simpan Hasil',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: () async {
                    final saved = await _persistDiagnosisResult();
                    if (!ctx.mounted || !mounted) return;
                    Navigator.pop(ctx);
                    TreatmentProvider? treatmentProvider;
                    try {
                      treatmentProvider = context.read<TreatmentProvider>();
                    } catch (_) {}
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => treatmentProvider != null
                            ? ChangeNotifierProvider.value(
                                value: treatmentProvider,
                                child: AddTreatmentScreen(
                                  initialPlantId: saved.plantId,
                                  initialPlantName: _selectedPlantName,
                                  initialDiseaseName: _diseaseLabel,
                                  initialConfidence: _confidence,
                                  initialScanId: saved.scanId,
                                ),
                              )
                            : AddTreatmentScreen(
                                initialPlantId: saved.plantId,
                                initialPlantName: _selectedPlantName,
                                initialDiseaseName: _diseaseLabel,
                                initialConfidence: _confidence,
                                initialScanId: saved.scanId,
                              ),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.medical_services_outlined,
                    size: 16,
                    color: Color(0xFF178401),
                  ),
                  label: const Text(
                    'Simpan & Buat Rencana Penanganan',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: Color(0xFF178401),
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

  Future<({String plantId, String? scanId})> _persistDiagnosisResult() async {
    if (_persistedResult != null) {
      return _persistedResult!;
    }
    final rawImage =
        widget.imagePath ?? 'assets/custom_assets/images/jamur_septoria.png';
    final scannedImage = await ImageStorage.persistScanImage(rawImage);
    if (!mounted) return (plantId: '', scanId: null);
    final rawNotes = _notesController.text.trim();
    final notesText = rawNotes.isNotEmpty
        ? rawNotes
        : DiseaseCatalog.findByNameOrId(_diseaseLabel).description;
    final isHealthy = _prediction?.isHealthy ?? false;
    String resolvedPlantId = '';

    try {
      final plantProvider = context.read<PlantProvider>();
      final normalizedSelected = _selectedPlantName.trim().toLowerCase();
      final matchingIndex = plantProvider.plants.indexWhere(
        (p) => p.name.trim().toLowerCase() == normalizedSelected,
      );
      if (matchingIndex != -1) {
        final targetPlant = plantProvider.plants[matchingIndex];
        resolvedPlantId = targetPlant.id;
        plantProvider.updatePlant(
          targetPlant.copyWith(
            status: isHealthy ? 'Sehat' : 'Perlu Rawat',
            badgeText: _diseaseLabel,
            imagePath: scannedImage,
          ),
        );
      }
    } catch (_) {}

    String? savedScanId;
    try {
      final savedScan = context.read<ScanHistoryProvider>().addScanResult(
            plantId: resolvedPlantId,
            plantName: _selectedPlantName,
            diseaseName: _diseaseLabel,
            confidence: _confidence,
            status: _prediction?.isHealthy == true ? 'Sehat' : 'Sedang',
            imageAsset: scannedImage,
            notes: notesText,
          );
      savedScanId = savedScan.id;
    } catch (_) {}

    try {
      context.read<DashboardProvider>().addDiagnosis(
            DiagnosisHistoryModel(
              id: 'diag_${DateTime.now().millisecondsSinceEpoch}',
              title: '$_diseaseLabel ($_selectedPlantName)',
              confidence: _confidence,
              timeLabel: 'Baru saja',
              locationTag: _selectedPlantName,
              isHealthy: _prediction?.isHealthy ?? false,
              statusText:
                  _prediction?.isHealthy == true ? 'Sehat' : 'Perlu Rawat',
              notes: notesText,
              scanId: savedScanId,
              plantId: resolvedPlantId,
              validationStatus: _confidence < 60 ? 'low_confidence' : 'valid',
            ),
            scanId: savedScanId,
            plantId: resolvedPlantId,
            diseaseName: _diseaseLabel,
          );
    } catch (_) {}

    try {
      await NotificationService.instance.cancelForEntity(
        module: 'modul_1',
        entityId: resolvedPlantId.isNotEmpty ? resolvedPlantId : _selectedPlantName,
        userId: _resolveActiveUserId(),
      );
    } catch (_) {}

    final result = (plantId: resolvedPlantId, scanId: savedScanId);
    _persistedResult = result;
    return result;
  }

  String _resolveActiveUserId() {
    try {
      return context.read<AuthProvider>().activeStorageUserId;
    } catch (_) {
      return DatabaseHelper.demoUserId;
    }
  }

  String _resolveSelectedPlantId() {
    try {
      final plantProvider = context.read<PlantProvider>();
      final normalized = _selectedPlantName.trim().toLowerCase();
      final idx = plantProvider.plants.indexWhere(
        (p) => p.name.trim().toLowerCase() == normalized,
      );
      if (idx != -1) return plantProvider.plants[idx].id;
    } catch (_) {}
    return '';
  }

  Future<void> _handleExitAttempt() async {
    if (_isProcessing) return;
    if (widget.imagePath == null || _persistedResult != null) {
      Navigator.of(context).maybePop();
      return;
    }

    final plantId = _resolveSelectedPlantId();
    final userId = _resolveActiveUserId();
    bool showTimeChoices = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Dialog(
              backgroundColor: Colors.white,
              insetPadding: const EdgeInsets.symmetric(horizontal: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF9E7),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.notifications_active_outlined,
                            color: Color(0xFF178401),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Pemindaian Belum Selesai',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Foto daun untuk $_selectedPlantName belum selesai dianalisis. Ingin menjadwalkan pengingat untuk melanjutkannya?',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: Color(0xFF4B5563),
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (showTimeChoices) ...[
                      const Text(
                        'Pilih Tanggal & Waktu Pengingat:',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildReminderChip(
                            label: '15 Menit Lagi',
                            onTap: () async {
                              final when = DateTime.now()
                                  .add(const Duration(minutes: 15));
                              await _schedulePendingScanReminder(
                                dialogCtx,
                                when,
                                plantId,
                                userId,
                              );
                            },
                          ),
                          _buildReminderChip(
                            label: '1 Jam Lagi',
                            onTap: () async {
                              final when =
                                  DateTime.now().add(const Duration(hours: 1));
                              await _schedulePendingScanReminder(
                                dialogCtx,
                                when,
                                plantId,
                                userId,
                              );
                            },
                          ),
                          _buildReminderChip(
                            label: 'Besok 08:00',
                            onTap: () async {
                              final tomorrow =
                                  DateTime.now().add(const Duration(days: 1));
                              final when = DateTime(
                                tomorrow.year,
                                tomorrow.month,
                                tomorrow.day,
                                8,
                                0,
                              );
                              await _schedulePendingScanReminder(
                                dialogCtx,
                                when,
                                plantId,
                                userId,
                              );
                            },
                          ),
                          _buildReminderChip(
                            label: 'Pilih Tanggal & Waktu',
                            onTap: () async {
                              final now = DateTime.now();
                              final pickedDate = await showDatePicker(
                                context: ctx,
                                initialDate: now,
                                firstDate: DateTime(now.year, now.month, now.day),
                                lastDate: now.add(const Duration(days: 365)),
                              );
                              if (pickedDate == null || !ctx.mounted) return;
                              final pickedTime = await showTimePicker(
                                context: ctx,
                                initialTime: TimeOfDay.fromDateTime(
                                  now.add(const Duration(minutes: 30)),
                                ),
                              );
                              if (pickedTime == null || !dialogCtx.mounted) {
                                return;
                              }
                              final when = DateTime(
                                pickedDate.year,
                                pickedDate.month,
                                pickedDate.day,
                                pickedTime.hour,
                                pickedTime.minute,
                              );
                              if (!when.isAfter(DateTime.now())) {
                                if (mounted) {
                                  AppToast.showError(
                                    context,
                                    title: 'Waktu Tidak Valid',
                                    subtitle:
                                        'Pilih tanggal dan waktu di masa mendatang.',
                                  );
                                }
                                return;
                              }
                              await _schedulePendingScanReminder(
                                dialogCtx,
                                when,
                                plantId,
                                userId,
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ] else ...[
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            setDialogState(() => showTimeChoices = true);
                          },
                          icon: const Icon(
                            Icons.notifications_active_outlined,
                            size: 18,
                          ),
                          label: const Text(
                            'Ingatkan Saya',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF178401),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: const BorderSide(color: Color(0xFF178401)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Lanjutkan Pemindaian',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF178401),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () {
                          Navigator.of(dialogCtx).pop();
                          if (mounted && Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          }
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        child: const Text(
                          'Keluar Tanpa Pengingat',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFDF4B2C),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildReminderChip({
    required String label,
    required VoidCallback onTap,
  }) {
    return ActionChip(
      label: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF178401),
        ),
      ),
      backgroundColor: const Color(0xFFEAF9E7),
      side: const BorderSide(color: Color(0xFFC5F3C1)),
      onPressed: onTap,
    );
  }

  Future<void> _schedulePendingScanReminder(
    BuildContext sheetCtx,
    DateTime when,
    String plantId,
    String userId,
  ) async {
    final entityKey = plantId.isNotEmpty ? plantId : _selectedPlantName;
    await NotificationService.instance.cancelForEntity(
      module: 'modul_1',
      entityId: entityKey,
      userId: userId,
    );
    await NotificationService.instance.scheduleNotification(
      userId: userId,
      module: 'modul_1',
      entityId: entityKey,
      plantId: plantId.isNotEmpty ? plantId : null,
      title: 'Lanjutkan Pemindaian $_selectedPlantName',
      body: 'Ada foto pemindaian yang belum selesai dianalisis. Ketuk untuk melanjutkan.',
      scheduledAt: when,
      targetRoute: '/scan/preview',
      extraPayload: {
        'plantName': _selectedPlantName,
        'imagePath': widget.imagePath ?? '',
        'notes': _notesController.text.trim(),
      },
    );
    if (!sheetCtx.mounted) return;
    Navigator.of(sheetCtx).pop();
    if (!mounted) return;
    AppToast.showSuccess(
      context,
      title: 'Pengingat Dijadwalkan',
      subtitle: 'Kami akan mengingatkanmu untuk melanjutkan pemindaian.',
    );
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

}
