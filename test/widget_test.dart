import 'package:flutter_test/flutter_test.dart';
import 'package:path_out/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('home screen shows Path Out', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PathOutApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('Path Out'), findsOneWidget);
    expect(find.text('Start level 1'), findsOneWidget);
    expect(find.text('Play daily board'), findsOneWidget);
    expect(find.text('0 / 80'), findsOneWidget);
    expect(find.text('First Paths'), findsOneWidget);
  });
}
