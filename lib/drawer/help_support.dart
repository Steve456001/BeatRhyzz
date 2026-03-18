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
  // ── Colors ──
  static const _bgColor = Color(0xFF0B0E14);
  static const _headerColor = Color(0xFF0D1018);
  static const _cardColor = Color(0xFF11141D);
  static const _accentColor = Color(0xFF8FA2FF);
  static const _subtitleColor = Color(0xFF9DA3AE);
  static const _dividerColor = Color(0xFF1E2330);
  static const _successColor = Color(0xFF4ECBA7);

  // ── Animation ──
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // ── FAQ expanded states ──
  int? _expandedFaqIndex;

  // ── FAQ data ──
  final List<Map<String, String>> _faqs = const [
    {
      'q': 'How do I change my BeatRhyz ID?',
      'a':
          'Go to Edit Profile → Vibe Identity tab → enter your new BeatRhyz ID and tap Save Identity. Note: IDs must be unique across all users.',
    },
    {
      'q': 'Why is my profile picture not updating?',
      'a':
          'After uploading a new photo, try pulling down to refresh the profile page. If the issue persists, clear app cache and try again.',
    },
    {
      'q': 'How do I share my profile with friends?',
      'a':
          'On your Profile page, tap the Share button. You can share your BeatRhyz profile link via WhatsApp, Instagram, or any other app.',
    },
    {
      'q': 'Can I use BeatRhyz offline?',
      'a':
          'Basic profile viewing works offline with cached data. Chat and music sync features require an active internet connection.',
    },
    {
      'q': 'How do I report a bug or issue?',
      'a':
          'Use the "Report an Issue" option below or email us at support@beatrhyz.com. Include a screenshot and your BeatRhyz ID for faster resolution.',
    },
    {
      'q': 'How do I delete my account?',
      'a':
          'Go to Security & Privacy → Danger Zone → Delete Account. Note: This action is permanent and cannot be undone.',
    },
  ];

  @override
  void initState() {
    super.initState();
    debugPrint('🚀 [HelpSupport] Page initialized');
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
        CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
    debugPrint('🎬 [HelpSupport] Page animation started');
  }

  @override
  void dispose() {
    debugPrint('🗑️ [HelpSupport] Disposing resources');
    _animController.dispose();
    super.dispose();
  }

  // Launch URL helper.
  Future<void> _launchUrl(String url) async {
    debugPrint('🔗 [HelpSupport] Launching URL: $url');
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      debugPrint('✅ [HelpSupport] URL launched successfully');
    } else {
      debugPrint('❌ [HelpSupport] Could not launch URL: $url');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open link.',
                style: GoogleFonts.lexend(fontSize: 13)),
            backgroundColor: const Color(0xFFFF6B6B),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // Launch email.
  Future<void> _launchEmail(String email, {String subject = ''}) async {
    debugPrint('📧 [HelpSupport] Opening email to: $email subject: $subject');
    final uri = Uri(
      scheme: 'mailto',
      path: email,
      query: subject.isNotEmpty ? 'subject=$subject' : null,
    );
    await _launchUrl(uri.toString());
  }

  // Copy to clipboard.
  void _copyToClipboard(String value, String label) {
    debugPrint('📋 [HelpSupport] Copied to clipboard: $label');
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied!',
            style: GoogleFonts.lexend(fontSize: 13)),
        backgroundColor: _accentColor,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('🏗️ [HelpSupport] build() called');
    return Scaffold(
      backgroundColor: _bgColor,
      body: FadeTransition(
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
                        bottom: Radius.circular(28)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Back + title row.
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              debugPrint(
                                  '🔙 [HelpSupport] Back button tapped');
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
                              'Help & Support',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.lexend(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 23),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Support status banner.
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: _successColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: _successColor.withValues(alpha: 0.2),
                              width: 0.8),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _successColor,
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        _successColor.withValues(alpha: 0.55),
                                    blurRadius: 6,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Support is online — avg. response 2hrs',
                              style: GoogleFonts.lexend(
                                color: _successColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.headset_mic_outlined,
                                color: _successColor, size: 16),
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

                    // ── Quick Contact ──
                    _SectionHeader(emoji: '⚡', title: 'Quick Contact'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _QuickContactCard(
                            icon: Icons.email_outlined,
                            label: 'Email Us',
                            sublabel: 'support@beatrhyz.com',
                            onTap: () {
                              debugPrint(
                                  '📧 [HelpSupport] Email Us tapped');
                              _launchEmail(
                                'support@beatrhyz.com',
                                subject: 'BeatRhyz Support Request',
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickContactCard(
                            icon: Icons.chat_bubble_outline_rounded,
                            label: 'Live Chat',
                            sublabel: 'Chat with us',
                            onTap: () {
                              debugPrint(
                                  '💬 [HelpSupport] Live Chat tapped');
                              _launchUrl('https://beatrhyz.com/chat');
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickContactCard(
                            icon: Icons.public_rounded,
                            label: 'Community',
                            sublabel: 'Join Discord',
                            onTap: () {
                              debugPrint(
                                  '🌐 [HelpSupport] Community tapped');
                              _launchUrl('https://discord.gg/beatrhyz');
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // ── Get Help ──
                    _SectionHeader(emoji: '🛠️', title: 'Get Help'),
                    const SizedBox(height: 8),
                    _HelpCard(
                      children: [
                        _HelpRow(
                          icon: Icons.bug_report_outlined,
                          title: 'Report an Issue',
                          subtitle: 'Something not working? Let us know',
                          onTap: () {
                            debugPrint(
                                '🐛 [HelpSupport] Report an Issue tapped');
                            _launchEmail(
                              'bugs@beatrhyz.com',
                              subject: 'Bug Report — BeatRhyz',
                            );
                          },
                        ),
                        _divider(),
                        _HelpRow(
                          icon: Icons.lightbulb_outline_rounded,
                          title: 'Feature Request',
                          subtitle: 'Suggest ideas to improve BeatRhyz',
                          onTap: () {
                            debugPrint(
                                '💡 [HelpSupport] Feature Request tapped');
                            _launchEmail(
                              'feedback@beatrhyz.com',
                              subject: 'Feature Request — BeatRhyz',
                            );
                          },
                        ),
                        _divider(),
                        _HelpRow(
                          icon: Icons.privacy_tip_outlined,
                          title: 'Privacy Concern',
                          subtitle: 'Report a privacy or data issue',
                          onTap: () {
                            debugPrint(
                                '🔒 [HelpSupport] Privacy Concern tapped');
                            _launchEmail(
                              'privacy@beatrhyz.com',
                              subject: 'Privacy Concern — BeatRhyz',
                            );
                          },
                        ),
                        _divider(),
                        _HelpRow(
                          icon: Icons.flag_outlined,
                          title: 'Report a User',
                          subtitle: 'Report inappropriate behavior',
                          onTap: () {
                            debugPrint(
                                '🚩 [HelpSupport] Report a User tapped');
                            _launchEmail(
                              'report@beatrhyz.com',
                              subject: 'User Report — BeatRhyz',
                            );
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // ── FAQ ──
                    _SectionHeader(
                        emoji: '❓', title: 'Frequently Asked'),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: _cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: _dividerColor, width: 0.8),
                      ),
                      child: Column(
                        children: List.generate(_faqs.length, (i) {
                          final faq = _faqs[i];
                          final isExpanded = _expandedFaqIndex == i;
                          final isLast = i == _faqs.length - 1;
                          return Column(
                            children: [
                              InkWell(
                                onTap: () {
                                  debugPrint(
                                    '❓ [HelpSupport] FAQ #$i tapped — isExpanded=$isExpanded',
                                  );
                                  setState(() {
                                    _expandedFaqIndex =
                                        isExpanded ? null : i;
                                  });
                                },
                                borderRadius: BorderRadius.vertical(
                                  top: i == 0
                                      ? const Radius.circular(16)
                                      : Radius.zero,
                                  bottom: isLast
                                      ? const Radius.circular(16)
                                      : Radius.zero,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 14),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 28,
                                        height: 28,
                                        decoration: BoxDecoration(
                                          color: isExpanded
                                              ? _accentColor.withValues(
                                                  alpha: 0.18)
                                              : _accentColor.withValues(
                                                  alpha: 0.08),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Icon(
                                          isExpanded
                                              ? Icons.remove_rounded
                                              : Icons.add_rounded,
                                          color: _accentColor,
                                          size: 15,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          faq['q']!,
                                          style: GoogleFonts.lexend(
                                            color: isExpanded
                                                ? _accentColor
                                                : Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              AnimatedCrossFade(
                                duration:
                                    const Duration(milliseconds: 220),
                                crossFadeState: isExpanded
                                    ? CrossFadeState.showFirst
                                    : CrossFadeState.showSecond,
                                firstChild: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.fromLTRB(
                                      54, 0, 14, 14),
                                  child: Text(
                                    faq['a']!,
                                    style: GoogleFonts.lexend(
                                      color: _subtitleColor,
                                      fontSize: 12,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                                secondChild: const SizedBox.shrink(),
                              ),
                              if (!isLast)
                                const Divider(
                                  color: _dividerColor,
                                  height: 1,
                                  thickness: 0.7,
                                  indent: 14,
                                  endIndent: 14,
                                ),
                            ],
                          );
                        }),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // ── Resources ──
                    _SectionHeader(emoji: '📚', title: 'Resources'),
                    const SizedBox(height: 8),
                    _HelpCard(
                      children: [
                        _HelpRow(
                          icon: Icons.menu_book_outlined,
                          title: 'User Guide',
                          subtitle: 'Learn how to use BeatRhyz',
                          trailing: Icons.open_in_new_rounded,
                          onTap: () {
                            debugPrint(
                                '📖 [HelpSupport] User Guide tapped');
                            _launchUrl('https://beatrhyz.com/guide');
                          },
                        ),
                        _divider(),
                        _HelpRow(
                          icon: Icons.gavel_outlined,
                          title: 'Terms of Service',
                          subtitle: 'Read our terms and conditions',
                          trailing: Icons.open_in_new_rounded,
                          onTap: () {
                            debugPrint(
                                '📜 [HelpSupport] Terms of Service tapped');
                            _launchUrl('https://beatrhyz.com/terms');
                          },
                        ),
                        _divider(),
                        _HelpRow(
                          icon: Icons.shield_outlined,
                          title: 'Privacy Policy',
                          subtitle: 'How we handle your data',
                          trailing: Icons.open_in_new_rounded,
                          onTap: () {
                            debugPrint(
                                '🔒 [HelpSupport] Privacy Policy tapped');
                            _launchUrl('https://beatrhyz.com/privacy');
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // ── Contact Info ──
                    _SectionHeader(emoji: '📬', title: 'Contact Info'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: _dividerColor, width: 0.8),
                      ),
                      child: Column(
                        children: [
                          _ContactInfoRow(
                            icon: Icons.email_outlined,
                            label: 'General Support',
                            value: 'support@beatrhyz.com',
                            onCopy: () => _copyToClipboard(
                                'support@beatrhyz.com', 'Email'),
                          ),
                          const SizedBox(height: 12),
                          Divider(
                              color: _dividerColor,
                              height: 1,
                              thickness: 0.7),
                          const SizedBox(height: 12),
                          _ContactInfoRow(
                            icon: Icons.language_rounded,
                            label: 'Website',
                            value: 'www.beatrhyz.com',
                            onCopy: () => _copyToClipboard(
                                'https://beatrhyz.com', 'Website URL'),
                          ),
                          const SizedBox(height: 12),
                          Divider(
                              color: _dividerColor,
                              height: 1,
                              thickness: 0.7),
                          const SizedBox(height: 12),
                          _ContactInfoRow(
                            icon: Icons.access_time_rounded,
                            label: 'Support Hours',
                            value: 'Mon–Sat, 9AM – 9PM IST',
                            showCopy: false,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),

                    // ── App version strip ──
                    Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 14, horizontal: 16),
                      decoration: BoxDecoration(
                        color: _cardColor,
                        borderRadius: BorderRadius.circular(14),
                        border:
                            Border.all(color: _dividerColor, width: 0.8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.music_note_rounded,
                                  color: _accentColor, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                'BeatRhyz',
                                style: GoogleFonts.lexend(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            'v1.0.0',
                            style: GoogleFonts.lexend(
                              color: _subtitleColor,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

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

  Widget _divider() => const Divider(
        color: _dividerColor,
        height: 1,
        thickness: 0.7,
        indent: 14,
        endIndent: 14,
      );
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

// ── Quick Contact Card (3-col grid) ──
class _QuickContactCard extends StatelessWidget {
  const _QuickContactCard({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String sublabel;
  final VoidCallback onTap;

  static const _accentColor = Color(0xFF8FA2FF);
  static const _subtitleColor = Color(0xFF9DA3AE);
  static const _cardColor = Color(0xFF11141D);
  static const _dividerColor = Color(0xFF1E2330);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _dividerColor, width: 0.8),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: _accentColor, size: 18),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.lexend(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sublabel,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.lexend(
                color: _subtitleColor,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Help Card wrapper ──
class _HelpCard extends StatelessWidget {
  const _HelpCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF11141D),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E2330), width: 0.8),
      ),
      child: Column(children: children),
    );
  }
}

// ── Help Row ──
class _HelpRow extends StatelessWidget {
  const _HelpRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final IconData? trailing;

  static const _accentColor = Color(0xFF8FA2FF);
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
                color: _accentColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: _accentColor, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.lexend(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: GoogleFonts.lexend(
                          color: _subtitleColor, fontSize: 12)),
                ],
              ),
            ),
            Icon(
              trailing ?? Icons.chevron_right_rounded,
              color: _accentColor.withValues(alpha: 0.6),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Contact Info Row ──
class _ContactInfoRow extends StatelessWidget {
  const _ContactInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onCopy,
    this.showCopy = true,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onCopy;
  final bool showCopy;

  static const _accentColor = Color(0xFF8FA2FF);
  static const _subtitleColor = Color(0xFF9DA3AE);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _accentColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _accentColor, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.lexend(
                      color: _subtitleColor, fontSize: 11)),
              const SizedBox(height: 2),
              Text(value,
                  style: GoogleFonts.lexend(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        if (showCopy && onCopy != null)
          GestureDetector(
            onTap: onCopy,
            child: Icon(Icons.copy_rounded,
                color: _accentColor.withValues(alpha: 0.7), size: 16),
          ),
      ],
    );
  }
}