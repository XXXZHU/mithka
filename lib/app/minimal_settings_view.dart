//
//  minimal_settings_view.dart
//
//  Settings for the minimal bot client. Keeps the account-level actions we
//  still want (switch account, export / import session string) and exposes
//  switches for which home entries and account info are shown. Proxy entry
//  stays under the network section.
//

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/account_backup_service.dart';
import '../auth/account_store.dart';
import '../auth/auth_manager.dart';
import '../components/app_icons.dart';
import '../config/minimal_settings.dart';
import '../security/sensitive_clipboard.dart';
import '../settings/network_proxy/proxy_view.dart';
import '../settings/profile_account/account_backup_view.dart';
import '../theme/app_theme.dart';
import 'account_picker_sheet.dart';

class MinimalSettingsView extends StatefulWidget {
  const MinimalSettingsView({super.key});

  @override
  State<MinimalSettingsView> createState() => _MinimalSettingsViewState();
}

class _MinimalSettingsViewState extends State<MinimalSettingsView> {
  final _service = AccountBackupService.shared;
  bool _working = false;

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
    if (slot == -1) {
      accounts.addAccount(auth);
    } else {
      accounts.switchTo(slot, auth);
    }
  }

  Future<void> _exportSession() async {
    final accounts = context.read<AccountStore>();
    if (accounts.activeSummary == null) {
      _snack('当前还没有登录账号');
      return;
    }
    if (_working) return;

    final gramJs = await _askExportFormat();
    if (gramJs == null || !mounted) return;

    setState(() => _working = true);
    try {
      final String sessionString = gramJs
          ? await _service.exportActiveGramJsSession()
          : (await _service.exportActiveSession()).sessionString;
      if (!mounted) return;
      await SensitiveClipboard.shared.copy(sessionString);
      _snack('会话串已复制，剪贴板稍后自动清空');
    } catch (error) {
      if (mounted) _snack('导出失败：$error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<bool?> _askExportFormat() {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('导出会话串'),
        content: const Text('选择要导出的会话格式，导出后会复制到剪贴板。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Pyrogram / TDLib 串'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('GramJS 串'),
          ),
        ],
      ),
    );
  }

  void _importSession() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AccountBackupView(
          showCreateAction: false,
          closeAfterRestore: true,
          returnToPhoneOnBack: true,
          excludeLoggedInBackups: true,
        ),
      ),
    );
  }

  void _openProxy() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ProxyView()),
    );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = MinimalSettings.shared;
    final c = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _SectionLabel(title: '账号', color: c.textSecondary),
          _SettingsCard(
            color: c.card,
            dividerColor: c.divider,
            children: [
              _ActionRow(
                icon: HeroAppIcons.arrowsRightLeft,
                title: '切换账号',
                iconColor: c.textSecondary,
                onTap: _switchAccount,
              ),
              if (settings.showExportEntry)
                _ActionRow(
                  icon: HeroAppIcons.key,
                  title: '导出会话串',
                  subtitle: '复制当前账号的登录会话串',
                  iconColor: c.textSecondary,
                  onTap: _working ? null : _exportSession,
                ),
              _ActionRow(
                icon: HeroAppIcons.download,
                title: '导入会话串',
                subtitle: '粘贴已有会话串登录',
                iconColor: c.textSecondary,
                onTap: _importSession,
              ),
            ],
          ),
          const SizedBox(height: 24),
          _SectionLabel(title: "界面显示", color: c.textSecondary),
          _SettingsCard(
            color: c.card,
            dividerColor: c.divider,
            children: [
              _SwitchRow(
                title: '显示账号卡片',
                subtitle: '在首页展示当前账号名称',
                value: settings.showAccountCard,
                onChanged: settings.setShowAccountCard,
              ),
              _SwitchRow(
                title: '显示手机号',
                subtitle: '在账号卡片里展示手机号（默认关闭）',
                value: settings.showPhone,
                onChanged: settings.setShowPhone,
              ),
              _SwitchRow(
                title: '显示联系人入口',
                subtitle: '在底部栏加入联系人（默认关闭）',
                value: settings.showContactsEntry,
                onChanged: settings.setShowContactsEntry,
              ),
            ],
          ),
          const SizedBox(height: 24),
          _SectionLabel(title: "底部按钮", color: c.textSecondary),
          _SettingsCard(
            color: c.card,
            dividerColor: c.divider,
            children: [
              _SwitchRow(
                title: '显示切换账号',
                value: settings.showSwitchAccountBarButton,
                onChanged: settings.setShowSwitchAccountBarButton,
              ),
              _SwitchRow(
                title: '显示代理按钮',
                value: settings.showProxyBarButton,
                onChanged: settings.setShowProxyBarButton,
              ),
              _SwitchRow(
                title: '显示导出会话入口',
                value: settings.showExportEntry,
                onChanged: settings.setShowExportEntry,
              ),
            ],
          ),
          const SizedBox(height: 24),
          _SectionLabel(title: '网络', color: c.textSecondary),
          _SettingsCard(
            color: c.card,
            dividerColor: c.divider,
            children: [
              _ActionRow(
                icon: HeroAppIcons.globe,
                title: '代理设置',
                iconColor: c.textSecondary,
                onTap: _openProxy,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            '会话串等同于账号钥匙，仅在自己的设备之间迁移，不要分享给他人。',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: c.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, required this.color});

  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(color: color),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.children,
    required this.color,
    required this.dividerColor,
  });

  final List<Widget> children;
  final Color color;
  final Color dividerColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 56, color: dividerColor),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.iconColor,
    this.onTap,
  });

  final AppIconData icon;
  final String title;
  final String? subtitle;
  final Color? iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: onTap != null,
      leading: AppIcon(icon, size: 22, color: iconColor),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: AppIcon(HeroAppIcons.chevronRight, size: 20, color: iconColor),
      onTap: onTap,
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      value: value,
      onChanged: onChanged,
    );
  }
}
