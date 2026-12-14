import 'dart:convert';
import 'dart:io';

import 'package:bookstore_pos/core/widgets/product_hover_preview.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  late File image;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('hover_preview_test_');
    image = File(p.join(tmp.path, 'p.png'))
      ..writeAsBytesSync(base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk'
        'YPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
      ));
  });

  tearDown(() {
    if (tmp.existsSync()) {
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {
        // ويندوز قد يقفل الملف لحظياً
      }
    }
  });

  Widget app(
      {required String? path,
      Duration delay = const Duration(milliseconds: 300)}) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: ProductHoverPreview(
            imagePath: path,
            delay: delay,
            child: const SizedBox(
              key: ValueKey('thumb'),
              width: 64,
              height: 64,
              child: ColoredBox(color: Colors.grey),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('يعرض الصورة مكبّرة بعد مهلة التحويم ويخفيها عند الخروج',
      (tester) async {
    await tester.pumpWidget(app(path: image.path));

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await tester.pump();

    await gesture.moveTo(tester.getCenter(find.byKey(const ValueKey('thumb'))));
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      find.byKey(const ValueKey('hover-preview')),
      findsNothing,
      reason: 'لا تظهر قبل انتهاء المهلة',
    );

    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('hover-preview')), findsOneWidget);

    await gesture.moveTo(const Offset(2, 2));
    await tester.pump();
    expect(find.byKey(const ValueKey('hover-preview')), findsNothing);
  });

  testWidgets('لا يعرض معاينة عند غياب ملف الصورة', (tester) async {
    await tester.pumpWidget(app(path: p.join(tmp.path, 'missing.png')));

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await tester.pump();

    await gesture.moveTo(tester.getCenter(find.byKey(const ValueKey('thumb'))));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('hover-preview')), findsNothing);
  });
}
