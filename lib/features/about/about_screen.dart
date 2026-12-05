import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/surface_card.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Scaffold(
      backgroundColor: t.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: () => context.canPop() ? context.pop() : context.go('/settings'),
        ),
        title: Text(
          'About',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: t.inkMuted,
              ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            Space.screen,
            Space.xs,
            Space.screen,
            Space.xxl,
          ),
          children: [
            _AppIdentity(),
            const SizedBox(height: Space.xl),
            const _TrustPoints(),
            const SizedBox(height: Space.xl),
            const Eyebrow('PRIVACY POLICY'),
            const SizedBox(height: Space.sm),
            const _PrivacyCard(),
            const SizedBox(height: Space.xl),
            const Eyebrow('OPEN SOURCE'),
            const SizedBox(height: Space.sm),
            _LicensesRow(),
            const SizedBox(height: Space.xl),
            const Eyebrow('DEVELOPER'),
            const SizedBox(height: Space.sm),
            SurfaceCard(
                            child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: t.surfaceMuted,
                      borderRadius: BorderRadius.circular(Radii.xs),
                    ),
                    child: Icon(
                      LucideIcons.code,
                      size: 18,
                      color: t.inkMuted,
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Independent publisher',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Developer name and contact details are supplied by '
                          'the publisher in the Google Play listing before '
                          'release. No placeholder address is used in the app.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: t.inkMuted,
                                height: 1.45,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.xl),
            Center(
              child: Text(
                'HabitFlow · made to be kept, quietly',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: t.inkFaint,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppIdentity extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        final info = snapshot.data;
        final version = info == null
            ? '1.0.0'
            : '${info.version} (${info.buildNumber})';
        return Column(
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: t.border),
                boxShadow: [
                  BoxShadow(
                    color: t.shadow,
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(21),
                child: Image.asset(
                  'assets/images/app_icon.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: Space.md),
            Text(
              'HabitFlow',
              style: textTheme.displaySmall?.copyWith(
                fontSize: 32,
                color: t.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Version $version',
              style: textTheme.bodySmall?.copyWith(color: t.inkFaint),
            ),
            const SizedBox(height: Space.md),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Text(
                'A quiet, offline daily habit tracker. One place for the small '
                'things you choose to keep doing.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: t.inkMuted,
                  height: 1.55,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TrustPoints extends StatelessWidget {
  const _TrustPoints();

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return Row(
      children: [
        Expanded(
          child: _TrustPoint(
            icon: LucideIcons.smartphone,
            label: 'Stored on device',
            tokens: t,
          ),
        ),
        const SizedBox(width: Space.xs),
        Expanded(
          child: _TrustPoint(
            icon: LucideIcons.shieldCheck,
            label: 'No tracking',
            tokens: t,
          ),
        ),
        const SizedBox(width: Space.xs),
        Expanded(
          child: _TrustPoint(
            icon: LucideIcons.bellOff,
            label: 'Optional reminders',
            tokens: t,
          ),
        ),
      ],
    );
  }
}

class _TrustPoint extends StatelessWidget {
  const _TrustPoint({
    required this.icon,
    required this.label,
    required this.tokens,
  });

  final IconData icon;
  final String label;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.xs,
        vertical: Space.sm,
      ),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: tokens.primaryDeep),
          const SizedBox(height: 5),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: tokens.inkMuted,
                  fontSize: 9.5,
                  letterSpacing: 0.2,
                ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SurfaceCard(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: t.primarySoft,
                  borderRadius: BorderRadius.circular(Radii.xs),
                ),
                child: Icon(
                  LucideIcons.shieldCheck,
                  size: 19,
                  color: t.primaryDeep,
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(
                  'Privacy, plainly',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          _PolicySection(
            title: 'What the app stores',
            body:
                'HabitFlow stores your habits, optional notes, completion dates '
                'and display preferences in a private database on this device. '
                'This information is used only to show your own dashboard, '
                'calendar and statistics.',
          ),
          _PolicySection(
            title: 'What the app never does',
            body:
                'There is no account, login or cloud sync. HabitFlow has no '
                'analytics, advertising or tracking SDKs, and contains no '
                'Firebase services. The app does not request the Android '
                'internet permission, so it cannot send your habit data to a '
                'server. Nothing is sold or shared.',
          ),
          _PolicySection(
            title: 'Reminders',
            body:
                'Reminders are optional and scheduled locally by Android. If '
                'you enable one, the app asks for the notification permission. '
                'Turning reminders off or deleting a habit cancels its '
                'scheduled notifications. Habit names may appear in the '
                'notification; lock-screen visibility is set to private.',
          ),
          _PolicySection(
            title: 'Your control',
            body:
                'You can delete a single habit, or use Settings → Clear all '
                'data to remove every habit and completion. Uninstalling the app '
                'removes its local storage. HabitFlow disables Android cloud '
                'backup for its app data so habit records are not copied into '
                'your Google backup by the app. You can still create your own '
                'device backup if you choose.',
          ),
          _PolicySection(
            title: 'Permissions',
            body:
                'The only runtime permission HabitFlow may request is '
                'notifications, and only when you choose to create a reminder. '
                'It does not request location, contacts, camera, microphone or '
                'storage access.',
          ),
          _PolicySection(
            title: 'Children and changes',
            body:
                'HabitFlow has no accounts and collects no personal '
                'information from anyone, including children. If this policy '
                'changes, the updated text will ship with a new version of the '
                'app; there is no remote policy feed.',
            last: true,
          ),
          const SizedBox(height: Space.md),
          Container(
            padding: const EdgeInsets.all(Space.sm),
            decoration: BoxDecoration(
              color: t.primarySoft,
              borderRadius: BorderRadius.circular(Radii.sm),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.info, size: 15, color: t.primaryDeep),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'This policy describes version 1.0.0 of the app. It was '
                    'written to match the shipped dependency list and Android '
                    'manifest, not as a marketing claim.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: t.primaryDeep,
                          height: 1.45,
                        ),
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

class _PolicySection extends StatelessWidget {
  const _PolicySection({
    required this.title,
    required this.body,
    this.last = false,
  });

  final String title;
  final String body;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: t.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: textTheme.bodySmall?.copyWith(
              color: t.inkMuted,
              height: 1.55,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _LicensesRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = AppTokens.of(context);
    return SurfaceCard(
      onTap: () => showLicensePage(
        context: context,
        applicationName: 'HabitFlow',
        applicationVersion: '1.0.0',
        applicationLegalese:
            'HabitFlow is built with Flutter and open-source packages.',
        applicationIcon: Padding(
          padding: const EdgeInsets.all(8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              'assets/images/app_icon.png',
              width: 48,
              height: 48,
            ),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: t.surfaceMuted,
              borderRadius: BorderRadius.circular(Radii.xs),
            ),
            child: Icon(LucideIcons.fileText, size: 18, color: t.inkMuted),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Open-source licenses',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'The packages that make HabitFlow possible.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: t.inkMuted,
                      ),
                ),
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight, size: 18, color: t.inkFaint),
        ],
      ),
    );
  }
}
