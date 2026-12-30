import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const baseUrl = 'https://tepzybhcvnydwetxupic.supabase.co';
const apiKey = 'sb_publishable_SSQ6uC3CcalldXNRja4_oQ_mu7xZWXf';
const payNumber = '0702221248';
const payName = 'Musoke Antonio';
const telegram = 'xexon2';
const email = 'antoniomivule@gmail.com';

// Bump this by 1 every time you upload a new main.dart, and update the
// Supabase app_config row to match, so the app can tell people a new
// version exists.
const appVersion = 2;
const apkUrl =
    'https://github.com/antoniomivule-hash/jobs-app/releases/latest/download/jobs-ug.apk';

const telegramPage = 'https://t.me/xexon2';
const whatsappPage = 'https://wa.me/256702221248';
const tiktokPage = 'https://www.tiktok.com/@musoke_antonio';
const youtubePage = 'https://youtube.com/@anthonycreativesmusic';

void open(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

const _gold = Color(0xFFE6B800);

Widget goldTitle(String text, {double size = 20}) => Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.1,
        color: _gold,
        shadows: const [
          Shadow(color: Colors.black54, offset: Offset(1, 2), blurRadius: 1),
          Shadow(color: Color(0xFF7A5B00), offset: Offset(0, 3), blurRadius: 0),
          Shadow(color: Colors.black38, offset: Offset(2, 5), blurRadius: 4),
        ],
      ),
    );

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MaterialApp(
    title: 'Jobs & Scholarships UG',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF14532D)),
    home: const AppRoot(),
  ));
}


class AppRoot extends StatefulWidget {
  const AppRoot({super.key});
  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  bool? seen;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance()
        .then((p) => setState(() => seen = p.getBool('seen_intro') ?? false));
  }

  @override
  Widget build(BuildContext context) {
    if (seen == null) return const SizedBox.shrink();
    return seen! ? const Home() : const Onboarding();
  }
}

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  final controller = PageController();
  int page = 0;

  final slides = const [
    (
      Icons.work,
      Color(0xFF1565C0),
      'Welcome',
      'Find real jobs and scholarships from Uganda, updated regularly.'
    ),
    (
      Icons.payments,
      Color(0xFF7B1FA2),
      'Subscriptions',
      'Pay by Mobile Money and send us your transaction ID on Telegram to '
          'get an access code that unlocks every listing.'
    ),
    (
      Icons.shield,
      Color(0xFFD84315),
      'Stay safe',
      'Never pay anyone else to apply, interview or get hired. We only '
          'share adverts \u2014 always confirm with the employer directly.'
    ),
  ];

  Future<void> finish() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('seen_intro', true);
    if (mounted) {
      Navigator.of(context)
          .pushReplacement(MaterialPageRoute(builder: (_) => const Home()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = slides[page];
    return Scaffold(
      backgroundColor: Color.lerp(s.$2, Colors.white, 0.85)!,
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: PageView(
              controller: controller,
              onPageChanged: (i) => setState(() => page = i),
              children: [
                for (final sl in slides)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(sl.$1, size: 90, color: sl.$2),
                          const SizedBox(height: 24),
                          Text(sl.$3,
                              style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: sl.$2)),
                          const SizedBox(height: 12),
                          Text(sl.$4, textAlign: TextAlign.center),
                        ]),
                  ),
              ],
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < slides.length; i++)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == page ? s.$2 : Colors.grey.shade400),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.all(20),
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: s.$2, padding: const EdgeInsets.all(16)),
              onPressed: () {
                if (page == slides.length - 1) {
                  finish();
                } else {
                  controller.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut);
                }
              },
              child: Text(page == slides.length - 1 ? 'Get started' : 'Next'),
            ),
          ),
        ]),
      ),
    );
  }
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
  int? latestVersion;
  Set<String> saved = {};
  String sortMode = 'soon';
  bool askedFeedback = false;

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
    saved = (p.getStringList('saved_ids') ?? []).toSet();
    await load();
    checkUpdate();
  }

  Future<void> checkUpdate() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.getUrl(Uri.parse(
          '$baseUrl/rest/v1/app_config?select=latest_version&limit=1'));
      req.headers.set('apikey', apiKey);
      final res = await req.close();
      final rows = jsonDecode(await res.transform(utf8.decoder).join()) as List;
      if (rows.isNotEmpty && mounted) {
        setState(() => latestVersion = rows.first['latest_version'] as int?);
      }
    } catch (_) {
    } finally {
      client.close();
    }
  }

  Future fetch(String tryCode) async {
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
      final data = await fetch(code);
      show(data);
      final p = await SharedPreferences.getInstance();
      await p.setString('cached_jobs', jsonEncode(data));
    } catch (_) {
      final p = await SharedPreferences.getInstance();
      final cached = p.getString('cached_jobs');
      if (cached != null) {
        show(jsonDecode(cached) as Map);
        if (mounted) {
          setState(() => message = 'Offline \u2014 showing saved results.');
        }
      } else if (mounted) {
        setState(() => message = 'Could not load. Check internet, pull down.');
      }
    }
  }

  Future<void> toggleSaved(String id) async {
    setState(() {
      if (saved.contains(id)) {
        saved.remove(id);
      } else {
        saved.add(id);
      }
    });
    final p = await SharedPreferences.getInstance();
    await p.setStringList('saved_ids', saved.toList());
  }

  void openListing(dynamic j) {
    open('${j['link']}');
    if (!askedFeedback) {
      askedFeedback = true;
      Future.delayed(const Duration(seconds: 2), () {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          duration: const Duration(seconds: 6),
          content: const Text('Found this useful? Tell us on Telegram.'),
          action: SnackBarAction(
              label: 'Telegram',
              onPressed: () => open('https://t.me/$telegram')),
        ));
      });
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

  Color tint(Color c) => Color.lerp(c, Colors.white, 0.9)!;

  Widget screen(String title, Color color, List<Widget> children) => Scaffold(
        backgroundColor: tint(color),
        appBar: AppBar(
            title: Text(title),
            backgroundColor: color,
            foregroundColor: Colors.white),
        body: ListView(padding: const EdgeInsets.all(16), children: children),
      );

  Widget card(Widget leading, String title, String? sub, VoidCallback onTap,
          {Widget? trailing}) =>
      Card(
        color: Colors.white,
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: ListTile(
          leading: leading,
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: sub == null ? null : Text(sub),
          trailing: trailing,
          onTap: onTap,
        ),
      );

  Widget badge(Widget icon, Color color) =>
      CircleAvatar(backgroundColor: color, child: icon);

  Widget jobCard(dynamic j, Color color) {
    final id = '${j['id']}';
    final isSaved = saved.contains(id);
    return card(
        badge(
            Icon(j['type'] == 'job' ? Icons.work : Icons.school,
                color: Colors.white),
            color),
        '${j['title']}',
        '${j['org']}\n${j['details'] ?? ''}\nCloses ${j['deadline']}',
        () => openListing(j),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            icon: Icon(isSaved ? Icons.star : Icons.star_border,
                color: isSaved ? Colors.amber.shade700 : Colors.grey),
            onPressed: () => toggleSaved(id),
          ),
          IconButton(
            icon: const Icon(Icons.share, color: Colors.grey),
            onPressed: () => open(
                'https://wa.me/?text=' +
                    Uri.encodeComponent(
                        '${j['title']} \u2014 ${j['org']}\nCloses ${j['deadline']}\n${j['link']}')),
          ),
          IconButton(
            tooltip: 'Free AI letter / CV',
            icon: Icon(Icons.auto_awesome, color: color),
            onPressed: () => openDocStudio(
              initialRequest:
                  'Write an application letter and CV summary for ${j['title']} at ${j['org']} (deadline ${j['deadline']}).',
            ),
          ),
        ]));
  }

  void openDocStudio({String? initialRequest}) {
    go(DocStudioScreen(initialRequest: initialRequest));
  }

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
      const Text(
          'Choose a plan to unlock all listings. AI letters & CVs are free.',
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
        social(const FaIcon(FontAwesomeIcons.telegram, color: Colors.white),
            const Color(0xFF229ED9), 'Telegram', telegramPage),
      if (whatsappPage.isNotEmpty)
        social(const FaIcon(FontAwesomeIcons.whatsapp, color: Colors.white),
            const Color(0xFF25D366), 'WhatsApp', whatsappPage),
      if (tiktokPage.isNotEmpty)
        social(const FaIcon(FontAwesomeIcons.tiktok, color: Colors.white),
            Colors.black, 'TikTok', tiktokPage),
      if (youtubePage.isNotEmpty)
        social(
            const FaIcon(FontAwesomeIcons.youtube,
                color: Colors.white, size: 18),
            const Color(0xFFFF0000),
            'YouTube',
            youtubePage),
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
          child: goldTitle('Jobs & Scholarships UG', size: 18),
        ),
        item(Icons.auto_awesome, const Color(0xFF00695C),
            'Free AI Letter & CV Studio', () {
          Navigator.pop(context);
          openDocStudio();
        }),
        item(Icons.work, Colors.green.shade700, 'Free jobs', () {
          page('Free jobs', Colors.green.shade700, [
            if (free.isEmpty) words('No free listings right now.'),
            for (final j in free) jobCard(j, Colors.green.shade700),
          ]);
        }),
        item(Icons.star, Colors.amber.shade800, 'Saved', () {
          final savedJobs =
              jobs.where((j) => saved.contains('${j['id']}')).toList();
          page('Saved', Colors.amber.shade800, [
            if (savedJobs.isEmpty)
              words('Nothing saved yet. Tap the star on a listing to save it.'),
            for (final j in savedJobs) jobCard(j, Colors.amber.shade800),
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
                'subscription. We also record when the app is opened.\n\n'
                'When you pay, we keep your phone number and transaction ID. '
                'Contact us to ask for them to be deleted.'),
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
    found.sort((a, b) => sortMode == 'newest'
        ? (b['id'] ?? 0).compareTo(a['id'] ?? 0)
        : '${a['deadline']}'.compareTo('${b['deadline']}'));
    final loading = message == 'Loading...' && found.isEmpty;
    return RefreshIndicator(
      color: color,
      onRefresh: load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              ChoiceChip(
                label: const Text('Closing soon'),
                selected: sortMode == 'soon',
                onSelected: (_) => setState(() => sortMode = 'soon'),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Newest'),
                selected: sortMode == 'newest',
                onSelected: (_) => setState(() => sortMode = 'newest'),
              ),
            ]),
          ),
          if (loading)
            ...List.generate(
                3,
                (_) => Container(
                      height: 84,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(12)),
                    ))
          else ...[
            if (found.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(message ?? 'Nothing here yet.',
                    textAlign: TextAlign.center),
              ),
            for (final j in found) jobCard(j, color),
          ],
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
                title: goldTitle('Jobs & Scholarships UG'),
                actions: [
                  IconButton(
                    tooltip: 'Free AI Letter & CV Studio',
                    icon: const Icon(Icons.auto_awesome),
                    onPressed: () => openDocStudio(),
                  ),
                ],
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
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (latestVersion != null && latestVersion! > appVersion)
                    Container(
                      width: double.infinity,
                      color: Colors.amber.shade100,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      child: Row(children: [
                        const Expanded(
                            child: Text('A newer version is available.',
                                style:
                                    TextStyle(fontWeight: FontWeight.bold))),
                        TextButton(
                            onPressed: () => open(apkUrl),
                            child: const Text('Update')),
                      ]),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(12),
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
                ]),
              ),
            );
          },
        );
      }),
    );
  }
}

class DocStudioScreen extends StatefulWidget {
  final String? initialRequest;

  const DocStudioScreen({super.key, this.initialRequest});

  @override
  State<DocStudioScreen> createState() => _DocStudioScreenState();
}

class _DocStudioScreenState extends State<DocStudioScreen> {
  final _request = TextEditingController();
  final _output = TextEditingController();
  String _docType = 'Application Letter';
  bool _busy = false;
  String? _status;

  static const _docTypes = [
    'Application Letter',
    'CV / Resume',
    'Official Letter',
    'Cover Letter',
    'Motivation Letter',
  ];

  static const _prompts = [
    'Draft a CV and application letter for a Loans Officer role',
    'Write an official letter requesting transcripts from my university',
    'Create a clean 1-page CV for an administrative assistant',
  ];

  @override
  void initState() {
    super.initState();
    _request.text = widget.initialRequest ?? '';
  }

  @override
  void dispose() {
    _request.dispose();
    _output.dispose();
    super.dispose();
  }

  Future<void> _generateAi() async {
    final prompt = _request.text.trim();
    if (prompt.isEmpty) {
      setState(() => _status = 'Type what document you want AI to draft.');
      return;
    }
    setState(() {
      _busy = true;
      _status = null;
    });

    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 25);
      final req = await client
          .postUrl(Uri.parse('$baseUrl/functions/v1/generate-doc'));
      req.headers.set('apikey', apiKey);
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode({
        'doc_type': _docType,
        'prompt': prompt,
      })));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      client.close();

      if (res.statusCode == 200) {
        final decoded = jsonDecode(body) as Map;
        final text = '${decoded['text'] ?? ''}'.trim();
        if (text.isNotEmpty && mounted) {
          setState(() {
            _output.text = text;
            _busy = false;
            _status = 'Free AI $_docType ready';
          });
          return;
        }
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _output.text = '$_docType\n\nRequest: $prompt\n\n'
          'Could not reach live AI right now. Check internet or deploy '
          'the generate-doc Edge Function in Supabase.';
      _busy = false;
      _status = 'Offline / fallback message';
    });
  }

  Future<void> _copy() async {
    if (_output.text.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _output.text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied to clipboard.')),
    );
  }

  void _email() {
    if (_output.text.trim().isEmpty) return;
    open(
      'mailto:?subject=${Uri.encodeComponent(_docType)}'
      '&body=${Uri.encodeComponent(_output.text)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Free AI Letter & CV Studio'),
        backgroundColor: const Color(0xFF00695C),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            value: _docType,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'Document type',
            ),
            items: [
              for (final t in _docTypes)
                DropdownMenuItem(value: t, child: Text(t)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _docType = v);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _request,
            maxLines: 3,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText:
                  'Example: I need a CV and official letter applying for a Customer Service role',
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final p in _prompts)
                ActionChip(
                  label: Text(p, maxLines: 1, overflow: TextOverflow.ellipsis),
                  onPressed: () {
                    _request.text = p;
                    _generateAi();
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF14532D),
                padding: const EdgeInsets.all(14)),
            onPressed: _busy ? null : _generateAi,
            icon: const Icon(Icons.auto_awesome),
            label: Text(_busy ? 'AI drafting...' : 'Generate free with AI'),
          ),
          if (_status != null) ...[
            const SizedBox(height: 6),
            Text(_status!, style: const TextStyle(fontSize: 12)),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _output,
            maxLines: 14,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'AI Draft (edit before copying)',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _copy,
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _email,
                  icon: const Icon(Icons.email),
                  label: const Text('Email'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
