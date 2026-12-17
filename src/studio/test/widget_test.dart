import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qtcloud_course_studio/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/studio_screen_test.dart';

void main() {
  testWidgets('app smoke test - 主界面渲染课程编辑器入口', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final repository = FakeCourseRepository()..seed();
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(QtCloudCourseApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('量潮课程云 Studio'), findsOneWidget);
    expect(find.text('生产实习'), findsOneWidget);
    expect(find.text('新建课程'), findsOneWidget);
  });
}
