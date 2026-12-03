import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

import '../widgets/code/copy_card.dart';
import '../widgets/code/web_code_field.dart';
import '../widgets.dart';

const _escapes = {
  'a': 7, 'b': 8, 't': 9, 'n': 10, 'v': 11, 'f': 12, 'r': 13,
  '"': 34, "'": 39, '\\': 92,
};

final _digit = RegExp(r'^[0-9]$');
final _hex2 = RegExp(r'^[0-9A-Fa-f]{2}$');

List<int> parseLuauString(String raw) {
  final bytes = <int>[];
  var i = 0;
  while (i < raw.length) {
    final ch = raw[i];
    if (ch != '\\') {
      bytes.add(raw.codeUnitAt(i));
      i++;
      continue;
    }
    i++;
    if (i >= raw.length) break;
    final next = raw[i];
    if (next == 'x') {
      final hex = i + 3 <= raw.length ? raw.substring(i + 1, i + 3) : '';
      if (_hex2.hasMatch(hex)) {
        bytes.add(int.parse(hex, radix: 16));
        i += 3;
      } else {
        bytes.add(120);
        i++;
      }
    } else if (_digit.hasMatch(next)) {
      var dec = '';
      var count = 0;
      while (count < 3 && i < raw.length && _digit.hasMatch(raw[i])) {
        dec += raw[i];
        i++;
        count++;
      }
      bytes.add(int.parse(dec));
    } else if (_escapes.containsKey(next)) {
      bytes.add(_escapes[next]!);
      i++;
    } else {
      bytes.add(next.codeUnitAt(0));
      i++;
    }
  }
  return bytes;
}

String formatBuffer(List<int> b, String fmt) {
  switch (fmt) {
    case 'decimal':
      return 'buffer.fromstring("${b.map((x) => '\\$x').join()}")';
    case 'hex':
      return 'buffer.fromstring("${b.map((x) => '\\x${x.toRadixString(16).toUpperCase().padLeft(2, '0')}').join()}")';
    case 'cobalt_closure':
      return '(function(bytes) --[[Type: buffer]]\n'
          '            local b = buffer.create(#bytes)\n'
          '            for i = 1, #bytes do\n'
          '                buffer.writeu8(b, i - 1, bytes[i])\n'
          '            end\n'
          '            return b\n'
          '        end)({ ${b.join(', ')} })';
    case 'writeu8':
    case 'writeu16':
    case 'writeu32':
      final lines = <String>['(function()', '    local b = buffer.create(${b.length})'];
      final size = fmt == 'writeu8' ? 1 : fmt == 'writeu16' ? 2 : 4;
      var off = 0, i = 0;
      while (i < b.length) {
        if (size > 1 && b.length - i >= size) {
          var v = 0, mul = 1;
          for (var k = 0; k < size; k++) {
            v += b[i + k] * mul;
            mul *= 256;
          }
          lines.add('    buffer.write${fmt.substring(5)}(b, $off, $v)');
          off += size;
          i += size;
        } else {
          lines.add('    buffer.writeu8(b, $off, ${b[i]})');
          off++;
          i++;
        }
      }
      lines..add('    return b')..add('end)()');
      return lines.join('\n');
  }
  return '';
}

String convertPayload(String src, String fmt) {
  var out = src.replaceAllMapped(
    RegExp(r'''buffer\.fromstring\(\s*(["'])([\s\S]*?)\1\s*\)'''),
    (m) => formatBuffer(parseLuauString(m.group(2)!), fmt),
  );
  out = out.replaceAllMapped(
    RegExp(r'\(function\s*\(\s*bytes\s*\)[\s\S]*?end\s*\)\s*\(\s*\{\s*([\d\s,]*?)\s*\}\s*\)'),
    (m) => formatBuffer(
      m.group(1)!.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).map(int.parse).toList(),
      fmt,
    ),
  );
  return out;
}

class BufferPage extends StatefulWidget {
  const BufferPage({super.key});
  @override
  State<BufferPage> createState() => _BufferPageState();
}

class _BufferPageState extends State<BufferPage> {
  final input = WebCodeController(), output = WebCodeController();
  String fmt = 'decimal';

  static const formats = {
    'decimal': 'Decimal Character Escapes',
    'hex': 'Hexadecimal Escape Sequences',
    'cobalt_closure': 'Inline Byte Array',
    'writeu8': 'Direct buffer.writeu8 (per byte)',
    'writeu16': 'Direct buffer.writeu16 (16-bit little-endian)',
    'writeu32': 'Direct buffer.writeu32 (32-bit little-endian)',
  };

  @override
  void dispose() {
    input.dispose();
    output.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Heading('Buffer Convertor',
                icon: Icons.swap_horiz, subtitle: 'Normalize Luau buffer payloads'),
            WebCodeField(
              controller: input,
              label: 'Paste your Luau script',
              hint: 'Paste your Luau script here...',
            ),
            const SizedBox(height: 16),
            DropdownMenu<String>(
              label: const Text('Target Buffer Output Format'),
              initialSelection: fmt,
              expandedInsets: EdgeInsets.zero,
              dropdownMenuEntries: [
                for (final e in formats.entries) DropdownMenuEntry(value: e.key, label: e.value),
              ],
              onSelected: (v) => setState(() => fmt = v ?? 'decimal'),
            ),
            const SizedBox(height: 16),
            Wrap(spacing: 12, runSpacing: 12, children: [
              FilledButton.icon(
                onPressed: () {
                  output.text = convertPayload(input.text, fmt);
                  toast(context, 'Payload converted successfully!');
                },
                icon: const Icon(Icons.autorenew),
                label: const Text('Convert'),
              ),
              FilledButton.tonalIcon(
                onPressed: () async {
                  if (output.text.isEmpty) return toast(context, 'Nothing to copy');
                  await Clipboard.setData(ClipboardData(text: output.text));
                  if (context.mounted) toast(context, 'Copied to clipboard');
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copy'),
              ),
              TextButton.icon(
                onPressed: () {
                  input.clear();
                  output.clear();
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Clear'),
              ),
            ]),
            const SizedBox(height: 16),
            WebCodeField(
              controller: output,
              readOnly: true,
              label: 'Normalized Script Output',
              hint: 'Your converted payload will appear here...',
            ),
          ]),
        ),
      ),
    );
  }
}

const _secretHash = '1e17d9cf55cb99c7aa1958f9906cc961';
const _hwidKey = 'verified_hwid';
const _seedKey = 'verified_seed';
const _gateUrl = 'https://link-hub.net/1408661/t5xLRNrtDswk';

const _copyHwidScript = '''-- Type /console or press f12 to see the output
local hwid = game:GetService("RbxAnalyticsService"):GetClientId()
setclipboard(hwid)
print("[Darahub] HWID copied to clipboard: " .. hwid)''';

String? _storedHwid() => web.window.localStorage.getItem(_hwidKey);
String? _storedSeed() => web.window.localStorage.getItem(_seedKey);
void _storeVerified(String hwid, String seed) {
  web.window.localStorage.setItem(_hwidKey, hwid);
  web.window.localStorage.setItem(_seedKey, seed);
}

int currentMonthKey() {
  final now = DateTime.now().toUtc();
  return now.year * 100 + now.month;
}

String digitCode(String hwid, String seed, [int? monthKey]) {
  if (hwid.isEmpty || seed.isEmpty) return '000000';
  final key = monthKey ?? currentMonthKey();
  final combined = '$hwid|$seed|$key';
  var hash = 0;
  for (var i = 0; i < combined.length; i++) {
    hash = hash * 32 - hash + combined.codeUnitAt(i);
    hash = hash.abs() % 2147483647;
  }
  return ((hash % 900000) + 100000).abs().toString().padLeft(6, '0');
}

({String hwid, String seed})? decodePayload(String input) {
  try {
    var token = input.trim();
    final vpIndex = token.indexOf('vp=');
    if (vpIndex != -1) {
      token = token.substring(vpIndex + 3);
      final amp = token.indexOf('&');
      if (amp != -1) token = token.substring(0, amp);
    }
    final dot = token.indexOf('.');
    if (dot == -1) return null;
    final key = token.substring(0, dot);
    final cipher = token.substring(dot + 1);
    if (key.isEmpty || cipher.isEmpty) return null;

    var b64 = cipher.replaceAll('-', '+').replaceAll('_', '/');
    final pad = (4 - (b64.length % 4)) % 4;
    b64 = b64 + ('=' * pad);
    final encryptedBytes = base64.decode(b64);
    final keyBytes = key.codeUnits;
    final jsonBytes = List<int>.generate(
        encryptedBytes.length, (i) => encryptedBytes[i] ^ keyBytes[i % keyBytes.length]);
    final map = jsonDecode(String.fromCharCodes(jsonBytes)) as Map<String, dynamic>;
    final hwid = map['hwid'] as String?;
    final seed = map['seed'] as String?;
    if (hwid == null || hwid.isEmpty || seed == null || seed.isEmpty) return null;
    return (hwid: hwid, seed: seed);
  } catch (_) {
    return null;
  }
}

class VerifyPage extends StatefulWidget {
  const VerifyPage({super.key, required this.params});
  final Map<String, String> params;
  @override
  State<VerifyPage> createState() => _VerifyPageState();
}

class _VerifyPageState extends State<VerifyPage> {
  final hwid = TextEditingController();
  bool loading = false, redirecting = false;
  String? code, notice;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final p = widget.params;

    final vp = p['vp'];
    if (vp != null && vp.isNotEmpty) {
      final decoded = decodePayload(vp);
      if (decoded == null) {
        setState(() => notice = 'This verify link looks corrupted. Copy a fresh link from the script.');
        return;
      }
      _storeVerified(decoded.hwid, decoded.seed);
      setState(() => redirecting = true);
      await Future.delayed(const Duration(milliseconds: 1200));
      await openUrl(_gateUrl, self: true);
      return;
    }

    if (p.containsKey('GetdigitCcode')) {
      if (p['secretHash'] != _secretHash) {
        setState(() => notice = 'Invalid secret hash. Access denied.');
        return;
      }
      final storedHwid = _storedHwid();
      final storedSeed = _storedSeed();
      if (storedHwid == null || storedHwid.isEmpty || storedSeed == null || storedSeed.isEmpty) {
        setState(() => notice =
            'No verification data found in this browser. Open the verify link from your executor first, or paste it below.');
        return;
      }
      setState(() => code = digitCode(storedHwid, storedSeed));
    }
  }

  Future<void> _verify() async {
    final decoded = decodePayload(hwid.text);
    if (decoded == null) {
      toast(context, 'Paste the verify link or payload from the script');
      return;
    }
    setState(() => loading = true);
    await Future.delayed(const Duration(milliseconds: 600));
    _storeVerified(decoded.hwid, decoded.seed);
    if (!mounted) return;
    setState(() => loading = false);
    toast(context, 'Verified! Redirecting...');
    await Future.delayed(const Duration(seconds: 1));
    await openUrl('https://link-hub.net', self: true);
  }

  @override
  void dispose() {
    hwid.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (redirecting) {
      return const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Redirecting'),
        ]),
      );
    }
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (notice != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: cs.errorContainer, borderRadius: BorderRadius.circular(16)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.error_outline, color: cs.onErrorContainer),
                  const SizedBox(width: 12),
                  Expanded(child: Text(notice!, style: TextStyle(color: cs.onErrorContainer))),
                ]),
              ),
              const SizedBox(height: 16),
            ],
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: cs.surfaceContainer, borderRadius: BorderRadius.circular(28)),
              child: code != null
                  ? Column(mainAxisSize: MainAxisSize.min, children: [
                      const Heading('Your code', icon: Icons.verified_outlined),
                      SelectableText(code!,
                          style: Theme.of(context).textTheme.displayMedium?.copyWith(
                              fontWeight: FontWeight.w800, letterSpacing: 6, color: cs.primary)),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: code!));
                          if (context.mounted) toast(context, 'Code $code copied!');
                        },
                        icon: const Icon(Icons.content_copy),
                        label: const Text('Copy code'),
                      ),
                    ])
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      const Heading('Verify', icon: Icons.fingerprint, subtitle: 'Paste the link from the script'),
                      Text('Click "Copy Link" in the script, then paste it below.',
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text(
                          'That link is the only thing that works here — it carries a one-time seed along with '
                          'your Hardware ID, and a bare HWID on its own (like the diagnostic snippet below prints) '
                          "can't verify without it.",
                          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                      const SizedBox(height: 10),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: Text('Just need to read out your HWID? (not for verifying)',
                            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                        children: [const LuaCodeBlock(_copyHwidScript, copiedMessage: 'HWID script copied')],
                      ),
                      const SizedBox(height: 12),
                      Text('Paste the link here', style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 10),
                      TextField(
                        controller: hwid,
                        decoration: InputDecoration(
                          labelText: 'Verify link or payload',
                          filled: true,
                          fillColor: cs.surfaceContainerHigh,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        ),
                        onSubmitted: (_) => _verify(),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: loading ? null : _verify,
                          child: loading
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('Verify'),
                        ),
                      ),
                    ]),
            ),
          ]),
        ),
              ),
            ),
          ),
        ),
    );
  }
}
