#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { DE_C1_PRON_OVERRIDES, postFixGermanPron, pronDeC1 } from './build_de_c1_vocab.mjs';
import { DE_C2_T01 } from './vocab_data/de_c2_t01.mjs';
import { DE_C2_T02 } from './vocab_data/de_c2_t02.mjs';
import { DE_C2_T03 } from './vocab_data/de_c2_t03.mjs';
import { DE_C2_T04 } from './vocab_data/de_c2_t04.mjs';
import { DE_C2_T05 } from './vocab_data/de_c2_t05.mjs';
import { DE_C2_T06 } from './vocab_data/de_c2_t06.mjs';
import { DE_C2_T07 } from './vocab_data/de_c2_t07.mjs';
import { DE_C2_T08 } from './vocab_data/de_c2_t08.mjs';
import { DE_C2_T09 } from './vocab_data/de_c2_t09.mjs';
import { DE_C2_T10 } from './vocab_data/de_c2_t10.mjs';
import { DE_C2_T11 } from './vocab_data/de_c2_t11.mjs';
import { DE_C2_T12 } from './vocab_data/de_c2_t12.mjs';
import { DE_C2_T13 } from './vocab_data/de_c2_t13.mjs';
import { DE_C2_T14 } from './vocab_data/de_c2_t14.mjs';
import { DE_C2_T15 } from './vocab_data/de_c2_t15.mjs';
import { DE_C2_T16 } from './vocab_data/de_c2_t16.mjs';
import { DE_C2_T17 } from './vocab_data/de_c2_t17.mjs';
import { DE_C2_T18 } from './vocab_data/de_c2_t18.mjs';
import { DE_C2_T19 } from './vocab_data/de_c2_t19.mjs';
import { DE_C2_T20 } from './vocab_data/de_c2_t20.mjs';

const ROOT = process.cwd();
const VOCAB_DIR = path.join(ROOT, 'flutter_app/assets/vocab/de');
const PRIOR_FILES = ['a1.json', 'a2.json', 'b1.json', 'b2.json', 'c1.json'].map((f) => path.join(VOCAB_DIR, f));
const OUT_FILE = path.join(VOCAB_DIR, 'c2.json');

const TARGET_PER_TOPIC = 325;
const TARGET_TOTAL = 6500;

const DE_C2_PRON_OVERRIDES = {
  ...DE_C1_PRON_OVERRIDES,
  // C2 philosophical, legal, French, Greek, Latin & English loanwords
  'aporia': 'آپُری',
  'aporie': 'آپُری',
  'ataraxie': 'آتاراکسی',
  'eudaimonie': 'اُیدایمُنی',
  'phronesis': 'فرُنِزیس',
  'hybris': 'هوبریس',
  'nemesis': 'نِمِزیس',
  'noumenon': 'نومِنُن',
  'qualia': 'کوالیا',
  'solipsismus': 'زُلیپسیسموس',
  'syllogismus': 'زولُگیسموس',
  'enthymem': 'اِنتومِم',
  'paralogismus': 'پارالُگیسموس',
  'sophismus': 'زُفیسموس',
  'tautologie': 'تاوتُلُگی',
  'teleologie': 'تِلِئُلُگی',
  'deontologie': 'دِئُنتُلُگی',
  'axiologie': 'آکسیُلُگی',
  'theodizee': 'تِئُدیتسِه',
  'panpsychismus': 'پان‌پسوشیسْموس',
  'epiphaenomenalismus': 'اِپی‌فِنُمِنالیسموس',
  'epiphänomen': 'اِپی‌فِنُمِن',
  'hermeneutisch': 'هِرمِنُیتیش',
  'phänomenologisch': 'فِنُمِنُلُگیش',
  'ontologisch': 'اُنتُلُگیش',
  'epistemisch': 'اِپیستِمیش',
  'eschatologie': 'اِشخاتُلُگی',
  'soteriologie': 'زُتِریُلُگی',
  'gnoseologie': 'گنُزِئُلُگی',
  'kosmologie': 'کُسمُلُگی',
  'anthropologie': 'آنتروپُلُگی',
  'ethnologie': 'اِتنُلُگی',
  'philologie': 'فیلُلُگی',
  'etymologie': 'اِتومُلُگی',
  'semiotik': 'زِمیُتیک',
  'semantik': 'زِمانتیک',
  'pragmatik': 'پراگماتیک',
  'phonologie': 'فُنُلُگی',
  'morphologie': 'مُرفُلُگی',
  'lexikografie': 'لِکسیکُگرافی',
  'orthographie': 'اُرتُگرافی',
  'kalligrafie': 'کالیگرافی',
  'choreografie': 'کُرِئُگرافی',
  'ikonografie': 'ایکُنُگرافی',
  'hagiografie': 'هاگیُگرافی',
  'historiografie': 'هیستُریُگرافی',
  'kartografie': 'کارتُگرافی',
  'kryptografie': 'کروپتُگرافی',
  'stenografie': 'شتِنُگرافی',
  'typografie': 'توپُگرافی',
  'lithografie': 'لیتُگرافی',
  'serigrafie': 'زِریگرافی',
  'paläografie': 'پالِئُگرافی',
  'epigrafik': 'اِپیگرافیک',
  'numismatik': 'نومیسماتیک',
  'heraldik': 'هِرالدیک',
  'sphragistik': 'سفراگیستیک',
  'diplomatik': 'دیپلُماتیک',
  'genealogie': 'گِنِآلُگی',
  'archäometrie': 'آرشِئُمِتری',
  'stratigrafie': 'شتراتیگرافی',
  'dendrochronologie': 'دِندرُکرُنُلُگی',
  'radiokarbonmethode': 'رادیُکاربُن‌مِتُدِه',
  'jurisprudenz': 'یوریسپرودِنتس',
  'judikatur': 'یودیکاتور',
  'kassation': 'کاساتسیُن',
  'novation': 'نُواتسیُن',
  'zession': 'تسِسیُن',
  'usurpation': 'اوزورپاتسیُن',
  'okkupation': 'اُکوپاتسیُن',
  'annexion': 'آنِکسیُن',
  'sezession': 'زِتسِسیُن',
  'extraterritorialität': 'اِکستراتِریتُریالیتِت',
  'habeas corpus': 'هابِآس کُرپوس',
  'pacta sunt servanda': 'پاکتا زونت زِرواندا',
  'ultima ratio': 'اولتیما راتسیو',
  'conditio sine qua non': 'کُندیتسیو زینِه کوا نُن',
  'ne bis in idem': 'نِه بیس این ایدِم',
  'nulla poena sine lege': 'نولا پُنا زینِه لِگِه',
  'force majeure': 'فُرس ماژُر',
  'ceteris paribus': 'تسِتِریس پاریبوس',
  'mutatis mutandis': 'موتاتیس موتاندیس',
  'in flagranti': 'این فلاگرانتی',
  'persona non grata': 'پِرزُنا نُن گراتا',
  'tabula rasa': 'تابولا رازا',
  'terra incognita': 'تِرا اینکُگنیتا',
  'casus belli': 'کازوس بِلی',
  'modus vivendi': 'مُدوس ویوِندی',
  'modus operandi': 'مُدوس اُپِراندی',
  'sine die': 'زینِه دیِه',
  'sub judice': 'زوپ یودیتسِه',
  'pro forma': 'پرُ فُرما',
  'pro rata': 'پرُ راتا',
  'ipso facto': 'ایپسو فاکتو',
  'sui generis': 'زویی گِنِریس',
  'prima facie': 'پریما فاتسیِه',
  'obiter dictum': 'اُبیتِر دیکتوم',
  'ratio decidendi': 'راتسیو دِتسیدِندی',
  'corpus delicti': 'کُرپوس دِلیکتی',
  'animus': 'آنیموس',
  'charta': 'کارتا',
  'chef d’oeuvre': 'شِف دوور',
  'chiffre': 'شیفِر',
  'chiffrieren': 'شیفریرِن',
  'dechiffrieren': 'دِشیفریرِن',
  'clique': 'کلیکِه',
  'claqueur': 'کلاکُر',
  'connaisseur': 'کُنِسُر',
  'bonvivant': 'بُن‌ویوان',
  'flaneur': 'فلانُر',
  'voyeurismus': 'وُیایُریسموس',
  'chauvinismus': 'شُوینیسموس',
  'revanchismus': 'رِوانشیسموس',
  'defätismus': 'دِفِتیسموس',
  'opportunismus': 'اُپُرتونیسموس',
  'nepotismus': 'نِپُتیسموس',
  'klientelismus': 'کلیِنتِلیسموس',
  'korporatismus': 'کُرپُراتیسموس',
  'paternalismus': 'پاتِرنالیسموس',
  'totalitarismus': 'تُتالیتاریسموس',
  'autoritarismus': 'آوتُریتاریسموس',
  'absolutismus': 'آپزُلوتیسموس',
  'feudalismus': 'فُیدالیسموس',
  'merkantilismus': 'مِرکانتیلیسموس',
  'monetarismus': 'مُنِتاریسموس',
  'keynesianismus': 'کِینزیانیسموس',
  'ordoliberalismus': 'اُردُلیبِرالیسموس',
  'neoliberalismus': 'نِئُلیبِرالیسموس',
  'protektionismus': 'پرُتِکتسیُنیسموس',
  'isolationismus': 'ایزُلاتسیُنیسموس',
  'interventionismus': 'اینتِروِنتسیُنیسموس',
  'irredentismus': 'ایرِدِنتیسموس',
  'separatismus': 'زِپاراتیسْموس',
  'föderalismus': 'فُدِرالیسموس',
  'zentralismus': 'تسِنترالیسموس',
  'etatismus': 'اِتاتیسموس',
  'anarchismus': 'آنارشیسموس',
  'syndikalismus': 'زوندیکالیسموس',
  'nihilismus': 'نیهیلیسموس',
  'zynismus': 'تسونیسْموس',
  'stoizismus': 'شتُایتسیسموس',
  'skeptizismus': 'سکِپتیتسیسموس',
  'dogmatismus': 'دُگماتیسموس',
  'fanatismus': 'فاناتیسْموس',
  'obskurantismus': 'اُبسکورانتیسموس',
  'manichäismus': 'مانیشِئیسموس',
  'synkretismus': 'زونکرِتیسموس',
  'eklektizismus': 'اِکلِکتیتسیسموس',
  'historismus': 'هیستُریسموس',
  'strukturalismus': 'شتروکتورالیسموس',
  'poststrukturalismus': 'پُست‌شتروکتورالیسموس',
  'dekonstruktivismus': 'دِکُنستروکتیویسموس',
  'konstruktivismus': 'کُنستروکتیویسموس',
  'positivismus': 'پُزیتیویسموس',
  'neopositivismus': 'نِئُپُزیتیویسموس',
  'empirismus': 'اِمپیریسموس',
  'rationalismus': 'راتسیُنالیسموس',
  'idealismus': 'ایدِآلیسموس',
  'materialismus': 'ماتِریالیسموس',
  'existenzialismus': 'اِگزیستِنتسیالیسموس',
  'humanismus': 'هومانیسموس',
  'utilitarismus': 'اوتیلی‌تاریسموس',
  'pragmatismus': 'پراگماتیسموس',
  'nominalismus': 'نُمینالیسموس',
  'universalismus': 'اونیوِرزالیسموس',
  'partikularismus': 'پارتیکولاریسموس',
  'kosmopolitismus': 'کُسمُپُلیتیسموس',
  'szientismus': 'ستسیِنتیسموس',
  'reduktionismus': 'رِدوکتسیُنیسموس',
  'holismus': 'هُلیسموس',
  'determinismus': 'دِتِرمینیسموس',
  'indeterminismus': 'ایندِتِرمینیسموس',
  'fatalismus': 'فاتالیسموس',
  'voluntarismus': 'وُلونتاریسموس',
  'hedonismus': 'هِدُنیسموس',
  'asketismus': 'آسکِتیسموس',
  'mystizismus': 'موستیتسیسموس',
  'gynäkologie': 'گونِکُلُگی',
  'urologie': 'اورُلُگی',
  'nephrologie': 'نِفرُلُگی',
  'pneumologie': 'پنُیمُلُگی',
  'gastroenterologie': 'گاستروئِنتِرُلُگی',
  'rheumatologie': 'رُیماتُلُگی',
  'ophthalmologie': 'اُفتالمُلُگی',
  'otolaryngologie': 'اُتُلارینگُلُگی',
  'neonatologie': 'نِئُناتُلُگی',
  'gerontologie': 'گِرُنتُلُگی',
  'immunologie': 'ایمونُلُگی',
  'virologie': 'ویرُلُگی',
  'bakteriologie': 'باکتِریُلُگی',
  'parasitologie': 'پارازیتُلُگی',
  'toxikologie': 'تُکسیکُلُگی',
  'epidemiologie': 'اِپیدِمیُلُگی',
  'histologie': 'هیستُلُگی',
  'zytologie': 'تسوتُلُگی',
  'embryologie': 'اِمبریُلُگی',
  'osteopathie': 'اُستِئُپاتی',
  'homöopathie': 'هُمُئُپاتی',
  'kardiomyopathie': 'کاردیُمیُپاتی',
  'enzephalopathie': 'اِنتسِفالُپاتی',
  'polyneuropathie': 'پُلی‌نُیرُپاتی',
  'schizophrenie': 'شیتسُفرِنی',
  'katatonie': 'کاتاتُنی',
  'dyslexie': 'دوسلِکسی',
  'dyskalkulie': 'دوسکالکولی',
  'apraxie': 'آپراکسی',
  'agnosie': 'آگنُزی',
  'ataxie': 'آتاکسی',
  'anaphylaxie': 'آنافولا کسی'.replace(' ', ''),
  'homöostase': 'هُمُئُستازِه',
  'metastase': 'مِتاستازِه',
  'thrombose': 'ترُمبُزِه',
  'arteriosklerose': 'آرتِریُسکلِرُزِه',
  'osteoporose': 'اُستِئُپُرُزِه',
  'fibrose': 'فیبرُزِه',
  'zirrhose': 'تسیرُزِه',
  'nekrose': 'نِکرُزِه',
  'apoptose': 'آپُپتُزِه',
  'autophagie': 'آوتُفاگی',
  'epigenetik': 'اِپیگِنِتیک',
  'proteomik': 'پرُتِئُمیک',
  'genomik': 'گِنُمیک',
  'transkriptomik': 'ترانسکریپتُمیک',
  'bioinformatik': 'بیو‌اینفُرماتیک',
  'quantenmechanik': 'کوانتِن‌مِشانیک',
  'quantenfeldtheorie': 'کوانتِن‌فِلدتِئُری',
  'relativitätstheorie': 'رِلاتیویتِتس‌تِئُری',
  'stringtheorie': 'اِسترینگ‌تِئُری',
  'chaostheorie': 'کائُس‌تِئُری',
  'spieltheorie': 'شپیل‌تِئُری',
  'graphentheorie': 'گرافِن‌تِئُری',
  'zahlentheorie': 'تسالِن‌تِئُری',
  'mengenlehre': 'مِنگِن‌لِرِه',
  'topologie': 'تُپُلُگی',
  'stochastik': 'شتُخاستیک',
  'kombinatorik': 'کُمبیناتُریک',
  'differentialgeometrie': 'دیفِرِنتسیال‌گِئُمِتری',
  'thermochemie': 'تِرمُشِمی',
  'elektrochemie': 'اِلِکتروشِمی',
  'biochemie': 'بیوشِمی',
  'photochemie': 'فُتُشِمی',
  'geochemie': 'گِئُشِمی',
  'kosmochemie': 'کُسمُشِمی',
  'astrophysikalisch': 'آستروفوزیکالیش',
  'spektroskopie': 'شپِکترُسکُپی',
  'interferometrie': 'اینتِرفِرُمِتری',
  'kalorimetrie': 'کالُریمِتری',
  'chromatografie': 'کرُماتُگرافی',
  'elektrophorese': 'اِلِکتروفُرِزِه',
  'massenspektrometrie': 'ماسِن‌شپِکترُمِتری',
  'röntgenkristallografie': 'رُنتگِن‌کریستالُگرافی',
  'supraleitung': 'زوپرا‌لایتونگ',
  'supraleiter': 'زوپرا‌لایتِر',
  'suprafluidität': 'زوپرافلوئیدیتِت',
  'kernfusion': 'کِرن‌فوزیُن',
  'kernspaltung': 'کِرن‌شپالتونگ',
  'isotop': 'ایزُتُپ',
  'radioaktivität': 'رادیوآکتیویتِت',
  'baryon': 'باریُن',
  'lepton': 'لِپتُن',
  'fermion': 'فِرمیُن',
  'boson': 'بُزُن',
  'neutrino': 'نُیترینو',
  'photon': 'فُتُن',
  'quark': 'کوارک',
  'gluon': 'گلوئُن',
  'tachyon': 'تاخیُن',
  'singularität': 'زینگولاریتِت',
  'ereignishorizont': 'اِرایگنیس‌هُریتسُنت',
  'gravitationswelle': 'گراویتاتسیُنس‌وِلِه',
  'rotverschiebung': 'رُت‌فِرشیبونگ',
  'exoplanet': 'اِکسُپلانِت',
  'supernova': 'زوپِرنُوا',
  'quasar': 'کوازار',
  'pulsar': 'پولزار',
  'nebula': 'نِبولا',
  'parallax': 'پارالاکس',
  'parallaxe': 'پارالاکسِه',
  'ekliptik': 'اِکلیپتیک',
  'präzession': 'پرِتسِسیُن',
  'nutation': 'نوتاتسیُن',
  'albedo': 'آلبِدو',
  'troposphäre': 'ترُپُسفِرِه',
  'stratosphäre': 'شتراتُسفِرِه',
  'mesosphäre': 'مِزُسفِرِه',
  'thermosphäre': 'تِرمُسفِرِه',
  'ionosphäre': 'ایُنُسفِرِه',
  'biosphäre': 'بیُسفِرِه',
  'hydrosphäre': 'هودرُسفِرِه',
  'lithosphäre': 'لیتُسفِرِه',
  'kryosphäre': 'کروئُسفِرِه',
  'anthroposphäre': 'آنتروپُسفِرِه',
  'anthropozän': 'آنتروپُتسِن',
  'holozän': 'هُلُتسِن',
  'pleistozän': 'پلایْستُتسِن',
  'plattentektonik': 'پلاتِن‌تِکتُنیک',
  'subduktion': 'زوبدوکتسیُن',
  'orogenese': 'اُرُگِنِزِه',
  'sedimentation': 'زِدیمِنتاتسیُن',
  'erosion': 'اِرُزیُن',
  'eutrophierung': 'اُیتروفیرونگ',
  'desertifikation': 'دِزِرتیفیکاتسیُن',
  'verkarstung': 'فِرکارستونگ',
  'versauerung': 'فِرزاوِرونگ',
  'versumpfung': 'فِرزومپفونگ',
  'symbiose': 'زومبیُزِه',
  'parasitismus': 'پارازیتیسموس',
  'kommensalismus': 'کُمِنزالیسموس',
  'mutualismus': 'موتوآلیسموس',
  'phylogenese': 'فولُگِنِزِه',
  'ontogenese': 'اُنتُگِنِزِه',
  'endemit': 'اِندِمیت',
  'neophyt': 'نِئُفوت',
  'neozoon': 'نِئُتسُئُن',
  'biotop': 'بیُتُپ',
  'biozönose': 'بیُتسُنُزِه',
  'ökoton': 'اُکُتُن',
  'mykorrhiza': 'موکُریتسا',
  'photosynthetisch': 'فُتُزونتِتیش',
  'chemosynthese': 'شِمُزونتِزِه',
  'polyphonie': 'پُلیفُنی',
  'homophonie': 'هُمُفُنی',
  'kontrapunkt': 'کُنتراپونکت',
  'leitmotiv': 'لایْت‌مُتیف',
  'zwölftontechnik': 'تسوُلف‌تُن‌تِشنیک',
  'atonalität': 'آتُنالیتِت',
  'synkope': 'زونکُپِه',
  'kadenz': 'کادِنتس',
  'crescendo': 'کرِشِندو',
  'diminuendo': 'دیمینوئِندو',
  'staccato': 'شتاکاتو',
  'legato': 'لِگاتو',
  'pizzicato': 'پیتسیکاتو',
  'vibrato': 'ویبراتو',
  'glissando': 'گلیساندو',
  'arpeggio': 'آرپِجو',
  'timbre': 'تَمبِر',
  'ouvertüre': 'اووِرتورِه',
  'libretto': 'لیبرِتو',
  'rezitativ': 'رِتسیتاتیف',
  'koloratur': 'کُلُراتور',
  'oratorium': 'اُراتُریوم',
  'kantate': 'کانتاتِه',
  'requiem': 'رِکویِم',
  'symphonie': 'زومفُنی',
  'kammermusik': 'کامِرموزیک',
  'sonatenhauptsatzform': 'زُناتِن‌هاوپت‌زاتس‌فُرم',
  'chiaroscuro': 'کیارُسکورو',
  'sfumato': 'سفوماتو',
  'trompe-l’oeil': 'ترُمپ-لُی',
  'impasto': 'ایمپاستو',
  'aquarell': 'آکوارِل',
  'gouache': 'گوآش',
  'tempera': 'تِمپِرا',
  'fresko': 'فرِسکو',
  'enamel': 'اِنامِل',
  'patina': 'پاتینا',
  'torso': 'تُرزو',
  'relief': 'رِلیِف',
  'basrelief': 'باس‌رِلیِف',
  'hautrelief': 'هُت‌رِلیِف',
  'stilleben': 'شتی‌لِبِن',
  'stillleben': 'شتیل‌لِبِن',
  'vanitas': 'وانیتاس',
  'memento mori': 'مِمِنتو مُری',
  'ekphrasis': 'اِکفرازیس',
  'mimesis': 'میمِزیس',
  'katharsis': 'کاتارزیس',
  'peripetie': 'پِریپِتی',
  'anagnorisis': 'آناگنُریزیس',
  'hamartia': 'هامارتیا',
  'deus ex machina': 'دِئوس اِکس ماخینا',
  'bildungsroman': 'بیلدونگس‌رُمان',
  'briefroman': 'بریف‌رُمان',
  'schelmenroman': 'شِلمِن‌رُمان',
  'novelle': 'نُوِلِه',
  'parabel': 'پارابِل',
  'allegorie': 'آلِگُری',
  'synekdoche': 'زونِکدُخِه',
  'metonymie': 'مِتُنومی',
  'oxymoron': 'اُکسومُرُن',
  'chiasmus': 'شیاسموس',
  'anakoluth': 'آناکُلوت',
  'asyndeton': 'آزوندِتُن',
  'polysyndeton': 'پُلی‌زوندِتُن',
  'anapher': 'آنافِر',
  'epipher': 'اِپیفِر',
  'alliteration': 'آلیتِراتسیُن',
  'assonanz': 'آسُنانتس',
  'onomatopoesie': 'اُنُماتُپُئِزی',
  'litotes': 'لیتُتِس',
  'klimax': 'کلیماکس',
  'antiklimax': 'آنتی‌کلیماکس',
  'zeugma': 'تسُیگما',
  'ellipse': 'اِلیپسِه',
  'pleonasmus': 'پلِئُناسموس',
  'katachrese': 'کاتاکرِزِه',
  'synästhesie': 'زون‌اِستِزی',
  'palimpsest': 'پالیمپسِست',
  'intertextualität': 'اینتِرتِکستوآلیتِت',
  'paratext': 'پاراتِکست',
  'metafiktion': 'مِتافیکتسیُن',
  'erlebte rede': 'اِرلِپتِه رِدِه',
  'innerer monolog': 'اینِرِر مُنُلُگ',
  'bewusstseinsstrom': 'بِووست‌زاینس‌شترُم',
};

function pronDeC2(word) {
  const raw = String(word || '').trim();
  const norm = raw.toLowerCase();
  if (DE_C2_PRON_OVERRIDES[norm]) return DE_C2_PRON_OVERRIDES[norm];

  // Handle Greek/Latin stems cleanly before delegating to pronDeC1
  let pr = pronDeC1(raw);
  pr = postFixGermanPron(pr, norm);
  return pr;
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
    { key: 'T01', data: DE_C2_T01 },
    { key: 'T02', data: DE_C2_T02 },
    { key: 'T03', data: DE_C2_T03 },
    { key: 'T04', data: DE_C2_T04 },
    { key: 'T05', data: DE_C2_T05 },
    { key: 'T06', data: DE_C2_T06 },
    { key: 'T07', data: DE_C2_T07 },
    { key: 'T08', data: DE_C2_T08 },
    { key: 'T09', data: DE_C2_T09 },
    { key: 'T10', data: DE_C2_T10 },
    { key: 'T11', data: DE_C2_T11 },
    { key: 'T12', data: DE_C2_T12 },
    { key: 'T13', data: DE_C2_T13 },
    { key: 'T14', data: DE_C2_T14 },
    { key: 'T15', data: DE_C2_T15 },
    { key: 'T16', data: DE_C2_T16 },
    { key: 'T17', data: DE_C2_T17 },
    { key: 'T18', data: DE_C2_T18 },
    { key: 'T19', data: DE_C2_T19 },
    { key: 'T20', data: DE_C2_T20 },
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

  const validGermanRe = /^[A-Za-z0-9ÄÖÜäöüßéÉèÈêÊàÀçÇôÔîÎûÛëËïÏ’'\-\s,]+$/;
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

      const pr = pronDeC2(w);
      if (!pr || latinRe.test(pr) || leadingDiacRe.test(pr) || stackedDiacRe.test(pr)) {
        badProns.push(`${key}: ${w} -> ${pr}`);
      }
      if (!m || !ex || !exFa) {
        throw new Error(`[${key}] Missing meaning/example for "${w}"`);
      }

      topicCounts[t] += 1;
      cleanByKey[key] += 1;
      entries.push({
        id: `de_c2_${String(entries.length + 1).padStart(4, '0')}`,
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
    console.error(`BAD CHARS (${badChars.length}):`, badChars.slice(0, 20));
    hasErr = true;
  }
  if (badProns.length > 0) {
    console.error(`BAD PRONS (${badProns.length}):`, badProns.slice(0, 20));
    hasErr = true;
  }
  if (overlaps.length > 0) {
    console.error(`OVERLAPS WITH A1-C1 (${overlaps.length}):`, overlaps.slice(0, 20));
    hasErr = true;
  }
  if (duplicates.length > 0) {
    console.error(`INTERNAL DUPLICATES (${duplicates.length}):`, duplicates.slice(0, 20));
    hasErr = true;
  }
  const countMismatches = Object.entries(rawTopicCounts).filter(([, c]) => c !== TARGET_PER_TOPIC);
  if (countMismatches.length > 0) {
    console.error(`RAW TOPIC COUNTS != ${TARGET_PER_TOPIC}:`, rawTopicCounts);
    hasErr = true;
  }
  if (hasErr || entries.length !== TARGET_TOTAL) {
    console.error(`BUILD FAILED: unique=${entries.length} (expected ${TARGET_TOTAL}), prior=${priorMap.size}`);
    console.error('Clean counts by key:', cleanByKey);
    console.error('Deficit/Surplus vs 325:', Object.fromEntries(Object.entries(cleanByKey).map(([k, v]) => [k, v - TARGET_PER_TOPIC])));
    process.exit(1);
  }

  const topicNames = topics.map((x) => x.data.topic);
  if (topicNames.length !== 20 || !topicNames.every((k) => topicCounts[k] === TARGET_PER_TOPIC)) {
    console.error('TOPIC BREAKDOWN NOT 20x325:', topicCounts);
    process.exit(1);
  }

  const payload = {
    courseId: 'de',
    level: 'c2',
    standard: 'Goethe-Institut · C2',
    totalWords: entries.length,
    cumulativeWords: priorMap.size + entries.length,
    topics: topicNames,
    entries,
  };
  fs.writeFileSync(OUT_FILE, JSON.stringify(payload), 'utf8');
  console.log(`Built ${OUT_FILE}: ${entries.length} unique DE C2 words across ${topicNames.length} topics (cumulative ${priorMap.size + entries.length})`);
  console.log('Topic breakdown:', topicCounts);
}

build();
