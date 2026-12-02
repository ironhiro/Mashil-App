import 'dart:async';

import 'package:flutter/widgets.dart';

/// 공유 링크(Android App Links, iOS Universal Links)로 앱이 열렸을 때 웹뷰가 열 주소.
///
/// Flutter 기본 딥링크를 쓴다: 앱이 켜질 때의 링크는 `PlatformDispatcher.defaultRouteName`,
/// 켜져 있을 때 온 링크는 [didPushRouteInformation] 으로 온다. 화면은 웹이 그리므로 앱의 Navigator 로는
/// 보내지 않는다 — 이 관찰자를 runApp 전에 붙여 MaterialApp 보다 먼저 받고 true 로 끝낸다.
///
/// 웹 주소([webBase])와 같은 호스트의, 정규화한 경로가 `/toilets/` 로 시작하는 링크만 받는다
/// (백엔드 docs/APP-LINKS.md). 그 밖의 링크는 무시하고 홈을 연다.
class DeepLinks with WidgetsBindingObserver {
  DeepLinks(this.webBase, {String? initialRoute}) {
    if (initialRoute != null && initialRoute != '/') {
      _pending = resolve(webBase, Uri.tryParse(initialRoute));
    }
  }

  final Uri webBase;
  final _links = StreamController<Uri>.broadcast();
  Uri? _pending;

  /// 웹뷰가 뜬 뒤 들어온 링크.
  Stream<Uri> get links => _links.stream;

  /// 웹뷰가 아직 없을 때 들어온 링크 (첫 화면으로 연다). 한 번 꺼내면 비운다.
  Uri? takePending() {
    final p = _pending;
    _pending = null;
    return p;
  }

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) async {
    final target = resolve(webBase, routeInformation.uri);
    if (target != null) {
      _pending = target;
      _links.add(target);
    }
    return true;
  }

  /// 링크 → 웹뷰가 열 주소. 경로만 오면(`/toilets/12`) 웹 주소에 붙이고, 전체 주소면 호스트가 같아야 한다.
  static Uri? resolve(Uri webBase, Uri? link) {
    if (link == null) return null;
    if (link.hasScheme && link.scheme != 'https' && link.scheme != 'http') return null;
    // "//다른호스트/x" 처럼 스킴 없이 호스트만 붙은 것도 막는다
    if ((link.hasScheme || link.hasAuthority) && link.host.toLowerCase() != webBase.host.toLowerCase()) return null;
    final path = _normalizedPath(link.path);
    // 매니페스트의 pathPrefix 는 "/toilets/../login" 도 통과시킨다. 웹뷰가 실제로 열 경로로 다시 본다
    if (path == null || !path.startsWith(pathPrefix)) return null;
    return webBase.replace(
      path: path,
      query: link.query.isEmpty ? null : link.query,
      fragment: link.fragment.isEmpty ? null : link.fragment,
    );
  }

  /// 앱이 받는 경로 (AndroidManifest 의 pathPrefix, iOS 의 applinks 와 같게)
  static const pathPrefix = '/toilets/';

  /// 웹뷰(Chromium)가 여는 것과 같은 경로: `.`, `..` (`%2e` 포함)을 접는다.
  /// 역슬래시(웹뷰는 `/` 로 읽는다)나 겹친 슬래시가 있으면 어디로 갈지 애매하므로 받지 않는다 (null).
  static String? _normalizedPath(String path) {
    if (!path.startsWith('/')) return null;
    final lower = path.toLowerCase();
    if (path.contains(r'\') || lower.contains('%5c') || path.contains('//')) return null;
    final kept = <String>[];
    var dirEnd = false; // 끝이 "." 이나 ".." 이면 디렉터리로 끝난다 ("/toilets/12/.." → "/toilets/")
    for (final segment in path.split('/').skip(1)) {
      final dots = segment.toLowerCase().replaceAll('%2e', '.');
      dirEnd = dots == '.' || dots == '..';
      if (dots == '..' && kept.isNotEmpty) kept.removeLast();
      if (!dirEnd) kept.add(segment);
    }
    final trailing = dirEnd && kept.isNotEmpty ? '/' : '';
    return '/${kept.join('/')}$trailing';
  }

  void dispose() => _links.close();
}
