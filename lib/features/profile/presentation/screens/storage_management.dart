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

  // ── Palette ──
  static const Color _bg      = Color(0xFFE8E8EE);
  static const Color _surface = Color(0xFFEEEEF4);
  static const Color _dark    = Color(0xFF2C2C3E);
  static const Color _muted   = Color(0xFF9898A8);
  static const Color _accent  = Color(0xFF6060A0);
  static const Color _danger  = Color(0xFFE05C5C);
  static const Color _success = Color(0xFF2E9E75);
  static const Color _warn    = Color(0xFFE8973A);
  static const Color _purple  = Color(0xFF9B6BCC);

  late AnimationController _animController;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  double _totalStorageMB  = 0;
  double _cacheStorageMB  = 0;
  double _tempStorageMB   = 0;
  double _appDataMB       = 0;
  double _imagesMB        = 0;
  bool   _isLoading       = true;
  bool   _isClearingCache  = false;
  bool   _isClearingTemp   = false;
  bool   _isClearingImages = false;

  static const double _maxStorageMB = 100.0;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 650));
    _fadeAnim  = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _loadStorageData();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<double> _getFolderSizeMB(Directory dir) async {
    double totalBytes = 0;
    try {
      if (!await dir.exists()) return 0;
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) totalBytes += await entity.length();
      }
    } catch (_) {}
    return totalBytes / (1024 * 1024);
  }

  Future<void> _loadStorageData() async {
    setState(() => _isLoading = true);
    try {
      final tempDir       = await getTemporaryDirectory();
      final appDocDir     = await getApplicationDocumentsDirectory();
      final appSupportDir = await getApplicationSupportDirectory();
      final cacheMB   = await _getFolderSizeMB(tempDir);
      final tempMB    = await _getFolderSizeMB(Directory('${appDocDir.path}/temp'));
      final imagesMB  = await _getFolderSizeMB(Directory('${appDocDir.path}/images'));
      final appDataMB = await _getFolderSizeMB(appSupportDir);
      if (!mounted) return;
      setState(() {
        _cacheStorageMB = cacheMB;
        _tempStorageMB  = tempMB;
        _imagesMB       = imagesMB;
        _appDataMB      = appDataMB;
        _totalStorageMB = cacheMB + tempMB + imagesMB + appDataMB;
        _isLoading      = false;
      });
      _animController.forward();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _animController.forward();
    }
  }

  Future<void> _deleteDirectoryContents(Directory dir) async {
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      try { await entity.delete(recursive: true); } catch (_) {}
    }
  }

  Future<void> _clearCache() async {
    if (_isClearingCache) return;
    setState(() => _isClearingCache = true);
    try {
      final tempDir = await getTemporaryDirectory();
      await _deleteDirectoryContents(tempDir);
      final prefs = await SharedPreferences.getInstance();
      for (final k in prefs.getKeys().where((k) => k.contains('cache'))) {
        await prefs.remove(k);
      }
      if (!mounted) return;
      setState(() { _totalStorageMB -= _cacheStorageMB; _cacheStorageMB = 0; });
      _showSnack('Cache cleared successfully!', isError: false);
    } catch (_) {
      if (!mounted) return;
      _showSnack('Failed to clear cache.', isError: true);
    } finally {
      if (mounted) setState(() => _isClearingCache = false);
    }
  }

  Future<void> _clearTempFiles() async {
    if (_isClearingTemp) return;
    setState(() => _isClearingTemp = true);
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      await _deleteDirectoryContents(Directory('${appDocDir.path}/temp'));
      if (!mounted) return;
      setState(() { _totalStorageMB -= _tempStorageMB; _tempStorageMB = 0; });
      _showSnack('Temp files cleared!', isError: false);
    } catch (_) {
      if (!mounted) return;
      _showSnack('Failed to clear temp files.', isError: true);
    } finally {
      if (mounted) setState(() => _isClearingTemp = false);
    }
  }

  Future<void> _clearImages() async {
    if (_isClearingImages) return;
    setState(() => _isClearingImages = true);
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      await _deleteDirectoryContents(Directory('${appDocDir.path}/images'));
      final prefs = await SharedPreferences.getInstance();
      for (final k in prefs.getKeys()
          .where((k) => k.contains('avatar') || k.contains('profile'))) {
        await prefs.remove(k);
      }
      if (!mounted) return;
      setState(() { _totalStorageMB -= _imagesMB; _imagesMB = 0; });
      _showSnack('Cached images cleared!', isError: false);
    } catch (_) {
      if (!mounted) return;
      _showSnack('Failed to clear images.', isError: true);
    } finally {
      if (mounted) setState(() => _isClearingImages = false);
    }
  }

  Future<void> _clearAll() async {
    _showConfirmDialog(
      title  : 'Clear All Storage?',
      message: 'This will clear cache, temp files and cached images. Your account data will not be affected.',
      onConfirm: () async {
        await _clearCache();
        await _clearTempFiles();
        await _clearImages();
      },
    );
  }

  Color get _storageHealthColor {
    final p = _usedPercent;
    if (p < 0.5) return _success;
    if (p < 0.8) return _warn;
    return _danger;
  }

  String get _storageHealthLabel {
    final p = _usedPercent;
    if (p < 0.5) return 'Healthy';
    if (p < 0.8) return 'Moderate';
    return 'High Usage';
  }

  double get _usedPercent =>
      (_totalStorageMB / _maxStorageMB).clamp(0.0, 1.0);

  String _formatMB(double mb) {
    if (mb < 0.01) return '0 KB';
    if (mb < 1.0) return '${(mb * 1024).toStringAsFixed(0)} KB';
    return '${mb.toStringAsFixed(2)} MB';
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content        : Text(msg, style: GoogleFonts.lexend(fontSize: 13)),
      backgroundColor: isError ? _danger : _success,
      behavior       : SnackBarBehavior.floating,
      duration       : const Duration(seconds: 3),
    ));
  }

  void _showConfirmDialog({
    required String title,
    required String message,
    required VoidCallback onConfirm,
  }) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title,
            style: GoogleFonts.lexend(
                color: _dark, fontSize: 16, fontWeight: FontWeight.w700)),
        content: Text(message,
            style: GoogleFonts.lexend(color: _muted, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel',
                style: GoogleFonts.lexend(color: _muted)),
          ),
          TextButton(
            onPressed: () { Navigator.of(context).pop(); onConfirm(); },
            child: Text('Clear',
                style: GoogleFonts.lexend(
                    color: _danger, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: _accent))
          : FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: CustomScrollView(
                  slivers: [

                    // ── AppBar ──
                    SliverToBoxAdapter(
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                          child: Row(children: [
                            _neuIconBtn(
                              icon : Icons.arrow_back_ios_new_rounded,
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            Expanded(
                              child: Text(
                                'Storage Management',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.lexend(
                                  color        : _dark,
                                  fontSize     : 17,
                                  fontWeight   : FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                            _neuIconBtn(
                              icon : Icons.refresh_rounded,
                              onTap: _loadStorageData,
                            ),
                          ]),
                        ),
                      ),
                    ),

                    // ── Storage overview card ──
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                        child: _neuCard(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(children: [
                              Row(children: [
                                // Circular progress
                                SizedBox(
                                  width: 72, height: 72,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      SizedBox(
                                        width: 72, height: 72,
                                        child: CircularProgressIndicator(
                                          value          : _usedPercent,
                                          strokeWidth    : 7,
                                          backgroundColor: const Color(0xFFD0D0DA),
                                          valueColor     : AlwaysStoppedAnimation(
                                              _storageHealthColor),
                                        ),
                                      ),
                                      Text(
                                        '${(_usedPercent * 100).toStringAsFixed(0)}%',
                                        style: GoogleFonts.lexend(
                                          color     : _dark,
                                          fontSize  : 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(_formatMB(_totalStorageMB),
                                          style: GoogleFonts.lexend(
                                            color     : _dark,
                                            fontSize  : 22,
                                            fontWeight: FontWeight.w700,
                                          )),
                                      Text('used of ${_formatMB(_maxStorageMB)}',
                                          style: GoogleFonts.lexend(
                                              color: _muted, fontSize: 12)),
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color       : _storageHealthColor
                                              .withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width : 6, height: 6,
                                              decoration: BoxDecoration(
                                                shape    : BoxShape.circle,
                                                color    : _storageHealthColor,
                                                boxShadow: [BoxShadow(
                                                  color     : _storageHealthColor
                                                      .withOpacity(0.45),
                                                  blurRadius: 4,
                                                )],
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Text(_storageHealthLabel,
                                                style: GoogleFonts.lexend(
                                                  color     : _storageHealthColor,
                                                  fontSize  : 11,
                                                  fontWeight: FontWeight.w600,
                                                )),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ]),
                              const SizedBox(height: 14),
                              // Segmented bar
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: SizedBox(
                                  height: 8,
                                  child: Row(children: [
                                    _barSegment((_cacheStorageMB * 100).round().clamp(0, 100), _accent),
                                    _barSegment((_imagesMB * 100).round().clamp(0, 100), _warn),
                                    _barSegment((_tempStorageMB * 100).round().clamp(0, 100), _success),
                                    _barSegment((_appDataMB * 100).round().clamp(0, 100), _purple),
                                    Expanded(child: Container(color: const Color(0xFFD0D0DA))),
                                  ]),
                                ),
                              ),
                              const SizedBox(height: 10),
                              // Legend
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  _legendDot(_accent,  'Cache'),
                                  _legendDot(_warn,    'Images'),
                                  _legendDot(_success, 'Temp'),
                                  _legendDot(_purple,  'App Data'),
                                ],
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ),

                    // ── Body ──
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 40),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([

                          // Storage Breakdown
                          _sectionHeader( 'Storage Breakdown'),
                          const SizedBox(height: 10),
                          _neuCard(
                            child: Column(children: [
                              _storageRow(
                                icon       : Icons.cached_rounded,
                                label      : 'Cache',
                                sublabel   : 'Temporary app cache files',
                                value      : _formatMB(_cacheStorageMB),
                                color      : _accent,
                                isClearable: _cacheStorageMB > 0,
                                isClearing : _isClearingCache,
                                onClear    : () => _showConfirmDialog(
                                  title    : 'Clear Cache?',
                                  message  : 'App cache will be cleared. This may slow down the app temporarily.',
                                  onConfirm: _clearCache,
                                ),
                              ),
                              _divider(),
                              _storageRow(
                                icon       : Icons.image_outlined,
                                label      : 'Cached Images',
                                sublabel   : 'Profile photos & thumbnails',
                                value      : _formatMB(_imagesMB),
                                color      : _warn,
                                isClearable: _imagesMB > 0,
                                isClearing : _isClearingImages,
                                onClear    : () => _showConfirmDialog(
                                  title    : 'Clear Cached Images?',
                                  message  : 'Profile pictures will reload from server on next open.',
                                  onConfirm: _clearImages,
                                ),
                              ),
                              _divider(),
                              _storageRow(
                                icon       : Icons.folder_special_outlined,
                                label      : 'Temp Files',
                                sublabel   : 'Temporary processing files',
                                value      : _formatMB(_tempStorageMB),
                                color      : _success,
                                isClearable: _tempStorageMB > 0,
                                isClearing : _isClearingTemp,
                                onClear    : () => _showConfirmDialog(
                                  title    : 'Clear Temp Files?',
                                  message  : 'Temporary files will be deleted.',
                                  onConfirm: _clearTempFiles,
                                ),
                              ),
                              _divider(),
                              _storageRow(
                                icon       : Icons.storage_outlined,
                                label      : 'App Data',
                                sublabel   : 'Settings, preferences & DB',
                                value      : _formatMB(_appDataMB),
                                color      : _purple,
                                isClearable: false,
                                isClearing : false,
                                onClear    : null,
                              ),
                            ]),
                          ),

                          const SizedBox(height: 22),

                          // Quick Actions
                          _sectionHeader( 'Quick Actions'),
                          const SizedBox(height: 10),
                          _neuCard(
                            child: Column(children: [
                              _actionRow(
                                icon    : Icons.cleaning_services_outlined,
                                title   : 'Clear All Clearable Storage',
                                subtitle: 'Cache + images + temp in one tap',
                                color   : _danger,
                                onTap   : _clearAll,
                              ),
                              _divider(),
                              _actionRow(
                                icon    : Icons.refresh_rounded,
                                title   : 'Recalculate Storage',
                                subtitle: 'Refresh current storage stats',
                                color   : _accent,
                                onTap   : _loadStorageData,
                              ),
                            ]),
                          ),

                          const SizedBox(height: 22),

                          // Storage Tips
                          _sectionHeader('Storage Tips'),
                          const SizedBox(height: 10),
                          _neuCard(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(children: [
                                _tipRow('Clear cache regularly to free up space and improve app speed.'),
                                _tipRow('App Data cannot be cleared without reinstalling the app.'),
                                _tipRow('Cached images reload automatically from server when cleared.'),
                                _tipRow('Temp files are auto-cleaned when storage runs low.'),
                              ]),
                            ),
                          ),

                          const SizedBox(height: 30),
                          Center(
                            child: Text(
                              '🎵  BeatRhyz — Where Music Meets Your Vibe',
                              style: GoogleFonts.lexend(
                                  color: _muted.withOpacity(0.5), fontSize: 12),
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

  // ── Helpers ──

  Widget _neuIconBtn({required IconData icon, required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width : 42, height: 42,
          decoration: BoxDecoration(
            color       : _surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow   : [
              BoxShadow(color: Colors.white.withOpacity(0.90),
                  blurRadius: 8, offset: const Offset(-3, -3)),
              BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.45),
                  blurRadius: 8, offset: const Offset(3, 3)),
            ],
          ),
          child: Icon(icon, color: _dark, size: 18),
        ),
      );

  Widget _neuCard({required Widget child}) => Container(
        width      : double.infinity,
        decoration : BoxDecoration(
          color       : _surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow   : [
            BoxShadow(color: Colors.white.withOpacity(0.90),
                blurRadius: 12, offset: const Offset(-4, -4)),
            BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.45),
                blurRadius: 12, offset: const Offset(4, 4)),
          ],
        ),
        child: child,
      );

  Widget _sectionHeader( String title) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 2),
        child: Row(children: [
        
          Text(title.toUpperCase(),
              style: GoogleFonts.lexend(
                color        : _accent,
                fontSize     : 13,
                fontWeight   : FontWeight.w700,
                letterSpacing: 1.8,
              )),
        ]),
      );

  Widget _barSegment(int flex, Color color) {
    if (flex <= 0) return const SizedBox.shrink();
    return Flexible(flex: flex, child: Container(color: color));
  }

  Widget _legendDot(Color color, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8, height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 4),
          Text(label,
              style: GoogleFonts.lexend(color: _muted, fontSize: 10)),
        ],
      );

  Widget _storageRow({
    required IconData      icon,
    required String        label,
    required String        sublabel,
    required String        value,
    required Color         color,
    required bool          isClearable,
    required bool          isClearing,
    required VoidCallback? onClear,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Container(
            width : 36, height: 36,
            decoration: BoxDecoration(
              color       : color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: GoogleFonts.lexend(
                        color: _dark, fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(sublabel,
                    style: GoogleFonts.lexend(color: _muted, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(value,
                  style: GoogleFonts.lexend(
                      color: color, fontSize: 13, fontWeight: FontWeight.w700)),
              if (isClearable && onClear != null)
                GestureDetector(
                  onTap: isClearing ? null : onClear,
                  child: isClearing
                      ? SizedBox(
                          width: 12, height: 12,
                          child: CircularProgressIndicator(
                              strokeWidth: 1.5, color: _danger))
                      : Text('Clear',
                          style: GoogleFonts.lexend(
                              color     : _danger,
                              fontSize  : 11,
                              fontWeight: FontWeight.w600)),
                )
              else if (!isClearable)
                Text('Protected',
                    style: GoogleFonts.lexend(
                        color: _muted.withOpacity(0.5), fontSize: 10)),
            ],
          ),
        ]),
      );

  Widget _actionRow({
    required IconData      icon,
    required String        title,
    required String        subtitle,
    required Color         color,
    required VoidCallback  onTap,
  }) =>
      InkWell(
        onTap        : onTap,
        borderRadius : BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Container(
              width : 36, height: 36,
              decoration: BoxDecoration(
                color       : color.withOpacity(0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 17),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.lexend(
                          color: color, fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: GoogleFonts.lexend(color: _muted, fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: color.withOpacity(0.6), size: 18),
          ]),
        ),
      );

  Widget _tipRow(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Icon(Icons.circle, color: _accent, size: 5),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text,
                  style: GoogleFonts.lexend(
                      color: _muted, fontSize: 12, height: 1.5)),
            ),
          ],
        ),
      );

  Widget _divider() => Divider(
        color    : const Color(0xFFD0D0DA),
        height   : 1,
        thickness: 0.7,
        indent   : 14,
        endIndent: 14,
      );
}