import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'api.dart';
import 'screens/add_item.dart';
import 'screens/bulk_add.dart';
import 'screens/auth.dart';
import 'screens/item_detail.dart';
import 'screens/me.dart';
import 'screens/outfit_builder.dart';
import 'screens/outfit_detail.dart';
import 'screens/outfits.dart';
import 'screens/paywall.dart';
import 'screens/review_item.dart';
import 'screens/shell.dart';
import 'screens/shop_browser.dart';
import 'screens/today.dart';
import 'screens/wardrobe.dart';
import 'screens/welcome.dart';
import 'screens/wishlist_new.dart';

/// Screens anyone can open without an account (quick start).
const _public = {'/welcome', '/signup', '/login', '/add', '/add/shop'};

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authProvider);
  return GoRouter(
    initialLocation: '/home',
    refreshListenable: auth,
    redirect: (context, state) {
      final path = state.matchedLocation;
      if (!auth.loaded) return null;
      if (!auth.loggedIn && !_public.contains(path)) return '/welcome';
      if (auth.loggedIn && (path == '/welcome' || path == '/login')) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/signup', builder: (_, _) => const AuthScreen(signUp: true)),
      GoRoute(path: '/login', builder: (_, _) => const AuthScreen(signUp: false)),
      GoRoute(path: '/add', builder: (_, _) => const AddItemScreen()),
      GoRoute(path: '/add/bulk', builder: (_, state) => BulkAddScreen(paths: state.extra as List<String>)),
      GoRoute(
        path: '/wishlist/shop',
        builder: (_, state) => ShopBrowserScreen(url: state.extra as String, mode: ShopBrowserMode.addWish),
      ),
      GoRoute(
        path: '/shop',
        builder: (_, state) => ShopBrowserScreen(url: state.extra as String, mode: ShopBrowserMode.view),
      ),
      GoRoute(
        path: '/wishlist/new',
        builder: (_, state) => WishlistNewScreen(product: state.extra as Map<String, dynamic>),
      ),
      GoRoute(path: '/add/shop', builder: (_, state) => ShopBrowserScreen(url: state.extra as String)),
      GoRoute(
        path: '/add/review',
        builder: (_, state) => ReviewItemScreen(source: state.extra as AddSource),
      ),
      GoRoute(path: '/item/:id', builder: (_, state) => ItemDetailScreen(id: state.pathParameters['id']!)),
      GoRoute(path: '/outfits/new', builder: (_, _) => const OutfitBuilderScreen()),
      GoRoute(path: '/outfit/:id', builder: (_, state) => OutfitDetailScreen(id: state.pathParameters['id']!)),
      GoRoute(path: '/paywall', builder: (_, state) => PaywallScreen(reason: state.extra as String?)),
      ShellRoute(
        builder: (_, state, child) => AppShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const TodayScreen()),
          GoRoute(path: '/wardrobe', builder: (_, _) => const WardrobeScreen()),
          GoRoute(path: '/outfits', builder: (_, _) => const OutfitsScreen()),
          GoRoute(path: '/me', builder: (_, _) => const MeScreen()),
        ],
      ),
    ],
  );
});
