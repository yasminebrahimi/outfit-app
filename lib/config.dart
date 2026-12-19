/// Where the app finds outfit-api.
/// iOS simulator: 127.0.0.1 works. Android emulator: use 10.0.2.2.
/// Real phone: your Mac's Wi-Fi IP (e.g. http://192.168.1.20:8000).
/// Override with: flutter run --dart-define=API_URL=http://...
const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://127.0.0.1:8000');

const categories = ['top', 'bottom', 'dress', 'outerwear', 'shoes', 'bag', 'accessory'];

const categoryLabels = {
  'top': 'Top',
  'bottom': 'Bottom',
  'dress': 'Dress',
  'outerwear': 'Outerwear',
  'shoes': 'Shoes',
  'bag': 'Bag',
  'accessory': 'Accessory',
};

/// Items needed before Today suggests outfits.
const itemsForDailyOutfit = 5;
