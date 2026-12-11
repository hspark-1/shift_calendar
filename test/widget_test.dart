import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_mate/main.dart';
import 'package:shift_mate/core/constants/app_constants.dart';
import 'package:shift_mate/core/theme/app_appearance.dart';
import 'package:shift_mate/core/theme/app_appearance_provider.dart';
import 'package:shift_mate/features/app_update/application/app_update_controller.dart';

void main() {
  testWidgets('ShiftMate 앱 제목과 초기 브랜드명을 표시한다', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appUpdateControllerProvider.overrideWith(
            (ref) => AppUpdateController(repository: null),
          ),
        ],
        child: const ShiftMateApp(),
      ),
    );
    await tester.pump();

    final app = tester.widget<CupertinoApp>(find.byType(CupertinoApp));
    expect(app.title, 'ShiftMate');
    expect(find.text('ShiftMate'), findsOneWidget);
  });

  testWidgets('복원된 외관을 첫 프레임부터 사용하고 라이트 복구 게이트를 적용한다', (tester) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(dispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAppearanceProvider.overrideWithValue(AppAppearance.dark),
          appUpdateControllerProvider.overrideWith(
            (ref) => AppUpdateController(repository: null),
          ),
        ],
        child: const ShiftMateApp(),
      ),
    );
    await tester.pump();
    final app = tester.widget<CupertinoApp>(find.byType(CupertinoApp));
    expect(
      app.theme!.brightness,
      AppConstants.dark_mode_enabled ? Brightness.dark : Brightness.light,
    );
  });
}
