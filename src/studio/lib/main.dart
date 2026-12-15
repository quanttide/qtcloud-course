import 'package:flutter/material.dart';

import 'screens/studio_screen.dart';
import 'services/auth_api.dart';
import 'services/course_api.dart';

/// 量潮课程云 Studio：内容四资源（Course / Lesson / Scene / Criterion）编辑器。
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(QtCloudCourseApp(repository: CourseApi(), auth: AuthApi()));
}

class QtCloudCourseApp extends StatelessWidget {
  const QtCloudCourseApp({super.key, required this.repository, this.auth});

  final CourseRepository repository;
  final AuthApi? auth;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '量潮课程云 Studio',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: StudioScreen(repository: repository, auth: auth),
    );
  }
}
