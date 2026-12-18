import 'package:flutter/material.dart';

import 'api.dart';
import 'models.dart';
import 'ui.dart';

/// Every ticket this account admitted, newest first.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const _pageSize = 20;
  List<CheckedTicket>? _rows;
  int _total = 0, _page = 0;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(1);
  }

  Future<void> _load(int page) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final (rows, total) = await api.history(page, _pageSize);
      if (!mounted) return;
      setState(() {
        _rows = [if (page > 1) ...?_rows, ...rows];
        _total = total;
        _page = page;
      });
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e, 'Không tải được lịch sử.'));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(title: const Text('Lịch sử soát vé')),
      body: RefreshIndicator(
        onRefresh: () => _load(1),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Muted('Các vé bạn đã cho vào cửa${rows == null ? '' : ' — tổng $_total vé'}.'),
          const SizedBox(height: 12),
          if (_error != null) ...[ErrorNote(_error!), const SizedBox(height: 12), if (rows == null) Btn('Thử lại', outlined: true, onTap: () => _load(1))],
          if (rows == null && _error == null) const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator())),
          if (rows != null && rows.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Column(children: [Icon(Icons.history, size: 44, color: C.ink400), SizedBox(height: 10), Muted('Chưa soát vé nào')]),
            ),
          if (rows != null && rows.isNotEmpty)
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(children: [
                for (final t in rows)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.ink100))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      EventTitle(t.eventId),
                      Muted('${t.at == null ? '—' : formatDateTime(t.at!)} · Vé ${shortId(t.id)}'),
                    ]),
                  ),
              ]),
            ),
          if (rows != null && rows.length < _total) Btn('Tải thêm', outlined: true, busy: _busy, onTap: () => _load(_page + 1)),
        ]),
      ),
    );
  }
}
