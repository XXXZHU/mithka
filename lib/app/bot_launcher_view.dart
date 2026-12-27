//
//  bot_launcher_view.dart
//
//  Minimal launcher home: type a bot/user username and open the chat.
//  Keeps account switching and the proxy entry, with a settings page that
//  toggles which of these show. Tapping open resolves the username through
//  TDLib and opens the private chat via the existing deep-link host.
//

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/account_store.dart';
import '../auth/auth_manager.dart';
import '../components/app_icons.dart';
import '../config/minimal_settings.dart';
import '../settings/network_proxy/proxy_view.dart';
import '../tdlib/json_helpers.dart';
import '../tdlib/td_client.dart';
import '../theme/app_theme.dart';
import 'account_picker_sheet.dart';
import 'chat_deep_link_controller.dart';
import 'minimal_settings_view.dart';

class BotLauncherView extends StatefulWidget {
  const BotLauncherView({super.key});

  @override
  State<BotLauncherView> createState() => _BotLauncherViewState();
}

class _BotLauncherViewState extends State<BotLauncherView> {
  final TextEditingController _usernameController = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(MinimalSettings.shared.ensureLoaded());
  }

  Future<void> _openChat() async {
    final raw = _usernameController.text.trim();
    final username = raw.startsWith('@') ? raw.substring(1).trim() : raw;
    if (username.isEmpty) {
      _snack('请输入机器人用户名');
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final chat = await TdClient.shared.query({
        '@type': 'searchPublicChat',
        'username': username,
      });
      if (!mounted) return;
      final chatId = chat.int64('id');
      if (chatId == null) {
        _snack('找不到 @$username');
        return;
      }
      final rawTitle = chat.str('title') ?? '';
      final title = rawTitle.trim().isNotEmpty ? rawTitle.trim() : username;
      ChatDeepLinkController.shared.openChat(chatId: chatId, title: title);
    } catch (error) {
      if (mounted) _snack('打开失败：$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _switchAccount() async {
    final accounts = context.read<AccountStore>();
    final auth = context.read<AuthManager>();
    final slot = await showAccountPickerDialog(
      context,
      accounts: accounts.summaries,
      activeSlot: accounts.activeSlot,
      forSwitching: true,
    );
    if (slot != null) accounts.switchTo(slot, auth);
  }

  void _openProxy() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ProxyView()),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MinimalSettingsView()),
    );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MinimalSettings.shared,
      builder: (context, _) {
        final settings = MinimalSettings.shared;
        final accounts = context.watch<AccountStore>();
        final current = accounts.activeSummary;
        final accountName = current?.name.trim() ?? '';
        final accountPhone = current?.phone.trim() ?? '';
        final c = context.colors;
        final theme = Theme.of(context);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('发消息', style: theme.textTheme.titleLarge),
                        if (settings.showAccountHeader &&
                            accountName.isNotEmpty)
                          Text(
                            accountName,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: c.textSecondary),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: '设置',
                    onPressed: _openSettings,
                    icon: const AppIcon(HeroAppIcons.gear, size: 22),
                  ),
                  if (settings.showSwitchAccount)
                    IconButton(
                      tooltip: '切换账号',
                      onPressed: _switchAccount,
                      icon: const AppIcon(HeroAppIcons.arrowsRightLeft, size: 22),
                    ),
                  if (settings.showProxyButton)
                    IconButton(
                      tooltip: '代理',
                      onPressed: _openProxy,
                      icon: const AppIcon(HeroAppIcons.globe, size: 22),
                    ),
                ],
              ),
              if (settings.showAccountHeader && accountName.isNotEmpty) ...[
                const SizedBox(height: 16),
                _AccountCard(
                  name: accountName,
                  phone: accountPhone,
                  iconColor: c.textSecondary,
                  background: c.card,
                ),
              ],
              const SizedBox(height: 20),
              TextField(
                controller: _usernameController,
                enabled: !_busy,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _openChat(),
                decoration: const InputDecoration(
                  labelText: '机器人用户名',
                  hintText: '例如 @BotFather',
                  prefixIcon: AppIcon(HeroAppIcons.bot, size: 22),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : _openChat,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const AppIcon(HeroAppIcons.paperPlane, size: 18),
                label: const Text('打开对话'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.name,
    required this.phone,
    required this.iconColor,
    required this.background,
  });

  final String name;
  final String phone;
  final Color iconColor;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : '?';
    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            child: Text(initial, style: theme.textTheme.titleMedium),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: theme.textTheme.titleMedium),
                if (phone.isNotEmpty)
                  Text(
                    phone,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: iconColor),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
