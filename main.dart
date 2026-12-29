import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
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
const appVersion = 1;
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
  DateTime? docPassUntil;
  String? message = 'Loading...';
  int? latestVersion;

  bool get hasPremiumDocPass {
    if (expires != null) return true;
    if (docPassUntil == null) return false;
    return DateTime.now().isBefore(docPassUntil!);
  }

  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    final p = await SharedPreferences.getInstance();
    code = p.getString('code') ?? '';
    device = p.getString('device') ?? '';
    final docExpRaw = p.getString('doc_pass_expires');
    if (docExpRaw != null) {
      docPassUntil = DateTime.tryParse(docExpRaw);
    }
    if (device.isEmpty) {
      final r = Random.secure();
      device = List.generate(24, (_) => r.nextInt(16).toRadixString(16)).join();
      await p.setString('device', device);
    }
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

  Future<void> show(Map data) async {
    if (!mounted) return;
    final p = await SharedPreferences.getInstance();
    DateTime? parsedDocExp;
    if (data['doc_pass_active'] == true && data['doc_pass_expires'] != null) {
      parsedDocExp = DateTime.tryParse('${data['doc_pass_expires']}');
      if (parsedDocExp != null) {
        await p.setString('doc_pass_expires', parsedDocExp.toIso8601String());
      }
    }
    if (!mounted) return;
    setState(() {
      jobs = data['jobs'] as List;
      expires = data['active'] == true
          ? '${data['expires']}'.substring(0, 10)
          : null;
      if (parsedDocExp != null) docPassUntil = parsedDocExp;
      message = null;
    });
  }

  Future<void> load() async {
    try {
      await show(await fetch(code));
    } catch (_) {
      if (mounted) {
        setState(() => message = 'Could not load. Check internet, pull down.');
      }
    }
  }

  Future<String> activateCode(String entered) async {
    try {
      final data = await fetch(entered);
      final listingActive = data['active'] == true;
      final docActive = data['doc_pass_active'] == true;
      if (!listingActive && !docActive) {
        return 'Code is wrong, expired or used on another phone.';
      }
      code = entered;
      final p = await SharedPreferences.getInstance();
      await p.setString('code', code);
      await show(data);
      return docActive && !listingActive
          ? '24-hour Document Pass active!'
          : 'Subscription active. Thank you!';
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

  Widget jobCard(dynamic j, Color color) => card(
        badge(
            Icon(j['type'] == 'job' ? Icons.work : Icons.school,
                color: Colors.white),
            color),
        '${j['title']}',
        '${j['org']}\n${j['details'] ?? ''}\nCloses ${j['deadline']}',
        () => open('${j['link']}'),
        trailing: IconButton(
          tooltip: 'Draft letter / CV PDF',
          icon: Icon(Icons.description, color: color),
          onPressed: () => openDocStudio(
            initialContext:
                '${j['title']} at ${j['org']} (deadline ${j['deadline']})',
          ),
        ),
      );

  void openDocStudio({String? initialContext}) {
    go(DocStudioScreen(
      hasPremiumPass: hasPremiumDocPass,
      onBuyPass: subscribe,
      initialContext: initialContext,
    ));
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
          'Choose a plan. The 24-hour pass unlocks premium letters & CV PDFs.',
          textAlign: TextAlign.center),
      const SizedBox(height: 8),
      plan('24-hour Doc Pass', 'UGX 2,000', const Color(0xFF00695C)),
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
                  'Subscribing gives access to listings/documents. It does not '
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
        item(Icons.description, const Color(0xFF00695C),
            'Letter & CV PDF Studio', () {
          Navigator.pop(context);
          openDocStudio();
        }),
        item(Icons.work, Colors.green.shade700, 'Free jobs', () {
          page('Free jobs', Colors.green.shade700, [
            if (free.isEmpty) words('No free listings right now.'),
            for (final j in free) jobCard(j, Colors.green.shade700),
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
                title: goldTitle('Jobs & Scholarships UG'),
                actions: [
                  IconButton(
                    tooltip: 'Letter & CV PDF Studio',
                    icon: const Icon(Icons.description),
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
                          ? 'Subscribe (Listings & UGX 2,000/24h Docs)'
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

enum DocKind { applicationLetter, officialLetter, cvResume }

class UploadedRef {
  final String name;
  final bool isImage;
  final Uint8List? bytes;
  final String? extractedText;
  UploadedRef({
    required this.name,
    required this.isImage,
    this.bytes,
    this.extractedText,
  });
}

class DocStudioScreen extends StatefulWidget {
  final bool hasPremiumPass;
  final VoidCallback onBuyPass;
  final String? initialContext;

  const DocStudioScreen({
    super.key,
    required this.hasPremiumPass,
    required this.onBuyPass,
    this.initialContext,
  });

  @override
  State<DocStudioScreen> createState() => _DocStudioScreenState();
}

class _DocStudioScreenState extends State<DocStudioScreen> {
  DocKind _kind = DocKind.applicationLetter;
  final _fullName = TextEditingController();
  final _contact = TextEditingController();
  final _target = TextEditingController();
  final _prompt = TextEditingController();
  final _draftController = TextEditingController();
  final List<UploadedRef> _uploads = [];

  bool _busy = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    if (widget.initialContext != null && widget.initialContext!.isNotEmpty) {
      _prompt.text = widget.initialContext!;
    }
  }

  @override
  void dispose() {
    _fullName.dispose();
    _contact.dispose();
    _target.dispose();
    _prompt.dispose();
    _draftController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(imageQuality: 80);
    if (files.isEmpty) return;
    for (final f in files) {
      final bytes = await f.readAsBytes();
      _uploads.add(UploadedRef(
        name: f.name,
        isImage: true,
        bytes: bytes,
        extractedText: '[Image attached: ${f.name}]',
      ));
    }
    if (mounted) setState(() {});
  }

  Future<void> _pickDocs() async {
    final res = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'md', 'csv'],
    );
    if (res == null) return;
    for (final f in res.files) {
      final ext = (f.extension ?? '').toLowerCase();
      String? text;
      if ((ext == 'txt' || ext == 'md' || ext == 'csv') && f.bytes != null) {
        text = utf8.decode(f.bytes!, allowMalformed: true);
        if (text.length > 4000) text = text.substring(0, 4000);
      } else {
        text = '[Uploaded file: ${f.name}]';
      }
      _uploads.add(UploadedRef(
        name: f.name,
        isImage: false,
        bytes: f.bytes,
        extractedText: text,
      ));
    }
    if (mounted) setState(() {});
  }

  Future<void> _generateDraft() async {
    setState(() {
      _busy = true;
      _status = null;
    });

    final name = _fullName.text.trim().isEmpty
        ? 'Applicant Name'
        : _fullName.text.trim();
    final contact = _contact.text.trim().isEmpty
        ? 'Phone / Email'
        : _contact.text.trim();
    final target = _target.text.trim().isEmpty
        ? 'Recipient / Organization'
        : _target.text.trim();
    final prompt = _prompt.text.trim();
    final uploadSummary =
        _uploads.map((u) => u.extractedText ?? u.name).join('\n');

    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 12);
      final req = await client
          .postUrl(Uri.parse('$baseUrl/functions/v1/generate-doc'));
      req.headers.set('apikey', apiKey);
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode({
        'kind': _kind.name,
        'premium': widget.hasPremiumPass,
        'fullName': name,
        'contact': contact,
        'target': target,
        'prompt': prompt,
        'uploads': _uploads
            .where((u) => u.isImage && u.bytes != null)
            .take(3)
            .map((u) => {
                  'name': u.name,
                  'base64': base64Encode(u.bytes!),
                })
            .toList(),
        'uploadText': uploadSummary,
      })));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      client.close();
      if (res.statusCode == 200) {
        final decoded = jsonDecode(body) as Map;
        if (decoded['text'] is String &&
            (decoded['text'] as String).isNotEmpty) {
          if (!mounted) return;
          setState(() {
            _draftController.text = decoded['text'] as String;
            _busy = false;
            _status = widget.hasPremiumPass
                ? 'Generated with 24h Premium AI'
                : 'Generated (Free Basic draft)';
          });
          return;
        }
      }
    } catch (_) {}

    final text = _buildLocalDraft(
      kind: _kind,
      premium: widget.hasPremiumPass,
      name: name,
      contact: contact,
      target: target,
      prompt: prompt,
      uploads: uploadSummary,
    );

    if (!mounted) return;
    setState(() {
      _draftController.text = text;
      _busy = false;
      _status = widget.hasPremiumPass
          ? 'Premium draft ready'
          : 'Free basic draft ready (UGX 2,000 / 24h for full polish)';
    });
  }

  String _buildLocalDraft({
    required DocKind kind,
    required bool premium,
    required String name,
    required String contact,
    required String target,
    required String prompt,
    required String uploads,
  }) {
    final dateStr = DateTime.now().toIso8601String().substring(0, 10);
    if (!premium) {
      return 'DRAFT ($dateStr)\n'
          'From: $name ($contact)\n'
          'To: $target\n\n'
          'Summary: ${prompt.isEmpty ? "General request" : prompt}\n'
          'Attachments: ${_uploads.length} file(s)\n\n'
          '[Free tier output: basic structure only. Unlock the UGX 2,000 24-hour '
          'pass for tailored phrasing, full CV sections, and clean watermark-free PDFs.]';
    }

    switch (kind) {
      case DocKind.applicationLetter:
        return '$name\n$contact\nDate: $dateStr\n\n'
            'The Hiring Manager / Admissions Committee\n$target\n\n'
            'RE: APPLICATION FOR OPPORTUNITY\n\n'
            'Dear Sir/Madam,\n\n'
            'I write to formally submit my application based on the following details:\n'
            '${prompt.isEmpty ? "Relevant background and qualifications." : prompt}\n\n'
            'Supporting records referenced:\n'
            '${uploads.isEmpty ? "None attached." : uploads}\n\n'
            'Thank you for your time and consideration. I am available for an interview at your convenience.\n\n'
            'Yours faithfully,\n\n$name';
      case DocKind.officialLetter:
        return '$name\n$contact\nRef: UG/${DateTime.now().year}/001\nDate: $dateStr\n\n'
            '$target\n\n'
            'OFFICIAL CORRESPONDENCE\n\n'
            'Dear Sir/Madam,\n\n'
            '${prompt.isEmpty ? "Please accept this formal notice." : prompt}\n\n'
            'Reference attachments:\n'
            '${uploads.isEmpty ? "None." : uploads}\n\n'
            'Sincerely,\n\n$name';
      case DocKind.cvResume:
        return '$name\n$contact\n\n'
            'PROFESSIONAL SUMMARY\n'
            '${prompt.isEmpty ? "Motivated candidate seeking roles with $target." : prompt}\n\n'
            'TARGET ROLE / FOCUS\n$target\n\n'
            'KEY HIGHLIGHTS & UPLOADED CREDENTIALS\n'
            '${uploads.isEmpty ? "Add work history, education, and skills in the prompt above." : uploads}\n\n'
            'REFERENCES\nAvailable upon request.';
    }
  }

  Future<void> _exportPdf() async {
    if (_draftController.text.trim().isEmpty) {
      await _generateDraft();
    }
    final isPro = widget.hasPremiumPass;
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(isPro ? 36 : 44),
        build: (context) => [
          if (!isPro)
            pw.Container(
              padding: const pw.EdgeInsets.all(6),
              margin: const pw.EdgeInsets.only(bottom: 12),
              color: PdfColors.amber100,
              child: pw.Text(
                'FREE PREVIEW — JOBS & SCHOLARSHIPS UG (UGX 2,000 / 24h for clean PDF)',
                style:
                    pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
            ),
          if (isPro)
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 10),
              margin: const pw.EdgeInsets.only(bottom: 14),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom:
                      pw.BorderSide(color: PdfColors.blueGrey800, width: 1.5),
                ),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    _fullName.text.trim().isEmpty
                        ? 'DOCUMENT'
                        : _fullName.text.trim().toUpperCase(),
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900,
                    ),
                  ),
                  pw.Text(_contact.text.trim(),
                      style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ),
          pw.Text(
            _draftController.text,
            style: pw.TextStyle(
              fontSize: isPro ? 11 : 10,
              lineSpacing: isPro ? 1.45 : 1.25,
            ),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final dir = await getTemporaryDirectory();
    final file =
        File('${dir.path}/doc_${DateTime.now().millisecondsSinceEpoch}.pdf');
    await file.writeAsBytes(bytes);

    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  @override
  Widget build(BuildContext context) {
    final isPro = widget.hasPremiumPass;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Letter & CV PDF Studio'),
        backgroundColor: isPro ? const Color(0xFF00695C) : Colors.blueGrey,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: isPro ? Colors.teal.shade50 : Colors.amber.shade50,
            child: ListTile(
              title: Text(
                isPro ? '24-Hour Premium Active' : 'Free Tier (Basic Draft)',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                isPro
                    ? 'Full layout, no watermark, richer prompt & upload synthesis.'
                    : 'Still usable, but outputs a basic draft & watermarked PDF.',
              ),
              trailing: isPro
                  ? null
                  : FilledButton(
                      onPressed: widget.onBuyPass,
                      child: const Text('UGX 2,000 / 24h'),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SegmentedButton<DocKind>(
            segments: const [
              ButtonSegment(
                  value: DocKind.applicationLetter, label: Text('Apply')),
              ButtonSegment(
                  value: DocKind.officialLetter, label: Text('Official')),
              ButtonSegment(value: DocKind.cvResume, label: Text('CV / Resume')),
            ],
            selected: {_kind},
            onSelectionChanged: (s) => setState(() => _kind = s.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _fullName,
            decoration: const InputDecoration(labelText: 'Your full name'),
          ),
          TextField(
            controller: _contact,
            decoration: const InputDecoration(labelText: 'Phone & email'),
          ),
          TextField(
            controller: _target,
            decoration:
                const InputDecoration(labelText: 'Company / Ministry / Role'),
          ),
          TextField(
            controller: _prompt,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText:
                  'What do you want written? (skills, experience, reason)',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickImages,
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Add photos'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDocs,
                  icon: const Icon(Icons.attach_file),
                  label: const Text('Add files'),
                ),
              ),
            ],
          ),
          if (_uploads.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: _uploads
                  .map((u) => Chip(
                        label: Text(u.name),
                        onDeleted: () => setState(() => _uploads.remove(u)),
                      ))
                  .toList(),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : _generateDraft,
            icon: const Icon(Icons.auto_awesome),
            label: Text(_busy ? 'Generating...' : 'Generate draft'),
          ),
          if (_status != null) ...[
            const SizedBox(height: 6),
            Text(_status!, style: const TextStyle(fontSize: 12)),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _draftController,
            maxLines: 10,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'Editable document text',
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF14532D)),
            onPressed: _exportPdf,
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Preview & Export PDF'),
          ),
        ],
      ),
    );
  }
}
