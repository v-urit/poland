/// Display catalog for the Android preview. A store product is not proof of
/// ownership. The authenticated server quota determines the active tier.
enum MembershipPlan {
  plus('plus', 'پلاس', 750000, String.fromEnvironment('MYKET_PLUS_SKU')),
  pro('pro', 'حرفه‌ای', 1500000, String.fromEnvironment('MYKET_PRO_SKU'));

  const MembershipPlan(this.tier, this.title, this.toman, this.myketSku);
  final String tier;
  final String title;
  final int toman;
  final String myketSku;

  String get priceFa {
    final digits = toman.toString();
    final price = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) price.write('٬');
      price.write('۰۱۲۳۴۵۶۷۸۹'[int.parse(digits[i])]);
    }
    return '$price تومان در ماه';
  }
}
