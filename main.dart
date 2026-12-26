import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const baseUrl = 'https://tepzybhcvnydwetxupic.supabase.co';
const apiKey = 'sb_publishable_SSQ6uC3CcalldXNRja4_oQ_mu7xZWXf';
const payNumber = '0702221248';
const payName = 'Musoke Antonio';
const telegram = 'xexon2';

// Social links. Paste yours between the quotes. Empty ones stay hidden.
const telegramPage = 'https://t.me/xexon2';
const whatsappPage = 'https://wa.me/256702221248';
const tiktokPage = 'https://www.tiktok.com/@musoke_antonio';
const youtubePage = 'https://youtube.com/@anthonycreativesmusic';
const email = 'antoniomivule@gmail.com';

void open(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

void main() => runApp(MaterialApp(
      title: 'Jobs & Scholarships UG',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF14532D)),
      home: const Home(),
    ));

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

  Future<Map> fetch(String tryCode) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req =
          await client.postUrl(Uri.parse('$baseUrl/rest/v1/rpc/get_jobs'));
      req.headers.set('apikey', apiKey);
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode({'p_code': tryCode, 'p_device': device})));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode != 200) throw Exception(body);
      return jsonDecode(body) as Map;
    } finally {
      client.close();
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

  void subscribe() {
    var entered = '';
    var note = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, redraw) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('1 month: UGX 10,000\n'
                  '3 months: UGX 25,000\n'
                  '6 months: UGX 55,000'),
              const SizedBox(height: 12),
              const SelectableText(
                  'Send Mobile Money to $payNumber ($payName), then send '
                  'us the transaction ID on Telegram to get your code.\n'
                  'Subscribing gives access to listings. It does not '
                  'guarantee a job or scholarship.'),
              TextButton(
                  onPressed: () => open('https://t.me/$telegram'),
                  child: const Text('Message @$telegram')),
              TextField(
                decoration: const InputDecoration(labelText: 'Access code'),
                textCapitalization: TextCapitalization.characters,
                onChanged: (v) => entered = v.trim().toUpperCase(),
              ),
              const SizedBox(height: 8),
              FilledButton(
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

  void page(String title, List<Widget> children) {
    Navigator.pop(context);
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => Scaffold(
                appBar: AppBar(title: Text(title)),
                body: ListView(
                    padding: const EdgeInsets.all(16), children: children))));
  }

  Widget link(Widget icon, String label, String url) => ListTile(
      leading: icon, title: Text(label), onTap: () => open(url));

  Widget item(IconData icon, String label, VoidCallback onTap) =>
      ListTile(leading: Icon(icon), title: Text(label), onTap: onTap);

  Widget menu() {
    final free = jobs.where((j) => j['free'] == true).toList();
    return Drawer(
      child: SafeArea(
        child: ListView(children: [
          const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Jobs & Scholarships UG',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
          item(Icons.work_outline, 'Free jobs', () {
            page('Free jobs', [
              if (free.isEmpty) const Text('No free listings right now.'),
              for (final j in free)
                ListTile(
                    title: Text('${j['title']}'),
                    subtitle: Text('${j['org']}\nCloses ${j['deadline']}'),
                    onTap: () => open('${j['link']}')),
            ]);
          }),
          item(Icons.payments_outlined, 'Payment plans', () {
            Navigator.pop(context);
            subscribe();
          }),
          item(Icons.support_agent, 'Contact us', () {
            page('Contact us', [
              link(const Icon(Icons.call), '$payNumber', 'tel:$payNumber'),
              link(const Icon(Icons.email_outlined), email, 'mailto:$email'),
              link(const FaIcon(FontAwesomeIcons.telegram), '@$telegram',
                  'https://t.me/$telegram'),
              link(const FaIcon(FontAwesomeIcons.whatsapp), 'WhatsApp',
                  whatsappPage),
            ]);
          }),
          item(Icons.shield_outlined, 'Stay safe', () {
            page('Stay safe', [
              const Text('Never pay anyone to apply, interview or get a job.\n\n'
                  'Never share your Mobile Money PIN.\n\n'
                  'Confirm each advert with the employer before applying.'),
            ]);
          }),
          item(Icons.help_outline, 'Questions', () {
            page('Questions', [
              const Text('How do I subscribe?\nOpen Payment plans, pay, then send '
                  'your transaction ID on Telegram.\n\n'
                  'Can I use my code on two phones?\nNo. Contact us if you '
                  'change phones.\n\n'
                  'Do you guarantee a job?\nNo. We share listings only.'),
            ]);
          }),
          item(Icons.privacy_tip_outlined, 'Privacy', () {
            page('Privacy', [
              const Text('The app saves your access code and a random ID for this '
                  'installation, and sends both to our database to check your '
                  'subscription.\n\nWhen you pay, we keep your phone number and '
                  'transaction ID. Contact us to ask for them to be deleted.'),
            ]);
          }),
          const Divider(),
          const ListTile(title: Text('Follow us')),
          if (telegramPage.isNotEmpty)
            link(const FaIcon(FontAwesomeIcons.telegram), 'Telegram',
                telegramPage),
          if (whatsappPage.isNotEmpty)
            link(const FaIcon(FontAwesomeIcons.whatsapp), 'WhatsApp',
                whatsappPage),
          if (tiktokPage.isNotEmpty)
            link(const FaIcon(FontAwesomeIcons.tiktok), 'TikTok', tiktokPage),
          if (youtubePage.isNotEmpty)
            link(const FaIcon(FontAwesomeIcons.youtube), 'YouTube', youtubePage),
        ]),
      ),
    );
  }

  Widget list(String type) {
    final found = jobs
        .where((j) =>
            j['type'] == type &&
            '${j['title']} ${j['org']}'
                .toLowerCase()
                .contains(query.toLowerCase()))
        .toList();
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (found.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Text(message ?? 'Nothing here yet.',
                  textAlign: TextAlign.center),
            ),
          for (final j in found)
            ListTile(
              title: Text('${j['title']}'),
              subtitle: Text('${j['org']}\nCloses ${j['deadline']}'),
              isThreeLine: true,
              trailing: const Icon(Icons.open_in_new),
              onTap: () => open('${j['link']}'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        drawer: menu(),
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
          Expanded(
              child: TabBarView(
                  children: [list('job'), list('scholarship')])),
        ]),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton(
              onPressed: subscribe,
              child: Text(expires == null
                  ? 'Subscribe to see all listings'
                  : 'Active until $expires'),
            ),
          ),
        ),
      ),
    );
  }
}
