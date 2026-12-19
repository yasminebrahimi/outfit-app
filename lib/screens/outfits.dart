import 'package:flutter/material.dart';

/// Calendar | Saved, and the outfit builder (Pick + Canvas): next step.
class OutfitsScreen extends StatelessWidget {
  const OutfitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Outfits'),
          bottom: const TabBar(tabs: [Tab(text: 'Calendar'), Tab(text: 'Saved')]),
        ),
        body: const TabBarView(children: [
          Center(child: Text('Calendar is coming soon.')),
          Center(child: Text('Saved outfits are coming soon.')),
        ]),
      ),
    );
  }
}
