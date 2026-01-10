class StoreItem {
  final String id;
  final String name;
  final int price;
  final String icon;

  StoreItem({
    required this.id,
    required this.name,
    required this.price,
    required this.icon,
  });
}

final storeItems = [
  StoreItem(id: 'eco_badge', name: 'Eco Badge', price: 100, icon: '🌱'),
  StoreItem(id: 'recycle_badge', name: 'Recycle Hero', price: 150, icon: '♻️'),
  StoreItem(id: 'beach_badge', name: 'Beach Saver', price: 200, icon: '🏖️'),
];
