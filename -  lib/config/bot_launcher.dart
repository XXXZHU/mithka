//
//  bot_launcher.dart
//
//  Bundled default proxy for the minimal client. It is applied on first
//  launch when the user has not saved their own proxy yet, so the app opens
//  already connected through this node without a separate proxy app.
//

/// Bundled default proxy applied on first launch.
///
/// [type] is one of `socks5`, `http`, `mtproto`. For `mtproto` put the
/// proxy secret in [secret]; leave [username]/[password] empty.
class BundledProxy {
  const BundledProxy({
    required this.enabled,
    required this.type,
    required this.server,
    required this.port,
    this.secret = '',
    this.username = '',
    this.password = '',
  });

  final bool enabled;
  final String type;
  final String server;
  final int port;
  final String secret;
  final String username;
  final String password;
}

/// Ship node: MTProto proxy, applied automatically on first launch.
const BundledProxy kBundledProxy = BundledProxy(
  enabled: true,
  type: 'mtproto',
  server: '194.36.145.42',
  port: 443,
  secret: 'eecc9647406652e900f1a6daa7a5bd95',
);
