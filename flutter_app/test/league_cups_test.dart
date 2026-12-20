import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poland/data/models/models.dart';
import 'package:poland/ui/components/league_trophy_badge.dart';

void main() {
  testWidgets('Each league and podium place has distinct art', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Wrap(children: [
          for (final tier in LeagueTier.values)
            LeagueTrophyBadge(tier: tier, size: 46, locked: tier.order > 1),
          for (var rank = 1; rank <= 4; rank++)
            RankCupBadge(rank: rank, size: 40),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    final names = tester.widgetList<Image>(find.byType(Image))
        .map((image) => (image.image as AssetImage).assetName).toSet();
    expect(names, {
      for (final tier in LeagueTier.values) 'assets/art/cup_${tier.name}.webp',
      for (var rank = 1; rank <= 3; rank++) 'assets/art/cup_rank$rank.webp',
    });
    expect(find.text('4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Every unlocked trophy can replay its own light on tap', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Wrap(children: [
        for (final tier in LeagueTier.values)
          LeagueTrophyBadge(tier: tier, size: 46),
        for (var rank = 1; rank <= 3; rank++)
          RankCupBadge(rank: rank, size: 76),
      ])),
    ));
    final images = find.byType(Image);
    expect(images, findsNWidgets(13));
    for (var i = 0; i < 13; i++) {
      await tester.tap(images.at(i));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      for (var frame = 0; frame < 10; frame++) {
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull, reason: 'Cup $i, frame $frame');
      }
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('Current cup rests between passes and respects motion settings', (tester) async {
    Widget badge({bool locked = false, bool reduced = false, bool visible = true}) =>
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: TickerMode(enabled: visible, child: Center(
              child: LeagueTrophyBadge(tier: LeagueTier.diamond, isCurrent: true, locked: locked),
            )),
          ),
        );
    await tester.pumpWidget(badge());
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pump(const Duration(milliseconds: 2200));
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pump(const Duration(seconds: 6));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    for (final disabled in [badge(locked: true), badge(reduced: true), badge(visible: false)]) {
      await tester.pumpWidget(disabled);
      await tester.pump(const Duration(seconds: 9));
      expect(tester.binding.transientCallbackCount, 0);
      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
