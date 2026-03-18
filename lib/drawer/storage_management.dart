import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageManagementPage extends StatefulWidget {
  const StorageManagementPage({super.key});

  @override
  State<StorageManagementPage> createState() => _StorageManagementPageState();
}

class _StorageManagementPageState extends State<StorageManagementPage>
    with SingleTickerProviderStateMixin {
  // ── Colors ──
  static const _bgColor = Color(0xFF0B0E14);
  static const _headerColor = Color(0xFF0D1018);
  static const _cardColor = Color(0xFF11141D);
  static const _accentColor = Color(0xFF8FA2FF);
  static const _subtitleColor = Color(0xFF9DA3AE);
  static const _dividerColor = Color(0xFF1E2330);
  static const _dangerColor = Color(0xFFFF6B6B);
  static const _successColor = Color(0xFF4ECBA7);
  static const _warnColor = Color(0xFFFFB347);

  // ── Animation ──
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // ── Storage data ──
  double _totalStorageMB = 0;
  double _cacheStorageMB = 0;
  double _tempStorageMB = 0;
  double _appDataMB = 0;
  double _imagesMB = 0;
  bool _isLoading = true;
  bool _isClearingCache = false;
  bool _isClearingTemp = false;
  bool _isClearingImages = false;

  // ── Max storage limit (simulated 100MB) ──
  static const double _maxStorageMB = 100.0;

  @override
  void initState() {
    super.initState();
    debugPrint('🚀 [StorageManagement] Page initialized');
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));

    _loadStorageData();
  }

  @override
  void dispose() {
    debugPrint('🗑️ [StorageManagement] Disposing resources');
    _animController.dispose();
    super.dispose();
  }

  // ── Calculate actual folder size ──
  Future<double> _getFolderSizeMB(Directory dir) async {
    double totalBytes = 0;
    try {
      if (!await dir.exists()) return 0;
      await for (final entity in dir.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is File) {
          totalBytes += await entity.length();
        }
      }
    } catch (e) {
      debugPrint('⚠️ [StorageManagement] Error reading folder ${dir.path}: $e');
    }
    return totalBytes / (1024 * 1024);
  }

  // ── Load real storage sizes ──
  Future<void> _loadStorageData() async {
    debugPrint('📦 [StorageManagement] Loading storage data...');
    setState(() => _isLoading = true);

    try {
      final tempDir = await getTemporaryDirectory();
      final appDocDir = await getApplicationDocumentsDirectory();
      final appSupportDir = await getApplicationSupportDirectory();

      debugPrint('📁 [StorageManagement] temp path: ${tempDir.path}');
      debugPrint('📁 [StorageManagement] docs path: ${appDocDir.path}');
      debugPrint('📁 [StorageManagement] support path: ${appSupportDir.path}');

      // Calculate cache = temp directory.
      final cacheMB = await _getFolderSizeMB(tempDir);
      debugPrint(
        '💾 [StorageManagement] Cache size: ${cacheMB.toStringAsFixed(2)} MB',
      );

      // Calculate temp inside app docs.
      final tempSubDir = Directory('${appDocDir.path}/temp');
      final tempMB = await _getFolderSizeMB(tempSubDir);
      debugPrint(
        '💾 [StorageManagement] Temp size: ${tempMB.toStringAsFixed(2)} MB',
      );

      // Calculate images inside app docs.
      final imagesDir = Directory('${appDocDir.path}/images');
      final imagesMB = await _getFolderSizeMB(imagesDir);
      debugPrint(
        '💾 [StorageManagement] Images size: ${imagesMB.toStringAsFixed(2)} MB',
      );

      // App data = support dir.
      final appDataMB = await _getFolderSizeMB(appSupportDir);
      debugPrint(
        '💾 [StorageManagement] AppData size: ${appDataMB.toStringAsFixed(2)} MB',
      );

      final total = cacheMB + tempMB + imagesMB + appDataMB;
      debugPrint(
        '📊 [StorageManagement] Total storage: ${total.toStringAsFixed(2)} MB',
      );

      if (!mounted) return;
      setState(() {
        _cacheStorageMB = cacheMB;
        _tempStorageMB = tempMB;
        _imagesMB = imagesMB;
        _appDataMB = appDataMB;
        _totalStorageMB = total;
        _isLoading = false;
      });

      _animController.forward();
      debugPrint('✅ [StorageManagement] Storage data loaded successfully');
    } catch (e) {
      debugPrint('❌ [StorageManagement] Failed to load storage data: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
      _animController.forward();
    }
  }

  // ── Delete folder contents ──
  Future<void> _deleteDirectoryContents(Directory dir) async {
    debugPrint('🗑️ [StorageManagement] Deleting contents of: ${dir.path}');
    if (!await dir.exists()) {
      debugPrint('ℹ️ [StorageManagement] Directory does not exist, skipping');
      return;
    }
    await for (final entity in dir.list()) {
      try {
        await entity.delete(recursive: true);
      } catch (e) {
        debugPrint(
          '⚠️ [StorageManagement] Could not delete ${entity.path}: $e',
        );
      }
    }
    debugPrint('✅ [StorageManagement] Directory contents cleared');
  }

  // ── Clear cache ──
  Future<void> _clearCache() async {
    debugPrint('🧹 [StorageManagement] Clear cache started');
    if (_isClearingCache) return;
    setState(() => _isClearingCache = true);
    try {
      final tempDir = await getTemporaryDirectory();
      await _deleteDirectoryContents(tempDir);

      // Also clear SharedPreferences image cache keys.
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys().where((k) => k.contains('cache')).toList();
      for (final key in keys) {
        await prefs.remove(key);
        debugPrint('🗑️ [StorageManagement] Removed pref key: $key');
      }

      debugPrint('✅ [StorageManagement] Cache cleared successfully');
      if (!mounted) return;
      setState(() {
        _totalStorageMB -= _cacheStorageMB;
        _cacheStorageMB = 0;
      });
      _showSnack('Cache cleared successfully!', isError: false);
    } catch (e) {
      debugPrint('❌ [StorageManagement] Cache clear failed: $e');
      if (!mounted) return;
      _showSnack('Failed to clear cache.', isError: true);
    } finally {
      if (mounted) setState(() => _isClearingCache = false);
    }
  }

  // ── Clear temp files ──
  Future<void> _clearTempFiles() async {
    debugPrint('🧹 [StorageManagement] Clear temp files started');
    if (_isClearingTemp) return;
    setState(() => _isClearingTemp = true);
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      final tempSubDir = Directory('${appDocDir.path}/temp');
      await _deleteDirectoryContents(tempSubDir);

      debugPrint('✅ [StorageManagement] Temp files cleared successfully');
      if (!mounted) return;
      setState(() {
        _totalStorageMB -= _tempStorageMB;
        _tempStorageMB = 0;
      });
      _showSnack('Temp files cleared!', isError: false);
    } catch (e) {
      debugPrint('❌ [StorageManagement] Temp clear failed: $e');
      if (!mounted) return;
      _showSnack('Failed to clear temp files.', isError: true);
    } finally {
      if (mounted) setState(() => _isClearingTemp = false);
    }
  }

  // ── Clear downloaded images ──
  Future<void> _clearImages() async {
    debugPrint('🧹 [StorageManagement] Clear images started');
    if (_isClearingImages) return;
    setState(() => _isClearingImages = true);
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      final imagesDir = Directory('${appDocDir.path}/images');
      await _deleteDirectoryContents(imagesDir);

      // Clear avatar URL from SharedPreferences.
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs
          .getKeys()
          .where((k) => k.contains('avatar') || k.contains('profile'))
          .toList();
      for (final key in keys) {
        await prefs.remove(key);
        debugPrint('🗑️ [StorageManagement] Removed image pref key: $key');
      }

      debugPrint('✅ [StorageManagement] Images cleared successfully');
      if (!mounted) return;
      setState(() {
        _totalStorageMB -= _imagesMB;
        _imagesMB = 0;
      });
      _showSnack('Cached images cleared!', isError: false);
    } catch (e) {
      debugPrint('❌ [StorageManagement] Image clear failed: $e');
      if (!mounted) return;
      _showSnack('Failed to clear images.', isError: true);
    } finally {
      if (mounted) setState(() => _isClearingImages = false);
    }
  }

  // ── Clear all ──
  Future<void> _clearAll() async {
    debugPrint('🧹 [StorageManagement] Clear ALL storage started');
    _showConfirmDialog(
      title: 'Clear All Storage?',
      message:
          'This will clear cache, temp files and cached images. Your account data will not be affected.',
      onConfirm: () async {
        await _clearCache();
        await _clearTempFiles();
        await _clearImages();
        debugPrint('✅ [StorageManagement] All storage cleared');
      },
    );
  }

  // ── Storage health color ──
  Color get _storageHealthColor {
    final pct = _usedPercent;
    if (pct < 0.5) return _successColor;
    if (pct < 0.8) return _warnColor;
    return _dangerColor;
  }

  String get _storageHealthLabel {
    final pct = _usedPercent;
    if (pct < 0.5) return 'Healthy';
    if (pct < 0.8) return 'Moderate';
    return 'High Usage';
  }

  double get _usedPercent => (_totalStorageMB / _maxStorageMB).clamp(0.0, 1.0);

  // ── Format MB ──
  String _formatMB(double mb) {
    if (mb < 0.01) return '0 KB';
    if (mb < 1.0) return '${(mb * 1024).toStringAsFixed(0)} KB';
    return '${mb.toStringAsFixed(2)} MB';
  }

  void _showSnack(String msg, {required bool isError}) {
    debugPrint('📣 [StorageManagement] Snackbar → isError=$isError msg="$msg"');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.lexend(fontSize: 13)),
        backgroundColor: isError ? _dangerColor : _successColor,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showConfirmDialog({
    required String title,
    required String message,
    required VoidCallback onConfirm,
  }) {
    debugPrint('💬 [StorageManagement] Confirm dialog shown: title="$title"');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          title,
          style: GoogleFonts.lexend(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          message,
          style: GoogleFonts.lexend(color: _subtitleColor, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () {
              debugPrint('↩️  [StorageManagement] Dialog cancelled');
              Navigator.of(context).pop();
            },
            child: Text(
              'Cancel',
              style: GoogleFonts.lexend(color: _subtitleColor),
            ),
          ),
          TextButton(
            onPressed: () {
              debugPrint('✅ [StorageManagement] Dialog confirmed');
              Navigator.of(context).pop();
              onConfirm();
            },
            child: Text(
              'Clear',
              style: GoogleFonts.lexend(
                color: _dangerColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    debugPrint(
      '🏗️ [StorageManagement] build() | isLoading=$_isLoading | totalMB=${_totalStorageMB.toStringAsFixed(2)}',
    );
    return Scaffold(
      backgroundColor: _bgColor,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _accentColor))
          : FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: CustomScrollView(
                  slivers: [
                    // ── Header ──
                    SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(16, 52, 16, 24),
                        decoration: const BoxDecoration(
                          color: _headerColor,
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(28),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Back + title.
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    debugPrint(
                                      '🔙 [StorageManagement] Back tapped',
                                    );
                                    Navigator.of(context).pop();
                                  },
                                  child: const Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    color: Colors.white,
                                    size: 23,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'Storage Management',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.lexend(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                                // Refresh button.
                                GestureDetector(
                                  onTap: () {
                                    debugPrint(
                                      '🔄 [StorageManagement] Refresh tapped',
                                    );
                                    _loadStorageData();
                                  },
                                  child: const Icon(
                                    Icons.refresh_rounded,
                                    color: _accentColor,
                                    size: 22,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // ── Storage donut-style overview ──
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: _cardColor,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: _dividerColor,
                                  width: 0.8,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      // Storage circle.
                                      SizedBox(
                                        width: 72,
                                        height: 72,
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            SizedBox(
                                              width: 72,
                                              height: 72,
                                              child: CircularProgressIndicator(
                                                value: _usedPercent,
                                                strokeWidth: 7,
                                                backgroundColor: _dividerColor,
                                                valueColor:
                                                    AlwaysStoppedAnimation(
                                                      _storageHealthColor,
                                                    ),
                                              ),
                                            ),
                                            Text(
                                              '${(_usedPercent * 100).toStringAsFixed(0)}%',
                                              style: GoogleFonts.lexend(
                                                color: Colors.white,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _formatMB(_totalStorageMB),
                                              style: GoogleFonts.lexend(
                                                color: Colors.white,
                                                fontSize: 22,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            Text(
                                              'used of ${_formatMB(_maxStorageMB)}',
                                              style: GoogleFonts.lexend(
                                                color: _subtitleColor,
                                                fontSize: 12,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            // Health badge.
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: _storageHealthColor
                                                    .withValues(alpha: 0.15),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Container(
                                                    width: 6,
                                                    height: 6,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color:
                                                          _storageHealthColor,
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color:
                                                              _storageHealthColor
                                                                  .withValues(
                                                                    alpha: 0.5,
                                                                  ),
                                                          blurRadius: 4,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    _storageHealthLabel,
                                                    style: GoogleFonts.lexend(
                                                      color:
                                                          _storageHealthColor,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  // Segmented bar.
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: SizedBox(
                                      height: 8,
                                      child: Row(
                                        children: [
                                          _BarSegment(
                                            flex: (_cacheStorageMB * 100)
                                                .round()
                                                .clamp(0, 100),
                                            color: _accentColor,
                                          ),
                                          _BarSegment(
                                            flex: (_imagesMB * 100)
                                                .round()
                                                .clamp(0, 100),
                                            color: _warnColor,
                                          ),
                                          _BarSegment(
                                            flex: (_tempStorageMB * 100)
                                                .round()
                                                .clamp(0, 100),
                                            color: _successColor,
                                          ),
                                          _BarSegment(
                                            flex: (_appDataMB * 100)
                                                .round()
                                                .clamp(0, 100),
                                            color: const Color(0xFFB47AFF),
                                          ),
                                          // Remaining free space.
                                          Expanded(
                                            child: Container(
                                              color: _dividerColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  // Legend.
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceAround,
                                    children: [
                                      _LegendDot(
                                        color: _accentColor,
                                        label: 'Cache',
                                      ),
                                      _LegendDot(
                                        color: _warnColor,
                                        label: 'Images',
                                      ),
                                      _LegendDot(
                                        color: _successColor,
                                        label: 'Temp',
                                      ),
                                      _LegendDot(
                                        color: const Color(0xFFB47AFF),
                                        label: 'App Data',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ── Body ──
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 22, 16, 40),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          // ── Storage Breakdown ──
                          _SectionHeader(
                            emoji: '📊',
                            title: 'Storage Breakdown',
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: _cardColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _dividerColor,
                                width: 0.8,
                              ),
                            ),
                            child: Column(
                              children: [
                                _StorageRow(
                                  icon: Icons.cached_rounded,
                                  label: 'Cache',
                                  sublabel: 'Temporary app cache files',
                                  value: _formatMB(_cacheStorageMB),
                                  color: _accentColor,
                                  isClearable: _cacheStorageMB > 0,
                                  isClearing: _isClearingCache,
                                  onClear: () {
                                    debugPrint(
                                      '🧹 [StorageManagement] Clear cache tapped',
                                    );
                                    _showConfirmDialog(
                                      title: 'Clear Cache?',
                                      message:
                                          'App cache will be cleared. This may slow down the app temporarily.',
                                      onConfirm: _clearCache,
                                    );
                                  },
                                ),
                                const Divider(
                                  color: _dividerColor,
                                  height: 1,
                                  thickness: 0.7,
                                  indent: 14,
                                  endIndent: 14,
                                ),
                                _StorageRow(
                                  icon: Icons.image_outlined,
                                  label: 'Cached Images',
                                  sublabel: 'Profile photos & thumbnails',
                                  value: _formatMB(_imagesMB),
                                  color: _warnColor,
                                  isClearable: _imagesMB > 0,
                                  isClearing: _isClearingImages,
                                  onClear: () {
                                    debugPrint(
                                      '🧹 [StorageManagement] Clear images tapped',
                                    );
                                    _showConfirmDialog(
                                      title: 'Clear Cached Images?',
                                      message:
                                          'Profile pictures will reload from server on next open.',
                                      onConfirm: _clearImages,
                                    );
                                  },
                                ),
                                const Divider(
                                  color: _dividerColor,
                                  height: 1,
                                  thickness: 0.7,
                                  indent: 14,
                                  endIndent: 14,
                                ),
                                _StorageRow(
                                  icon: Icons.folder_special_outlined,
                                  label: 'Temp Files',
                                  sublabel: 'Temporary processing files',
                                  value: _formatMB(_tempStorageMB),
                                  color: _successColor,
                                  isClearable: _tempStorageMB > 0,
                                  isClearing: _isClearingTemp,
                                  onClear: () {
                                    debugPrint(
                                      '🧹 [StorageManagement] Clear temp tapped',
                                    );
                                    _showConfirmDialog(
                                      title: 'Clear Temp Files?',
                                      message:
                                          'Temporary files will be deleted.',
                                      onConfirm: _clearTempFiles,
                                    );
                                  },
                                ),
                                const Divider(
                                  color: _dividerColor,
                                  height: 1,
                                  thickness: 0.7,
                                  indent: 14,
                                  endIndent: 14,
                                ),
                                _StorageRow(
                                  icon: Icons.storage_outlined,
                                  label: 'App Data',
                                  sublabel: 'Settings, preferences & DB',
                                  value: _formatMB(_appDataMB),
                                  color: const Color(0xFFB47AFF),
                                  isClearable: false,
                                  isClearing: false,
                                  onClear: null,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 22),

                          // ── Quick Actions ──
                          _SectionHeader(emoji: '⚡', title: 'Quick Actions'),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: _cardColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _dividerColor,
                                width: 0.8,
                              ),
                            ),
                            child: Column(
                              children: [
                                _ActionRow(
                                  icon: Icons.cleaning_services_outlined,
                                  title: 'Clear All Clearable Storage',
                                  subtitle: 'Cache + images + temp in one tap',
                                  color: _dangerColor,
                                  onTap: _clearAll,
                                ),
                                const Divider(
                                  color: _dividerColor,
                                  height: 1,
                                  thickness: 0.7,
                                  indent: 14,
                                  endIndent: 14,
                                ),
                                _ActionRow(
                                  icon: Icons.refresh_rounded,
                                  title: 'Recalculate Storage',
                                  subtitle: 'Refresh current storage stats',
                                  color: _accentColor,
                                  onTap: () {
                                    debugPrint(
                                      '🔄 [StorageManagement] Recalculate tapped',
                                    );
                                    _loadStorageData();
                                  },
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 22),

                          // ── Storage Tips ──
                          _SectionHeader(emoji: '💡', title: 'Storage Tips'),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: _cardColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _dividerColor,
                                width: 0.8,
                              ),
                            ),
                            child: Column(
                              children: [
                                _TipRow(
                                  text:
                                      'Clear cache regularly to free up space and improve app speed.',
                                ),
                                _TipRow(
                                  text:
                                      'App Data cannot be cleared without reinstalling the app.',
                                ),
                                _TipRow(
                                  text:
                                      'Cached images reload automatically from server when cleared.',
                                ),
                                _TipRow(
                                  text:
                                      'Temp files are auto-cleaned when storage runs low.',
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 30),

                          Center(
                            child: Text(
                              '🎵 BeatRhyz — Where Music Meets Your Vibe',
                              style: GoogleFonts.lexend(
                                color: _subtitleColor.withValues(alpha: 0.4),
                                fontSize: 11,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

// ── Section Header ──
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.emoji, required this.title});
  final String emoji;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 2),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 7),
          Text(
            title.toUpperCase(),
            style: GoogleFonts.lexend(
              color: const Color(0xFF8FA2FF),
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.8,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Segmented bar part ──
class _BarSegment extends StatelessWidget {
  const _BarSegment({required this.flex, required this.color});
  final int flex;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (flex <= 0) return const SizedBox.shrink();
    return Flexible(
      flex: flex,
      child: Container(color: color),
    );
  }
}

// ── Legend dot ──
class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: GoogleFonts.lexend(
            color: const Color(0xFF9DA3AE),
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

// ── Storage row with clear button ──
class _StorageRow extends StatelessWidget {
  const _StorageRow({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.value,
    required this.color,
    required this.isClearable,
    required this.isClearing,
    required this.onClear,
  });

  final IconData icon;
  final String label;
  final String sublabel;
  final String value;
  final Color color;
  final bool isClearable;
  final bool isClearing;
  final VoidCallback? onClear;

  static const _subtitleColor = Color(0xFF9DA3AE);
  static const _dangerColor = Color(0xFFFF6B6B);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.lexend(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sublabel,
                  style: GoogleFonts.lexend(
                    color: _subtitleColor,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: GoogleFonts.lexend(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (isClearable && onClear != null)
                GestureDetector(
                  onTap: isClearing ? null : onClear,
                  child: isClearing
                      ? const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            color: _dangerColor,
                          ),
                        )
                      : Text(
                          'Clear',
                          style: GoogleFonts.lexend(
                            color: _dangerColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                )
              else if (!isClearable)
                Text(
                  'Protected',
                  style: GoogleFonts.lexend(
                    color: _subtitleColor.withValues(alpha: 0.5),
                    fontSize: 10,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Action row ──
class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  static const _subtitleColor = Color(0xFF9DA3AE);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.lexend(
                      color: color,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.lexend(
                      color: _subtitleColor,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: color.withValues(alpha: 0.6),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Tip row ──
class _TipRow extends StatelessWidget {
  const _TipRow({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 5),
            child: Icon(Icons.circle, color: Color(0xFF8FA2FF), size: 5),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.lexend(
                color: const Color(0xFF9DA3AE),
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
