import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_app/core/script_reload.dart';
import 'package:kk_app/services/script_sync.dart';

class _List extends StatefulWidget {
  const _List();
  @override
  State<_List> createState() => _ListState();
}

class _ListState extends State<_List> with ScriptReload {
  int n = 0;
  @override
  void onScript() => setState(() => n++);
  @override
  Widget build(BuildContext context) => Text('$n', textDirection: TextDirection.ltr);
}

/// 늦게 온 서버 원고가 열려 있는 목록에 보이는지, 통합 앱에서 자료 경로가 빠지지 않는지(uk 12-25 ⑤⑦).
void main() {
  testWidgets('원고가 들어오면 열려 있는 목록이 다시 읽고, 닫힌 뒤에는 듣지 않는다', (t) async {
    await t.pumpWidget(const _List());
    ScriptSync.arrived.value++;
    await t.pump();
    expect(find.text('1'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    ScriptSync.arrived.value++;
    expect(t.takeException(), isNull);
  });

  test('자료를 읽는 곳은 모두 assetPath 를 거친다(빠지면 통합 앱에서만 비어 보임)', () {
    final re = RegExp(r'(Image\.asset|AssetImage|rootBundle\.load\w*)\(\s*(?!assetPath\()');
    final bad = [
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
        for (final m in re.allMatches(f.readAsStringSync())) '${f.path} ${m[0]}',
    ];
    expect(bad, isEmpty);
  });
}
