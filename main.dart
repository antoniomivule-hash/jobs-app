import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:url_launcher/url_launcher.dart';

// Google's TEST banner ID. Swap for your own only when you publish.
const bannerId = 'ca-app-pub-3940256099942544/6300978111';

class Item {
  final String title, org, deadline, link;
  final bool scholarship;
  const Item(this.title, this.org, this.deadline, this.link, this.scholarship);
}

// SAMPLES ONLY. Replace with listings you have checked yourself.
const items = [
  Item('Sample: Accounts Assistant', 'Example Company, Kampala',
      '30 Jan 2027', 'https://example.com', false),
  Item('Sample: Field Officer', 'Example NGO, Gulu',
      '15 Feb 2027', 'https://example.com', false),
  Item('Sample: Undergraduate Scholarship', 'Example Foundation',
      '28 Feb 2027', 'https://example.com', true),
];

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();
  runApp(MaterialApp(
    title: 'Jobs & Scholarships UG',
    theme: ThemeData(colorSchemeSeed: const Color(0xFF14532D)),
    home: const Home(),
  ));
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  String query = '';
  BannerAd? ad;
  bool adReady = false;

  @override
  void initState() {
    super.initState();
    ad = BannerAd(
      adUnitId: bannerId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => adReady = true);
        },
        onAdFailedToLoad: (a, _) => a.dispose(),
      ),
    )..load();
  }

  @override
  void dispose() {
    ad?.dispose();
    super.dispose();
  }

  Widget list(bool scholarship) {
    final found = items
        .where((i) =>
            i.scholarship == scholarship &&
            '${i.title} ${i.org}'.toLowerCase().contains(query.toLowerCase()))
        .toList();
    if (found.isEmpty) {
      return const Center(child: Text('No matches. Try another word.'));
    }
    return ListView.separated(
      itemCount: found.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, n) {
        final i = found[n];
        return ListTile(
          title: Text(i.title),
          subtitle: Text('${i.org}\nCloses ${i.deadline}'),
          isThreeLine: true,
          trailing: const Icon(Icons.open_in_new),
          onTap: () => launchUrl(Uri.parse(i.link),
              mode: LaunchMode.externalApplication),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Jobs & Scholarships UG'),
          bottom: const TabBar(
              tabs: [Tab(text: 'Jobs'), Tab(text: 'Scholarships')]),
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                  hintText: 'Search title or place',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder()),
              onChanged: (v) => setState(() => query = v),
            ),
          ),
          Expanded(child: TabBarView(children: [list(false), list(true)])),
        ]),
        bottomNavigationBar: adReady
            ? SafeArea(
                child: SizedBox(height: 50, child: AdWidget(ad: ad!)))
            : null,
      ),
    );
  }
}
