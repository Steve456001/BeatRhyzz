import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpSupportPage extends StatefulWidget {
  const HelpSupportPage({super.key});

  @override
  State<HelpSupportPage> createState() => _HelpSupportPageState();
}

class _HelpSupportPageState extends State<HelpSupportPage>
    with SingleTickerProviderStateMixin {

  // ── Palette ──
  static const Color _bg      = Color(0xFFE8E8EE);
  static const Color _surface = Color(0xFFEEEEF4);
  static const Color _dark    = Color(0xFF2C2C3E);
  static const Color _muted   = Color(0xFF9898A8);
  static const Color _accent  = Color(0xFF6060A0);
  static const Color _success = Color(0xFF2E9E75);

  late AnimationController _animController;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  int? _expandedFaqIndex;

  final List<Map<String, String>> _faqs = const [
    {
      'q': 'How do I change my BeatRhyz ID?',
      'a': 'Go to Edit Profile → Vibe Identity tab → enter your new BeatRhyz ID and tap Save Identity. Note: IDs must be unique across all users.',
    },
    {
      'q': 'Why is my profile picture not updating?',
      'a': 'After uploading a new photo, try pulling down to refresh the profile page. If the issue persists, clear app cache and try again.',
    },
    {
      'q': 'How do I share my profile with friends?',
      'a': 'On your Profile page, tap the Share button. You can share your BeatRhyz profile link via WhatsApp, Instagram, or any other app.',
    },
    {
      'q': 'Can I use BeatRhyz offline?',
      'a': 'Basic profile viewing works offline with cached data. Chat and music sync features require an active internet connection.',
    },
    {
      'q': 'How do I report a bug or issue?',
      'a': 'Use the "Report an Issue" option below or email us at support@beatrhyz.com. Include a screenshot and your BeatRhyz ID for faster resolution.',
    },
    {
      'q': 'How do I delete my account?',
      'a': 'Go to Security & Privacy → Danger Zone → Delete Account. Note: This action is permanent and cannot be undone.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim  = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content        : Text('Could not open link.',
              style: GoogleFonts.lexend(fontSize: 13)),
          backgroundColor: const Color(0xFFE05C5C),
          behavior       : SnackBarBehavior.floating,
        ));
      }
    }
  }

  Future<void> _launchEmail(String email, {String subject = ''}) async {
    final uri = Uri(
      scheme: 'mailto',
      path  : email,
      query : subject.isNotEmpty ? 'subject=$subject' : null,
    );
    await _launchUrl(uri.toString());
  }

  void _copyToClipboard(String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content        : Text('$label copied!',
          style: GoogleFonts.lexend(fontSize: 13, color: Colors.white)),
      backgroundColor: _accent,
      behavior       : SnackBarBehavior.floating,
      duration       : const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: FadeTransition(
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
                          'Help & Support',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.lexend(
                            color        : _dark,
                            fontSize     : 17,
                            fontWeight   : FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 42),
                    ]),
                  ),
                ),
              ),

              // ── Support status strip ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: _neuCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 11),
                      child: Row(children: [
                        Container(
                          width: 8, height: 8,
                          decoration: BoxDecoration(
                            shape    : BoxShape.circle,
                            color    : _success,
                            boxShadow: [BoxShadow(
                              color     : _success.withOpacity(0.45),
                              blurRadius: 6, spreadRadius: 1,
                            )],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Support is online — avg. response 2hrs',
                          style: GoogleFonts.lexend(
                            color     : _success,
                            fontSize  : 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        Icon(Icons.headset_mic_outlined,
                            color: _success, size: 16),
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

                    // ── Quick Contact ──
                    _sectionHeader( 'Quick Contact'),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: _quickContactCard(
                        icon    : Icons.email_outlined,
                        label   : 'Email Us',
                        sublabel: 'support@beatrhyz.com',
                        onTap   : () => _launchEmail('support@beatrhyz.com',
                            subject: 'BeatRhyz Support Request'),
                      )),
                      const SizedBox(width: 10),
                      Expanded(child: _quickContactCard(
                        icon    : Icons.chat_bubble_outline_rounded,
                        label   : 'Live Chat',
                        sublabel: 'Chat with us',
                        onTap   : () => _launchUrl('https://beatrhyz.com/chat'),
                      )),
                      const SizedBox(width: 10),
                      Expanded(child: _quickContactCard(
                        icon    : Icons.public_rounded,
                        label   : 'Community',
                        sublabel: 'Join Discord',
                        onTap   : () => _launchUrl('https://discord.gg/beatrhyz'),
                      )),
                    ]),

                    const SizedBox(height: 22),

                    // ── Get Help ──
                    _sectionHeader('Get Help'),
                    const SizedBox(height: 10),
                    _neuCard(
                      child: Column(children: [
                        _helpRow(
                          icon    : Icons.bug_report_outlined,
                          title   : 'Report an Issue',
                          subtitle: 'Something not working? Let us know',
                          onTap   : () => _launchEmail('bugs@beatrhyz.com',
                              subject: 'Bug Report — BeatRhyz'),
                        ),
                        _divider(),
                        _helpRow(
                          icon    : Icons.lightbulb_outline_rounded,
                          title   : 'Feature Request',
                          subtitle: 'Suggest ideas to improve BeatRhyz',
                          onTap   : () => _launchEmail('feedback@beatrhyz.com',
                              subject: 'Feature Request — BeatRhyz'),
                        ),
                        _divider(),
                        _helpRow(
                          icon    : Icons.privacy_tip_outlined,
                          title   : 'Privacy Concern',
                          subtitle: 'Report a privacy or data issue',
                          onTap   : () => _launchEmail('privacy@beatrhyz.com',
                              subject: 'Privacy Concern — BeatRhyz'),
                        ),
                        _divider(),
                        _helpRow(
                          icon    : Icons.flag_outlined,
                          title   : 'Report a User',
                          subtitle: 'Report inappropriate behavior',
                          onTap   : () => _launchEmail('report@beatrhyz.com',
                              subject: 'User Report — BeatRhyz'),
                        ),
                      ]),
                    ),

                    const SizedBox(height: 22),

                    // ── FAQ ──
                    _sectionHeader( 'Frequently Asked'),
                    const SizedBox(height: 10),
                    _neuCard(
                      child: Column(
                        children: List.generate(_faqs.length, (i) {
                          final faq        = _faqs[i];
                          final isExpanded = _expandedFaqIndex == i;
                          final isLast     = i == _faqs.length - 1;
                          return Column(children: [
                            InkWell(
                              onTap: () => setState(() =>
                                  _expandedFaqIndex = isExpanded ? null : i),
                              borderRadius: BorderRadius.vertical(
                                top   : i == 0
                                    ? const Radius.circular(14)
                                    : Radius.zero,
                                bottom: isLast
                                    ? const Radius.circular(14)
                                    : Radius.zero,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 13),
                                child: Row(children: [
                                  Container(
                                    width : 28, height: 28,
                                    decoration: BoxDecoration(
                                      color       : isExpanded
                                          ? _accent.withOpacity(0.18)
                                          : _accent.withOpacity(0.08),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      isExpanded
                                          ? Icons.remove_rounded
                                          : Icons.add_rounded,
                                      color: _accent, size: 15,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      faq['q']!,
                                      style: GoogleFonts.lexend(
                                        color     : isExpanded ? _accent : _dark,
                                        fontSize  : 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ]),
                              ),
                            ),
                            AnimatedCrossFade(
                              duration      : const Duration(milliseconds: 220),
                              crossFadeState: isExpanded
                                  ? CrossFadeState.showFirst
                                  : CrossFadeState.showSecond,
                              firstChild: Container(
                                width  : double.infinity,
                                padding: const EdgeInsets.fromLTRB(54, 0, 14, 14),
                                child: Text(
                                  faq['a']!,
                                  style: GoogleFonts.lexend(
                                      color: _muted, fontSize: 12, height: 1.5),
                                ),
                              ),
                              secondChild: const SizedBox.shrink(),
                            ),
                            if (!isLast) _divider(),
                          ]);
                        }),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // ── Resources ──
                    _sectionHeader('Resources'),
                    const SizedBox(height: 10),
                    _neuCard(
                      child: Column(children: [
                        _helpRow(
                          icon    : Icons.menu_book_outlined,
                          title   : 'User Guide',
                          subtitle: 'Learn how to use BeatRhyz',
                          trailing: Icons.open_in_new_rounded,
                          onTap   : () => _launchUrl('https://beatrhyz.com/guide'),
                        ),
                        _divider(),
                        _helpRow(
                          icon    : Icons.gavel_outlined,
                          title   : 'Terms of Service',
                          subtitle: 'Read our terms and conditions',
                          trailing: Icons.open_in_new_rounded,
                          onTap   : () => _launchUrl('https://beatrhyz.com/terms'),
                        ),
                        _divider(),
                        _helpRow(
                          icon    : Icons.shield_outlined,
                          title   : 'Privacy Policy',
                          subtitle: 'How we handle your data',
                          trailing: Icons.open_in_new_rounded,
                          onTap   : () => _launchUrl('https://beatrhyz.com/privacy'),
                        ),
                      ]),
                    ),

                    const SizedBox(height: 22),

                    // ── Contact Info ──
                    _sectionHeader('Contact Info'),
                    const SizedBox(height: 10),
                    _neuCard(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(children: [
                          _contactInfoRow(
                            icon  : Icons.email_outlined,
                            label : 'General Support',
                            value : 'support@beatrhyz.com',
                            onCopy: () => _copyToClipboard(
                                'support@beatrhyz.com', 'Email'),
                          ),
                          const SizedBox(height: 12),
                          _divider(),
                          const SizedBox(height: 12),
                          _contactInfoRow(
                            icon  : Icons.language_rounded,
                            label : 'Website',
                            value : 'www.beatrhyz.com',
                            onCopy: () => _copyToClipboard(
                                'https://beatrhyz.com', 'Website URL'),
                          ),
                          const SizedBox(height: 12),
                          _divider(),
                          const SizedBox(height: 12),
                          _contactInfoRow(
                            icon    : Icons.access_time_rounded,
                            label   : 'Support Hours',
                            value   : 'Mon–Sat, 9AM – 9PM IST',
                            showCopy: false,
                          ),
                        ]),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // ── App version strip ──
                    _neuCard(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 14, horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(children: [
                              Icon(Icons.music_note_rounded,
                                  color: _accent, size: 16),
                              const SizedBox(width: 8),
                              Text('BeatRhyz',
                                  style: GoogleFonts.lexend(
                                      color     : _dark,
                                      fontSize  : 13,
                                      fontWeight: FontWeight.w600)),
                            ]),
                            Text('v1.0.0',
                                style: GoogleFonts.lexend(
                                    color: _muted, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),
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

  Widget _quickContactCard({
    required IconData icon,
    required String label,
    required String sublabel,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color       : _surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow   : [
              BoxShadow(color: Colors.white.withOpacity(0.90),
                  blurRadius: 10, offset: const Offset(-3, -3)),
              BoxShadow(color: const Color(0xFFA8A8B8).withOpacity(0.45),
                  blurRadius: 10, offset: const Offset(3, 3)),
            ],
          ),
          child: Column(children: [
            Container(
              width : 38, height: 38,
              decoration: BoxDecoration(
                color       : _accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: _accent, size: 17),
            ),
            const SizedBox(height: 8),
            Text(label,
                textAlign: TextAlign.center,
                style: GoogleFonts.lexend(
                    color: _dark, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(sublabel,
                textAlign: TextAlign.center,
                maxLines : 1,
                overflow : TextOverflow.ellipsis,
                style    : GoogleFonts.lexend(color: _muted, fontSize: 10)),
          ]),
        ),
      );

  Widget _helpRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    IconData? trailing,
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
                color       : _accent.withOpacity(0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: _accent, size: 17),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.lexend(
                          color     : _dark,
                          fontSize  : 14,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: GoogleFonts.lexend(color: _muted, fontSize: 12)),
                ],
              ),
            ),
            Icon(trailing ?? Icons.chevron_right_rounded,
                color: _accent.withOpacity(0.6), size: 18),
          ]),
        ),
      );

  Widget _contactInfoRow({
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? onCopy,
    bool showCopy = true,
  }) =>
      Row(children: [
        Container(
          width : 34, height: 34,
          decoration: BoxDecoration(
            color       : _accent.withOpacity(0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _accent, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.lexend(color: _muted, fontSize: 11)),
              const SizedBox(height: 2),
              Text(value,
                  style: GoogleFonts.lexend(
                      color     : _dark,
                      fontSize  : 13,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        if (showCopy && onCopy != null)
          GestureDetector(
            onTap: onCopy,
            child: Icon(Icons.copy_rounded,
                color: _accent.withOpacity(0.7), size: 16),
          ),
      ]);

  Widget _divider() => Divider(
        color    : const Color(0xFFD0D0DA),
        height   : 1,
        thickness: 0.7,
        indent   : 14,
        endIndent: 14,
      );
}