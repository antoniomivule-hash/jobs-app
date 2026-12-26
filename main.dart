import 'dart:convert';
import 'dart:io';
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

// Your online list. Edit jobs.json on GitHub to change what users see.
const listUrl =
    'https://raw.githubusercontent.com/antoniomivule-hash/jobs-app/main/jobs.json';

Future<List<Item>> fetchItems() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final request = await client.getUrl(Uri.parse(listUrl));
    final response = await request.close();
    if (response.statusCode != 200) throw Exception('List not found');
    final data = jsonDecode(await response.transform(utf8.decoder).join());
    return [
      for (final j in data as List)
        Item('${j['title']}', '${j['org']}', '${j['deadline']}',
            '${j['link']}', j['type'] == 'scholarship')
    ];
  } finally {
    client.close();
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();
  runApp(MaterialApp(
    title: 'Jobs & Scholarships UG',
    debugShowCheckedModeBanner: false,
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
  List<Item> items = [];
  String? message = 'Loading...';

  Future<void> load() async {
    try {
      final found = await fetchItems();
      if (mounted) {
        setState(() {
          items = found;
          message = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => message = 'Could not load. Check internet, then pull down.');
      }
    }
  }

  @override
  void initState() {
    super.initState();
    load();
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
      return RefreshIndicator(
        onRefresh: load,
        child: ListView(children: [
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(message ?? 'Nothing found.', textAlign: TextAlign.center),
          ),
        ]),
      );
    }
    return RefreshIndicator(
      onRefresh: load,
      child: ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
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
    ));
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
