#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { germanToPersianPron } from './build_de_a1_vocab.mjs';
import { DE_C1_T01 } from './vocab_data/de_c1_t01.mjs';
import { DE_C1_T02 } from './vocab_data/de_c1_t02.mjs';
import { DE_C1_T03 } from './vocab_data/de_c1_t03.mjs';
import { DE_C1_T04 } from './vocab_data/de_c1_t04.mjs';
import { DE_C1_T05 } from './vocab_data/de_c1_t05.mjs';
import { DE_C1_T06 } from './vocab_data/de_c1_t06.mjs';
import { DE_C1_T07 } from './vocab_data/de_c1_t07.mjs';
import { DE_C1_T08 } from './vocab_data/de_c1_t08.mjs';
import { DE_C1_T09 } from './vocab_data/de_c1_t09.mjs';
import { DE_C1_T10 } from './vocab_data/de_c1_t10.mjs';
import { DE_C1_T11 } from './vocab_data/de_c1_t11.mjs';
import { DE_C1_T12 } from './vocab_data/de_c1_t12.mjs';
import { DE_C1_T13 } from './vocab_data/de_c1_t13.mjs';
import { DE_C1_T14 } from './vocab_data/de_c1_t14.mjs';

const ROOT = process.cwd();
const VOCAB_DIR = path.join(ROOT, 'flutter_app/assets/vocab/de');
const PRIOR_FILES = ['a1.json', 'a2.json', 'b1.json', 'b2.json'].map((f) => path.join(VOCAB_DIR, f));
const OUT_FILE = path.join(VOCAB_DIR, 'c1.json');

const DE_C1_PRON_OVERRIDES = {
  // Loanwords, acronyms, French/English/Greek/Latin stems & special C1 pronunciations
  'co2-bepreisung': 'تسِه-او-تسوای-بِپرایزونگ',
  'co2-abscheidung': 'تسِه-او-تسوای-آپ‌شایدونگ',
  'co2-speicherung': 'تسِه-او-تسوای-شپایْشِرونگ',
  'co2-kompensation': 'تسِه-او-تسوای-کُمپِنزاتسیُن',
  'co2-budget': 'تسِه-او-تسوای-بوجِه',
  'co2-zertifikat': 'تسِه-او-تسوای-تسِرتیفیکات',
  'co2-emission': 'تسِه-او-تسوای-اِمیسیُن',
  'burnout-syndrom': 'بُرن‌آوت-زوندُرُم',
  'open-source-software': 'اوپِن-سُرس-سافت‌وِر',
  'open-access-publikation': 'اوپِن-اَکسِس-پوبلیکاتسیُن',
  'lock-in-effekt': 'لاک-این-اِفِکت',
  'rebound-effekt': 'ریباوند-اِفِکت',
  'albedo-effekt': 'آلبِدو-اِفِکت',
  'synergieeffekt': 'زونِرگی‌اِفِکت',
  'placeboeffekt': 'پلاتسِبو‌اِفِکت',
  'noceboeffekt': 'نُتسِبو‌اِفِکت',
  'repowering': 'ریپاوِرینگ',
  'offshore-windpark': 'آف‌شُر-ویندپارک',
  'onshore-windkraft': 'آن‌شُر-ویندکرافت',
  'agri-photovoltaik': 'آگری-فُتُوُلتائیک',
  'o-ton': 'او-تُن',
  'feuilleton': 'فُیِتُن',
  'dementi': 'دِمِنتی',
  'milieu': 'میلیو',
  'triage': 'تریاژِه',
  'hippocampus': 'هیپُکامپوس',
  'peer-review': 'پیر-ریویو',
  'preprint': 'پری‌پرینت',
  'cashflow': 'کَش‌فلو',
  'venture-capital': 'وِنچِر-کَپیتَل',
  'private-equity': 'پرایوِت-اِکویتی',
  'hedge-fonds': 'هِج-فُنگ',
  'hedgefonds': 'هِج‌فُنگ',
  'ratingagentur': 'رِیتینگ‌آگِنتور',
  'compliance-richtlinie': 'کُمپلایِنس-ریشْت‌لینیِه',
  'corporate-governance': 'کُرپُرِیت-گاوِرنِنس',
  'greenwashing': 'گرین‌واشینگ',
  'whistleblower': 'ویسِل‌بلوئِر',
  'whistleblowing': 'ویسِل‌بلوئینگ',
  'fact-checking': 'فَکت-چِکینگ',
  'deepfake': 'دیپ‌فِیک',
  'machine-learning': 'مَشین-لِرنینگ',
  'big-data': 'بیگ-دِیتا',
  'smart-grid': 'اِسمارت-گرید',
  'smart-city': 'اِسمارت-سیتی',
  'blockchain': 'بلاک‌چِین',
  'cloud-computing': 'کلاود-کُمپیوتینگ',
  'edge-computing': 'اِج-کُمپیوتینگ',
  'zero-trust-architektur': 'زیرو-تراست-آرشیتِکتور',
  'ransomware': 'رَنسُم‌وِر',
  'phishing': 'فیشینگ',
  'prompt-engineering': 'پرامپت-اِنجینیرینگ',
  'framework': 'فرِیم‌وُرک',
  'newsletter': 'نیوزلِتِر',
  'podcast': 'پادکَست',
  'clickbait': 'کلیک‌بِیت',
  'klickköder': 'کلیک‌کودِر',
  'framing': 'فرِیمینگ',
  'nudging': 'ناجینگ',
  'agenda-setting': 'آگِندا-سِتینگ',
  'gatekeeping': 'گِیت‌کیپینگ',
  'spin-doctor': 'اِسپین-داکتُر',
  'image': 'ایمیج',
  'imagepflege': 'ایمیج‌پفلِگِه',
  'boulevardpresse': 'بولِوارپرِسِه',
  'boulevardjournalismus': 'بولِوارژورنالیسموس',
  'investigativjournalismus': 'اینوِستیگاتیف‌ژورنالیسموس',
  'journalismus': 'ژورنالیسموس',
  'journalist': 'ژورنالیست',
  'recherche': 'رِشِرشِه',
  'recherchieren': 'رِشِرشیرِن',
  'essay': 'اِسِی',
  'essayistik': 'اِسِیستیک',
  'genre': 'ژانرِه',
  'regie': 'رِژی',
  'nuance': 'نوآنسِه',
  'nuanciert': 'نوآنسیرت',
  'nuancieren': 'نوآنسیرِن',
  'klischee': 'کلیشِه',
  'klischeehaft': 'کلیشِه‌هافت',
  'avantgarde': 'آوانگاردِه',
  'renaissance': 'رِنِسانس',
  'barock': 'بارُک',
  'rokoko': 'رُکُکُ',
  'impressionismus': 'اِمپرِسیُنیسموس',
  'expressionismus': 'اِکسپرِسیُنیسموس',
  'surrealismus': 'زورِئالیسموس',
  'collage': 'کُلاژِه',
  'montage': 'مُنتاژِه',
  'hommage': 'هُماژِه',
  'reportage': 'رِپُرتاژِه',
  'persiflage': 'پِرسیفلاژِه',
  'sabotage': 'زابُتاژِه',
  'spionage': 'شپیُناژِه',
  'prestige': 'پرِستیژِه',
  'chancengerechtigkeit': 'شانسِن‌گِرِشْتیشْکایت',
  'chancengleichheit': 'شانسِن‌گلایْش‌هایت',
  'branche': 'برانشِه',
  'branchenübergreifend': 'برانشِن‌اوبِرگرایْفِند',
  'budget': 'بوجِه',
  'budgetierung': 'بوجِتیرونگ',
  'fonds': 'فُنگ',
  'staatsfonds': 'شتاتس‌فُنگ',
  'investmentfonds': 'اینوِستمِنت‌فُنگ',
  'aktienfonds': 'آکتسیِن‌فُنگ',
  'rentenfonds': 'رِنتِن‌فُنگ',
  'ressource': 'رِسورسِه',
  'ressourcenschonend': 'رِسورسِن‌شُنِند',
  'ressourcenknappheit': 'رِسورسِن‌کناپ‌هایت',
  'psychologie': 'پسوشُلُگی',
  'psychiatrie': 'پسوشیاتری',
  'psychosomatik': 'پسوشوزُماتیک',
  'psychotherapie': 'پسوشوتِراپی',
  'psycholinguistik': 'پسوشولینگوئیستیک',
  'psychohygiene': 'پسوشوهوگیِنه',
  'psychopathologie': 'پسوشوپاتُلُگی',
  'psychopharmakon': 'پسوشوفارماکُن',
  'psychoanalyse': 'پسوشوآنالوزِه',
  'symptomatik': 'زیمپتُماتیک',
  'syndrom': 'زوندُرُم',
  'synapse': 'زوناپسِه',
  'synaptisch': 'زوناپتیش',
  'synergie': 'زونِرگی',
  'synthese': 'زونتِزِه',
  'syntax': 'زونتاکس',
  'syntaktisch': 'زونتاکْتیش',
  'systemisch': 'زوستِمیش',
  'systemrelevant': 'زوستِم‌رِلِوانت',
  'systemtheorie': 'زوستِم‌تِئُری',
  'hypothese': 'هوپُتِزِه',
  'hypothetisch': 'هوپُتِتیش',
  'hyperbel': 'هوپِربِل',
  'hypertonie': 'هوپِرتُنی',
  'hypertrophie': 'هوپِرتروفی',
  'hygiene': 'هوگیِنه',
  'analyse': 'آنالوزِه',
  'analytisch': 'آنالوتیش',
  'katalysator': 'کاتالوزاتُر',
  'paralyse': 'پارالوزِه',
  'dialyse': 'دیالوزِه',
  'lyrik': 'لوریک',
  'mythos': 'موتُس',
  'mythologie': 'موتُلُگی',
  'rhythmus': 'روت‌موس',
  'dynamik': 'دونامیک',
  'dystopie': 'دوستُپی',
  'dystopisch': 'دوستُپیش',
  'zyklus': 'تسوکلوس',
  'zyklisch': 'تسوکلیش',
  'konjunkturzyklus': 'کُنیونکتور‌تسوکلوس',
  'zivilgesellschaft': 'تسیویل‌گِزِل‌شافت',
  'zivilcourage': 'تسیویل‌کوراژِه',
  'courage': 'کوراژِه',
  'charisma': 'کاریسما',
  'charismatisch': 'کاریسماتیش',
  'chronologie': 'کرُنُلُگی',
  'chronologisch': 'کرُنُلُگیش',
  'chronisch': 'کرُنیش',
  'chaos': 'کائُس',
  'chaotisch': 'کائُتیش',
  'chor': 'کُر',
  'orchester': 'اُرکِستِر',
  'archetyp': 'آرشِتوپ',
  'architektur': 'آرشیتِکتور',
  'archäologie': 'آرشِئُلُگی',
  'hierarchie': 'هیرارشی',
  'hierarchisch': 'هیرارشیش',
  'oligarchie': 'اُلیگارشی',
  'monarchie': 'مُنارشی',
  'anarchie': 'آنارشی',
  'patriarchat': 'پاتریارشات',
  'autarkie': 'آوتارکی',
  'autark': 'آوتارک',
  'bürokratie': 'بوروکراتی',
  'bürokratisierung': 'بوروکراتیزیرونگ',
  'technokratie': 'تِشنُکراتی',
  'meritokratie': 'مِریتُکراتی',
  'plutokratie': 'پلوتُکراتی',
  'autokratie': 'آوتُکراتی',
  'theokratie': 'تِئُکراتی',
  'epistemologie': 'اِپیستِمُلُگی',
  'ontologie': 'اُنتُلُگی',
  'phänomenologie': 'فِنُمِنُلُگی',
  'hermeneutik': 'هِرمِنُیتیک',
  'heuristik': 'هُیریستیک',
  'heuristisch': 'هُیریستیش',
  'rhetorik': 'رِتُریک',
  'rhetorisch': 'رِتُریش',
  'ethos': 'اِتُس',
  'pathos': 'پاتُس',
  'empathie': 'اِمپاتی',
  'apathie': 'آپاتی',
  'antipathie': 'آنتی‌پاتی',
  'telepathie': 'تِلِپاتی',
  'ästhetik': 'اِستِتیک',
  'ästhetisch': 'اِستِتیش',
  'anästhesie': 'آنِستِزی',
  'prothese': 'پرُتِزِه',
  'these': 'تِزِه',
  'antithese': 'آنتی‌تِزِه',
  'parenthese': 'پارِنتِزِه',
  'metapher': 'مِتافِر',
  'metaphorisch': 'مِتافُریش',
  'metaphysik': 'مِتافوزیک',
  'metamorphose': 'مِتامُرفُزِه',
  'philanthropie': 'فیلانتروپی',
  'philosophie': 'فیلُزُفی',
  'physiologie': 'فوزیُلُگی',
  'biophysik': 'بیوفوزیک',
  'astrophysik': 'آستروفوزیک',
  'quantenphysik': 'کوانتِن‌فوزیک',
  'photovoltaik': 'فُتُوُلتائیک',
  'photosynthese': 'فُتُزونتِزِه',
  'phänomen': 'فِنُمِن',
  'pharmakologie': 'فارماکُلُگی',
  'pharmazeutisch': 'فارماتسُیتیش',
  'phobie': 'فُبی',
  'euphorie': 'اُیفُری',
  'euphemismus': 'اُیفِمیسموس',
  'dysphorie': 'دوسفُری',
  'atrophie': 'آتروفی',
  'biographie': 'بیوگرافی',
  'topographie': 'تُپُگرافی',
  'demographie': 'دِمُگرافی',
  'demographisch': 'دِمُگرافیش',
  'ethnographie': 'اِتنُگرافی',
  'kryptographie': 'کروپتُگرافی',
  'kryptowährung': 'کروپتُوِرونگ',
  'kryptisch': 'کروپتیش',
  'zynismus': 'تسونیسموس',
  'zynisch': 'تسونیش',
  'labyrinth': 'لابورینت',
  'asyl': 'آزول',
  'asymptote': 'آزومپتُتِه',
  'asynchron': 'آزونکرُن',
  'synchron': 'زونکرُن',
  'synchronisieren': 'زونکرُنیزیرِن',
  'symbiose': 'زومبیُزِه',
  'symbiotisch': 'زومبیُتیش',
  'symmetrie': 'زومِتری',
  'asymmetrie': 'آزومِتری',
  'asymmetrisch': 'آزومِتریش',
  'symbolik': 'زومبُلیک',
  'tyrannei': 'تورانای',
  'tyrannisch': 'تورانیش',
  'myopie': 'موئُپی',
  'polyphonie': 'پُلیفُنی',
  'polygamie': 'پُلیگامی',
  'polymer': 'پُلیمِر',
  'hybrid': 'هوبْریت',
  'hybride': 'هوبْریدِه',
  'hybridisierung': 'هوبْریدیزیرونگ',
  'hydrologie': 'هودرُلُگی',
  'hydraulik': 'هودراولیک',
  'oxymoron': 'اُکسومُرُن',
  'paradoxon': 'پارادُکسُن',
  'paradox': 'پارادُکس',
  'chiasmus': 'شیاسموس',
  'schisma': 'شیسما',
  'szenario': 'ستسِناریو',
  'szenographie': 'ستسِنُگرافی',
  'rezession': 'رِتسِسیُن',
  'präzision': 'پرِتسیزیُن',
  'fusion': 'فوزیُن',
  'kernfusion': 'کِرن‌فوزیُن',
  'diffusionsprozess': 'دیفوزیُنزپرُتسِس',
  'diffusion': 'دیفوزیُن',
  'inklusion': 'اینکلوزیُن',
  'exklusion': 'اِکسکلوزیُن',
  'illusion': 'ایلوزیُن',
  'desillusionierung': 'دِس‌ایلوزیُنیرونگ',
  'erosion': 'اِرُزیُن',
  'korrosion': 'کُرُزیُن',
  'implosion': 'ایمپلُزیُن',
  'explosion': 'اِکسپلُزیُن',
  'kohäsion': 'کُهِزیُن',
  'adhäsion': 'آدهِزیُن',
  'revision': 'رِویزیُن',
  'subversion': 'زوب‌وِرزیُن',
  'subversiv': 'زوب‌وِرزِیف',
  'version': 'وِرزیُن',
  'konversion': 'کُنوِرزیُن',
  'inversion': 'اینوِرزیُن',
  'diversion': 'دیوِرزیُن',
  'regression': 'رِگرِسیُن',
  'progression': 'پرُگرِسیُن',
  'digression': 'دیگرِسیُن',
  'transgression': 'ترانسگرِسیُن',
  'repression': 'رِپرِسیُن',
  'depression': 'دِپرِسیُن',
  'kompression': 'کُمپرِسیُن',
  'konzession': 'کُنتسِسیُن',
  'sukzession': 'زوک‌تسِسیُن',
  'sezession': 'زِتسِسیُن',
  'obsession': 'اُبسِسیُن',
  'profession': 'پرُفِسیُن',
  'emission': 'اِمیسیُن',
  'immission': 'ایمیسیُن',
  'remission': 'رِمیسیُن',
  'transmission': 'ترانسمیسیُن',
  'kommission': 'کُمیسیُن',
  'konfession': 'کُنفِسیُن',
  'dimension': 'دیمِنزیُن',
  'pension': 'پانزیُن',
  'suspension': 'زوسپِنزیُن',
  'expansion': 'اِکسپانزیُن',
  'rezension': 'رِتسِنزیُن',
  'lizenz': 'لیتسِنتس',
  'essenz': 'اِسِنتس',
  'evidenz': 'اِویدِنتس',
  'evidenzbasiert': 'اِویدِنتس‌بازیرت',
  'resilienz': 'رِزیلیِنتس',
  'ambivalenz': 'آمبیوالِنتس',
  'ambivalent': 'آمبیوالِنت',
  'kohärenz': 'کُهِرِنتس',
  'kohärent': 'کُهِرِنت',
  'inkohärenz': 'اینکُهِرِنتس',
  'transparenz': 'ترانسپارِنتس',
  'transparent': 'ترانسپارِنت',
  'intransparenz': 'اینترانسپارِنتس',
  'konvergenz': 'کُنوِرگِنتس',
  'divergenz': 'دیوِرگِنتس',
  'emergenz': 'اِمِرگِنتس',
  'immanenz': 'ایمانِنتس',
  'transzendenz': 'ترانستسِندِنتس',
  'prävalenz': 'پرِوالِنتس',
  'inzidenz': 'اینتسیدِنتس',
  'äquivalenz': 'اِکویوالِنتس',
  'kongruenz': 'کُنگروئِنتس',
  'stringenz': 'اِسترینگِنتس',
  'stringent': 'اِسترینگِنت',
  'kontingenz': 'کُنتینگِنتس',
  'redundanz': 'رِدوندانتس',
  'redundant': 'رِدوندانت',
  'dissonanz': 'دیسُنانتس',
  'resonanz': 'رِزُنانتس',
  'dominanz': 'دُمینانتس',
  'relevanz': 'رِلِوانتس',
  'diskrepanz': 'دیسکرِپانتس',
  'signifikanz': 'زیگنیفیکانتس',
  'signifikant': 'زیگنیفیکانت',
  'brillanz': 'بریلیانتس',
  'nonchalance': 'نُنشالانس',
  'renommee': 'رِنُمِه',
  'resümee': 'رِزومِه',
  'resümieren': 'رِزومیرِن',
  'komitee': 'کُمیتِه',
  'exposé': 'اِکسپُزِه',
  'dossier': 'دُسیِه',
  'plädoyer': 'پلِدُیِه',
  'plädieren': 'پلِدیرِن',
  'atelier': 'آتِلیِه',
  'metier': 'مِتیِه',
  'enquete': 'آنکِتِه',
  'enquete-kommission': 'آنکِتِه-کُمیسیُن',
  'status quo': 'شتاتوس کوُ',
  'de facto': 'دِ فاکتو',
  'de jure': 'دِ یورِه',
  'ad hoc': 'آد هُک',
  'a priori': 'آ پریُری',
  'a posteriori': 'آ پُستِریُری',
  'pro bono': 'پرُ بُنو',
  'in dubio pro reo': 'این دوبیو پرُ رِئو',
  'cui bono': 'کوی بُنو',
  'per se': 'پِر زِه',
  'ex post': 'اِکس پُست',
  'ex ante': 'اِکس آنتِه',
  'vice versa': 'ویتسِه وِرزا',
  'par excellence': 'پار اِکسِلانس',
  'en gros': 'آن گرو',
  'en detail': 'آن دِتای',
  'laissez-faire': 'لِسِه-فِر',
  'fait accompli': 'فِت آکُمپلی',
  'bonmot': 'بُنمُ',
  'pendant': 'پاندان',
  'sujet': 'سوژِه',
  'genreübergreifend': 'ژانرِه‌اوبِرگرایْفِند',
  'je nachdem': 'یِه ناخ‌دِم',
  'nichtsdestotrotz': 'نیشْتس‌دِستُترُتس',
  'nichtsdestoweniger': 'نیشْتس‌دِستُوِنیگِر',
  'dementsprechend': 'دِم‌اِنت‌شپرِشِند',
  'demzufolge': 'دِم‌تسوفُلگِه',
  'infolgedessen': 'این‌فُلگِه‌دِسِن',
  'dessen ungeachtet': 'دِسِن اونگِآختِت',
  'nichtsdestominder': 'نیشْتس‌دِستُمیندِر',
  'gleichwohl': 'گلایْش‌وُل',
  'indessen': 'این‌دِسِن',
  'hingegen': 'هین‌گِگِن',
  'wohingegen': 'وُهین‌گِگِن',
  'insofern': 'این‌زُفِرن',
  'insoweit': 'این‌زُوایْت',
  'soweit': 'زُوایْت',
  'sofern': 'زُفِرن',
  'wenngleich': 'وِن‌گلایْش',
  'obgleich': 'اُپ‌گلایْش',
  'obschon': 'اُپ‌شُن',
  'wiewohl': 'وی‌وُل',
  'zumal': 'تسو‌مال',
  'mithin': 'میت‌هین',
  'folglich': 'فُلگْلیش',
  'somit': 'زُ‌میت',
  'ferner': 'فِرنِر',
  'überdies': 'اوبِردیس',
  'zudem': 'تسودِم',
  'darüber hinaus': 'داروبِر هیناوس',
  'vorausgesetzt': 'فُراوس‌گِزِتست',
  'ungeachtet': 'اونگِآختِت',
  'anhand': 'آن‌هانت',
  'infolge': 'این‌فُلگِه',
  'zwecks': 'تسوِکس',
  'kraft': 'کرافت',
  'mittels': 'میتِلس',
  'vermöge': 'فِرمُگِه',
  'seitens': 'زایْتِنس',
  'zulasten': 'تسولاستِن',
  'zugunsten': 'تسوگونستِن',
  'angesichts': 'آن‌گِزیشْتس',
  'hinsichtlich': 'هین‌زیشْت‌لیش',
  'bezüglich': 'بِتسوگ‌لیش',
  'einschließlich': 'آین‌شلیس‌لیش',
  'ausschließlich': 'آوس‌شلیس‌لیش',
  'jenseits': 'یِن‌زایْتس',
  'diesseits': 'دیس‌زایْتس',
  'abseits': 'آپ‌زایْتس',
  'unbeschadet': 'اون‌بِشادِت',
  'unbescholten': 'اون‌بِشُلتِن',
  'unversehrt': 'اون‌فِرزِرت',
  'fin de siècle': 'فَن دِه سیِکْل',
  'pointe': 'پوآنتِه',
  'fresco': 'فرِسکو',
  'chronik': 'کرُنیک',
  'chronifizierung': 'کرُنیفیتسیرونگ',
  'anachronismus': 'آناکرُنیسموس',
  'chiparchitektur': 'چیپ‌آرشیتِکتور',
  'chemotherapie': 'شِمُتِراپی',
  'algorithmentransparenz': 'آلگُریتمِن‌ترانسپارِنتس',
  'kreislaufdesign': 'کرایس‌لاوف‌دیزاین',
  'forschungsdesign': 'فُرشونگس‌دیزاین',
  'algorithmusdesign': 'آلگُریتموس‌دیزاین',
  'recyclingquote': 'ریسایْکلینگ‌کوُتِه',
  'baustoffrecycling': 'باو‌شتُف‌ریسایْکلینگ',
  'quantencomputer': 'کوانتِن‌کُمپیوتِر',
  'gehirn-computer-schnittstelle': 'گِ‌هیرن-کُمپیوتِر-شنیت‌شتِلِه',
  'regiekonzept': 'رِژی‌کُنتسِپت',
  'regietheater': 'رِژی‌تِآتِر',
  'treibhausgasbudget': 'ترایب‌هاوس‌گاس‌بوجِه',
  'kampagnenjournalismus': 'کامپانیِن‌ژورنالیسموس',
  'kulturjournalismus': 'کولتور‌ژورنالیسموس',
  'enthüllungsjournalismus': 'اِنت‌هولونگس‌ژورنالیسموس',
  'qualitätsjournalismus': 'کوالیتِتس‌ژورنالیسموس',
  'datenjournalismus': 'داتِن‌ژورنالیسموس',
  'lokaljournalismus': 'لُکال‌ژورنالیسموس',
  'journalistenschule': 'ژورنالیستِن‌شولِه',
  'wissenschaftsjournalismus': 'ویسِن‌شافتس‌ژورنالیسموس',
  'digitaljournalismus': 'دیگیتال‌ژورنالیسموس',
  'journalistenverband': 'ژورنالیستِن‌فِرباند',
  'verlautbarungsjournalismus': 'فِرلاوت‌بارونگس‌ژورنالیسموس',
  'schlagzeilenjournalismus': 'شلاگ‌تسایلِن‌ژورنالیسموس',
  'konstruktiver journalismus': 'کُنستروکتیوِر ژورنالیسموس',
  'ressourcenallokation': 'رِسورسِن‌آلُکاتسیُن',
  'ressourceneffizienz': 'رِسورسِن‌اِفیتسیِنتس',
  'ressourcengerechtigkeit': 'رِسورسِن‌گِرِشتیش‌کایْت',
  'chancenungleichheit': 'شانسِن‌اون‌گلایْش‌هایْت',
  'chancengleichheitsgebot': 'شانسِن‌گلایْش‌هایتس‌گِبُت',
  'herzrhythmusstörung': 'هِرتس‌روت‌موس‌شتورونگ',
  'tagesrhythmus': 'تاگِس‌روت‌موس',
  'milieuwechsel': 'میلیو‌وِکسِل',
  'milieustudie': 'میلیو‌شتودیِه',
  'bürgerschaftliches engagement': 'بورگِر‌شافتلیشِس آنگاژِمان',
  'minimalinvasive chirurgie': 'مینیمال‌اینوازیوِه شیرورگی',
  'evidenzbasierte medizin': 'اِویدِنتس‌بازیرتِه مِدیتسین',
  'personalisierte medizin': 'پِرسُنالیزیرتِه مِدیتسین',
  'vegetatives nervensystem': 'وِگِتاتیوِس نِروِن‌زوستِم',
  'kognitive dissonanz': 'کُگنیتیوِه دیسُنانتس',
  'prädiktive wartung': 'پرِدیکتیوِه وارتونگ',
  'ziviler ungehorsam': 'تسیویلِر اون‌گِ‌هُرزام',
  'genfer konvention': 'گِنفِر کُنوِنتسیُن',
  'klinische studie': 'کلینیشِه شتودیِه',
  'passivhausstandard': 'پاسیو‌هاوس‌شتاندارد',
  'ökologischer fußabdruck': 'اُکُلُگیشِر فوس‌آپ‌دروک',
  'planetare belastungsgrenze': 'پلانِتارِه بِلاستونگس‌گرِنتسِه',
  'kraft-wärme-kopplung': 'کرافت-وِرمِه-کُپلونگ',
  'blut-hirn-schranke': 'بلوت-هیرن-شرانکِه',
  'herz-kreislauf-erkrankung': 'هِرتس-کرایس‌لاوف-اِرکرانکونگ',
  'körper-geist-wechselwirkung': 'کُرپِر-گایست-وِکسِل‌ویرکونگ',
  'lohn-preis-spirale': 'لُن-پرایس-شپیرالِه',
  'mensch-maschine-interaktion': 'مِنش-ماشینِه-اینتِراکتسیُن',
  'ursache-wirkungs-gefüge': 'اورزاخِه-ویرکونگس-گِفوگِه',
  'ich-erzähler': 'ایش-اِرتسِلِر',
  'bauhaus-tradition': 'باو‌هاوس-ترادیتسیُن',
  'weimarer republik': 'وایمارِر رِپوبلیک',
  'weimarer klassik': 'وایمارِر کلاسیک',
  'kategorischer imperativ': 'کاتِگُریشِر ایمپِراتیو',
  'barrierefreies bauen': 'باریِرِه‌فرایِس باوِن',
  'altersgerechtes wohnen': 'آلتِرس‌گِرِشتِس وُنِن',
  'serielles bauen': 'زِریلِس باوِن',
  'klimaangepasstes bauen': 'کلیما‌آن‌گِپاستِس باوِن',
  'städtebauliche dichte': 'شتِتِه‌باولیشِه دیشتِه',
  'sozialer wohnungsbau': 'زُتسیالِر وُنونگس‌باو',
  'seelische belastbarkeit': 'زِهلیشِه بِلاستبار‌کایْت',
  'anthropozentrismus': 'آنتروپُتسِنتریسموس',
  'atheismus': 'آتِئیسموس',
  'kommunitarismus': 'کُمونیتاریسموس',
  'lobbyismus': 'لُبی‌یسموس',
  'pathologie': 'پاتُلُگی',
  'anästhesiologie': 'آنِستِزیُلُگی',
  'theologie': 'تِئُلُگی',
  'orthografie': 'اُرتُگرافی',
  'methodisch': 'مِتُدیش',
  'synthetisieren': 'زونتِتیزیرِن',
  'themensetzung': 'تِمِن‌زِتسونگ',
  'themenhoheit': 'تِمِن‌هُهایْت',
  'therapietreue': 'تِراپی‌ترُیِه',
  'therapieerfolg': 'تِراپی‌اِرفُلگ',
  'gentherapie': 'گِن‌تِراپی',
  'schmerztherapie': 'شمِرتس‌تِراپی',
  'verhaltenstherapie': 'فِر‌هالتِنس‌تِراپی',
  'immuntherapie': 'ایمون‌تِراپی',
  'strahlentherapie': 'شترالِن‌تِراپی',
  'antikörpertherapie': 'آنتی‌کُرپِر‌تِراپی',
  'herzkatheteruntersuchung': 'هِرتس‌کاتِتِر‌اونتِرزوخونگ',
  'bindungstheorie': 'بیندونگس‌تِئُری',
  'gerechtigkeitstheorie': 'گِرِشتیش‌کایتس‌تِئُری',
  'tiefengeothermie': 'تیفِن‌گِئُتِرمی',
  'geothermiebohrung': 'گِئُتِرمی‌بُرونگ',
  'methanausstoß': 'مِتان‌آوس‌شتُس',
  'authentifizierungsverfahren': 'آوتِنتیفیتسیرونگس‌فِرفارِن',
  'syntheseverfahren': 'زونتِزِه‌فِرفارِن',
  'neuroprothetik': 'نُیرُپرُتِتیک',
  'thermodynamik': 'تِرمُدونامیک',
  'empathiefähigkeit': 'اِمپاتی‌فِایش‌کایْت',
  'empathieverlust': 'اِمپاتی‌فِرلوست',
  'dokumentartheater': 'دُکومِنتار‌تِآتِر',
  'musiktheater': 'موزیک‌تِآتِر',
  'wirkungsästhetik': 'ویرکونگس‌اِستِتیک',
  'ästhetisierung': 'اِستِتیزیرونگ',
  'ästhetikdebatte': 'اِستِتیک‌دِباتِه',
  'klangästhetik': 'کلانگ‌اِستِتیک',
  'bauästhetik': 'باو‌اِستِتیک',
  'kernthese': 'کِرن‌تِزِه',
  'arbeitsethos': 'آربایتس‌اِتُس',
  'ethikrichtlinie': 'اِتیک‌ریشْت‌لینیِه',
  'technikethik': 'تِشنیک‌اِتیک',
  'umweltethik': 'اوموِلت‌اِتیک',
  'medizinethik': 'مِدیتسین‌اِتیک',
  'tugendethik': 'توگِند‌اِتیک',
  'pflichtethik': 'پفلیشْت‌اِتیک',
  'verantwortungsethik': 'فِرآنتوُرتونگس‌اِتیک',
  'gesinnungsethik': 'گِزینونگس‌اِتیک',
  'berufsethik': 'بِروفس‌اِتیک',
  'führungsethik': 'فورونگس‌اِتیک',
  'bioethik': 'بیو‌اِتیک',
  'tierethik': 'تیر‌اِتیک',
  'medienethik': 'مِدیِن‌اِتیک',
  'sozialethik': 'زُتسیال‌اِتیک',
  'diskursethik': 'دیسکورس‌اِتیک',
  'friedensethik': 'فریدِنس‌اِتیک',
  'ethikrat': 'اِتیک‌رات',
  'pflegeethik': 'پفلِگِه‌اِتیک',
  'presseethik': 'پرِسِه‌اِتیک',
  'produktlebenszyklus': 'پرُدوکت‌لِبِنس‌تسوکلوس',
  'geschäftsethik': 'گِشِفتس‌اِتیک',
  'wirtschaftsethik': 'ویرت‌شافتس‌اِتیک',
  'wissenschaftstheorie': 'ویسِن‌شافتس‌تِئُری',
  'methodologie': 'مِتُدُلُگی',
  'hypothesenprüfung': 'هوپُتِزِن‌پروفونگ',
  'theorem': 'تِئُرِم',
  'forschungsethik': 'فُرشونگس‌اِتیک',
  'ethikkommission': 'اِتیک‌کُمیسیُن',
  'wissenschaftsethos': 'ویسِن‌شافتس‌اِتُس',
  'theoriebildung': 'تِئُری‌بیلدونگ',
  'methodenvielfalt': 'مِتُدِن‌فیلفالت',
  'nullhypothese': 'نول‌هوپُتِزِه',
  'hypothesenbildung': 'هوپُتِزِن‌بیلدونگ',
  'methodenkritik': 'مِتُدِن‌کریتیک',
  'theoriemodell': 'تِئُری‌مُدِل',
  'hypothesentest': 'هوپُتِزِن‌تِست',
  'lernalgorithmus': 'لِرن‌آلگُریتموس',
  'handlungsethik': 'هاندلونگس‌اِتیک',
};

function postFixGermanPron(pr, norm) {
  let out = pr;
  // German final -s in -ismus, -us, -nis, -os, -es is ALWAYS voiceless س (not ز)
  if (/(ismus|mus|lus|tus|nus|rus|nis|os|es)$/i.test(norm)) {
    out = out.replace(/ز$/, 'س');
  }
  return out.replace(/[\u064E\u064F\u0650]{2,}/g, (m) => m[0]);
}

function pronDeC1(word) {
  const raw = String(word || '').trim();
  const norm = raw.toLowerCase();
  if (DE_C1_PRON_OVERRIDES[norm]) return DE_C1_PRON_OVERRIDES[norm];

  // Split multi-word phrases and hyphenated compounds cleanly
  if (/[\s\-]/.test(raw)) {
    const parts = raw.split(/([\s\-]+)/);
    return parts
      .map((part) => {
        if (!part || /^[\s\-]+$/.test(part)) return part === '-' ? '‌' : part;
        return pronDeC1(part);
      })
      .join('');
  }

  let s = norm;
  // Preserve Latinate / Greek st/sp clusters (do not turn into German شت/شپ)
  const isLatinStSp = /^(trans|abstr|instr|instit|konst|dem|disk|syst|industr|invest|rest|destr|statist|exist|logist|persp|respekt|aspekt|prosp|insp|disp|hosp|epist|strat|strukt|konstr|destab|regist|magist|minist|administ|kompens|konsist|resist|assist|subsist|kontrast|katast|elast|plast|diagnost|prognost|agnost|spektr|spekul|spezif|spontan|spir|skep|disput|diskrep|eskal|expon|expans|expliz|extrap|postul|subst|sust|just|aust|clust|frust)/.test(s);

  // Split before common German second-component stems that start with sch/ge/h
  s = s.replace(/(?<=[a-zäöüß]{2})(schaft|schritt|schrift|schutz|schule|schau|scheibe|schein|schicht|schiff|schlag|schluss|schnitt|schranke|schuld|schwach|schwer|schwelle|schwund|schöpfung)/g, '|$1');
  s = s.replace(/^(ent|fort|mit|gut|recht|wirt|bereit|gesell|wissen|eigen|bürg|nachbar|land|forst|kreativ|leser|mitgl|gastfreund|kamerad|partner|partei|mann|staat|stadt|wort|welt|zeit|wert|kauf|herr|vor|nach|mit|aus|ein|ab|an|auf|um|ver|be|er)(sch)/g, '$1|$2');
  s = s.replace(/(?<=[a-zäöüß]{2})(gehalt|geheim|gehirn|gehör|gesellschaft|gemeinschaft|gespräch|gestaltung|gesetz|gewalt|gesundheit|gericht|gewebe|gefüge|gebühr|gewinn|gewicht|gerechtigkeit)/g, '|$1');
  s = s.replace(/^(gehalt|geheim|gehirn|gehör|gehorsam|gehege|gehilfe)/g, (m) => m.slice(0, 2) + '|' + m.slice(2));
  s = s.replace(/(?<=[a-zäöüß]{3})(heit|keit|haltung|halt|hilfe|haus|hof|herr|hoch|hand|handel|hebel|hemm|herstell|hoheit|haftigkeit|häufigkeit|herkunft|hürde)/g, '|$1');

  if (!isLatinStSp) {
    s = s.replace(
      /(ab|an|auf|aus|be|ein|ent|er|ge|her|hin|mit|nach|um|unter|ver|vor|wieder|wider|zu|über|zusammen|wasser|fein|schad|körper|stand|ort|stadt|staat|rechts|kosten|qualität|qualitäts|energie|daten|sprach|lebens|arbeits|berufs|verkehrs|bau|miet|wohn|schul|lern|fach|einzel|gesamt|haupt|neben|grund|teil|voll|frei|selbst|eigen|gegen|rück|umwelt|klima|stimm|wahl|steuer|haushalts|handlungs|vertrauens|sicherheits|leistungs|ausbildungs|weiterbildungs|gesellschafts|wirtschafts|kultur|kunst|medien|reise|flug|bahn|rad|straßen|fuß|wert|markt|finanz|kapital|zins|preis|lohn|macht|verfassungs|verwaltungs|straf|zivil|völker|menschen|daten|netz|strom|wärme|roh|treib|arten|boden|wald|meer|nerven|hirn|gedächtnis|schlaf|schmerz|blut|herz|immun|stoff|erb|gen|zell|gewebe|sozial|bildungs|forschungs|wissens|hochschul|literatur|geschichts|denkmal|meinungs|presse|diskurs|propaganda|siedlungs|infrastruktur|stadt|raum|land|grenz)(st|sp)/g,
      '$1|$2'
    );
  }

  if (s.includes('|')) {
    const segs = s.split('|').filter(Boolean);
    const out = segs
      .map((seg) => {
        if (seg === 'ge') return 'گِ';
        if (seg === 'be') return 'بِ';
        if (seg === 'ver') return 'فِر';
        if (seg === 'ent') return 'اِنت';
        if (seg === 'er') return 'اِر';
        if (seg === 'ab') return 'آپ';
        if (seg === 'an') return 'آن';
        if (seg === 'auf') return 'آوف';
        if (seg === 'aus') return 'آوس';
        if (seg === 'ein') return 'آین';
        if (seg === 'um') return 'اوم';
        if (seg === 'vor') return 'فُر';
        if (seg === 'zu') return 'تسو';
        if (seg === 'mit') return 'میت';
        if (seg === 'nach') return 'ناخ';
        if (seg === 'über') return 'اوبِر';
        if (seg === 'unter') return 'اونتِر';
        if (seg === 'her') return 'هِر';
        if (seg === 'hin') return 'هین';
        if (seg === 'wieder' || seg === 'wider') return 'ویدِر';
        if (seg === 'heit') return 'هایْت';
        if (seg === 'keit') return 'کایْت';
        if (seg === 'schaft') return 'شافت';
        return DE_C1_PRON_OVERRIDES[seg] || germanToPersianPron(seg);
      })
      .join('‌');
    return postFixGermanPron(out, norm);
  }

  return postFixGermanPron(germanToPersianPron(raw), norm);
}

function build() {
  const priorMap = new Map();
  for (const file of PRIOR_FILES) {
    const data = JSON.parse(fs.readFileSync(file, 'utf8'));
    const lvl = data.level || path.basename(file, '.json');
    for (const e of data.entries || []) {
      priorMap.set(String(e.w || '').trim().toLowerCase(), lvl);
    }
  }

  const topics = [
    { key: 'T01', data: DE_C1_T01 },
    { key: 'T02', data: DE_C1_T02 },
    { key: 'T03', data: DE_C1_T03 },
    { key: 'T04', data: DE_C1_T04 },
    { key: 'T05', data: DE_C1_T05 },
    { key: 'T06', data: DE_C1_T06 },
    { key: 'T07', data: DE_C1_T07 },
    { key: 'T08', data: DE_C1_T08 },
    { key: 'T09', data: DE_C1_T09 },
    { key: 'T10', data: DE_C1_T10 },
    { key: 'T11', data: DE_C1_T11 },
    { key: 'T12', data: DE_C1_T12 },
    { key: 'T13', data: DE_C1_T13 },
    { key: 'T14', data: DE_C1_T14 },
  ];

  const seen = new Map();
  const overlaps = [];
  const duplicates = [];
  const badChars = [];
  const badProns = [];
  const entries = [];
  const topicCounts = {};
  const rawTopicCounts = {};
  const cleanByKey = {};

  const validGermanRe = /^[A-Za-z0-9ÄÖÜäöüßéÉèÈêÊàÀçÇ\-\s]+$/;
  const latinRe = /[A-Za-z0-9]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  for (const { key, data } of topics) {
    const t = data.topic;
    rawTopicCounts[key] = data.entries.length;
    topicCounts[t] = 0;
    cleanByKey[key] = 0;

    for (const row of data.entries) {
      const [rawW, p, m, ex, exFa] = row;
      const w = String(rawW || '').trim();
      const norm = w.toLowerCase();
      if (!validGermanRe.test(w)) {
        badChars.push(`${key}: ${w}`);
        continue;
      }
      if (priorMap.has(norm)) {
        overlaps.push(`${key}: ${w} (in ${priorMap.get(norm)})`);
        continue;
      }
      if (seen.has(norm)) {
        duplicates.push(`${key}: ${w} (first in ${seen.get(norm)})`);
        continue;
      }
      seen.set(norm, key);

      const pr = pronDeC1(w);
      if (!pr || latinRe.test(pr) || leadingDiacRe.test(pr) || stackedDiacRe.test(pr)) {
        badProns.push(`${key}: ${w} -> ${pr}`);
      }
      if (!m || !ex || !exFa) {
        throw new Error(`[${key}] Missing meaning/example for "${w}"`);
      }

      topicCounts[t] += 1;
      cleanByKey[key] += 1;
      entries.push({
        id: `de_c1_${String(entries.length + 1).padStart(4, '0')}`,
        w,
        p,
        t,
        m,
        pr,
        ex,
        exFa,
      });
    }
  }

  let hasErr = false;
  if (badChars.length > 0) {
    console.error(`BAD CHARS (${badChars.length}):`, badChars);
    hasErr = true;
  }
  if (badProns.length > 0) {
    console.error(`BAD PRONS (${badProns.length}):`, badProns);
    hasErr = true;
  }
  if (overlaps.length > 0) {
    console.error(`OVERLAPS WITH A1/A2/B1/B2 (${overlaps.length}):`);
    for (const o of overlaps) console.error('  -', o);
    hasErr = true;
  }
  if (duplicates.length > 0) {
    console.error(`INTERNAL DUPLICATES (${duplicates.length}):`);
    for (const d of duplicates) console.error('  -', d);
    hasErr = true;
  }
  const countMismatches = Object.entries(rawTopicCounts).filter(([, c]) => c !== 250);
  if (countMismatches.length > 0) {
    console.error('RAW TOPIC COUNTS != 250:', rawTopicCounts);
    hasErr = true;
  }
  if (hasErr || entries.length !== 3500) {
    console.error(`BUILD FAILED: unique=${entries.length} (expected 3500), prior=${priorMap.size}`);
    console.error('Clean counts by key:', cleanByKey);
    console.error('Deficit/Surplus vs 250:', Object.fromEntries(Object.entries(cleanByKey).map(([k, v]) => [k, v - 250])));
    process.exit(1);
  }

  const topicNames = topics.map((x) => x.data.topic);
  if (topicNames.length !== 14 || !topicNames.every((k) => topicCounts[k] === 250)) {
    console.error('TOPIC BREAKDOWN NOT 14x250:', topicCounts);
    process.exit(1);
  }

  const payload = {
    courseId: 'de',
    level: 'c1',
    standard: 'Goethe-Institut · C1',
    totalWords: entries.length,
    cumulativeWords: priorMap.size + entries.length,
    topics: topicNames,
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(`Built ${OUT_FILE}: ${entries.length} unique DE C1 words across ${topicNames.length} topics (cumulative ${priorMap.size + entries.length})`);
  console.log('Topic breakdown:', topicCounts);
}

export { DE_C1_PRON_OVERRIDES, postFixGermanPron, pronDeC1 };

const isDirectRun = process.argv[1] && path.resolve(process.argv[1]) === path.resolve(new URL(import.meta.url).pathname);
if (isDirectRun) {
  build();
}
