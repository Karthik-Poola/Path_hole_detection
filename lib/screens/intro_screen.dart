import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'login_screen.dart';
import 'signup_screen.dart';

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with TickerProviderStateMixin {
  late final AnimationController _heroController;
  late final AnimationController _floatController;
  late final Animation<double> _heroFade;
  late final Animation<Offset> _heroSlide;
  late final PageController _pageController;
  Timer? _carouselTimer;
  int _currentPage = 0;

  final List<_FeatureItem> _features = const [
    _FeatureItem(
      icon: Icons.radar_rounded,
      title: 'Live AI Scan',
      desc: 'Detect potholes in real time with an onboard vision pipeline.',
      color: Color(0xFF53B7FF),
      stat: '98%',
    ),
    _FeatureItem(
      icon: Icons.route_rounded,
      title: 'Risk Mapping',
      desc: 'Track danger zones across roads with instant severity filters.',
      color: Color(0xFFFFB347),
      stat: '24/7',
    ),
    _FeatureItem(
      icon: Icons.notifications_active_rounded,
      title: 'Driver Alerts',
      desc: 'Warn nearby drivers before they reach road damage hotspots.',
      color: Color(0xFF5CE1A8),
      stat: '100m',
    ),
  ];

  final List<_TeamMember> _team = const [
    _TeamMember(
      name: 'Karthik P',
      role: 'Project Lead',
      desc: 'Shaped the detection pipeline, system design, and core AI flow.',
      accent: Color(0xFF53B7FF),
    ),
    _TeamMember(
      name: 'Mobile Team',
      role: 'Flutter Experience',
      desc:
          'Built the app shell, maps, and camera-driven road reporting flows.',
      accent: Color(0xFFFFB347),
    ),
    _TeamMember(
      name: 'Backend Team',
      role: 'Data Platform',
      desc: 'Connected Firebase, reporting APIs, and live pothole management.',
      accent: Color(0xFF5CE1A8),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _heroController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..forward();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat(reverse: true);
    _heroFade = CurvedAnimation(
      parent: _heroController,
      curve: Curves.easeOutCubic,
    );
    _heroSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _heroController,
      curve: Curves.easeOutCubic,
    ));
    _pageController = PageController(viewportFraction: 0.82);
    _carouselTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_pageController.hasClients) {
        return;
      }
      final nextPage = (_currentPage + 1) % _features.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _carouselTimer?.cancel();
    _heroController.dispose();
    _floatController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06101D),
      body: Stack(
        children: [
          const Positioned.fill(child: _BackdropGlow()),
          FadeTransition(
            opacity: _heroFade,
            child: SlideTransition(
              position: _heroSlide,
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 36),
                child: Column(
                  children: [
                    _buildHero(),
                    _buildFeatureSection(),
                    _buildTeamSection(),
                    _buildActionPanel(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero() {
    return SizedBox(
      height: 600,
      child: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF10233A),
                  Color(0xFF091423),
                  Color(0xFF06101D),
                ],
              ),
            ),
          ),
          Positioned(
            top: 84,
            left: -20,
            child: AnimatedBuilder(
              animation: _floatController,
              builder: (_, __) => Transform.translate(
                offset: Offset(0, -12 * _floatController.value),
                child:
                    _orb(const Color(0xFF53B7FF).withValues(alpha: 0.16), 160),
              ),
            ),
          ),
          Positioned(
            right: -30,
            top: 140,
            child: AnimatedBuilder(
              animation: _floatController,
              builder: (_, __) => Transform.translate(
                offset: Offset(0, 14 * _floatController.value),
                child:
                    _orb(const Color(0xFFFFB347).withValues(alpha: 0.14), 190),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBadge(),
                  const Spacer(),
                  Center(
                    child: AnimatedBuilder(
                      animation: _floatController,
                      builder: (_, __) => Transform.translate(
                        offset: Offset(0, -8 * _floatController.value),
                        child: _buildHeroRadar(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Road intelligence\nfor every ride.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Pothole Guard AI turns road scans into live warnings, mapped danger zones, and actionable reports for faster maintenance.',
                    style: TextStyle(
                      color: Color(0xFFA6B6C8),
                      fontSize: 15,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: const [
                      Expanded(
                        child: _MetricTile(
                          value: '3x',
                          label: 'faster inspection',
                          accent: Color(0xFF53B7FF),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: _MetricTile(
                          value: '24/7',
                          label: 'live visibility',
                          accent: Color(0xFFFFB347),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt_rounded, color: Color(0xFF5CE1A8), size: 16),
          SizedBox(width: 8),
          Text(
            'AI surveillance online',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroRadar() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 220,
          height: 220,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF53B7FF).withValues(alpha: 0.2),
            ),
          ),
        ),
        Container(
          width: 170,
          height: 170,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF53B7FF).withValues(alpha: 0.18),
            ),
          ),
        ),
        Container(
          width: 126,
          height: 126,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF163251), Color(0xFF0A1A2B)],
            ),
            border: Border.all(color: const Color(0xFF53B7FF), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF53B7FF).withValues(alpha: 0.25),
                blurRadius: 24,
                spreadRadius: 4,
              ),
            ],
          ),
          child: const Icon(
            Icons.radar_rounded,
            color: Color(0xFF53B7FF),
            size: 56,
          ),
        ),
        Positioned(
          top: 34,
          right: 8,
          child: _floatingTag('Live map', const Color(0xFFFFB347)),
        ),
        Positioned(
          bottom: 26,
          left: 0,
          child: _floatingTag('Driver alert', const Color(0xFF5CE1A8)),
        ),
      ],
    );
  }

  Widget _buildFeatureSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'MISSION CONTROL',
            style: TextStyle(
              color: Color(0xFF6C8099),
              fontSize: 11,
              letterSpacing: 2.8,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'A sharper UI for real-world road response.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Swipe through the core capabilities powering detection, navigation, and reporting.',
            style: TextStyle(
              color: Color(0xFFA6B6C8),
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 220,
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (value) => setState(() => _currentPage = value),
              itemCount: _features.length,
              itemBuilder: (context, index) {
                final feature = _features[index];
                final active = index == _currentPage;
                return AnimatedPadding(
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  padding: EdgeInsets.only(
                    right: 14,
                    top: active ? 0 : 18,
                    bottom: active ? 0 : 10,
                  ),
                  child: _FeatureCard(feature: feature, active: active),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              _features.length,
              (index) => AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: _currentPage == index ? 28 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _currentPage == index
                      ? _features[index].color
                      : const Color(0xFF29415D),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TEAM',
            style: TextStyle(
              color: Color(0xFF6C8099),
              fontSize: 11,
              letterSpacing: 2.8,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Built by a cross-functional road safety crew.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          ..._team.asMap().entries.map((entry) {
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 550 + (entry.key * 140)),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, 18 * (1 - value)),
                  child: child,
                ),
              ),
              child: _TeamCard(member: entry.value),
            );
          }),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => launchUrl(
              Uri.parse('https://github.com'),
              mode: LaunchMode.externalApplication,
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF0C1726),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF223953)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.code_rounded, color: Color(0xFF53B7FF), size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'View the project repository',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_outward_rounded,
                    color: Color(0xFF6C8099),
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionPanel() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF10233A), Color(0xFF0B1624)],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ready to launch',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Sign in to review live detections, inspect the map, and manage pothole reports from the field.',
              style: TextStyle(
                color: Color(0xFFA6B6C8),
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            _ActionButton(
              label: 'LOGIN',
              fill: false,
              accent: const Color(0xFF53B7FF),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _ActionButton(
              label: 'SIGN UP',
              fill: true,
              accent: const Color(0xFFFFB347),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SignupScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _floatingTag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1725).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _orb(Color color, double size) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: color, blurRadius: 70, spreadRadius: 18),
          ],
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.feature, required this.active});

  final _FeatureItem feature;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: active
              ? [
                  feature.color.withValues(alpha: 0.24),
                  const Color(0xFF0B1828),
                ]
              : [
                  const Color(0xFF0C1726),
                  const Color(0xFF0A1523),
                ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: active
              ? feature.color.withValues(alpha: 0.65)
              : const Color(0xFF223953),
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: feature.color.withValues(alpha: 0.18),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: feature.color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(feature.icon, color: feature.color, size: 28),
              ),
              const Spacer(),
              Text(
                feature.stat,
                style: TextStyle(
                  color: feature.color,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            feature.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            feature.desc,
            style: const TextStyle(
              color: Color(0xFFA6B6C8),
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamCard extends StatelessWidget {
  const _TeamCard({required this.member});

  final _TeamMember member;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF0C1726),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF223953)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: member.accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.person_rounded, color: member.accent, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  member.role,
                  style: TextStyle(
                    color: member.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  member.desc,
                  style: const TextStyle(
                    color: Color(0xFFA6B6C8),
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatefulWidget {
  const _ActionButton({
    required this.label,
    required this.fill,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool fill;
  final Color accent;
  final VoidCallback onTap;

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 140),
        scale: _pressed ? 0.98 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: widget.fill ? widget.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: widget.accent),
            boxShadow: widget.fill
                ? [
                    BoxShadow(
                      color: widget.accent.withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              widget.label,
              style: TextStyle(
                color: widget.fill ? const Color(0xFF06101D) : widget.accent,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.6,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.value,
    required this.label,
    required this.accent,
  });

  final String value;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFA6B6C8),
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _BackdropGlow extends StatelessWidget {
  const _BackdropGlow();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topLeft,
          radius: 1.5,
          colors: [Color(0xFF10233A), Color(0xFF06101D)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -80,
            right: -40,
            child: _glow(const Color(0xFF53B7FF).withValues(alpha: 0.12), 220),
          ),
          Positioned(
            top: 420,
            left: -50,
            child: _glow(const Color(0xFFFFB347).withValues(alpha: 0.1), 200),
          ),
          Positioned(
            bottom: 80,
            right: -30,
            child: _glow(const Color(0xFF5CE1A8).withValues(alpha: 0.08), 180),
          ),
        ],
      ),
    );
  }

  static Widget _glow(Color color, double size) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: color, blurRadius: 80, spreadRadius: 20)
          ],
        ),
      ),
    );
  }
}

class _FeatureItem {
  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.desc,
    required this.color,
    required this.stat,
  });

  final IconData icon;
  final String title;
  final String desc;
  final Color color;
  final String stat;
}

class _TeamMember {
  const _TeamMember({
    required this.name,
    required this.role,
    required this.desc,
    required this.accent,
  });

  final String name;
  final String role;
  final String desc;
  final Color accent;
}
