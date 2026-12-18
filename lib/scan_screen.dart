import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'api.dart';
import 'models.dart';
import 'ui.dart';

/// Point the camera at the visitor's QR: no event to pick, it comes from the signed code and the server only
/// accepts an event that is on now. A scan shows the event and the holder (CCCD to compare with their card);
/// "Xác nhận check-in" then marks the ticket used.
class ScanScreen extends StatefulWidget {
  /// False while another tab is open: the camera must not keep running behind it.
  final bool visible;
  const ScanScreen({super.key, required this.visible});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  MobileScannerController? _camera;
  final _manual = TextEditingController();
  final _scroll = ScrollController();

  String? _code; // what was scanned last, sent again to check in
  ScanLookup? _scan;
  DateTime? _admittedAt;
  String? _error;
  bool _reading = false, _admitting = false;

  bool get _hasResult => _scan != null || _error != null;

  @override
  void didUpdateWidget(ScanScreen old) {
    super.didUpdateWidget(old);
    if (old.visible && !widget.visible) _cameraOff();
  }

  @override
  void dispose() {
    unawaited(_camera?.dispose());
    _manual.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _cameraOn() => setState(() {
        _clear();
        _camera ??= MobileScannerController(formats: const [BarcodeFormat.qrCode]);
      });

  void _cameraOff() {
    final camera = _camera;
    if (camera == null) return;
    setState(() => _camera = null);
    // After the preview is gone from the tree.
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(camera.dispose()));
  }

  void _clear() {
    _code = null;
    _scan = null;
    _admittedAt = null;
    _error = null;
  }

  Future<void> _read(String code) async {
    // One ticket at a time: the camera keeps seeing the same code until the result is dealt with.
    if (_reading || _hasResult || code.isEmpty) return;
    setState(() {
      _clear();
      _code = code;
      _reading = true;
    });
    try {
      final scan = await api.lookup(code);
      if (!mounted) return;
      unawaited(scan.usable ? HapticFeedback.mediumImpact() : HapticFeedback.vibrate());
      setState(() => _scan = scan);
    } catch (e) {
      if (!mounted) return;
      unawaited(HapticFeedback.vibrate());
      setState(() => _error = errorText(e, 'Không đọc được mã.'));
    }
    setState(() => _reading = false);
    _toTop();
  }

  Future<void> _admit() async {
    final code = _code;
    if (code == null || _admitting) return;
    setState(() {
      _admitting = true;
      _error = null;
    });
    try {
      final at = await api.checkIn(code);
      if (!mounted) return;
      unawaited(HapticFeedback.heavyImpact());
      setState(() => _admittedAt = at);
    } catch (e) {
      if (!mounted) return;
      unawaited(HapticFeedback.vibrate());
      setState(() => _error = errorText(e, 'Không check-in được vé này.'));
    }
    setState(() => _admitting = false);
    _toTop();
  }

  void _next() => setState(_clear);

  void _toTop() {
    if (_scroll.hasClients) unawaited(_scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Soát vé'), actions: [
          if (_camera != null && !_hasResult)
            IconButton(tooltip: 'Đèn pin', icon: const Icon(Icons.flashlight_on_outlined), onPressed: () => unawaited(_camera?.toggleTorch())),
          PopupMenuButton<void>(
            tooltip: 'Tài khoản',
            icon: const Icon(Icons.account_circle_outlined),
            itemBuilder: (_) => [
              PopupMenuItem(enabled: false, child: Text('${session.fullName}\n${session.email}')),
              PopupMenuItem(onTap: api.logout, child: const Text('Đăng xuất', style: TextStyle(color: C.red700, fontWeight: FontWeight.w600))),
            ],
          ),
        ]),
        body: SafeArea(
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(children: _hasResult ? _result() : _scanner()),
              ),
            ),
          ),
        ),
      );

  // ----------------------------------------------------------------- scanning

  List<Widget> _scanner() {
    final camera = _camera;
    return [
      Panel(
        padding: EdgeInsets.zero,
        child: Column(children: [
          AspectRatio(
            aspectRatio: 1,
            child: ColoredBox(
              color: C.ink900,
              child: camera == null
                  ? const Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.qr_code_2, size: 74, color: Colors.white30),
                        SizedBox(height: 8),
                        Text('Camera đang tắt', style: TextStyle(color: Colors.white70)),
                      ]),
                    )
                  : Stack(fit: StackFit.expand, children: [
                      MobileScanner(
                        controller: camera,
                        onDetect: (capture) {
                          for (final b in capture.barcodes) {
                            final value = b.rawValue;
                            if (value != null && value.isNotEmpty) {
                              unawaited(_read(value));
                              return;
                            }
                          }
                        },
                        errorBuilder: (_, error) => Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              error.errorCode == MobileScannerErrorCode.permissionDenied
                                  ? 'Chưa cho phép dùng camera — hãy cấp quyền camera cho ứng dụng trong Cài đặt rồi bật lại.'
                                  : 'Không mở được camera. Bạn vẫn có thể nhập nội dung mã ở bên dưới.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                      IgnorePointer(
                        child: Container(
                          margin: const EdgeInsets.all(36),
                          decoration: BoxDecoration(border: Border.all(color: Colors.white70, width: 4), borderRadius: BorderRadius.circular(20)),
                        ),
                      ),
                      if (_reading) const ColoredBox(color: Colors.black54, child: Center(child: CircularProgressIndicator(color: Colors.white))),
                    ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: camera == null
                ? Btn('Bật camera quét QR', icon: Icons.photo_camera_outlined, onTap: _cameraOn)
                : Btn('Tắt camera', outlined: true, onTap: _cameraOff),
          ),
        ]),
      ),
      Panel(
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: ExpansionTile(
            shape: const Border(),
            title: const Text('Không quét được? Nhập mã thủ công', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              TextField(
                controller: _manual,
                minLines: 2,
                maxLines: 4,
                autocorrect: false,
                enableSuggestions: false,
                // A USB or Bluetooth scanner types the code and presses Enter.
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submitManual(),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                decoration: const InputDecoration(hintText: 'TBX2.… (nội dung mã QR) — máy quét rời cũng nhập vào đây', hintMaxLines: 2),
              ),
              const SizedBox(height: 12),
              Btn('Kiểm tra mã', outlined: true, busy: _reading, onTap: _submitManual),
            ],
          ),
        ),
      ),
    ];
  }

  void _submitManual() {
    final code = _manual.text.trim();
    if (code.isEmpty) return;
    _manual.clear();
    unawaited(_read(code));
  }

  // ------------------------------------------------------------------- result

  List<Widget> _result() {
    final scan = _scan;
    final error = _error;
    final next = Btn('Quét vé tiếp theo', icon: Icons.qr_code_scanner, outlined: _admittedAt == null, onTap: _admitting ? null : _next);
    if (scan == null) {
      return [
        Panel(
          child: Column(children: [
            const Icon(Icons.cancel, size: 64, color: C.red700),
            const SizedBox(height: 12),
            Text(error ?? '', textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: C.ink900)),
            const SizedBox(height: 18),
            next,
          ]),
        ),
      ];
    }

    final event = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(scan.eventTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: C.ink900)),
      Muted([if (scan.eventStart != null) formatDateTime(scan.eventStart!), if (scan.venue != null) scan.venue!].join(' · ')),
    ]);
    final admitted = _admittedAt;
    if (admitted != null) {
      return [
        Panel(
          padding: EdgeInsets.zero,
          child: Column(children: [
            Semantics(
              liveRegion: true,
              child: Container(
                width: double.infinity,
                color: C.green500,
                padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
                child: Column(children: [
                  const Icon(Icons.check_circle, size: 70, color: Colors.white),
                  const SizedBox(height: 8),
                  const Text('Check-in thành công', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: Colors.white)),
                  Text('Lúc ${formatDateTime(admitted)} · Vé ${shortId(scan.ticketId)}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                event,
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: C.ink50, borderRadius: BorderRadius.circular(12)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Muted('Chủ vé'),
                    Text(scan.fullName ?? '—', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: C.ink900)),
                    const SizedBox(height: 4),
                    _Cccd(scan.nationalId),
                  ]),
                ),
                const SizedBox(height: 16),
                next,
              ]),
            ),
          ]),
        ),
      ];
    }

    return [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const PanelTitle('Vé của sự kiện'),
          event,
          const SizedBox(height: 14),
          if (error != null) ...[ErrorNote(error), const SizedBox(height: 12)],
          if (scan.usable)
            Btn('Xác nhận check-in', color: C.green600, busy: _admitting, onTap: _admit)
          else
            ErrorNote(scan.status == 'USED'
                ? 'Vé đã được check-in${scan.checkedInAt == null ? '' : ' lúc ${formatDateTime(scan.checkedInAt!)}'} — không cho vào lần nữa.'
                : 'Vé đã bị hủy — không dùng được.'),
          const SizedBox(height: 10),
          next,
        ]),
      ),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const PanelTitle('Thông tin tài khoản'),
          Row(children: [
            if (scan.avatarUrl != null) ...[
              ClipOval(
                child: Image.network(Config.mediaUrl(scan.avatarUrl!), width: 58, height: 58, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(child: Text(scan.fullName ?? '—', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: C.ink900))),
          ]),
          const SizedBox(height: 12),
          _Cccd(scan.nationalId),
          _line('Email', scan.email),
          _line('Số điện thoại', scan.phone),
          _line('Ngày sinh', scan.birthday),
        ]),
      ),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const PanelTitle('Lịch sử check-in'),
          if (scan.history.isEmpty) const Muted('Chưa có lượt check-in nào.'),
          for (final h in scan.history)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                EventTitle(h.eventId),
                Muted('${h.at == null ? '—' : formatDateTime(h.at!)} · Vé ${shortId(h.id)}'),
              ]),
            ),
        ]),
      ),
    ];
  }

  Widget _line(String label, String? value) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(children: [
          Muted(label),
          const SizedBox(width: 12),
          Expanded(child: Text(value ?? '—', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600, color: C.ink900))),
        ]),
      );
}

/// Large, so it can be compared with the card at arm's length.
class _Cccd extends StatelessWidget {
  final String value;
  const _Cccd(this.value);
  @override
  Widget build(BuildContext context) => Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
        const Muted('CCCD'),
        Text(value.isEmpty ? '—' : value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: 1.6, color: C.ink900)),
      ]);
}
