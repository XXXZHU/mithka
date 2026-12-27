//
//  bot_launcher_view.dart
//
//  Minimal launcher home: type a bot/user username and open the chat. The
//  switch-account, proxy and settings actions live in the bottom glass bar;
//  optional entries (contacts) and account info are toggled from settings.
//  Tapping open resolves the username through TDLib and opens the private
//  chat via the existing deep-link host.
//

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/account_store.dart';
import '../auth/auth_manager.dart';
import '../components/app_icons.dart';
import '../config/minimal_settings.dart';
import '../contacts/contacts_view.dart';
import '../settings/network_proxy/proxy_view.dart';
import '../tdlib/json_helpers.dart';
import '../tdlib/td_client.dart';
import '../theme/app_theme.dart';
import 'account_picker_sheet.dart';
import 'chat_deep_link_controller.dart';
import 'glass_action_bar.dart';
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
      showAddAccount: true,
    );
    if (slot == null) return;
    if (slot == _addAccountSlot) {
      accounts.addAccount(auth);
    } else {
      accounts.switchTo(slot, auth);
    }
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

  void _openContacts() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ContactsView()),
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

        final actions = <GlassAction>[
          if (settings.showContactsEntry)
            GlassAction(
              icon: HeroAppIcons.users,
              label: '联系人',
              onTap: _openContacts,
            ),
          if (settings.showSwitchAccountBarButton)
            GlassAction(
              icon: HeroAppIcons.arrowsRightLeft,
              label: '切换账号',
              onTap: _switchAccount,
            ),
          if (settings.showProxyBarButton)
            GlassAction(
              icon: HeroAppIcons.globe,
              label: '代理',
              onTap: _openProxy,
            ),
          GlassAction(
            icon: HeroAppIcons.gear,
            label: '设置',
            onTap: _openSettings,
          ),
        ];

        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('发消息', style: theme.textTheme.titleLarge),
                    if (settings.showAccountCard && accountName.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _AccountCard(
                        name: accountName,
                        phone: accountPhone,
                        showPhone: settings.showPhone,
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
              ),
            ),
            GlassActionBar(actions: actions),
          ],
        );
      },
    );
  }
}

/// Sentinel slot returned by the account picker when the user taps "add
/// account", so the launcher routes to [AccountStore.addAccount].
const int _addAccountSlot = -1;

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.name,
    required this.phone,
    required this.showPhone,
    required this.iconColor,
    required this.background,
  });

  final String name;
  final String phone;
  final bool showPhone;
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
                if (showPhone && phone.isNotEmpty)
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
