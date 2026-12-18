'use strict';
const MANIFEST = 'flutter-app-manifest';
const TEMP = 'flutter-temp-cache';
const CACHE_NAME = 'flutter-app-cache';

const RESOURCES = {"canvaskit/canvaskit.js": "86e461cf471c1640fd2b461ece4589df",
"canvaskit/canvaskit.js.symbols": "68eb703b9a609baef8ee0e413b442f33",
"canvaskit/canvaskit.wasm": "efeeba7dcc952dae57870d4df3111fad",
"canvaskit/chromium/canvaskit.js": "34beda9f39eb7d992d46125ca868dc61",
"canvaskit/chromium/canvaskit.js.symbols": "5a23598a2a8efd18ec3b60de5d28af8f",
"canvaskit/chromium/canvaskit.wasm": "64a386c87532ae52ae041d18a32a3635",
"canvaskit/skwasm.js": "f2ad9363618c5f62e813740099a80e63",
"canvaskit/skwasm.js.symbols": "80806576fa1056b43dd6d0b445b4b6f7",
"canvaskit/skwasm.wasm": "f0dfd99007f989368db17c9abeed5a49",
"canvaskit/skwasm_st.js": "d1326ceef381ad382ab492ba5d96f04d",
"canvaskit/skwasm_st.js.symbols": "c7e7aac7cd8b612defd62b43e3050bdd",
"canvaskit/skwasm_st.wasm": "56c3973560dfcbf28ce47cebe40f3206",
"flutter.js": "76f08d47ff9f5715220992f993002504",
"flutter_bootstrap.js": "fe328751ce64d7d83ce29d6e7945aff5",
"index.html": "cce9c11314fd5972043ecdb8244f9db8",
"/": "cce9c11314fd5972043ecdb8244f9db8",
"main.dart.js": "d8ce49e07662d3a098433e33fffeb4a5",
"version.json": "decb8ff16a4668689bbcf62481d046dd",
"assets/assets/curriculum/courses/ru.json": "bbb1d92df3164b80816b80af6fa19e4a",
"assets/assets/curriculum/courses/zh.json": "d3419d367e5ed4802dfed12b66d170cc",
"assets/assets/curriculum/courses/fr.json": "6eece0009ae245f2e7ec927b84d89591",
"assets/assets/curriculum/courses/hy.json": "c35362649868144d53d3f0da6da1bb88",
"assets/assets/curriculum/courses/tr.json": "713bee82ff12e379fa73f3fa8e3fed85",
"assets/assets/curriculum/courses/de.json": "33115ff6f5372e25a285b0303235d297",
"assets/assets/curriculum/courses/ar.json": "13eff42352077f84cb1d75701a239913",
"assets/assets/curriculum/courses/en.json": "515889d4fa44b2f876556cdb2fc3319c",
"assets/assets/curriculum/courses/es.json": "a454057414b15404fe6d5bac1ba44362",
"assets/assets/curriculum/manifest.json": "5dbdf9d932dff3183e0309eba49712a3",
"assets/assets/pronunciation/lexicons.json": "0ac9b0d1f4de4607360f6a4b844fbb3b",
"assets/assets/vocab/en/b1.json": "bd6aa45f65ceb0171dc5bc46f6569774",
"assets/assets/vocab/en/c2.json": "734999137ec4a482f54faae610d12ef4",
"assets/assets/vocab/en/c1.json": "ecf3b372acd4acf22059a2685c243659",
"assets/assets/vocab/en/a1.json": "f0147c3cd25568e3b95c0232678515d4",
"assets/assets/vocab/en/a2.json": "02bb56ecb7c21148e04367c3ea6f2872",
"assets/assets/vocab/en/b2.json": "156bba58fb9d36d3d43395bae0142353",
"assets/assets/vocab/es/b1.json": "2b8972838a9ee990c24e4708ee74898e",
"assets/assets/vocab/es/a1.json": "24bdfa51afd1d88bc330277eb823649f",
"assets/assets/vocab/es/a2.json": "de36a9c8e33cda4d1d5f3ab783309df8",
"assets/assets/vocab/es/c1.json": "4e15d5331b9789f5d9c697faf112a384",
"assets/assets/vocab/es/c2.json": "d1222edb0828c7f82e645a0fadb853a0",
"assets/assets/vocab/es/b2.json": "b183b0acf07af1f2740b6644387d2a26",
"assets/assets/vocab/de/c1.json": "091e592ad0ce2d3e19f24c3aeb358ee9",
"assets/assets/vocab/de/b2.json": "6c146112d62318d0c9e80178db4fe70c",
"assets/assets/vocab/de/c2.json": "c92d9a9b906fd200ea1dc34b8224434b",
"assets/assets/vocab/de/b1.json": "15bc0cc3e928ed81753936e299bbf3ad",
"assets/assets/vocab/de/a1.json": "6df25485ab81b5beb2e4d43c92228884",
"assets/assets/vocab/de/a2.json": "e616d59b041664d7824762c12285a9d6",
"assets/assets/vocab/fr/b2.json": "ed641e247afcde612d0b34b21044d51f",
"assets/assets/vocab/fr/c1.json": "7c50c08144c43c141a7511c54fefd387",
"assets/assets/vocab/fr/a1.json": "f0367c336016d50d0a552f9efb379e87",
"assets/assets/vocab/fr/c2.json": "c485d72fcfb923bf6db585baa8fa868d",
"assets/assets/vocab/fr/a2.json": "19c81541d52e222904ced822f582a257",
"assets/assets/vocab/fr/b1.json": "5655cf1259e0b6c27f36eea8dc10ac98",
"assets/assets/vocab/tr/b1.json": "6c469420e270122ddaeeebd496502751",
"assets/assets/vocab/tr/b2.json": "cefd779b2c015f5e5243f9c4f5c467cc",
"assets/assets/vocab/tr/c1.json": "5aab33ec632bbcc7ac08cbf0ea2ac030",
"assets/assets/vocab/tr/a2.json": "eb3968c648d28bf054b3cadeae0208bf",
"assets/assets/vocab/tr/a1.json": "08cd738ba1dbf12e0e2ac34043137652",
"assets/assets/vocab/tr/c2.json": "aa1fe1d38f17706d9fc1485cf0d9e529",
"assets/assets/vocab/ar/c1.json": "a1beb4cd4ea30e4df7c08ad1a00cdb37",
"assets/assets/vocab/ar/c2.json": "3f3da93cff28da7065119a8c8cfdb616",
"assets/assets/vocab/ar/b2.json": "290c37f900d474c002f707decb0ad2e1",
"assets/assets/vocab/ar/a1.json": "32f10b2a5c691a741402a801c28c47c0",
"assets/assets/vocab/ar/a2.json": "d1b89a9300eb3721104690e6e9c599c2",
"assets/assets/vocab/ar/b1.json": "86423dc77699a8c453b2b35d267e6a52",
"assets/assets/vocab/ru/c1.json": "8e0d70052f92b63261e4c327ead3e2e7",
"assets/assets/vocab/ru/a1.json": "a5e4273ed69b77fe1ad44720fe3c1c8b",
"assets/assets/vocab/ru/b1.json": "322dce832a445e566be0ac643f2976e6",
"assets/assets/vocab/ru/b2.json": "7e79ca8ca9ec953f5066bbd76f38b738",
"assets/assets/vocab/ru/c2.json": "55c3d0e5d5c7cf5ad52ffdde0d1656ed",
"assets/assets/vocab/ru/a2.json": "500115ff85af199e32b269b29f13adb6",
"assets/assets/vocab/zh/a2.json": "4f2f5f8ccad310a4d399903977cac4fc",
"assets/assets/vocab/zh/b1.json": "0b8c3fba7f6e17baf14d07b3e26cff61",
"assets/assets/vocab/zh/c1.json": "585fa286ca7f2d76dc010d9d5e160549",
"assets/assets/vocab/zh/a1.json": "e5422f8fc5aae4f7872577d88837ba3b",
"assets/assets/vocab/zh/c2.json": "6e6ca5872421a4786d802a986885e64c",
"assets/assets/vocab/zh/b2.json": "2ebf99b819aee119f4319d799df01ad1",
"assets/assets/vocab/hy/c2.json": "2671ed3342a4a6f3fb3950c68f9d60f6",
"assets/assets/vocab/hy/a1.json": "bf18ce1bdbe13a7641086a1f6771d4f3",
"assets/assets/vocab/hy/b1.json": "a61b2481ebe0f5877bf4cbd3658720b5",
"assets/assets/vocab/hy/c1.json": "d5ffeea216fc8d43ad3ee95817a2553d",
"assets/assets/vocab/hy/a2.json": "420589fcc448758030f4022d371128be",
"assets/assets/vocab/hy/b2.json": "786d552817327719ad7b6e0029c4e916",
"assets/assets/images/img_panda_day5_situp.png": "ba678f7fb626490f6691db13af177977",
"assets/assets/images/panda_pose_cool.png": "4c7ca86a70cad1a49ea8658011e35be1",
"assets/assets/images/panda_pose_happy.png": "768a6670c191bbbf12565ec526992933",
"assets/assets/images/img_panda_day3_suspicious.png": "a541ca6e1b8eacc64a996cafa283c0bb",
"assets/assets/images/img_panda_day1_sleep.png": "cac0e768bb6c028d74ffb160d69b427f",
"assets/assets/images/panda_pose_bamboo.png": "14874e9d3286a4f1329778f09a54dc20",
"assets/assets/images/panda_pose_peeking.png": "1618d95464064368c94e801dc933de5b",
"assets/assets/images/panda_pose_grumpy.png": "34424abf93fb1393359784b7698f4d4e",
"assets/assets/images/panda_pose_gaming.png": "4d39ad64fae6926cb37810b91743e5ab",
"assets/assets/images/img_panda_day4_surprised.png": "ce24fd6e0447ac1cc08b3ed679ba2119",
"assets/assets/images/img_panda_day2_peek.png": "9df3a1852dc05a62378d84ecd10718f7",
"assets/assets/images/panda_pose_kungfu.png": "70bce6ef34ca4b38285ff065e0c24a2c",
"assets/assets/fonts/vazirmatn.ttf": "63d2e128b5b911ac9455e5204f36d45f",
"assets/assets/fonts/noto_sans_armenian.ttf": "7ee1641cf13888c7fc7eb5d84a355f35",
"assets/assets/fonts/plus_jakarta_sans.ttf": "45eb28d57b53083cfc23bbce76303e44",
"assets/fonts/MaterialIcons-Regular.otf": "e7069dfd19b331be16bed984668fe080",
"assets/shaders/ink_sparkle.frag": "ecc85a2e95f5e9f53123dcaf8cb9b6ce",
"assets/AssetManifest.json": "2155c40a3e780e650feb78c27e01e929",
"assets/AssetManifest.bin": "77a8b77db977a6fa80571f037caf7a12",
"assets/AssetManifest.bin.json": "1b5ab9688ee82fb2a3ebe32a21007b77",
"assets/FontManifest.json": "7a8618c644eedb66676698afb4d08ef7",
"assets/NOTICES": "fe664b5c44dea6c2e0c0fb2c3c79e09b",
"manifest.json": "20f930fa8d9c8f0f2d75409a5c7d2d08",
"poland_audio_db.js": "9f8643a37299b3d4888870977174aa38"};
// The application shell files that are downloaded before a service worker can
// start.
const CORE = ["main.dart.js",
"index.html",
"flutter_bootstrap.js",
"assets/AssetManifest.bin.json",
"assets/FontManifest.json"];

// During install, the TEMP cache is populated with the application shell files.
self.addEventListener("install", (event) => {
  self.skipWaiting();
  return event.waitUntil(
    caches.open(TEMP).then((cache) => {
      return cache.addAll(
        CORE.map((value) => new Request(value, {'cache': 'reload'})));
    })
  );
});
// During activate, the cache is populated with the temp files downloaded in
// install. If this service worker is upgrading from one with a saved
// MANIFEST, then use this to retain unchanged resource files.
self.addEventListener("activate", function(event) {
  return event.waitUntil(async function() {
    try {
      var contentCache = await caches.open(CACHE_NAME);
      var tempCache = await caches.open(TEMP);
      var manifestCache = await caches.open(MANIFEST);
      var manifest = await manifestCache.match('manifest');
      // When there is no prior manifest, clear the entire cache.
      if (!manifest) {
        await caches.delete(CACHE_NAME);
        contentCache = await caches.open(CACHE_NAME);
        for (var request of await tempCache.keys()) {
          var response = await tempCache.match(request);
          await contentCache.put(request, response);
        }
        await caches.delete(TEMP);
        // Save the manifest to make future upgrades efficient.
        await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
        // Claim client to enable caching on first launch
        self.clients.claim();
        return;
      }
      var oldManifest = await manifest.json();
      var origin = self.location.origin;
      for (var request of await contentCache.keys()) {
        var key = request.url.substring(origin.length + 1);
        if (key == "") {
          key = "/";
        }
        // If a resource from the old manifest is not in the new cache, or if
        // the MD5 sum has changed, delete it. Otherwise the resource is left
        // in the cache and can be reused by the new service worker.
        if (!RESOURCES[key] || RESOURCES[key] != oldManifest[key]) {
          await contentCache.delete(request);
        }
      }
      // Populate the cache with the app shell TEMP files, potentially overwriting
      // cache files preserved above.
      for (var request of await tempCache.keys()) {
        var response = await tempCache.match(request);
        await contentCache.put(request, response);
      }
      await caches.delete(TEMP);
      // Save the manifest to make future upgrades efficient.
      await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
      // Claim client to enable caching on first launch
      self.clients.claim();
      return;
    } catch (err) {
      // On an unhandled exception the state of the cache cannot be guaranteed.
      console.error('Failed to upgrade service worker: ' + err);
      await caches.delete(CACHE_NAME);
      await caches.delete(TEMP);
      await caches.delete(MANIFEST);
    }
  }());
});
// The fetch handler redirects requests for RESOURCE files to the service
// worker cache.
self.addEventListener("fetch", (event) => {
  if (event.request.method !== 'GET') {
    return;
  }
  var origin = self.location.origin;
  var key = event.request.url.substring(origin.length + 1);
  // Redirect URLs to the index.html
  if (key.indexOf('?v=') != -1) {
    key = key.split('?v=')[0];
  }
  if (event.request.url == origin || event.request.url.startsWith(origin + '/#') || key == '') {
    key = '/';
  }
  // If the URL is not the RESOURCE list then return to signal that the
  // browser should take over.
  if (!RESOURCES[key]) {
    return;
  }
  // If the URL is the index.html, perform an online-first request.
  if (key == '/') {
    return onlineFirst(event);
  }
  event.respondWith(caches.open(CACHE_NAME)
    .then((cache) =>  {
      return cache.match(event.request).then((response) => {
        // Either respond with the cached resource, or perform a fetch and
        // lazily populate the cache only if the resource was successfully fetched.
        return response || fetch(event.request).then((response) => {
          if (response && Boolean(response.ok)) {
            cache.put(event.request, response.clone());
          }
          return response;
        });
      })
    })
  );
});
self.addEventListener('message', (event) => {
  // SkipWaiting can be used to immediately activate a waiting service worker.
  // This will also require a page refresh triggered by the main worker.
  if (event.data === 'skipWaiting') {
    self.skipWaiting();
    return;
  }
  if (event.data === 'downloadOffline') {
    downloadOffline();
    return;
  }
});
// Download offline will check the RESOURCES for all files not in the cache
// and populate them.
async function downloadOffline() {
  var resources = [];
  var contentCache = await caches.open(CACHE_NAME);
  var currentContent = {};
  for (var request of await contentCache.keys()) {
    var key = request.url.substring(origin.length + 1);
    if (key == "") {
      key = "/";
    }
    currentContent[key] = true;
  }
  for (var resourceKey of Object.keys(RESOURCES)) {
    if (!currentContent[resourceKey]) {
      resources.push(resourceKey);
    }
  }
  return contentCache.addAll(resources);
}
// Attempt to download the resource online before falling back to
// the offline cache.
function onlineFirst(event) {
  return event.respondWith(
    fetch(event.request).then((response) => {
      return caches.open(CACHE_NAME).then((cache) => {
        cache.put(event.request, response.clone());
        return response;
      });
    }).catch((error) => {
      return caches.open(CACHE_NAME).then((cache) => {
        return cache.match(event.request).then((response) => {
          if (response != null) {
            return response;
          }
          throw error;
        });
      });
    })
  );
}
