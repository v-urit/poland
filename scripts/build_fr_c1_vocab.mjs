#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { frenchToPersianPron } from './build_fr_a1_vocab.mjs';
import { FR_C1_PART_1 } from './vocab_data/fr_c1_part1.mjs';
import { FR_C1_PART_2 } from './vocab_data/fr_c1_part2.mjs';
import { FR_C1_PART_3 } from './vocab_data/fr_c1_part3.mjs';
import { FR_C1_T10 } from './vocab_data/fr_c1_part4_t10.mjs';
import { FR_C1_T11 } from './vocab_data/fr_c1_part4_t11.mjs';
import { FR_C1_T12 } from './vocab_data/fr_c1_part4_t12.mjs';
import { FR_C1_T13 } from './vocab_data/fr_c1_part5_t13.mjs';
import { FR_C1_T14 } from './vocab_data/fr_c1_part5_t14.mjs';
import { FR_C1_EXTRA_A } from './vocab_data/fr_c1_part6_extra_a.mjs';
import { FR_C1_EXTRA_B } from './vocab_data/fr_c1_part6_extra_b.mjs';
import { FR_C1_EXTRA_C } from './vocab_data/fr_c1_part6_extra_c.mjs';
import { FR_C1_EXTRA_D } from './vocab_data/fr_c1_part6_extra_d.mjs';
import { FR_C1_EXTRA_E } from './vocab_data/fr_c1_part7_extra_e.mjs';
import { FR_C1_EXTRA_F } from './vocab_data/fr_c1_part7_extra_f.mjs';
import { FR_C1_EXTRA_G } from './vocab_data/fr_c1_part7_extra_g.mjs';
import { FR_C1_EXTRA_H } from './vocab_data/fr_c1_part7_extra_h.mjs';
import { FR_C1_FINAL } from './vocab_data/fr_c1_part8_final.mjs';

const ROOT = process.cwd();
const A1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/fr/a1.json');
const A2_FILE = path.join(ROOT, 'flutter_app/assets/vocab/fr/a2.json');
const B1_FILE = path.join(ROOT, 'flutter_app/assets/vocab/fr/b1.json');
const B2_FILE = path.join(ROOT, 'flutter_app/assets/vocab/fr/b2.json');
const OUT_DIR = path.join(ROOT, 'flutter_app/assets/vocab/fr');
const OUT_FILE = path.join(OUT_DIR, 'c1.json');

const FR_C1_PRON_OVERRIDES = {
  'a priori': 'آ پریُری',
  'a posteriori': 'آ پُستِریُری',
  'à fortiori': 'آ فُرسیُری',
  'a fortiori': 'آ فُرسیُری',
  'a contrario': 'آ کُنتراُریو',
  'mutatis mutandis': 'موتاتیس موتاندیس',
  'de facto': 'دُ فاکتو',
  'de jure': 'دُ ژورِه',
  'stricto sensu': 'ستریکتو سانسو',
  'lato sensu': 'لاتو سانسو',
  'ipso facto': 'ایپسو فاکتو',
  'in fine': 'این فینِه',
  'ex nihilo': 'اِکس نی‌ایلو',
  'ad hoc': 'آد اُک',
  'condition sine qua non': 'کُندیسیُن سینِه کوآ نُن',
  'statu quo': 'ستاتو کو',
  'modus operandi': 'مُدوس اُپِراندی',
  'vade-mecum': 'وادِ مِکُم',
  'erratum': 'اِراتُم',
  'addendum': 'آداندُم',
  'post-scriptum': 'پُست سکریپتُم',
  'qualia': 'کوآلیا',
  'quiproquo': 'کیپرُکو',
  'imbroglio': 'اَنبرُلیو',
  'chiaroscuro': 'کیارُسکورو',
  'sfumato': 'سفوماتو',
  'ekphrasis': 'اِکفرازیس',
  'bildungsroman': 'بیلدونگس‌رُمان',
  'storytelling': 'ستُری‌تِلینگ',
  'captatio benevolentiae': 'کاپتاسیو بِنِوُلِنسیِه',
  'exequatur': 'اِگزِکوآتور',
  'moucharabieh': 'موشارابیِه',
  'pentimento': 'پِنتیمِنتو',
  'gesso': 'جِسو',
  'tempera': 'تِمپِرا',
  'talweg': 'تال‌وِگ',
  'haïku': 'آئیکو',
  'ethos oratoire': 'اِتُس اُراتوآر',
  'pathos rhétorique': 'پاتُس رِتُریک',
  'logos argumentatif': 'لُگُس آرگومانتاتیف',
  'leitmotiv': 'لایت‌مُتیف',
  'hinterland': 'اَنتِرلاند',
  'fjord': 'فیُرد',
  'lidar': 'لیدار',
  'bow-window': 'بو ویندو',
  'krach': 'کراک',
  'dumping': 'دُپینگ',
  'spread de crédit': 'سپرِد دُ کرِدی',
  'hedge fund': 'هِج فاند',
  'quantitative easing': 'کوآنتیتاتیو ایزینگ',
  'open data': 'اُپِن داتا',
  'big data': 'بیگ داتا',
  'smart grid': 'سمارت گرید',
  'greenwashing': 'گرین‌واشینگ',
  'soft power': 'سُفت پاوِر',
  'hard power': 'آرد پاوِر',
  'think tank': 'تینک تانک',
  'vaccin à arn': 'واکسَن آ آ اِر اِن',
  'arn messager': 'آ اِر اِن مِساژِه',
  'adn': 'آ دِ اِن',
  'irm': 'ای اِر اِم',
  'échographie doppler': 'اِکُگرافی دُپلِر',
  'doppler': 'دُپلِر',
  'ersatz': 'اِرزاتس',
  'consensus': 'کُنسانسوس',
  'dissensus': 'دیسانسوس',
  'opus': 'اُپوس',
  'corpus': 'کُرپوس',
  'habitus': 'آبیتوس',
  'droit à l\'oubli': 'دروآ آ لوبلی',
  'à huis clos': 'آ وی کلو',
  'trompe-l\'œil': 'ترُنپ لُی',
  'nœud gordien': 'نُ گُردیَن',
  'vœu pieux': 'وُ پیو',
  'chef-d\'œuvre': 'شِف دُور',
  'mise en œuvre': 'میز آن اُور',
  'main-d\'œuvre': 'مَن دُور',
  'marge de manœuvre': 'مارژ دُ مانُور',
  'écueil': 'اِکُی',
  'seuil': 'سُی',
  'seuil critique': 'سُی کریتیک',
  'orgueil': 'اُرگُی',
  'recueil': 'رُکُی',
  'accueil': 'آکُی',
  'chœur': 'کُر',
  'cœur': 'کُر',
  'mœurs': 'مُرس',
  'oxymore': 'اُکسیمُر',
  'archétype': 'آرکِتیپ',
  'paradigme': 'پارادیگم',
  'asthme': 'آسم',
  'isthme': 'ایسم',
  'rythme': 'ریتم',
  'algorithme': 'آلگوریتم',
  'logarithme': 'لُگاریتم',
  'mythe': 'میت',
  'psychisme': 'پسیکسم',
  'psychiatrie': 'پسیکیاتری',
  'psychologie': 'پسیکُلُژی',
  'chaos': 'کائو',
  'écho': 'اِکو',
  'chronique': 'کرُنیک',
  'chronologie': 'کرُنُلُژی',
  'anachronisme': 'آناکرُنیسم',
  'diachronie': 'دیاکرُنی',
  'synchronie': 'سَنکرُنی',
  'dichotomie': 'دیکُتُمی',
  'technique': 'تِکنیک',
  'orchestrer': 'اُرکِسترِه',
  'archéologie': 'آرکِئُلُژی',
  'archipel': 'آرشیپِل',
  'hiérarchie': 'ییِرارشی',
  'hiératique': 'ییِراتیک',
  'hégémonie': 'اِژِمُنی',
  'herméneutique': 'اِرمِنُتیک',
  'heuristique': 'اُریستیک',
  'holistique': 'اُلیستیک',
  'homéostasie': 'اُمِئُستازی',
  'hétérodoxe': 'اِتِرُدُکس',
  'hétérogénéité': 'اِتِرُژِنِئیتِه',
  'hypothèque': 'ایپُتِک',
  'lever une hypothèque': 'لُوِه اون ایپُتِک',
  'hypothétique': 'ایپُتِتیک',
  'hyperbole': 'ایپِربُل',
  'hystérésis': 'ایستِرِزیس',
  'symbiose': 'سَنبیُز',
  'synergie': 'سینِرژی',
  'syllogisme': 'سیلُژیسم',
  'symptomatique': 'سَنپتُماتیک',
  'synthétique': 'سَنتِتیک',
  'synoptique': 'سینُپتیک',
  'syndicalisme': 'سَندیکالیسم',
  'syncrétisme': 'سَنکرِتیسم',
  'systémique': 'سیستِمیک',
  'adéquation': 'آدِکوآسیُن',
  'adéquat': 'آدِکوآ',
  'équivoque': 'اِکیوُک',
  'sans équivoque': 'سان زِکیوُک',
  'ubiquité': 'اوبیکویتِه',
  'ambiguïté': 'آنبیگوئیتِه',
  'contiguïté': 'کُنتیگوئیتِه',
  'exiguïté': 'اِگزیگوئیتِه',
  'acuité': 'آکوئیتِه',
  'acuité intellectuelle': 'آکوئیتِه اَنتِلِکتوئِل',
  'innocuité': 'اینُکوئیتِه',
  'perspicuité': 'پِرسپیکویتِه',
  'assiduité': 'آسیدویتِه',
  'continuité': 'کُنتینوئیتِه',
  'discontinuité': 'دیسکُنتینوئیتِه',
  'gratuité': 'گراتویتِه',
  'perpétuité': 'پِرپِتوئیتِه',
  'vacuité': 'واکوئیتِه',
  'congruence': 'کُنگروآنس',
  'exhaustivité': 'اِگزُستیویتِه',
  'exhorter': 'اِگزُرتِه',
  'exhumer': 'اِگزومِه',
  'exhaler': 'اِگزالِه',
  'exutoire': 'اِگزوتوآر',
  'exemption': 'اِگزانپسیُن',
  'présomption': 'پرِزُنپسیُن',
  'rédemption': 'رِدانپسیُن',
  'préemption': 'پرِآنپسیُن',
  'péremptoire': 'پِرانپتوآر',
  'promptement': 'پرُنتُمان',
  'compter': 'کُنتِه',
  'escompter': 'اِسکُنتِه',
  'solennel': 'سُلانِل',
  'solennellement': 'سُلانِل‌مان',
  'indemniser': 'اَندان‌نیزِه',
  'indemnitaire': 'اَندان‌نیتِر',
  'indemne': 'اَندِمن',
  'automnal': 'اُتُنال',
  'condamnable': 'کُندانابل',
  'calomnier': 'کالُمنیِه',
  'calomnie': 'کالُمنی',
  'omnipotent': 'اُمنیپُتان',
  'omniscient': 'اُمنیسیان',
  'omniprésent': 'اُمنیپرِزان',
  'sculpter': 'سکولتِه',
  'sculptural': 'سکولتورال',
  'dompter': 'دُنتِه',
  'indomptable': 'اَندُنتابل',
  'notamment': 'نُتامان',
  'apparemment': 'آپارامان',
  'évidemment': 'اِویدامان',
  'prudemment': 'پرودامان',
  'constamment': 'کُنستامان',
  'suffisamment': 'سوفیزامان',
  'pertinemment': 'پِرتینامان',
  'sciemment': 'سیامان',
  'consciemment': 'کُنسیامان',
  'inconsciemment': 'اَنکُنسیامان',
  'éloquemment': 'اِلُکامان',
  'fréquemment': 'فرِکامان',
  'récemment': 'رِسامان',
  'ardemment': 'آردامان',
  'instamment': 'اَنستامان',
  'incessamment': 'اَنسِسامان',
  'nonchalamment': 'نُنشالامان',
  'vaillamment': 'وایامان',
  'brillamment': 'برییامان',
  'couramment': 'کورامان',
  'puissamment': 'پویسامان',
  'patiemment': 'پاسیامان',
  'impatiemment': 'اَنپاسیامان',
  'indifféremment': 'اَندیفِرامان',
  'différemment': 'دیفِرامان',
  'précédemment': 'پرِسِدامان',
  'éminemment': 'اِمینامان',
  'abondamment': 'آبُندامان',
  'décemment': 'دِسامان',
  'indécemment': 'اَندِسامان',
  'innocemment': 'اینُسامان',
  'négligemment': 'نِگلیژامان',
  'diligemment': 'دیلیژامان',
  'intelligemment': 'اَنتِلیژامان',
  'concurremment': 'کُنکورامان',
  'réciproquement': 'رِسیپرُکُمان',
  'corrélativement': 'کُرِلاتیوُمان',
  'concomitamment': 'کُنکُمیتامان',
  'obsolescence': 'اُبسُلِسانس',
  'effervescence': 'اِفِروِسانس',
  'résurgence': 'رِزورژانس',
  'recrudescence': 'رُکرودِسانس',
  'quintessence': 'کَنتِسانس',
  'coalescence': 'کُآلِسانس',
  'reminiscence': 'رِمینیسانس',
  'réminiscence': 'رِمینیسانس',
  'quiescence': 'کیِسانس',
  'sénescence': 'سِنِسانس',
  'incandescence': 'اَنکاندِسانس',
  'luminescence': 'لومینِسانس',
  'opalescence': 'اُپالِسانس',
  'déliquescence': 'دِلیکِسانس',
  'laïcité': 'لائیسیتِه',
  'laïciser': 'لائیسیزِه',
  'archaïque': 'آرکائیک',
  'archaïsme': 'آرکائیسم',
  'mosaïque': 'مُزائیک',
  'prosaïque': 'پرُزائیک',
  'stoïque': 'ستُئیک',
  'stoïcisme': 'ستُئیسیسم',
  'héroïque': 'اِرُئیک',
  'héroïsme': 'اِرُئیسم',
  'altruïsme': 'آلتروئیسم',
  'altruisme': 'آلتروئیسم',
  'naïveté': 'نائیوتِه',
  'aïeul': 'آیُل',
  'coïncider': 'کُاَنسیدِه',
  'coïncidence': 'کُاَنسیدانس',
  'inoui': 'اینوئی',
  'inouï': 'اینوئی',
  'ouï-dire': 'اوئی دیر',
  'faillir': 'فاییر',
  'assaillir': 'آساییر',
  'jaillir': 'ژاییر',
  'rejaillir': 'رُژاییر',
  'saillir': 'ساییر',
  'tressaillir': 'ترِساییر',
  'cueillir': 'کُییر',
  'recueillir': 'رُکُییر',
  'accueillir': 'آکُییر',
  'défaillir': 'دِفاییر',
  'octroyer': 'اُکتروآیِه',
  'atermoyer': 'آتِرموآیِه',
  'chatoyer': 'شاتوآیِه',
  'flamboyer': 'فلانبوآیِه',
  'foudroyer': 'فودروآیِه',
  'fourvoyer': 'فورووآیِه',
  'louvoyer': 'لوووآیِه',
  'rudoyer': 'رودوآیِه',
  'soudoyer': 'سودوآیِه',
  'tournoyer': 'تورنوآیِه',
  'verdoyer': 'وِردوآیِه',
  'étayer': 'اِتِیِه',
  'enrayer': 'آنرِیِه',
  'frayer': 'فرِیِه',
  'délayer': 'دِلِیِه',
  'monnayer': 'مُنِیِه',
  'pagayer': 'پاگِیِه',
  'remblayer': 'رانبلِیِه',
  'déblayer': 'دِبلِیِه',
  'moyennant': 'موآیِنان',
  'mitoyenneté': 'میتوآیِن‌تِه',
  'citoyenneté': 'سیتوآیِن‌تِه',
  'claire-voie': 'کلِر وآ',
  'poids spécifique': 'پوآ سپِسیفیک',
  'poids des mots': 'پوآ دِ مُ',
  'faire foi': 'فِر فوآ',
  'faire florès': 'فِر فلُرِس',
  'en proie à': 'آن پروآ آ',
  'être en proie à': 'اِتر آن پروآ آ',
  'cheval de troie': 'شُوال دُ تروآ',
  'à bon escient': 'آ بُن اِسیان',
  'en filigrane': 'آن فیلیگران',
  'en porte-à-faux': 'آن پُرت آ فُ',
  'au grand dam de': 'او گران دام دُ',
  'de guerre lasse': 'دُ گِر لاس',
  'de longue haleine': 'دُ لُنگ آلِن',
  'hors pair': 'اُر پِر',
  'boîte de pandore': 'بوآت دُ پاندُر',
  'épée de damoclès': 'اِپِه دُ دامُکلِس',
  'talon d\'achille': 'تالُن داشیل',
  'fil d\'ariane': 'فیل داریان',
  'tonneau des danaïdes': 'تُنو دِ دانائید',
  'supplice de tantale': 'سوپلیس دُ تانتال',
  'travaux d\'hercule': 'تراوو دِرکول',
  'aspect': 'آسپِه',
  'respect': 'رِسپِه',
  'circonspect': 'سیرکُنسپِه',
  'suspect': 'سوسپِه',
  'abject': 'آبژِکت',
  'exact': 'اِگزاکت',
  'intact': 'اَنتاکت',
  'strict': 'ستریکت',
  'succinct': 'سوکسَن',
  'distinct': 'دیستَنکت',
  'instinct': 'اَنستَن',
  'défunt': 'دِفَن',
  'biais': 'بیِه',
  'par le biais de': 'پار لُ بیِه دُ',
  'ergo': 'اِرگو',
  'nonobstant': 'نُنُبستان',
  'eu égard à': 'او اِگار آ',
  'à l\'aune de': 'آ لُن دُ',
  'au prorata': 'او پرُراتا',
  'prorata': 'پرُراتا',
  'ex abrupto': 'اِکس آبروپتو',
  'ex aequo': 'اِکس اِکو',
  'sui generis': 'سویی ژِنِریس',
  'in extenso': 'این اِکستانسو',
  'in situ': 'این سیتو',
  'in vitro': 'این ویترو',
  'in vivo': 'این ویوو',
  'persona non grata': 'پِرسُنا نُن گراتا',
  'mea culpa': 'مِآ کولپا',
  'tabula rasa': 'تابولا رازا',
  'terra incognita': 'تِرا اَنکُگنیتا',
  'ultra vires': 'اولترا ویرِس',
  'habeas corpus': 'آبِآس کُرپوس',
  'casus belli': 'کازوس بِلی',
  'memento': 'مِمَنتو',
  'quorum': 'کُُرُم',
  'referendum': 'رِفِراندُم',
  'référendum': 'رِفِراندُم',
  'mémorandum': 'مِمُراندُم',
  'moratorium': 'مُراتُریُم',
  'consortium': 'کُنسُرسیُم',
  'symposium': 'سَنپُزیُم',
  'continuum': 'کُنتینوئُم',
  'spectre': 'سپِکتر',
  'pacte': 'پاکت',
  'factuel': 'فاکتوئِل',
  'subtil': 'سوبتیل',
  'subtilité': 'سوبتیلیتِه',
  'fusil': 'فوزی',
  'outil': 'اوتی',
  'gentil': 'ژانتی',
  'persil': 'پِرسی',
  'sourcil': 'سورسی',
  'nombril': 'نُنبْری',
  'coutil': 'کوتی',
  'chenil': 'شُنی',
  'fournil': 'فورنی',
  'baril': 'باری',
  'péril': 'پِریل',
  'viril': 'ویریل',
  'puéril': 'پوئِریل',
  'stérile': 'ستِریل',
  'volatile': 'وُلاتیل',
  'versatile': 'وِرساتیل',
  'tactile': 'تاکتیل',
  'ductile': 'دوکتیل',
  'agile': 'آژیل',
  'docile': 'دُسیل',
  'servile': 'سِرویل',
  'sénile': 'سِنیل',
  'juvénile': 'ژووِنیل',
  'fébrile': 'فِبریل',
  'labile': 'لابیل',
  'nubile': 'نوبیل',
  'imbécile': 'اَنبِسیل',
  'tranquille': 'ترانکیل',
  'distiller': 'دیستیلِه',
  'instiller': 'اَنستیلِه',
  'osciller': 'اُسیلِه',
  'vaciller': 'واسیلِه',
  'scintiller': 'سَنتییِه',
  'pupille': 'پوپیل',
  'capillaire': 'کاپیلِر',
  'axillaire': 'آکسیلِر',
  'maxillaire': 'ماکسیلِر',
  'codicille': 'کُدیسیل',
  'fibrille': 'فیبریل',
  'bacille': 'باسیل',
  'millénaire': 'میلِنِر',
  'ville': 'ویل',
  'village': 'ویلاژ',
  'mille': 'میل',
  'milliard': 'میلیار',
  'million': 'میلیُن',
  'immobile': 'ایمُبیل',
  'mobilité': 'مُبیلیتِه',
};

function getFrC1Pron(word) {
  const norm = String(word || '').trim().toLowerCase().replace(/’/g, "'");
  if (FR_C1_PRON_OVERRIDES[norm]) return FR_C1_PRON_OVERRIDES[norm];
  return frenchToPersianPron(word);
}

function cleanTopicTitle(t) {
  return String(t || '').replace(/\s+C1\s*$/i, '').trim();
}

function build() {
  const a1 = JSON.parse(fs.readFileSync(A1_FILE, 'utf8'));
  const a2 = JSON.parse(fs.readFileSync(A2_FILE, 'utf8'));
  const b1 = JSON.parse(fs.readFileSync(B1_FILE, 'utf8'));
  const b2 = JSON.parse(fs.readFileSync(B2_FILE, 'utf8'));
  const prevWords = new Set([
    ...a1.entries.map((e) => e.w.trim().toLowerCase()),
    ...a2.entries.map((e) => e.w.trim().toLowerCase()),
    ...b1.entries.map((e) => e.w.trim().toLowerCase()),
    ...b2.entries.map((e) => e.w.trim().toLowerCase()),
  ]);

  const all = [
    ...FR_C1_PART_1,
    ...FR_C1_PART_2,
    ...FR_C1_PART_3,
    ...FR_C1_T10,
    ...FR_C1_T11,
    ...FR_C1_T12,
    ...FR_C1_T13,
    ...FR_C1_T14,
    ...FR_C1_EXTRA_A,
    ...FR_C1_EXTRA_B,
    ...FR_C1_EXTRA_C,
    ...FR_C1_EXTRA_D,
    ...FR_C1_EXTRA_E,
    ...FR_C1_EXTRA_F,
    ...FR_C1_EXTRA_G,
    ...FR_C1_EXTRA_H,
    ...FR_C1_FINAL,
  ];

  const seen = new Set();
  const byTopic = new Map();

  const validFrenchRe = /^[A-Za-z0-9À-ÿŒœÆæ’'\-\s,]+$/;
  const latinRe = /[A-Za-z0-9]/;
  const leakRe = /[A-Za-z\u0400-\u04FF]/;
  const leadingDiacRe = /(^|\s)[\u064E\u064F\u0650]/;
  const stackedDiacRe = /[\u064E\u064F\u0650]{2}/;

  const issues = [];
  const skippedPrev = {};
  const skippedDup = {};

  for (const row of all) {
    const [rawW, p, rawT, m, ex, exFa] = row;
    const w = String(rawW || '').trim();
    const t = cleanTopicTitle(rawT);
    const key = w.toLowerCase();
    if (!validFrenchRe.test(w)) {
      issues.push(`Invalid French headword: "${w}" (${t})`);
      continue;
    }
    if (prevWords.has(key)) {
      skippedPrev[t] = (skippedPrev[t] || 0) + 1;
      continue;
    }
    if (seen.has(key)) {
      skippedDup[t] = (skippedDup[t] || 0) + 1;
      continue;
    }
    if (!byTopic.has(t)) byTopic.set(t, []);
    const bucket = byTopic.get(t);
    if (bucket.length >= 250) continue;

    seen.add(key);

    const pr = getFrC1Pron(w);
    if (!pr || latinRe.test(pr) || leadingDiacRe.test(pr) || stackedDiacRe.test(pr)) {
      issues.push(`Invalid Persian pronunciation for "${w}" (${t}): "${pr}"`);
    }
    if (!m || !ex || !exFa) {
      issues.push(`Missing meaning/example for "${w}" (${t})`);
    }
    if (leakRe.test(m) || leakRe.test(exFa)) {
      issues.push(`Latin/Cyrillic leak in Persian text for "${w}" (${t}): m="${m}" exFa="${exFa}"`);
    }

    bucket.push({ w, p, t, m, pr, ex, exFa });
  }

  if (issues.length > 0) {
    console.error(`FOUND ${issues.length} VALIDATION ISSUES:`);
    for (const err of issues.slice(0, 50)) console.error('  -', err);
  }

  const topicNames = Array.from(byTopic.keys());
  const topicCounts = {};
  const deficits = [];
  for (const t of topicNames) {
    const count = byTopic.get(t).length;
    topicCounts[t] = count;
    if (count < 250) {
      deficits.push(`${t}: ${count}/250 (need ${250 - count})`);
    }
  }

  if (issues.length > 0 || topicNames.length !== 14 || deficits.length > 0) {
    console.error('TOPIC DEFICITS:', deficits);
    console.error('Topic breakdown:', topicCounts);
    console.error('Skipped (overlap with A1..B2):', skippedPrev);
    console.error('Skipped (internal duplicates):', skippedDup);
    process.exit(1);
  }

  const entries = [];
  for (const t of topicNames) {
    for (const item of byTopic.get(t)) {
      entries.push({
        id: `fr_c1_${String(entries.length + 1).padStart(4, '0')}`,
        ...item,
      });
    }
  }

  if (entries.length !== 3500) {
    console.error(`EXPECTED 3500 unique FR C1 words, got ${entries.length}`);
    process.exit(1);
  }

  fs.mkdirSync(OUT_DIR, { recursive: true });
  const payload = {
    courseId: 'fr',
    level: 'c1',
    standard: 'DALF C1 · FLELex',
    totalWords: entries.length,
    cumulativeWords:
      a1.entries.length +
      a2.entries.length +
      b1.entries.length +
      b2.entries.length +
      entries.length,
    topics: topicNames,
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(
    `Built ${OUT_FILE}: ${entries.length} unique FR C1 words (cumulative ${payload.cumulativeWords}) across ${topicNames.length} topics`
  );
  console.log('Topic breakdown:', topicCounts);
}

build();
