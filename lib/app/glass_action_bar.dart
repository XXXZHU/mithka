//
//  glass_action_bar.dart
//
//  iOS-style liquid glass action bar for the minimal client. Reuses the same
//  blur / translucent gradient / rim / shadow treatment as the app's own
//  [LiquidGlassBottomBar], but holds plain action buttons instead of tab
//  items: switch account, proxy, settings, contacts, etc.
//

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../components/app_icons.dart';
import '../components/app_interactive_surface.dart';
import '../theme/app_theme.dart';

/// One tappable entry in the [GlassActionBar].
class GlassAction {
  const GlassAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final AppIconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
}

class GlassActionBar extends StatelessWidget {
  const GlassActionBar({super.key, required this.actions});

  final List<GlassAction> actions;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();

    final colors = context.colors;
    final dark = colors.navBar.computeLuminance() < 0.5;
    final highContrast = MediaQuery.highContrastOf(context);
    const white = Color(0xFFFFFFFF);
    const black = Color(0xFF000000);
    const radius = BorderRadius.all(Radius.circular(AppRadius.pill));
    final rim = white.withValues(alpha: dark ? 0.22 : 0.85);
    final tint = colors.navBar.withValues(alpha: dark ? 0.78 : 0.64);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
        child: Align(
          heightFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: black.withValues(alpha: dark ? 0.24 : 0.09),
                  blurRadius: 20,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                enabled: !highContrast,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    color: highContrast ? colors.navBar : null,
                    gradient: highContrast
                        ? null
                        : LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color.alphaBlend(
                                white.withValues(alpha: dark ? 0.09 : 0.48),
                                tint,
                              ),
                              tint,
                              Color.alphaBlend(
                                colors.linkBlue.withValues(alpha: 0.045),
                                tint,
                              ),
                            ],
                            stops: const [0, 0.52, 1],
                          ),
                    border: Border.all(
                      color: highContrast ? colors.textSecondary : rim,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: Row(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        for (final action in actions)
                          Expanded(
                            child: _GlassActionButton(action: action),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassActionButton extends StatelessWidget {
  const _GlassActionButton({required this.action});

  final GlassAction action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = action.selected ? colors.linkBlue : colors.textSecondary;
    return AppInteractiveSurface(
      onTap: action.onTap,
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(action.icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(
              action.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: action.selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
