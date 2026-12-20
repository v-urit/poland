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
}
