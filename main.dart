import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:easyyad_ads/easyyad_ads.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const baseUrl = 'https://tepzybhcvnydwetxupic.supabase.co';
const apiKey = 'sb_publishable_SSQ6uC3CcalldXNRja4_oQ_mu7xZWXf';
const payNumber = '0702221248';
const payName = 'Musoke Antonio';
const telegram = 'xexon2';

const easyAdAppId = 'ea-app-uzcoz23e56g8vnhytxyn';
const easyAdZone = 'Zx6yyakoasbyn9cx';

// Social links. Paste yours between the quotes. Empty ones stay hidden.
const telegramPage = 'https://t.me/xexon2';
const whatsappPage = 'https://wa.me/256702221248';
const tiktokPage = 'https://www.tiktok.com/@musoke_antonio';
const youtubePage = 'https://youtube.com/@anthonycreativesmusic';
const email = 'antoniomivule@gmail.com';

// Free listings offer
const freeChannel = 'https://t.me/corecryptoacademy';
const freeBot = 'UgandaJobsHelperBot';

void open(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await EasyAd.init(appId: easyAdAppId);
  } catch (_) {
    // Keep app launching even if SDK init fails offline.
  }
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
  List jobs = [];
  String query = '';
  String code = '';
  String device = '';
  String? expires;
  String? message = 'Loading...';

  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    final p = await SharedPreferences.getInstance();
    code = p.getString('code') ?? '';
    device = p.getString('device') ?? '';
    if (device.isEmpty) {
      final r = Random.secure();
      device = List.generate(24, (_) => r.nextInt(16).toRadixString(16)).join();
      await p.setString('device', device);
    }
    await load();
  }

  Future<dynamic> rpc(String name, Map<String, String> params) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req =
          await client.postUrl(Uri.parse('$baseUrl/rest/v1/rpc/$name'));
      req.headers.set('apikey', apiKey);
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode(params)));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode != 200) throw Exception(body);
      return jsonDecode(body);
    } finally {
      client.close();
    }
  }

  Future<Map> fetch(String tryCode) async =>
      await rpc('get_jobs', {'p_code': tryCode, 'p_device': device}) as Map;

  Future<void> showFree() async {
    try {
      final found =
          await rpc('get_free_claim', {'p_device': device}) as List;
      if (!mounted) return;
      go(screen('My free listings', Colors.green.shade700, [
        if (found.isEmpty)
          const Text('Nothing yet. Join the channel, then verify.'),
        for (final j in found) jobCard(j, Colors.green.shade700),
      ]));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No connection. Try again.')));
      }
    }
  }

  void show(Map data) {
    if (!mounted) return;
    setState(() {
      jobs = data['jobs'] as List;
      expires = data['active'] == true
          ? '${data['expires']}'.substring(0, 10)
          : null;
      message = null;
    });
  }

  Future<void> load() async {
    try {
      show(await fetch(code));
    } catch (_) {
      if (mounted) {
        setState(() => message = 'Could not load. Check internet, pull down.');
      }
    }
  }

  Future<String> activateCode(String entered) async {
    try {
      final data = await fetch(entered);
      if (data['active'] != true) {
        return 'Code is wrong, expired or used on another phone.';
      }
      code = entered;
      final p = await SharedPreferences.getInstance();
      await p.setString('code', code);
      show(data);
      return 'Subscription active. Thank you!';
    } catch (_) {
      return 'No connection. Try again.';
    }
  }

  void go(Widget screen) {
    Navigator.push(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 350),
          pageBuilder: (_, __, ___) => screen,
          transitionsBuilder: (_, a, __, child) {
            final curve = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
            return SlideTransition(
              position: Tween(begin: const Offset(1, 0), end: Offset.zero)
                  .animate(curve),
              child: FadeTransition(opacity: curve, child: child),
            );
          },
        ));
  }

  Widget screen(String title, Color color, List<Widget> children) => Scaffold(
        backgroundColor: tint(color),
        appBar: AppBar(
            title: Text(title),
            backgroundColor: color,
            foregroundColor: Colors.white),
        body: ListView(padding: const EdgeInsets.all(16), children: children),
      );

  Color tint(Color c) => Color.lerp(c, Colors.white, 0.9)!;

  Widget card(Widget leading, String title, String? sub, VoidCallback onTap) =>
      Card(
        color: Colors.white,
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: ListTile(
          leading: leading,
          title: Text(title,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: sub == null ? null : Text(sub),
          onTap: onTap,
        ),
      );

  Widget badge(Widget icon, Color color) =>
      CircleAvatar(backgroundColor: color, child: icon);

  Widget jobCard(dynamic j, Color color) => card(
      badge(
          Icon(j['type'] == 'job' ? Icons.work : Icons.school,
              color: Colors.white),
          color),
      '${j['title']}',
      '${j['org']}\n${j['details'] ?? ''}\nCloses ${j['deadline']}',
      () => open('${j['link']}'));

  void subscribe() {
    Widget plan(String name, String price, Color color) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(22)),
            onPressed: () => paySheet(name, price, color),
            child: Text('$name\n$price',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold)),
          ),
        );
    go(screen('Payment plans', Colors.deepOrange, [
      const Text('Choose a plan to unlock all listings.',
          textAlign: TextAlign.center),
      const SizedBox(height: 8),
      plan('1 month', 'UGX 10,000', const Color(0xFF1565C0)),
      plan('3 months', 'UGX 25,000', const Color(0xFF7B1FA2)),
      plan('6 months', 'UGX 55,000', const Color(0xFFD84315)),
    ]));
  }

  void paySheet(String name, String price, Color color) {
    var entered = '';
    var note = '';
    final text = Uri.encodeComponent('Hello, I want the $name plan ($price).');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, redraw) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('$name: $price',
                  style: TextStyle(
                      color: color, fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const SelectableText(
                  'Send Mobile Money to $payNumber ($payName), then send us '
                  'the transaction ID on Telegram to get your code.\n'
                  'Subscribing gives access to listings. It does not '
                  'guarantee a job or scholarship.'),
              const SizedBox(height: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF229ED9)),
                onPressed: () => open('https://t.me/$telegram?text=$text'),
                icon: const Icon(Icons.send),
                label: const Text('Send ID on Telegram'),
              ),
              TextField(
                decoration: const InputDecoration(labelText: 'Access code'),
                textCapitalization: TextCapitalization.characters,
                onChanged: (v) => entered = v.trim().toUpperCase(),
              ),
              const SizedBox(height: 8),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: color),
                onPressed: () async {
                  final result = await activateCode(entered);
                  if (ctx.mounted) redraw(() => note = result);
                },
                child: const Text('Activate code'),
              ),
              Text(note),
            ]),
          ),
        ),
      ),
    );
  }

  void page(String title, Color color, List<Widget> children) {
    Navigator.pop(context);
    go(screen(title, color, children));
  }

  Widget social(Widget icon, Color color, String label, String url) =>
      card(badge(icon, color), label, null, () => open(url));

  Widget item(IconData icon, Color color, String label, VoidCallback onTap) =>
      ListTile(
          leading: badge(Icon(icon, color: Colors.white), color),
          title: Text(label),
          onTap: onTap);

  Widget menu() {
    final free = jobs.where((j) => j['free'] == true).toList();
    final socials = <Widget>[
      if (telegramPage.isNotEmpty)
        social(FaIcon(FontAwesomeIcons.telegram, color: Colors.white),
            const Color(0xFF229ED9), 'Telegram', telegramPage),
      if (whatsappPage.isNotEmpty)
        social(FaIcon(FontAwesomeIcons.whatsapp, color: Colors.white),
            const Color(0xFF25D366), 'WhatsApp', whatsappPage),
      if (tiktokPage.isNotEmpty)
        social(FaIcon(FontAwesomeIcons.tiktok, color: Colors.white),
            Colors.black, 'TikTok', tiktokPage),
      if (youtubePage.isNotEmpty)
        social(FaIcon(FontAwesomeIcons.youtube, color: Colors.white, size: 18),
            const Color(0xFFFF0000), 'YouTube', youtubePage),
    ];
    Widget words(String t) => Card(
        color: Colors.white,
        child: Padding(padding: const EdgeInsets.all(18), child: Text(t)));
    return Drawer(
      child: ListView(padding: EdgeInsets.zero, children: [
        Container(
          decoration: const BoxDecoration(
              gradient: LinearGradient(
                  colors: [Color(0xFF1565C0), Color(0xFF7B1FA2)])),
          padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
          child: const Text('Jobs & Scholarships UG',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
        ),
        item(Icons.work, Colors.green.shade700, 'Free jobs', () {
          page('Free jobs', Colors.green.shade700, [
            if (free.isEmpty) words('No free listings right now.'),
            for (final j in free) jobCard(j, Colors.green.shade700),
          ]);
        }),
        item(Icons.card_giftcard, Colors.pink, 'Get 5 free listings', () {
          page('5 free listings', Colors.pink, [
            social(const Icon(Icons.group_add, color: Colors.white),
                const Color(0xFF229ED9), '1. Join our Telegram channel',
                freeChannel),
            social(const Icon(Icons.verified, color: Colors.white),
                Colors.green, '2. Verify (tap Start in the bot)',
                'https://t.me/$freeBot?start=$device'),
            card(badge(const Icon(Icons.work, color: Colors.white), Colors.pink),
                '3. Show my free listings', null, showFree),
          ]);
        }),
        item(Icons.payments, Colors.deepOrange, 'Payment plans', () {
          Navigator.pop(context);
          subscribe();
        }),
        item(Icons.support_agent, Colors.teal, 'Contact us', () {
          page('Contact us', Colors.teal, [
            social(const Icon(Icons.call, color: Colors.white), Colors.green,
                payNumber, 'tel:$payNumber'),
            social(const Icon(Icons.email, color: Colors.white),
                const Color(0xFFEA4335), email, 'mailto:$email'),
            ...socials.take(2),
          ]);
        }),
        item(Icons.shield, Colors.red.shade700, 'Stay safe', () {
          page('Stay safe', Colors.red.shade700, [
            words('Never pay anyone to apply, interview or get a job.\n\n'
                'Never share your Mobile Money PIN.\n\n'
                'Confirm each advert with the employer before applying.'),
          ]);
        }),
        item(Icons.help, Colors.indigo, 'Questions', () {
          page('Questions', Colors.indigo, [
            words('How do I subscribe?\nOpen Payment plans, pay, then send your '
                'transaction ID on Telegram.\n\n'
                'Can I use my code on two phones?\nNo. Contact us if you change '
                'phones.\n\nDo you guarantee a job?\nNo. We share listings only.'),
          ]);
        }),
        item(Icons.privacy_tip, Colors.blueGrey, 'Privacy', () {
          page('Privacy', Colors.blueGrey, [
            words('The app saves your access code and a random ID for this '
                'installation, and sends both to our database to check your '
                'subscription.\n\nWhen you pay, we keep your phone number and '
                'transaction ID.\n\nIf you claim free listings, we keep your '
                'Telegram ID.\n\nContact us to ask for them to be deleted.'),
          ]);
        }),
        const Divider(),
        const ListTile(title: Text('Follow us')),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(children: socials)),
      ]),
    );
  }

  Widget list(String type, Color color) {
    final found = jobs
        .where((j) =>
            j['type'] == type &&
            '${j['title']} ${j['org']}'
                .toLowerCase()
                .contains(query.toLowerCase()))
        .toList();
    return RefreshIndicator(
      color: color,
      onRefresh: load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          if (found.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Text(message ?? 'Nothing here yet.',
                  textAlign: TextAlign.center),
            ),
          for (final j in found) jobCard(j, color),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF1565C0);
    const purple = Color(0xFF7B1FA2);
    return DefaultTabController(
      length: 2,
      child: Builder(builder: (inner) {
        final tabs = DefaultTabController.of(inner);
        return AnimatedBuilder(
          animation: tabs.animation!,
          builder: (_, __) {
            final color = Color.lerp(blue, purple,
                tabs.animation!.value.clamp(0.0, 1.0).toDouble())!;
            return Scaffold(
              backgroundColor: tint(color),
              drawer: menu(),
              appBar: AppBar(
                backgroundColor: color,
                foregroundColor: Colors.white,
                title: const Text('Jobs & Scholarships UG'),
                bottom: const TabBar(
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white70,
                    indicatorColor: Colors.amber,
                    indicatorWeight: 4,
                    tabs: [Tab(text: 'Jobs'), Tab(text: 'Scholarships')]),
              ),
              body: Column(children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    decoration: InputDecoration(
                        hintText: 'Search title or place',
                        prefixIcon: Icon(Icons.search, color: color),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30))),
                    onChanged: (v) => setState(() => query = v),
                  ),
                ),
                Expanded(
                    child: TabBarView(children: [
                  list('job', blue),
                  list('scholarship', purple)
                ])),
              ]),
              bottomNavigationBar: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 60,
                        child: EasyAdView(zone: easyAdZone),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                              backgroundColor: Colors.deepOrange,
                              padding: const EdgeInsets.all(14)),
                          onPressed: subscribe,
                          child: Text(expires == null
                              ? 'Subscribe to see all listings'
                              : 'Active until $expires'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}
