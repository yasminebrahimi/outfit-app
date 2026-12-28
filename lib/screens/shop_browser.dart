import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../api.dart';
import '../theme.dart';

/// Opens the shop's product page in a browser inside the app.
/// She taps the photo of her item; we take that photo + the product's name, brand and price.
/// A real, visible browser on her phone is much harder for shops to block than our server.
/// What tapping a photo does.
enum ShopBrowserMode { addItem, addWish, view }

class ShopBrowserScreen extends ConsumerStatefulWidget {
  const ShopBrowserScreen({super.key, required this.url, this.mode = ShopBrowserMode.addItem});
  final String url;
  final ShopBrowserMode mode;

  @override
  ConsumerState<ShopBrowserScreen> createState() => _ShopBrowserScreenState();
}

class _ShopBrowserScreenState extends ConsumerState<ShopBrowserScreen> {
  late final WebViewController _web;
  int _progress = 0;
  bool _picked = false;

  /// Runs in the page. Taps on product photos are caught (and don't open the shop's zoom view);
  /// the photo + product details are sent to the app through the "Picker" channel.
  static const _tapToPick = r'''
(function () {
  if (window.__outfitPicker) return;
  window.__outfitPicker = true;

  function bestSrc(img) {
    // largest candidate in srcset, else the one shown
    var best = img.currentSrc || img.src, w = 0;
    (img.srcset || '').split(',').forEach(function (c) {
      var p = c.trim().split(/\s+/), cw = parseInt(p[1]) || 0;
      if (p[0] && cw > w) { w = cw; best = p[0]; }
    });
    return best;
  }
  function photoAt(x, y) {
    var els = document.elementsFromPoint(x, y);
    for (var i = 0; i < els.length; i++) {
      var el = els[i];
      if (el.tagName === 'IMG' && (el.naturalWidth >= 200 || el.width >= 120)) return bestSrc(el);
      var img = el.querySelector && el.querySelector('img');
      if (img && img.getBoundingClientRect().width >= 120) {
        var r = img.getBoundingClientRect();
        if (x >= r.left && x <= r.right && y >= r.top && y <= r.bottom) return bestSrc(img);
      }
      var bg = getComputedStyle(el).backgroundImage;
      var m = bg && bg.match(/url\(["']?(.*?)["']?\)/);
      if (m && el.getBoundingClientRect().width >= 120) return m[1];
    }
    return null;
  }
  function meta(k) {
    var m = document.querySelector('meta[property="' + k + '"], meta[name="' + k + '"]');
    return m ? m.getAttribute('content') : null;
  }
  function details() {
    var r = {};
    document.querySelectorAll('script[type*="ld+json"]').forEach(function (s) {
      try {
        var stack = [JSON.parse(s.textContent)];
        while (stack.length) {
          var n = stack.pop();
          if (Array.isArray(n)) { stack.push.apply(stack, n); continue; }
          if (!n || typeof n !== 'object') continue;
          var t = n['@type'];
          if (t === 'Product' || (Array.isArray(t) && t.indexOf('Product') >= 0)) {
            r.name = r.name || n.name;
            var b = n.brand; r.brand = r.brand || (b && b.name) || (typeof b === 'string' ? b : null);
            var o = Array.isArray(n.offers) ? n.offers[0] : n.offers;
            if (o) { if (r.price == null) r.price = o.price || o.lowPrice; r.currency = r.currency || o.priceCurrency; }
          }
          ['@graph', 'mainEntity'].forEach(function (k) { if (n[k]) stack.push(n[k]); });
        }
      } catch (e) {}
    });
    r.name = r.name || meta('og:title') || document.title || null;
    r.brand = r.brand || meta('product:brand') || meta('og:brand') || meta('og:site_name');
    if (r.price == null) r.price = meta('product:price:amount') || meta('og:price:amount');
    r.currency = r.currency || meta('product:price:currency') || meta('og:price:currency');
    return r;
  }

  document.addEventListener('click', function (e) {
    var src = photoAt(e.clientX, e.clientY);
    if (!src) return; // not a photo: let the page work normally (menus, colours, cookie banner)
    e.preventDefault();
    e.stopPropagation();
    var d = details();
    d.image_url = new URL(src, location.href).href;
    d.product_url = location.href;
    Picker.postMessage(JSON.stringify(d));
  }, true);
})();
''';

  @override
  void initState() {
    super.initState();
    var url = widget.url.trim();
    if (!url.startsWith('http')) url = 'https://$url';
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('Picker', onMessageReceived: (m) => _onPicked(m.message))
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) => setState(() => _progress = p),
        onPageFinished: (_) {
          if (widget.mode != ShopBrowserMode.view) _web.runJavaScript(_tapToPick);
        },
      ))
      ..loadRequest(Uri.parse(url));
  }

  void _onPicked(String json) {
    if (_picked) return;
    final Map<String, dynamic> d;
    try {
      d = Map<String, dynamic>.from(jsonDecode(json) as Map);
    } catch (_) {
      return;
    }
    final image = d['image_url'] as String?;
    if (image == null || !image.startsWith('http')) return;
    _picked = true;
    final product = <String, dynamic>{
      'image_url': image,
      'product_url': d['product_url'] ?? widget.url,
      'name': d['name'],
      'brand': d['brand'],
      'price': double.tryParse('${d['price'] ?? ''}'.replaceAll(',', '.')),
      'currency': d['currency'],
    };
    if (widget.mode == ShopBrowserMode.addWish) {
      context.pushReplacement('/wishlist/new', extra: product);
      return;
    }
    final source = AddSource.product(product);
    if (ref.read(authProvider).loggedIn) {
      context.pushReplacement('/add/review', extra: source);
    } else {
      // Quick start: keep it, make the account, then upload it.
      ref.read(pendingAddProvider.notifier).set(source);
      context.pushReplacement('/signup');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.mode == ShopBrowserMode.view ? 'Shop' : 'Tap the photo of the item'),
        bottom: _progress < 100
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(value: _progress / 100, minHeight: 3),
              )
            : null,
      ),
      body: Column(
        children: [
          if (widget.mode != ShopBrowserMode.view)
          Container(
            width: double.infinity,
            color: AppColors.accent.withValues(alpha: 0.08),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: const Text(
              'Swipe to the photo that shows only your item, then tap it.',
              style: TextStyle(color: AppColors.text, fontSize: 13),
            ),
          ),
          Expanded(child: WebViewWidget(controller: _web)),
        ],
      ),
    );
  }
}
