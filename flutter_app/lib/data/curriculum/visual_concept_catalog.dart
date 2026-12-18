import '../../utils/answer_normalizer.dart';
import 'distractor_quality_filter.dart';

/// Canonical physical/concrete object concepts rendered with custom flat-vector art.
/// Abstract words, verbs, greetings, pronouns, and adjectives intentionally return `null`
/// so only genuine physical objects/places/animals/foods receive illustrations.
enum VisualConceptId {
  // Food & Drinks
  water('آب'),
  tea('چای'),
  coffee('قهوه'),
  milk('شیر'),
  sugar('شکر'),
  cookie('بیسکویت'),
  bread('نان'),
  apple('سیب'),
  banana('موز'),
  orange('پرتقال'),
  egg('تخم‌مرغ'),
  cheese('پنیر'),
  soup('سوپ'),
  rice('برنج'),
  meat('گوشت'),
  fish('ماهی'),
  cake('کیک'),
  juice('آبمیوه'),
  salt('نمک'),
  iceCream('بستنی'),
  pizza('پیتزا'),
  salad('سالاد'),
  honey('عسل'),
  butter('کره'),

  // Animals
  cat('گربه'),
  dog('سگ'),
  bird('پرنده'),
  horse('اسب'),
  cow('گاو'),

  // Everyday Objects
  book('کتاب'),
  pen('خودکار'),
  key('کلید'),
  phone('گوشی'),
  bag('کیف'),
  cup('فنجان'),
  chair('صندلی'),
  table('میز'),
  bed('تخت'),
  door('در'),
  window('پنجره'),
  clock('ساعت'),
  watch('ساعت مچی'),
  camera('دوربین'),
  computer('رایانه'),
  letter('نامه'),
  newspaper('روزنامه'),
  money('پول'),
  ticket('بلیط'),
  passport('گذرنامه'),
  gift('هدیه'),
  umbrella('چتر'),
  glasses('عینک'),
  hat('کلاه'),
  shirt('پیراهن'),
  shoe('کفش'),
  mirror('آینه'),
  lamp('چراغ'),

  // Transport & Places
  car('ماشین'),
  bus('اتوبوس'),
  train('قطار'),
  airplane('هواپیما'),
  bicycle('دوچرخه'),
  ship('کشتی'),
  house('خانه'),
  school('مدرسه'),
  hospital('بیمارستان'),
  shop('فروشگاه'),
  restaurant('رستوران'),
  hotel('هتل'),
  park('پارک'),
  airport('فرودگاه'),

  // Nature & Iconic Concrete Symbols
  sun('خورشید'),
  moon('ماه'),
  star('ستاره'),
  rain('باران'),
  snow('برف'),
  fire('آتش'),
  tree('درخت'),
  flower('گل'),
  mountain('کوه'),
  sea('دریا');

  final String defaultLabelFa;
  const VisualConceptId(this.defaultLabelFa);
}

class _ConceptSpec {
  final VisualConceptId id;
  final List<String> faTokens;
  final List<String> targetTokens;
  final String category;

  const _ConceptSpec({
    required this.id,
    required this.faTokens,
    required this.targetTokens,
    required this.category,
  });
}

/// Deterministic cross-linguistic mapper resolving physical nouns/objects across all 9 Mestra
/// languages (`en`, `es`, `de`, `fr`, `tr`, `ar`, `ru`, `zh`, `hy`) + Persian to crisp
/// custom flat-vector art [VisualConceptId].
class VisualConceptCatalog {
  VisualConceptCatalog._();

  static const List<_ConceptSpec> _specs = <_ConceptSpec>[
    // ── Food & Drinks ──
    _ConceptSpec(
      id: VisualConceptId.water,
      category: 'drink',
      faTokens: ['اب', 'آب', 'اب معدنی', 'آب معدنی'],
      targetTokens: ['water', 'agua', 'wasser', 'eau', 'su', 'ماء', 'الماء', 'вода', 'воды', '水', 'ջուր'],
    ),
    _ConceptSpec(
      id: VisualConceptId.tea,
      category: 'drink',
      faTokens: ['چای', 'چایی'],
      targetTokens: ['tea', 'te', 'té', 'tee', 'the', 'thé', 'cay', 'çay', 'شاي', 'الشاي', 'чай', 'чаю', '茶', 'թեյ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.coffee,
      category: 'drink',
      faTokens: ['قهوه', 'قهوه ترک', 'اسپرسو'],
      targetTokens: [
        'coffee', 'cafe', 'café', 'kaffee', 'kahve', 'turk kahvesi', 'türk kahvesi',
        'قهوة', 'القهوة', 'кофе', 'кофе с молоком', '咖啡', 'սուրճ',
      ],
    ),
    _ConceptSpec(
      id: VisualConceptId.milk,
      category: 'drink',
      faTokens: ['شیر'],
      targetTokens: ['milk', 'leche', 'milch', 'lait', 'sut', 'süt', 'حليب', 'الحليب', 'لبن', 'молоко', 'молоком', '牛奶', 'կաթ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.sugar,
      category: 'food',
      faTokens: ['شکر', 'قند'],
      targetTokens: ['sugar', 'azucar', 'azúcar', 'zucker', 'sucre', 'seker', 'şeker', 'سكر', 'السكر', 'сахар', '糖', 'շաքար'],
    ),
    _ConceptSpec(
      id: VisualConceptId.cookie,
      category: 'food',
      faTokens: ['بیسکویت', 'کلوچه', 'کوکی', 'شیرینی'],
      targetTokens: [
        'cookie', 'cookies', 'biscuit', 'galleta', 'galletas', 'keks', 'kekse',
        'biskuit', 'kurabiye', 'بسكويت', 'печенье', '饼干', 'թխվածքաբլիթ',
      ],
    ),
    _ConceptSpec(
      id: VisualConceptId.bread,
      category: 'food',
      faTokens: ['نان', 'نون', 'کروسان'],
      targetTokens: ['bread', 'pan', 'brot', 'brötchen', 'pain', 'croissant', 'ekmek', 'خبز', 'الخبز', 'хлеб', '面包', 'հաց'],
    ),
    _ConceptSpec(
      id: VisualConceptId.apple,
      category: 'food',
      faTokens: ['سیب'],
      targetTokens: ['apple', 'manzana', 'apfel', 'pomme', 'elma', 'تفاح', 'تفاحة', 'яблоко', '苹果', 'խնձոր'],
    ),
    _ConceptSpec(
      id: VisualConceptId.banana,
      category: 'food',
      faTokens: ['موز'],
      targetTokens: ['banana', 'platano', 'plátano', 'banane', 'muz', 'موز', 'банан', '香蕉', 'բանան'],
    ),
    _ConceptSpec(
      id: VisualConceptId.orange,
      category: 'food',
      faTokens: ['پرتقال'],
      targetTokens: ['orange', 'naranja', 'apfelsine', 'portakal', 'برتقال', 'апельсин', '橙子', 'նարինջ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.egg,
      category: 'food',
      faTokens: ['تخم مرغ', 'تخممرغ'],
      targetTokens: ['egg', 'eggs', 'huevo', 'huevos', 'ei', 'eier', 'oeuf', 'œuf', 'yumurta', 'بيض', 'بيضة', 'яйцо', '鸡蛋', 'ձու'],
    ),
    _ConceptSpec(
      id: VisualConceptId.cheese,
      category: 'food',
      faTokens: ['پنیر'],
      targetTokens: ['cheese', 'queso', 'kase', 'käse', 'fromage', 'peynir', 'جبن', 'جبنة', 'сыр', '奶酪', 'պանիր'],
    ),
    _ConceptSpec(
      id: VisualConceptId.soup,
      category: 'food',
      faTokens: ['سوپ', 'اش', 'آش'],
      targetTokens: ['soup', 'sopa', 'suppe', 'soupe', 'corba', 'çorba', 'شوربة', 'حساء', 'суп', '汤', 'ապուր'],
    ),
    _ConceptSpec(
      id: VisualConceptId.rice,
      category: 'food',
      faTokens: ['برنج', 'چلو', 'پلو'],
      targetTokens: ['rice', 'arroz', 'reis', 'riz', 'pilav', 'pirinc', 'pirinç', 'ارز', 'أرز', 'рис', '米饭', 'բրինձ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.meat,
      category: 'food',
      faTokens: ['گوشت', 'استیک', 'مرغ'],
      targetTokens: ['meat', 'steak', 'chicken', 'carne', 'fleisch', 'viande', 'et', 'tavuk', 'لحم', 'мясо', '肉', 'միս'],
    ),
    _ConceptSpec(
      id: VisualConceptId.fish,
      category: 'food',
      faTokens: ['ماهی'],
      targetTokens: ['fish', 'pescado', 'fisch', 'poisson', 'balik', 'balık', 'سمك', 'рыба', '鱼', 'ձուկ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.cake,
      category: 'food',
      faTokens: ['کیک', 'دسر', 'تارت'],
      targetTokens: ['cake', 'pastel', 'tarta', 'kuchen', 'torte', 'gateau', 'gâteau', 'pasta', 'kek', 'كعك', 'كعكة', 'торт', 'пирог', '蛋糕', 'տորթ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.juice,
      category: 'drink',
      faTokens: ['ابمیوه', 'آبمیوه', 'شربت', 'نوشیدنی'],
      targetTokens: ['juice', 'jugo', 'zumo', 'saft', 'jus', 'meyve suyu', 'عصير', 'сок', '果汁', 'հյութ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.salt,
      category: 'food',
      faTokens: ['نمک'],
      targetTokens: ['salt', 'sal', 'salz', 'sel', 'tuz', 'ملح', 'соль', '盐', 'աղ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.iceCream,
      category: 'food',
      faTokens: ['بستنی'],
      targetTokens: ['ice cream', 'helado', 'eis', 'glace', 'dondurma', 'ايس كريم', 'آيس كريم', 'мороженое', '冰淇淋', 'պաղպաղակ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.pizza,
      category: 'food',
      faTokens: ['پیتزا'],
      targetTokens: ['pizza', 'بيتزا', 'пицца', '比萨', 'պիցցա'],
    ),
    _ConceptSpec(
      id: VisualConceptId.salad,
      category: 'food',
      faTokens: ['سالاد'],
      targetTokens: ['salad', 'ensalada', 'salat', 'salade', 'salata', 'سلطة', 'салат', '沙拉', 'աղցան'],
    ),
    _ConceptSpec(
      id: VisualConceptId.honey,
      category: 'food',
      faTokens: ['عسل'],
      targetTokens: ['honey', 'miel', 'honig', 'bal', 'عسل', 'мёд', 'мед', '蜂蜜', 'մեղր'],
    ),
    _ConceptSpec(
      id: VisualConceptId.butter,
      category: 'food',
      faTokens: ['کره'],
      targetTokens: ['butter', 'mantequilla', 'beurre', 'tereyagi', 'tereyağı', 'زبدة', 'масло', '黄油', 'կարագ'],
    ),

    // ── Animals ──
    _ConceptSpec(
      id: VisualConceptId.cat,
      category: 'animal',
      faTokens: ['گربه', 'پیشی'],
      targetTokens: ['cat', 'gato', 'katze', 'chat', 'kedi', 'قط', 'قطة', 'кошка', 'кот', '猫', 'կատու'],
    ),
    _ConceptSpec(
      id: VisualConceptId.dog,
      category: 'animal',
      faTokens: ['سگ'],
      targetTokens: ['dog', 'perro', 'hund', 'chien', 'kopek', 'köpek', 'كلب', 'собака', '狗', 'շուն'],
    ),
    _ConceptSpec(
      id: VisualConceptId.bird,
      category: 'animal',
      faTokens: ['پرنده'],
      targetTokens: ['bird', 'pajaro', 'pájaro', 'vogel', 'oiseau', 'kus', 'kuş', 'طائر', 'عصفور', 'птица', '鸟', 'թռչուն'],
    ),
    _ConceptSpec(
      id: VisualConceptId.horse,
      category: 'animal',
      faTokens: ['اسب'],
      targetTokens: ['horse', 'caballo', 'pferd', 'cheval', 'at', 'حصان', 'лошадь', '马', 'ձի'],
    ),
    _ConceptSpec(
      id: VisualConceptId.cow,
      category: 'animal',
      faTokens: ['گاو'],
      targetTokens: ['cow', 'vaca', 'kuh', 'vache', 'inek', 'بقرة', 'корова', '牛', 'կով'],
    ),

    // ── Everyday Objects ──
    _ConceptSpec(
      id: VisualConceptId.book,
      category: 'object',
      faTokens: ['کتاب', 'دفتر'],
      targetTokens: ['book', 'libro', 'buch', 'livre', 'kitap', 'كتاب', 'الكتاب', 'книга', '书', 'գիրք'],
    ),
    _ConceptSpec(
      id: VisualConceptId.pen,
      category: 'object',
      faTokens: ['خودکار', 'قلم', 'مداد'],
      targetTokens: ['pen', 'pencil', 'boligrafo', 'bolígrafo', 'stift', 'kugelschreiber', 'stylo', 'kalem', 'قلم', 'ручка', 'карандаш', '笔', 'գրիչ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.key,
      category: 'object',
      faTokens: ['کلید'],
      targetTokens: ['key', 'llave', 'schlussel', 'schlüssel', 'cle', 'clé', 'anahtar', 'مفتاح', 'ключ', '钥匙', 'բանալի'],
    ),
    _ConceptSpec(
      id: VisualConceptId.phone,
      category: 'object',
      faTokens: ['تلفن', 'موبایل', 'گوشی'],
      targetTokens: ['phone', 'telephone', 'mobile', 'telefono', 'teléfono', 'handy', 'telefon', 'téléphone', 'هاتف', 'جوال', 'телефон', '手机', '电话', 'հեռախոս'],
    ),
    _ConceptSpec(
      id: VisualConceptId.bag,
      category: 'object',
      faTokens: ['کیف', 'کوله', 'چمدان', 'ساک'],
      targetTokens: ['bag', 'backpack', 'suitcase', 'bolsa', 'bolso', 'maleta', 'tasche', 'koffer', 'sac', 'valise', 'canta', 'çanta', 'حقيبة', 'сумка', 'чемодан', '包', 'պայուսակ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.cup,
      category: 'object',
      faTokens: ['فنجان', 'لیوان', 'ماگ'],
      targetTokens: ['cup', 'glass', 'mug', 'taza', 'vaso', 'tasse', 'glas', 'becher', 'fincan', 'bardak', 'فنجان', 'كوب', 'чашка', 'стакан', '杯子', 'բաժակ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.chair,
      category: 'object',
      faTokens: ['صندلی'],
      targetTokens: ['chair', 'silla', 'stuhl', 'chaise', 'sandalye', 'كرسي', 'стул', 'кресло', '椅子', 'աթոռ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.table,
      category: 'object',
      faTokens: ['میز'],
      targetTokens: ['table', 'desk', 'mesa', 'tisch', 'schreibtisch', 'masa', 'طاولة', 'مكتب', 'стол', '桌子', 'սեղան'],
    ),
    _ConceptSpec(
      id: VisualConceptId.bed,
      category: 'object',
      faTokens: ['تخت', 'تختخواب', 'تخت خواب'],
      targetTokens: ['bed', 'cama', 'bett', 'lit', 'yatak', 'سرير', 'кровать', '床', 'մահճակալ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.door,
      category: 'object',
      faTokens: ['در'],
      targetTokens: ['door', 'puerta', 'tur', 'tür', 'porte', 'kapi', 'kapı', 'باب', 'дверь', '门', 'դուռ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.window,
      category: 'object',
      faTokens: ['پنجره'],
      targetTokens: ['window', 'ventana', 'fenster', 'fenetre', 'fenêtre', 'pencere', 'نافذة', 'شباك', 'окно', '窗户', 'պատուհան'],
    ),
    _ConceptSpec(
      id: VisualConceptId.clock,
      category: 'object',
      faTokens: ['ساعت'],
      targetTokens: ['clock', 'reloj', 'uhr', 'horloge', 'saat', 'ساعة', 'часы', '钟', 'ժամացույց'],
    ),
    _ConceptSpec(
      id: VisualConceptId.watch,
      category: 'object',
      faTokens: ['ساعت مچی'],
      targetTokens: ['watch', 'wristwatch', 'armbanduhr', 'montre', 'kol saati'],
    ),
    _ConceptSpec(
      id: VisualConceptId.camera,
      category: 'object',
      faTokens: ['دوربین', 'عکس'],
      targetTokens: ['camera', 'camara', 'cámara', 'kamera', 'appareil photo', 'fotograf makinesi', 'كاميرا', 'камера', 'фотоаппарат', '相机', 'տեսախցիկ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.computer,
      category: 'object',
      faTokens: ['کامپیوتر', 'رایانه', 'لپ تاپ', 'لپتاپ'],
      targetTokens: ['computer', 'laptop', 'ordenador', 'computadora', 'ordinateur', 'bilgisayar', 'حاسوب', 'كمبيوتر', 'компьютер', 'ноутбук', '电脑', 'համակարգիչ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.letter,
      category: 'object',
      faTokens: ['نامه', 'پاکت'],
      targetTokens: ['letter', 'envelope', 'carta', 'brief', 'lettre', 'mektup', 'رسالة', 'письмо', '信', 'նամակ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.newspaper,
      category: 'object',
      faTokens: ['روزنامه'],
      targetTokens: ['newspaper', 'periodico', 'periódico', 'zeitung', 'journal', 'gazete', 'جريدة', 'صحيفة', 'газета', '报纸', 'թերթ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.money,
      category: 'object',
      faTokens: ['پول', 'نقد', 'اسکناس'],
      targetTokens: ['money', 'cash', 'dinero', 'geld', 'argent', 'para', 'مال', 'نقود', 'деньги', '钱', 'փող', 'գումար'],
    ),
    _ConceptSpec(
      id: VisualConceptId.ticket,
      category: 'object',
      faTokens: ['بلیط', 'بلیت'],
      targetTokens: ['ticket', 'boleto', 'billete', 'fahrkarte', 'bilet', 'تذكرة', 'билет', '票', 'տոմս'],
    ),
    _ConceptSpec(
      id: VisualConceptId.passport,
      category: 'object',
      faTokens: ['پاسپورت', 'گذرنامه'],
      targetTokens: ['passport', 'pasaporte', 'reisepass', 'passeport', 'pasaport', 'جواز سفر', 'паспорт', '护照', 'անձնագիր'],
    ),
    _ConceptSpec(
      id: VisualConceptId.gift,
      category: 'object',
      faTokens: ['هدیه', 'کادو'],
      targetTokens: ['gift', 'present', 'regalo', 'geschenk', 'cadeau', 'hediye', 'هدية', 'подарок', '礼物', 'նվեր'],
    ),
    _ConceptSpec(
      id: VisualConceptId.umbrella,
      category: 'object',
      faTokens: ['چتر'],
      targetTokens: ['umbrella', 'paraguas', 'regenschirm', 'parapluie', 'semsiye', 'شمسية', 'مظلة', 'зонт', '雨伞', 'հովանոց'],
    ),
    _ConceptSpec(
      id: VisualConceptId.glasses,
      category: 'object',
      faTokens: ['عینک'],
      targetTokens: ['glasses', 'eyeglasses', 'gafas', 'brille', 'lunettes', 'gozluk', 'gözlük', 'نظارة', 'очки', '眼镜', 'ակնոց'],
    ),
    _ConceptSpec(
      id: VisualConceptId.hat,
      category: 'object',
      faTokens: ['کلاه'],
      targetTokens: ['hat', 'cap', 'sombrero', 'gorra', 'hut', 'chapeau', 'sapka', 'شابو', 'قبعة', 'шляпа', 'шапка', '帽子', 'գլխարկ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.shirt,
      category: 'object',
      faTokens: ['پیراهن', 'لباس', 'تیشرت'],
      targetTokens: ['shirt', 't-shirt', 'camisa', 'hemd', 'chemise', 'gomlek', 'gömlek', 'قميص', 'рубашка', '衬衫', 'վերնաշապիկ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.shoe,
      category: 'object',
      faTokens: ['کفش', 'چکمه'],
      targetTokens: ['shoe', 'shoes', 'zapato', 'zapatos', 'schuh', 'schuhe', 'chaussure', 'ayakkabi', 'ayakkabı', 'حذاء', 'туфли', 'ботинки', '鞋', 'կոշիկ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.mirror,
      category: 'object',
      faTokens: ['اینه', 'آینه'],
      targetTokens: ['mirror', 'espejo', 'spiegel', 'miroir', 'ayna', 'مرآة', 'зеркало', '镜子', 'հայելի'],
    ),
    _ConceptSpec(
      id: VisualConceptId.lamp,
      category: 'object',
      faTokens: ['چراغ', 'لامپ', 'اباژور'],
      targetTokens: ['lamp', 'light', 'lampara', 'lámpara', 'lampe', 'lamba', 'مصباح', 'лампа', '灯', 'լամպ'],
    ),

    // ── Transport & Places ──
    _ConceptSpec(
      id: VisualConceptId.car,
      category: 'transport',
      faTokens: ['ماشین', 'خودرو', 'اتومبیل', 'تاکسی'],
      targetTokens: ['car', 'taxi', 'auto', 'coche', 'carro', 'wagen', 'voiture', 'araba', 'otomobil', 'سيارة', 'машина', 'автомобиль', '汽车', 'մեքենա'],
    ),
    _ConceptSpec(
      id: VisualConceptId.bus,
      category: 'transport',
      faTokens: ['اتوبوس'],
      targetTokens: ['bus', 'autobus', 'autobús', 'otobus', 'otobüs', 'حافلة', 'باص', 'автобус', '公交车', 'ավտոբուս'],
    ),
    _ConceptSpec(
      id: VisualConceptId.train,
      category: 'transport',
      faTokens: ['قطار', 'مترو'],
      targetTokens: ['train', 'metro', 'subway', 'tren', 'zug', 'u-bahn', 's-bahn', 'قطار', 'поезд', 'метро', '火车', 'գնացք'],
    ),
    _ConceptSpec(
      id: VisualConceptId.airplane,
      category: 'transport',
      faTokens: ['هواپیما', 'پرواز'],
      targetTokens: ['airplane', 'plane', 'flight', 'avion', 'avión', 'flugzeug', 'ucak', 'uçak', 'طائرة', 'самолет', 'самолёт', '飞机', 'ինքնաթիռ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.bicycle,
      category: 'transport',
      faTokens: ['دوچرخه'],
      targetTokens: ['bicycle', 'bike', 'bicicleta', 'fahrrad', 'velo', 'vélo', 'bisiklet', 'دراجة', 'велосипед', '自行车', 'հեծանիվ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.ship,
      category: 'transport',
      faTokens: ['کشتی', 'قایق'],
      targetTokens: ['ship', 'boat', 'barco', 'schiff', 'bateau', 'gemi', 'سفينة', 'قارب', 'корабль', 'лодка', '船', 'նավ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.house,
      category: 'place',
      faTokens: ['خانه', 'منزل', 'خونه', 'اپارتمان', 'آپارتمان'],
      targetTokens: ['house', 'home', 'apartment', 'casa', 'haus', 'wohnung', 'maison', 'ev', 'daire', 'بيت', 'منزل', 'дом', 'квартира', '家', '房子', 'տուն'],
    ),
    _ConceptSpec(
      id: VisualConceptId.school,
      category: 'place',
      faTokens: ['مدرسه', 'دانشگاه', 'اموزشگاه', 'کلاس'],
      targetTokens: ['school', 'university', 'escuela', 'universidad', 'schule', 'ecole', 'école', 'okul', 'مدرسة', 'جامعة', 'школа', 'университет', '学校', '大学', 'դպրոց'],
    ),
    _ConceptSpec(
      id: VisualConceptId.hospital,
      category: 'place',
      faTokens: ['بیمارستان', 'درمانگاه', 'داروخانه'],
      targetTokens: ['hospital', 'pharmacy', 'krankenhaus', 'hopital', 'hôpital', 'hastane', 'مستشفى', 'больница', '医院', 'հիվանդանոց'],
    ),
    _ConceptSpec(
      id: VisualConceptId.shop,
      category: 'place',
      faTokens: ['فروشگاه', 'مغازه', 'بازار', 'سوپرمارکت'],
      targetTokens: ['shop', 'store', 'market', 'tienda', 'supermercado', 'laden', 'geschaft', 'geschäft', 'magasin', 'dukkan', 'dükkân', 'متجر', 'سوق', 'магазин', 'рынок', '商店', 'խանութ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.restaurant,
      category: 'place',
      faTokens: ['رستوران', 'کافه', 'قهوه خانه'],
      targetTokens: ['restaurant', 'cafe', 'restaurante', 'restoran', 'kafe', 'مطعم', 'مقهى', 'ресторан', 'кафе', '餐厅', 'ռեստորան'],
    ),
    _ConceptSpec(
      id: VisualConceptId.hotel,
      category: 'place',
      faTokens: ['هتل', 'مسافرخانه'],
      targetTokens: ['hotel', 'otel', 'فندق', 'отель', 'гостиница', '酒店', 'հյուրանոց'],
    ),
    _ConceptSpec(
      id: VisualConceptId.park,
      category: 'place',
      faTokens: ['پارک', 'باغ'],
      targetTokens: ['park', 'garden', 'parque', 'garten', 'jardin', 'parc', 'bahce', 'bahçe', 'حديقة', 'منتزه', 'парк', 'сад', '公园', 'այգի'],
    ),
    _ConceptSpec(
      id: VisualConceptId.airport,
      category: 'place',
      faTokens: ['فرودگاه'],
      targetTokens: ['airport', 'aeropuerto', 'flughafen', 'aeroport', 'aéroport', 'havalimani', 'havalimanı', 'مطار', 'аэропорт', '机场', 'օդանավակայան'],
    ),

    // ── Nature ──
    _ConceptSpec(
      id: VisualConceptId.sun,
      category: 'nature',
      faTokens: ['خورشید', 'افتاب', 'آفتاب'],
      targetTokens: ['sun', 'sol', 'sonne', 'soleil', 'gunes', 'güneş', 'شمس', 'солнце', '太阳', 'արև'],
    ),
    _ConceptSpec(
      id: VisualConceptId.moon,
      category: 'nature',
      faTokens: ['ماه', 'مهتاب'],
      targetTokens: ['moon', 'luna', 'mond', 'lune', 'ay', 'قمر', 'луна', '月亮', 'լուսին'],
    ),
    _ConceptSpec(
      id: VisualConceptId.star,
      category: 'nature',
      faTokens: ['ستاره'],
      targetTokens: ['star', 'estrella', 'stern', 'etoile', 'étoile', 'yildiz', 'yıldız', 'نجم', 'نجمة', 'звезда', '星星', 'աստղ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.rain,
      category: 'nature',
      faTokens: ['باران', 'بارون'],
      targetTokens: ['rain', 'lluvia', 'regen', 'pluie', 'yagmur', 'yağmur', 'مطر', 'дождь', '雨', 'անձրև'],
    ),
    _ConceptSpec(
      id: VisualConceptId.snow,
      category: 'nature',
      faTokens: ['برف'],
      targetTokens: ['snow', 'nieve', 'schnee', 'neige', 'kar', 'ثلج', 'снег', '雪', 'ձյուն'],
    ),
    _ConceptSpec(
      id: VisualConceptId.fire,
      category: 'nature',
      faTokens: ['اتش', 'آتش'],
      targetTokens: ['fire', 'fuego', 'feuer', 'feu', 'ates', 'ateş', 'نار', 'огонь', '火', 'կրակ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.tree,
      category: 'nature',
      faTokens: ['درخت'],
      targetTokens: ['tree', 'arbol', 'árbol', 'baum', 'arbre', 'agac', 'ağaç', 'شجرة', 'дерево', '树', 'ծառ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.flower,
      category: 'nature',
      faTokens: ['گل'],
      targetTokens: ['flower', 'flor', 'blume', 'fleur', 'cicek', 'çiçek', 'زهرة', 'وردة', 'цветок', '花', 'ծաղիկ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.mountain,
      category: 'nature',
      faTokens: ['کوه'],
      targetTokens: ['mountain', 'montana', 'montaña', 'berg', 'montagne', 'dag', 'dağ', 'جبل', 'гора', '山', 'լեռ'],
    ),
    _ConceptSpec(
      id: VisualConceptId.sea,
      category: 'nature',
      faTokens: ['دریا', 'اقیانوس', 'ساحل'],
      targetTokens: ['sea', 'ocean', 'beach', 'mar', 'playa', 'meer', 'mer', 'plage', 'deniz', 'plaj', 'بحر', 'море', 'океан', '海', 'ծով'],
    ),
  ];

  static final Map<VisualConceptId, _ConceptSpec> _byId = {
    for (final s in _specs) s.id: s,
  };

  static final Map<String, VisualConceptId> _faIndex = _buildFaIndex();
  static final Map<String, VisualConceptId> _targetIndex = _buildTargetIndex();

  static Map<String, VisualConceptId> _buildFaIndex() {
    final map = <String, VisualConceptId>{};
    for (final spec in _specs) {
      for (final token in spec.faTokens) {
        final norm = DistractorQualityFilter.normalizePersianCore(token);
        if (norm.isNotEmpty) {
          map.putIfAbsent(norm, () => spec.id);
        }
      }
    }
    return map;
  }

  static Map<String, VisualConceptId> _buildTargetIndex() {
    final map = <String, VisualConceptId>{};
    for (final spec in _specs) {
      for (final token in spec.targetTokens) {
        final norm = _normTarget(token);
        if (norm.isNotEmpty) {
          map.putIfAbsent(norm, () => spec.id);
        }
      }
    }
    return map;
  }

  static String _normTarget(String raw) {
    final basic = normalizeAnswer(raw);
    return basic
        .replaceAll('ä', 'a')
        .replaceAll('ö', 'o')
        .replaceAll('ü', 'u')
        .replaceAll('ß', 'ss')
        .replaceAll('é', 'e')
        .replaceAll('è', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('à', 'a')
        .replaceAll('â', 'a')
        .replaceAll('ô', 'o')
        .replaceAll('û', 'u')
        .replaceAll('ù', 'u')
        .replaceAll('ç', 'c')
        .replaceAll('ş', 's')
        .replaceAll('ğ', 'g')
        .replaceAll('ı', 'i')
        .replaceAll('ñ', 'n')
        .replaceAll('á', 'a')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ё', 'е')
        .trim();
  }

  /// Resolves a physical concept ID from a target-language word/phrase and/or its Persian
  /// meaning, or returns `null` when the item is abstract, grammatical, or non-physical.
  static VisualConceptId? match({
    String targetText = '',
    String meaningFa = '',
  }) {
    final strippedTarget = _stripLeadingArticles(targetText);
    final normTargetFull = _normTarget(targetText);
    final normTargetStripped = _normTarget(strippedTarget);

    if (normTargetFull.isNotEmpty && _targetIndex.containsKey(normTargetFull)) {
      return _targetIndex[normTargetFull];
    }
    if (normTargetStripped.isNotEmpty && _targetIndex.containsKey(normTargetStripped)) {
      return _targetIndex[normTargetStripped];
    }

    if (meaningFa.trim().isNotEmpty) {
      final cleanFa = DistractorQualityFilter.stripParentheticals(meaningFa);
      final glosses = cleanFa.split(RegExp(r'\s*[/؛،,]\s*'));
      for (final g in glosses) {
        final normFa = DistractorQualityFilter.normalizePersianCore(g);
        if (normFa.isEmpty) continue;
        final direct = _faIndex[normFa];
        if (direct != null) return direct;
      }

      final faWords = DistractorQualityFilter.normalizePersianCore(cleanFa)
          .split(' ')
          .where((w) => w.isNotEmpty)
          .toList();
      if (faWords.length <= 3) {
        for (final w in faWords) {
          if (w == 'در' || w == 'ماه') continue;
          final hit = _faIndex[w];
          if (hit != null) return hit;
        }
      }
    }

    if (normTargetStripped.isNotEmpty) {
      final words = normTargetStripped.split(' ').where((w) => w.isNotEmpty).toList();
      if (words.length <= 4) {
        for (final w in words) {
          if (w.length <= 1) continue;
          final hit = _targetIndex[w];
          if (hit != null) return hit;
        }
      }
    }

    return null;
  }

  static VisualConceptId? matchForBlank({
    required String correctAnswer,
    required String sentenceWithBlank,
    String translationFa = '',
  }) {
    final direct = match(targetText: correctAnswer, meaningFa: '');
    if (direct != null) return direct;

    final tokens = _normTarget(sentenceWithBlank.replaceAll('___', ' '))
        .split(' ')
        .where((w) => w.length >= 2)
        .toList();
    for (final tok in tokens) {
      final hit = _targetIndex[tok];
      if (hit != null) return hit;
    }

    if (translationFa.trim().isNotEmpty) {
      final faWords = DistractorQualityFilter.normalizePersianCore(
        DistractorQualityFilter.stripParentheticals(translationFa),
      ).split(' ').where((w) => w.length >= 2).toList();
      for (final fw in faWords) {
        if (fw == 'در' || fw == 'ماه' || fw == 'من' || fw == 'تو') continue;
        final hit = _faIndex[fw];
        if (hit != null) return hit;
      }
    }
    return null;
  }

  static VisualConceptId? fromKey(String? key) {
    if (key == null || key.trim().isEmpty) return null;
    final clean = key.trim().toLowerCase();
    for (final v in VisualConceptId.values) {
      if (v.name.toLowerCase() == clean) return v;
    }
    return null;
  }

  static String categoryOf(VisualConceptId id) => _byId[id]?.category ?? 'object';

  static List<VisualConceptId> distractorConceptsFor({
    required VisualConceptId correct,
    List<VisualConceptId> preferredPool = const [],
    int count = 3,
    int seed = 17,
  }) {
    final correctCat = categoryOf(correct);
    final chosen = <VisualConceptId>[];
    final used = <VisualConceptId>{correct};

    for (final c in preferredPool) {
      if (chosen.length >= count) break;
      if (used.contains(c)) continue;
      if (categoryOf(c) == correctCat) {
        used.add(c);
        chosen.add(c);
      }
    }

    for (final c in preferredPool) {
      if (chosen.length >= count) break;
      if (used.add(c)) chosen.add(c);
    }

    final sameCat = _specs
        .where((s) => s.category == correctCat && !used.contains(s.id))
        .map((s) => s.id)
        .toList();
    for (var i = 0; i < sameCat.length && chosen.length < count; i++) {
      final pick = sameCat[(seed + i * 3) % sameCat.length];
      if (used.add(pick)) chosen.add(pick);
    }

    for (var i = 0; i < _specs.length && chosen.length < count; i++) {
      final pick = _specs[(seed + i * 5) % _specs.length].id;
      if (used.add(pick)) chosen.add(pick);
    }

    return chosen;
  }

  static String _stripLeadingArticles(String raw) {
    var t = raw.trim();
    t = t.replaceFirst(
      RegExp(
        r'^(?:a|an|the|der|die|das|ein|eine|einen|el|la|los|las|un|una|le|les|des|bir|ال)\s+',
        caseSensitive: false,
      ),
      '',
    );
    t = t.replaceFirst(RegExp(r"^(?:l'|d')", caseSensitive: false), '');
    return t.trim();
  }
}
