import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/store_items.dart';
import '../../data/services/auth_service.dart';

class StorePage extends StatelessWidget {
  const StorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final user = auth.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Eco Store')),
      body: ListView.builder(
        itemCount: storeItems.length,
        itemBuilder: (context, index) {
          final item = storeItems[index];
          final owned = user!.ownedItems.contains(item.id);

          return Card(
            child: ListTile(
              leading: Text(item.icon, style: const TextStyle(fontSize: 30)),
              title: Text(item.name),
              subtitle: Text('${item.price} points'),
              trailing: owned
                  ? const Icon(Icons.check, color: Colors.green)
                  : ElevatedButton(
                onPressed: () async {
                  final success = await auth.buyItem(item);
                  if (!success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Not enough points')),
                    );
                  }
                },
                child: const Text('Buy'),
              ),
            ),
          );
        },
      ),
    );
  }
}
