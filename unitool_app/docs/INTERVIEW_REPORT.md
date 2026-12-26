# UniTool — تقرير التحضير لمقابلة Flutter

> التقرير مبني على قراءة `lib/`, `pubspec.yaml`, `pubspec.lock`, `test/`, ملفات المنصات وتهيئة Supabase. المسارات أدناه نسبية لجذر المشروع. لما أقول «موجود» فالمقصود إن له استخدامًا ظاهرًا في الكود، مش مجرد وجود package في pubspec.

## 1. نظرة عامة على المشروع

**UniTool** تطبيق Marketplace جامعي يربط الطلبة لعرض الأدوات الدراسية للإيجار أو البيع. المستخدم يقدر يتصفح الأدوات، يبحث ويطبق filters، يضيف listing، يعمل checkout، يتابع الطلبات والإيجارات، يحفظ المفضلة، يتواصل في chat، ويستخدم Share Hub لطلبات وoffers بين الطلبة. يوجد كمان مساعد AI. ده وصف لما يظهر في الشاشات ومستودعات البيانات، وليس إثباتًا إن كل المسارات مكتملة production-wise.

رحلة شائعة: `main()` يجهز SharedPreferences ثم Supabase وdependencies؛ `AppRouter` يفتح splash/login أو الـmain shell؛ `HomeScreen` يعرض listings من جدول `items`، وDiscover يطلب صفحات من Supabase؛ المستخدم يفتح تفاصيل listing ثم checkout؛ بيانات الطلب والرسائل والتوفر تُحفظ أو تُقرأ من Supabase. Favorites محلية لكل user باستخدام SharedPreferences. مصادر الكود: `lib/main.dart`, `lib/config/routes/app_router.dart`, `lib/config/routes/main_navigation_shell.dart`, وملفات `features/home`, `discover`, `checkout`, `favorites`.

### مقدمة إنجليزية 30 ثانية

> “UniTool is a student marketplace for renting and buying academic tools. The app is built with Flutter and uses Supabase for authentication, database access, and realtime updates, with Cubit for screen state. Students can discover listings with search and filters, create listings, manage rentals or purchases, save favorites, and communicate through chat. I focused on understanding the feature flows and how the UI, state, repositories, and backend fit together.”

### مقدمة إنجليزية دقيقة

> “UniTool helps university students share access to academic equipment by listing items for rent or sale. The Flutter client uses Supabase for authentication, Postgres data, storage and realtime streams, and it uses Cubit/BLoC for several feature states. The main journey is browsing listings, filtering or searching, opening a product, and completing a rental or purchase flow; there are also listing creation, order history, favorites, messaging, and a campus Share Hub. The code is organized mainly by features, with presentation, data, and some domain abstractions, although consistency varies by feature. One design trade-off is that some screens query Supabase directly while others use repository interfaces, so I would improve consistency and add isolated unit and widget tests.”

### الستاك المختصر

Flutter/Dart، `flutter_bloc` و`bloc`، Supabase (`supabase_flutter`) بدل Dio/Retrofit، `equatable` مثبت لكنه لا يظهر في نماذج Discover state المقروءة، `shared_preferences` لمفضلة/تخزين بسيط، `cached_network_image`, `shimmer`, `flutter_stripe`, `dart_openai` مع endpoint متوافق مع OpenAI لدى Groq، `file_picker` لمرفقات chat، و`flutter_map`/`latlong2` للموقع. الإصدارات المقفولة موضحة بالقسم 2. لا يوجد Excel package أو Excel export ظاهر في التطبيق.

### شكل المعمارية ببساطة

الترتيب الأكثر وضوحًا في Discover: Widget → `DiscoverCubit` → abstraction اسمها `DiscoverRepository` → implementation → `DiscoverRemoteDataSource` → Supabase query → `ToolModel`. Home وميزات أخرى تستخدم repositories كذلك، لكن بعض الميزات تعتمد Supabase مباشرة من Cubit أو screen. DI مكتوب يدويًا في `DependencyInjection` وليس GetIt. لذلك الوصف الأدق: **feature-first Flutter app مع Cubit وطبقات جزئية**، وليس Clean Architecture مطبقة بشكل موحد.

## 2. الستاك والتقنيات

الإصدارات التالية من `pubspec.lock`، أما القيد المطلوب/المعلن في `pubspec.yaml` فقد يكون caret range. Flutter SDK نفسه ليس مثبت الإصدار في `pubspec.yaml`؛ Dart constraint المعلن `^3.10.8`. `pubspec.lock` لا يثبت نسخة Flutter SDK.

| Technology / Package | الاستخدام الفعلي | لماذا/ملاءمته هنا والبدائل | الملفات المثبتة | سؤال محتمل |
|---|---|---|---|---|
| Flutter / Dart | UI متعددة المنصات، null safety، async | مناسب لتطبيق واحد Android/iOS/Web/Desktop؛ بدائل native أو React Native | `lib/main.dart`, مجلدات المنصات، `pubspec.yaml` | ليه Flutter؟ |
| `flutter_bloc` 9.1.1 + `bloc` 9.2.0 | Cubit/BlocProvider/Builder/Listener في features | فصل state عن widgets؛ بدائل Provider/Riverpod/Redux؛ Cubit يقلل boilerplate | `features/discover/presentation/cubit/*`, `main_navigation_shell.dart` | Cubit vs BLoC؟ |
| `equatable` 2.0.8 | dependency مباشرة؛ لم يظهر `Equatable` في حالات Discover/Home المذكورة | مفيد لمقارنة value objects؛ لا تدّع استخدامه في الحالات التي لا ترث منه | `pubspec.yaml`, `pubspec.lock`; حالات Discover في `discover_state.dart` | هل حالاتك Equatable؟ |
| `supabase_flutter` 2.12.4 | Auth وPostgREST queries/RPC وrealtime streams، backend | BaaS يقلل backend المخصص المطلوب؛ بدائل REST عبر Dio/Firebase | `main.dart`, `core/di/dependency_injection.dart`, `features/discover/data/datasources/discover_remote_data_source.dart` | كيف تتعامل مع backend؟ |
| `shared_preferences` 2.5.5 | من خلال `CacheHelper` لتخزين IDs المفضلة؛ ليس قاعدة بيانات حساسة | key/value صغير؛ بدائل SQLite/Hive/Secure Storage حسب نوع البيانات | `core/helpers/cache_helper.dart`, `features/favorites/data/datasources/favorites_local_data_source.dart` | هل المفضلة server-side؟ |
| `cached_network_image` 3.4.1 | صور كروت marketplace | cache وplaceholder/error builder؛ بديل `Image.network` | `features/discover/presentation/screens/discover_screen.dart`, `features/home/presentation/widgets/tool_card.dart` | كيف تعرض الصور؟ |
| `shimmer` 3.0.0 | skeleton أثناء التحميل في عدة شاشات | يعطي placeholder بصري؛ بديل progress indicator عادي | `home_shimmer_loading.dart`, `profile_shimmer_loading.dart`, orders/notifications screens | ليه shimmer؟ |
| `flutter_stripe` 12.6.0 | SDK/payment UI للـcheckout | يوفر واجهة Stripe؛ server-side إنشاء/تأكيد payment intent غير مثبت بكود عميل مستقل هنا | `features/checkout/presentation/screens/stripe_checkout_screen.dart`, repos checkout | إيه حدود أمان الدفع؟ |
| `dart_openai` 5.1.0 | chat completions وstreaming؛ يضبط base URL لـGroq | API متوافق مع OpenAI؛ بديل عميل HTTP مخصص/خدمة وسيطة | `features/chat/repo/ai_repository_impl.dart`, `core/constants/api_keys.dart` | ليه Groq؟ |
| `image_picker` 1.2.2 | اختيار صور في flows إضافة/تعديل item/profile | تكامل platform picker؛ بدائل file picker | `core/services/image_picker_service.dart`, add-item screens | كيف تتعامل مع الصور؟ |
| `file_picker` 10.3.10 | اختيار مرفقات chat. وجوده لا يعني export | مناسب لاختيار ملف من الجهاز؛ بديل native picker | `features/messaging/presentation/chat_screen.dart` | هل التطبيق يصدر Excel؟ |
| `path_provider` 2.1.5 | مسار مؤقت/تخزين مستخدم في اختيار/معالجة صور إضافة item | يعطى directory خاص بالتطبيق؛ ليس إثباتًا لمجلد Downloads | `features/add_item/presentation/screens/step1_basic_info_screen.dart` | أين تحفظ الملفات؟ |
| `flutter_map` 7.0.2 + `latlong2` 0.9.1 | خريطة/إحداثيات للموقع | تكوين map widget وإحداثيات؛ بدائل Google Maps | `features/add_item/presentation/screens/step3_location_screen.dart`, `features/home/presentation/widgets/campus_location_card.dart` | كيف تمثل الموقع؟ |
| `share_plus` 12.0.2 | مشاركة نص/تفاصيل Share Hub | يفتح نظام المشاركة؛ ليس حفظ ملفات | `features/share_hub/presentation/screens/need_details_screen.dart` | مشاركة الطلب؟ |
| `sqflite` 2.4.2+1 | تخزين محلي لرسائل **AI chat** في جدول `messages`، مستقل عن محادثات الطلاب على Supabase | SQLite مناسب لسجل محلي؛ بدائل SharedPreferences للبيانات الصغيرة أو backend history | `core/services/chat_database.dart`, `features/chat/presentation/cubit/ai_chat_cubit.dart` | هل سجل AI محلي أم على backend؟ |
| `file_picker` / `share_plus` | اختيار/مشاركة ملفات أو نصوص في chat/share حسب الكود | لا يساويان Excel export | المسارات أعلاه | كيف تتعامل مع الملفات؟ |
| `google_fonts` 8.0.2 | dependency في pubspec؛ الخطوط المحلية Poppins/Inter معرفة أيضًا؛ الاستخدام الفعلي لـGoogleFonts لم يتأكد في الفحص | الخطوط المحلية تقلل الاعتماد على تحميل fonts وقت التشغيل | `pubspec.yaml`, `assets/fonts/`, `core/theme/` | هل الخط محلي؟ |
| `lottie` 3.3.3 | رسوم onboarding/empty states | JSON animations؛ بديل رسومات ثابتة | `assets/lotties/`, onboarding/features | ليه Lottie؟ |
| `smooth_page_indicator` 2.0.1 / `animate_do` 5.1.0 | موجودان كـdirect deps؛ استخدامهما في onboarding/animation مرجح من الملفات، لكن لا تنسب لهما وظيفة غير محددة قبل فتح السطر | UI polish؛ بدائل animation APIs | `pubspec.yaml`, `features/onboarding/` | إيه دور الحزم؟ |
| `intl` 0.20.2 | تنسيق locale/أرقام/تاريخ حيث مستورد | عرض أسعار وتواريخ؛ بدائل تنسيق يدوي | `pubspec.yaml`, ملفات checkout/orders | كيف تنسق التاريخ؟ |
| `uuid` 4.5.3 | dependency موجودة؛ استعمالها ليس محوريًا في المسارات المتتبعة | توليد IDs محلية؛ بديل UUID من backend | `pubspec.yaml` | أين تولد IDs؟ |
| `Dio`, Retrofit, GetIt | **غير مستخدمة** كعميل/DI في المشروع حسب imports والملفات | Supabase client وDI يدوي حاليًا؛ يمكن إدخالهم لو صار REST/backend منفصل | غياب الاستخدام؛ `core/di/dependency_injection.dart` | لماذا لا تستخدم Dio/GetIt؟ |
| Excel package/export | **غير موجودة** ضمن dependencies ولا مسار export موثق | export يتطلب package مثل spreadsheet وملف/مشاركة، لكنه اقتراح فقط | `pubspec.yaml`, `lib/`؛ `file_picker` في chat فقط | هل فيه Excel export؟ |

**Direct vs transitive:** المكتوب تحت `dependencies` في `pubspec.yaml` direct. حزم كثيرة مثل `http` قد تظهر transitive بسبب SDK/plugins. الاختبار `test/db_audit_test.dart` يستورد `package:http/http.dart` رغم أن `http` ليست direct dependency معلنة؛ لا تعتبر وجودها ضمن lock اختيارًا معماريًا مباشرًا.

## 3. الغوص في المعمارية

### بنية المجلدات المهمة

- `lib/core`: ثوابت، theme، DI يدوي، خدمات مشتركة، network/config helpers.
- `lib/config/routes`: route table وnavigation shell.
- `lib/shared`: widgets تستخدم عبر features.
- `lib/features/<feature>`: تقسيم بحسب feature. بعض features فيها `presentation`, `data`, `domain`; غيرها `ui/logic/repo` أو `data` فقط.
- `assets/`: صور، Lottie، fonts.
- `supabase/migrations/`: SQL migrations وسياسات/تعديلات schema؛ وجود migration لا يثبت أنها طُبقت على البيئة الحالية.
- `test/`: اختبار واحد مرئي، وهو اختبار شبكة مشروط بوجود Supabase env.

### المكونات الأساسية

| المكوّن | المسؤولية / caller / الناتج | لو اتشال؟ |
|---|---|---|
| Widget/Screen | يستقبل input ويعرض الحالة ويستدعي Cubit؛ مثال `DiscoverScreen` | تختفي نقطة التفاعل والعرض |
| Cubit | يحتفظ بالfilters/page ويحول async result إلى states؛ `DiscoverCubit` يستدعي Repository | UI ستضطر تحمل state/network logic أو تُستبدل بمدير حالة آخر |
| Repository interface | عقدة بين domain/presentation وdata؛ `DiscoverRepository.fetchTools` | الربط بالـimplementation يصبح مباشرًا وأصعب في fake/testing |
| Repository implementation | يمرر للremote source ويحوّل بعض الاستثناءات لرسائل | تختلط أخطاء backend مع Cubit/UI |
| Remote data source | يبني Supabase query ويحوله إلى `ToolModel` | تفاصيل DB تنتشر للطبقات الأعلى |
| `ToolModel` | يحول JSON/Supabase map إلى Dart fields وnormalizes listing type | تفقد طبقة التحويل/الموديل المشتركة |
| `DependencyInjection` | ينشئ client ومصادر/Repositories مركزيًا يدويًا | كل feature تحتاج إنشاء dependencies بنفسها |
| Supabase | Auth، قاعدة Postgres، RPC، realtime؛ client مُهيأ في `main()` | لا توجد بيانات backend أو auth/realtime |

### ثلاثة تدفقات حقيقية

1. **بحث Discover:** `TextField.onChanged` → `_updateSearch` يعمل debounce 250ms → `DiscoverCubit.updateFilters` يعيد page للصفر ويصدر Loading → repository → remote source يضيف OR `ilike` على title/description/category → `ToolModel.fromSupabase` → `DiscoverLoaded` → `BlocConsumer` يبني grid.
2. **تحميل الصفحة التالية:** scroll controller عند قرب 500px من النهاية → `loadMore()` يتحقق من state و`isLoadingMore` و`hasMore` → يزيد `_page` → Supabase `.range(start,end)` → append results → state يحمل `isLoadingMore=false`. فشل الطلب يرسل `DiscoverError` بدل الاحتفاظ بحالة loaded مع pagination error منفصل.
3. **مفضلة:** card callback → `FavoritesCubit.toggleFavorite` → `FavoritesRepositoryImpl` → `FavoritesLocalDataSourceImpl` يقرأ/يكتب JSON في `CacheHelper` باسم key خاص بـuser → `FavoritesLoaded` يعيد بناء المستهلكين. لا يوجد sync واضح للمفضلات إلى جدول backend.

### مخطط تدفق

```mermaid
flowchart TD
  UI[DiscoverScreen / TextField / ScrollController] --> C[DiscoverCubit]
  C --> R[DiscoverRepository interface]
  R --> RI[DiscoverRepositoryImpl]
  RI --> DS[DiscoverRemoteDataSourceImpl]
  DS --> SB[SupabaseClient: items + profiles join]
  SB --> DS
  DS --> M[ToolModel.fromSupabase]
  M --> C
  C --> S[DiscoverState: Loading / Loaded / Error]
  S --> UI
  UI --> F[FavoritesCubit]
  F --> FR[FavoritesRepository]
  FR --> LS[CacheHelper / SharedPreferences]
```

الاتجاه المقصود في Discover: UI لا تحتاج تعرف query details، وCubit لا يبني SQL/PostgREST. لكن التطبيق لا يلتزم بالحدود نفسها دائمًا؛ `HomeRepository` يتعامل مباشرة مع Supabase، و`DiscoverCubit` يفتح realtime stream من `Supabase.instance` مباشرة، بينما ShareHub يبني repository داخل router. ده coupling وعدم اتساق موثق، مش Clean Architecture كاملة. Business logic مثل paging/filter query موزع بين Cubit وdata source؛ UI logic مثل scroll threshold والdebounce داخل screen.

**الفائدة والـtrade-off:** الفصل يسهل فهم وتبديل مصادر البيانات واختبار Cubit عند حقن interface، لكنه يزيد الملفات والboilerplate. التفاوت الحالي يعني بعض الاستبدال والاختبار أصعب مما يوحي به شكل المجلدات.

## 4. إدارة الحالة — Cubit

Cubit جزء من `bloc`: methods عادية تستقبل نداء UI وتصدر state عبر `emit`. BLoC التقليدي يستقبل Events ويحولها إلى States؛ Cubit هنا أبسط لأن الشاشة تستدعي `loadInitial()`, `updateFilters()`, `loadMore()` مباشرة. State classes تمثل snapshot للواجهة: `DiscoverInitial`, `DiscoverLoading`, `DiscoverLoaded`, `DiscoverError` في `discover_state.dart`. حالات Discover لا ترث `Equatable`، و`copyWith` يحافظ على الحقول غير المتغيرة.

```dart
// lib/features/discover/presentation/cubit/discover_cubit.dart
Future<void> loadInitial() async {
  _page = 0;
  if (isClosed) return;
  emit(const DiscoverLoading());
  await _loadPage(replace: true);
}

Future<void> loadMore() async {
  final currentState = state;
  if (currentState is! DiscoverLoaded ||
      currentState.isLoadingMore || !currentState.hasMore) return;
  emit(currentState.copyWith(isLoadingMore: true));
  _page++;
  await _loadPage(replace: false);
}
```

- `loadInitial` يبدأ من page 0 ويعرض loading كامل.
- `loadMore` لا يعمل إلا لو البيانات محملة، ومافيش طلب زيادة حاليًا، ولسه `hasMore` true.
- `emit` يبعث snapshot جديدًا إلى stream الخاص بـCubit؛ BlocBuilder/Consumer يسمع له ويبني من جديد.
- فحص `isClosed` في async paths يمنع emit بعد إغلاق الـCubit في المسارات الظاهرة.
- ملاحظة دقيقة: `loadMore` يزيد `_page` قبل نجاح الشبكة. وعند catch يصدر `DiscoverError`، والواجهة تفقد عرض القائمة وتعرض error كامل؛ retry عبر `loadInitial` يبدأ من الأول، لذلك لا يوجد pagination retry مستقل.

في `DiscoverScreen`, `BlocProvider(create: ... ..loadInitial())` ينشئ Cubit بعمر الشاشة ويغلقه عند إزالة provider. `BlocConsumer` يجمع builder لعرض UI وlistener لمزامنة نص search controller مع state. `context.read` يستدعي method من غير subscription؛ لم أرَ اعتماد Discover على `context.watch`. `BlocListener` وحده مناسب side effects، و`BlocBuilder` للعرض. `BlocProvider.value` في `main.dart` يمرر FavoritesCubit الذي أنشئ يدويًا في root؛ `_UniToolAppState.dispose` يغلقه ويلغي auth subscription.

**تتبع transition:** دخول Discover → provider ينشئ Cubit → `loadInitial` يصدر Loading → query → نجاح يصدر Loaded → Grid يظهر. ضغط favorite داخل كرت يغير FavoritesCubit لا DiscoverCubit، وBlocBuilder الداخلي للكرت يبني من جديد. خطأ query يؤدي DiscoverError ورسالة Retry.

**Equatable:** package direct، لكن الحالة هنا لا تستخدمه؛ BLoC يقارن الحالات وفق equality الافتراضي (هوية object عادةً)، ونسخ state ينشئ object جديدًا. إضافة Equatable مفيدة لvalue equality والاختبارات، لكنها ليست وصفًا للحالي.

## 5. الشبكة وAPI

الـbackend المثبت هو Supabase URL/anon key من `AppStrings`/`Env` عبر `--dart-define` حسب `main.dart`؛ لا يوجد Dio أو Retrofit أو REST client عام خاص بالتطبيق. تهيئة `Supabase.initialize` تسبق `DependencyInjection.init()`. Supabase client يوفر Auth/PostgREST/RPC/Realtime. `api/server.dart` موجود، لكن لا يكفي وجوده لوصف كل التطبيق بأنه يعتمد عليه؛ التدفقات المفحوصة تستخدم Supabase.

### Discover request

المصدر `discover_remote_data_source.dart` يطلب `items` ويعمل join للمالك:

```dart
_supabase.from('items').select(
  '*, owner:profiles!owner_id!inner(id, full_name, university, faculty, avatar_url)',
)
```

ثم شروط اختيارية: `.or(title.ilike...,description.ilike...,category.ilike...)`, `.inFilter` للفئات/condition/rental_period/listing_type/faculty، `.eq` للتوفر، حدود السعر/المدة، ثم `.order('created_at', ascending: false).range(start,end)`. Page size 20، والـrange inclusive: `start=page*20`, `end=start+19`.

شكل response المتوقع من PostgREST هو List من maps، مع `owner` map مرتبط؛ التحويل يتم بـ`ToolModel.fromSupabase(json)`. الموديل يقرأ قيمًا nullable/مرنة ويطبع listing type إلى `sale` أو `rent`؛ راجع `lib/features/home/data/models/home_tool_model.dart`. مفيش JSON code generation ظاهر.

**الأخطاء:** `DiscoverRepositoryImpl` يحول SocketException إلى رسالة اتصال، PostgrestException لرسالة marketplace، وباقي الأخطاء لرسالة عامة. لا توجد سياسة retry أو timeout/interceptor من التطبيق ظاهرة في هذا المسار. أخطاء status/PostgREST تصل كنص عام إلى `DiscoverError`. HTTP 429 لا يوجد له تعامل خاص ظاهر. RPC `release_expired_rental_items` يُجرب قبل fetch داخل try/catch متعمد تجاهل فشله، وبذلك لا يمنع التصفح.

**حالات الحافة:** empty list تتحول Loaded مع `hasMore=false` وتعرض empty state. malformed row قد يفشل أثناء mapping ثم يتحول لخطأ عام. انقطاع الإنترنت يحاول repository تمييز SocketException، لكن نوع exception الصادر من Supabase قد لا يكون دائمًا SocketException؛ لا توجد ضمانة موحدة تتجاوز catch العام. لا يوجد response pagination metadata منفصل؛ نهاية النتائج مستنتجة من كون عدد النتائج أقل من 20.

### Backend features أخرى

المشروع يستخدم `.stream(primaryKey: ['id'])` لمراقبة توفر listings وبيانات أخرى، وRPCs مثل `mark_item_unavailable_after_checkout`, `release_expired_rental_items`, `delete_user_account`، والتعامل المباشر مع جداول Supabase. Stripe integration موجود في checkout؛ لا أستطيع إثبات من Flutter client وحده أين تُنشأ أسرار/PaymentIntent، لذا لا تدّعي أن معالجة الدفع الآمنة كلها داخل التطبيق. SQL migrations تحت `supabase/migrations/` توثق تغييرات backend، لكن حالة تطبيقها على production غير قابلة للتحقق من الملفات وحدها.

## 6. البحث والـfilters والصفحات

### Search

في Discover، المستخدم يكتب في `TextField`; `_updateSearch` يلغي Timer السابق ثم ينتظر **250ms بعد آخر حرف**؛ بعدها يمرر `copyWith(searchQuery: value)` إلى Cubit. Remote source يعمل search عبر `ilike` في title/description/category. النتائج السابقة تستبدل عندما يبدأ loading (state تتحول Loading). لا يوجد request cancellation أو request sequence/token يمنع response قديمًا من الوصول بعد response أحدث؛ debounce يقلل عدد الطلبات فقط ولا يضمن الترتيب. كما أن callback يأخذ `filters` من آخر build، فلو تغيرت filters في لحظة كتابة متزامنة قد تُستخدم snapshot قديمة.

Home مختلف: `HomeCubit` يحمل مجموعة صغيرة من listings ويطبق البحث محليًا في `_emitFilteredState` على title/description؛ الكود الظاهر لا يضع debounce في Home. لا تخلط المسارين.

### Filters

`DiscoverFilters` immutable-ish value container فيه Sets للفئات والحالة والكلية/الفترة وأنواع listing، نطاقات سعر ومدة وavailableNow. اختيار الـchips يعدّل copy، والـbottom sheet يحتفظ نسخة مؤقتة ثم يطبقها. `updateFilters` يخزنها في Cubit ويعيد page للصفر، ثم يعيد الجلب. بيانات query تنبني في remote source، والفلاتر المختلفة تتجمع غالبًا كـAND من PostgREST؛ القيم المتعددة داخل `inFilter` تعني OR داخل نفس العمود. الفلترين Available وUnavailable معًا يتركان الحالة بلا شرط؛ واحد فقط يطبق eq.

### Pagination

المستخدم يقترب من نهاية CustomScrollView بمقدار 500px → `loadMore`. الحماية هي `isLoadingMore` و`hasMore` داخل `DiscoverLoaded`، والـpage size 20. النتائج تُلحق بـ`[...currentState.tools, ...tools]`. لا يوجد dedup بالـID. `hasMore` يعني أن الصفحة الحالية كاملة (20 صفًا)، وقد يظهر طلب صفحة أخيرة إضافية فارغة إن كان العدد مضاعفًا لـ20. أثناء refresh/filter request لا يوجد generation ID؛ requests متزامنة قد تنتهي بترتيب مختلف وتصدر بيانات stale. تغيير filters يعيد `_page=0` ويمسح العرض عبر Loading، لكنه لا يلغي call سابقًا. خطأ load-more يتحول إلى DiscoverError، فلا يحتفظ بمحتوى الصفحة ولا يتيح retry inline.

**شرح race condition:** لو كتبت “book” ثم “books”، الأول والثاني قد يطلبا الشبكة؛ إذا رجع الأول متأخرًا، ممكن يغطي النتيجة الأحدث. debounce يقلل الاحتمال لكنه لا يمنعه. الأفضل مستقبلاً request ID/cancelation أو استعلامات متسلسلة وstate منفصل لخطأ تحميل المزيد. دي توصيات، مش حماية موجودة.

## 7. Excel والتعامل مع الملفات

**لا يوجد Excel export موثق في الكود الحالي.** لا توجد حزمة Excel/Spreadsheet في `pubspec.yaml`، ولا workbook/worksheet/rows أو اسم XLSX أو save/open flow. وجود `file_picker` لا يعني export: الاستخدام الظاهر في `features/messaging/presentation/chat_screen.dart` لاختيار مرفق من المستخدم. `path_provider` مستخدم في سياق اختيار/معالجة صور إضافة item، وليس إثباتًا لمجلد Downloads. لا يوجد دليل في هذا المسار على export لكل الصفحات أو احترام filters أو صلاحيات Android أو رسالة نجاح تصدير. لو سُئلت: “Excel export مش موجود في النسخة اللي راجعتها؛ `file_picker` هنا للمرفقات. لو أضيفه، لازم أحدد هل التصدير لكل النتائج المطابقة أو المحملة فقط، أتعامل مع الذاكرة والـpermissions، وأختبر الملف الناتج.”

## 8. DI وجودة الكود

Dependency injection يعني تمرير الشيء الذي تحتاجه class بدل ما تنشئه داخليًا؛ يسهل fake أثناء الاختبار ويقلل الاعتماد على concrete service. `DependencyInjection.init()` static manual composition root: يأخذ `Supabase.instance.client` ثم ينشئ data sources/repositories لـadd item, favorites, discover. `main()` يستدعيه بعد Supabase init. لا يوجد GetIt؛ لا توجد تسجيلات lazy singleton/factory. هذه static late-final singletons فعليًا إلى نهاية التطبيق.

مناطق coupling: `DiscoverCubit` ينشئ realtime stream من `Supabase.instance.client` مباشرة رغم حقن repository؛ `HomeRepository` default constructor يصل إلى singleton Supabase؛ router ينشئ ShareHub datasource/repository/cubit بنفسه؛ أجزاء من features أخرى تستخدم Supabase مباشرة. كما أن DI لا يغطي كل repositories. هذه shortcuts ترفع سهولة البدء لكنها تجعل الاختبار والعزل أقل اتساقًا. تكرار `init()` قد يصطدم بمتغيرات `late final`؛ التطبيق يستدعيه مرة واحدة في المسار الطبيعي.

Repository pattern ظاهر بوضوح في Discover وFavorites وShareHub وبعض features: يخبئ مصدر البيانات ويوفر عقدًا أعلى. SOLID/DRY ليست labels مطلقة: interface DiscoverRepository يساعد Dependency Inversion، لكن الوصول المباشر لـSupabase في Cubit يخرق هذا الاتجاه جزئيًا. تقسيم widgets المشتركة يقلل التكرار، بينما تفاوت أسماء المجلدات والطبقات يضيف تكلفة الفهم.

## 9. UI والأداء وتجربة المستخدم

- Discover يستخدم `CustomScrollView` و`SliverGrid` مع `SliverChildBuilderDelegate`، أي بناء lazy للعناصر المرئية تقريبًا. أقصى عرض tile 260px، فيتكيف عدد الأعمدة مع العرض. Home يستخدم ListView.
- صور Marketplace عبر `CachedNetworkImage` مع loading/error presentation في card. يوجد shimmer في Home/Profile/Orders/Notifications.
- `RefreshIndicator` موجود في Home وDiscover وOrders وShareHub وChat list.
- حالات empty/error/retry موجودة في Discover وHome؛ أما pagination error فليس منفصلًا عن initial error.
- `DiscoverScreen` يلغي debounce ويعمل dispose لـTextEditingController وScrollController، وCubit يلغي realtime subscription في `close`. `HomeCubit` كذلك يلغي stream. `MainNavigationShell` يلغي subscription.
- `MediaQuery` في root يثبت `textScaler` على 1.0 (`main.dart`)؛ قد يقلل احترام تكبير النص وإمكانية الوصول. labels/semantics والتباين لم يُراجعوا بالكامل. بناء favorites BlocBuilder داخل كل tile قد يسبب rebuilds لأكثر من tile عند تغيير favorite، حسب الاشتراك/الـstate؛ buildWhen يستبعد non-loaded لكنه لا يفلتر حسب ID.
- لا يوجد قياس performance أو profiling مثبت. لا أقول إن التطبيق “optimized” دون benchmark.

## 10. أهم 13 جزءًا في walkthrough

| الملف / component | شرحه بالمصري وربطه | سؤال/إجابة إنجليزي قصيرة |
|---|---|---|
| `lib/main.dart` — `main`, `UniToolApp` | نقطة البداية: يجهز binding/cache، يوقف بشاشة واضحة لو Supabase config ناقص، يهيئ Supabase وDI ثم يشغل MaterialApp وrouter. root يمسك FavoritesCubit وauth subscription. | Q: What happens at startup? A: “We initialize local preferences and Supabase first, then register app dependencies and build the routed Flutter app.” |
| `lib/core/di/dependency_injection.dart` — `init` | composition يدوي: client ثم data sources/repositories. لا GetIt ولا registration scopes. | Q: How are dependencies provided? A: “Through a small manual composition root, with repositories injected into feature Cubits.” |
| `lib/config/routes/app_router.dart` — `onGenerateRoute` | أسماء routes، arguments للـtool/need، وproviders لبعض الصفحات. بعض dependencies تُنشأ داخل router. | Q: How is navigation configured? A: “Named routes are resolved in one route generator, with route arguments passed to detail screens.” |
| `lib/config/routes/main_navigation_shell.dart` | IndexedStack يحافظ على tabs، MultiBlocProvider لـHome، unread message listener، FABs وbottom nav. | Q: Why IndexedStack? A: “It keeps tab subtrees mounted while switching tabs, which preserves their local state.” |
| `lib/features/discover/presentation/screens/discover_screen.dart` | شاشة search/filter/list; timer 250ms وscroll threshold 500; provider محلي. في constructor `initialTools` موجودة لكنها لا تُمرر للـview أو Cubit، يعني لا تستخدم فعليًا. | Q: How is search debounced? A: “A 250-millisecond timer is reset on each keystroke before applying the query.” |
| `lib/features/discover/presentation/cubit/discover_cubit.dart` | orchestration/page/state/realtime availability; pagination safeguards محدودة كما فوق. | Q: How do you avoid duplicate page calls? A: “The loaded state tracks `isLoadingMore` and `hasMore`, and the Cubit returns early when either guard blocks a request.” |
| `lib/features/discover/presentation/cubit/discover_state.dart` | snapshots: initial/loading/loaded/error، loaded فيه tools/filters/hasMore/loadingMore وcopyWith. لا Equatable. | Q: What is in Loaded? A: “The current results, active filters, whether another page may exist, and whether that page is loading.” |
| `lib/features/discover/data/datasources/discover_remote_data_source.dart` | PostgREST selection, owner join, search/filter/order/range, model mapping، RPC maintenance best effort. | Q: Where are filters applied? A: “The UI stores selections, while the remote source translates them into Supabase query predicates.” |
| `lib/features/discover/data/repositories/discover_repository_impl.dart` | boundary للاستثناءات؛ رسائل بسيطة؛ catch عام يخفي تفاصيل تشخيصية. | Q: Why a repository? A: “It separates the Cubit from Supabase details and centralizes error translation.” |
| `lib/features/home/presentation/cubit/home_cubit.dart` | يحمل rent/sale وfaculty ثم يفلتر محليًا، يسمع availability stream. مختلف عن Discover لأنه محدود ببيانات محملة. | Q: Is Home search server-side? A: “No, this Cubit filters the already loaded Home list locally.” |
| `lib/features/home/data/models/home_tool_model.dart` — `ToolModel.fromSupabase` | تحويل DB map لقيم typed، getters للمبيعات/الإيجار، normalization للـlisting type. | Q: Why model mapping? A: “It gives the UI a typed representation and keeps database field handling in one place.” |
| `lib/features/favorites/data/datasources/favorites_local_data_source.dart` | IDs JSON بمفتاح user-specific عبر CacheHelper؛ local only. | Q: Are favorites synchronized? A: “The inspected implementation stores favorite IDs locally per user; I did not find server sync in this repository.” |
| `lib/features/checkout/data/repos/checkout_repository.dart` + `stripe_checkout_screen.dart` | ينفذ transaction flow وRPC/fallback لتحديث available؛ شاشة Stripe UI. يلزم التفريق بين client UI وserver secret handling. | Q: How is availability updated? A: “The repository calls a database RPC and falls back to a direct item update only when the RPC is missing.” |

**مقتطف state حقيقي:**

```dart
emit(currentState.copyWith(isLoadingMore: true)); // اعرض مؤشر تحميل المزيد
_page++;                                           // انتقل للصفحة التالية
await _loadPage(replace: false);                   // هات البيانات وألحقها
```

السطر الأول يغير حالة الواجهة، الثاني يحرك index محلي، والثالث يبدأ I/O غير متزامن. لو فشل الأخير، catch يصدر `DiscoverError`؛ لا يوجد state خاص بخطأ التحميل الإضافي.

## 11. بنك أسئلة المقابلة — 40 سؤالًا

لكل سؤال: EN السؤال؛ **المعنى** بالمصري؛ **رد بالمصري**؛ **Say** إجابة إنجليزية قصيرة؛ **Follow-up** متابعة؛ **Code** مكان تراجعه.

### المستوى 1 — المشروع

1. **What problem does UniTool solve?** — المعنى: التطبيق فايدته إيه؟ **رد:** بيجمع طلبة الجامعة عشان يأجروا أو يبيعوا أدوات دراسية ويلاقوا احتياجات الحرم. **Say:** “It connects students who need academic tools with students who can rent or sell them.” **Follow-up:** Who are the users? **Code:** `features/home`, `features/discover`, `features/share_hub`.
2. **Walk me through the main user journey.** — المعنى: المستخدم بيمشي إزاي؟ **رد:** يفتح الـMarketplace، يدور أو يفلتر، يفتح تفاصيل item، وبعدها checkout أو تواصل. **Say:** “A student browses or searches listings, opens a detail page, and proceeds to rent, buy, or contact the owner.” **Follow-up:** Where is the listing loaded? **Code:** `app_router.dart`, Discover/Home, checkout.
3. **What backend does the app use?** — المعنى: البيانات بتيجي منين؟ **رد:** Supabase للمصادقة وقاعدة البيانات وRPC والـrealtime؛ المفضلة المحلية حالة منفصلة. **Say:** “Supabase is the primary backend for auth, Postgres queries, RPCs, and realtime streams.” **Follow-up:** Does every feature use a repository? **Code:** `main.dart`, `core/di/dependency_injection.dart`.
4. **What is the architecture?** — المعنى: تقسيم الكود عامل إزاي؟ **رد:** feature-first مع Cubit وdata/domain/presentation في بعض features، بس مش مطبق بالتساوي. **Say:** “It is feature-oriented with partial layered architecture; some features still access Supabase more directly.” **Follow-up:** Which feature is most separated? **Code:** `features/discover/`.
5. **Which feature would you explain first?** — **رد:** Discover لأنه يوضح UI→Cubit→Repository→data source→Supabase. **Say:** “I would use Discover because its request flow shows the separation between presentation, repository, and data access.” **Follow-up:** What is its biggest limitation? **Code:** Discover files.

### المستوى 2 — Flutter وDart

6. **When would you use StatelessWidget vs StatefulWidget?** — المعنى: إمتى stateful؟ **رد:** Stateless لما مفيش mutable UI state محلي؛ Stateful لما محتاج controller/timer/lifecycle زي Discover view. **Say:** “The Discover view is stateful because it owns controllers, a debounce timer, and a scroll listener.” **Follow-up:** What must dispose do? **Code:** `discover_screen.dart`.
7. **What is BuildContext?** — المعنى: context بيعمل إيه؟ **رد:** مرجع لمكان الـwidget في الشجرة، بنستخدمه للوصول لـNavigator أو inherited providers؛ لازم ما نستخدموش بعد إزالة widget. **Say:** “BuildContext locates a widget in the tree and gives access to inherited services such as the Cubit provider.” **Follow-up:** Why can async context use be risky? **Code:** screens using `context.read`.
8. **Explain async/await and Future here.** — المعنى: طلب الشبكة بيتعامل إزاي؟ **رد:** query بيرجع Future؛ await يوقف الدالة async لحد completion من غير حبس UI thread. **Say:** “Repository calls return Futures, and the Cubit awaits them before emitting the result state.” **Follow-up:** How are exceptions handled? **Code:** `discover_cubit.dart`.
9. **What does null safety help with?** — **رد:** يوضح القيم اللي ممكن تبقى null وقت compile؛ الموديل عنده حقول nullable مثل ownerId/coordinates. **Say:** “Null safety makes optional backend fields explicit and forces callers to handle missing values.” **Follow-up:** What happens for a missing owner? **Code:** `home_tool_model.dart`.
10. **Why use ListView.builder or slivers?** — **رد:** تبني العناصر عند الحاجة بدل إنشاء كل القائمة؛ Discover يستخدم SliverChildBuilderDelegate. **Say:** “The Discover grid uses a builder delegate, so children are created lazily as the user scrolls.” **Follow-up:** Does this limit fetched data? **Code:** `discover_screen.dart`.

### المستوى 3 — State Management

11. **What is Cubit and how does it differ from Bloc?** — **رد:** Cubit methods مباشرة؛ Bloc يتعامل مع Events؛ Cubit مناسب لتدفقات بسيطة. **Say:** “Cubit exposes methods that emit states directly, while Bloc adds an explicit event layer.” **Follow-up:** When would you choose Bloc? **Code:** `discover_cubit.dart`.
12. **What does `emit` do?** — **رد:** يرسل state جديدة للـstream فيسمعها الـwidgets. **Say:** “`emit` publishes a new immutable-style state snapshot to subscribers.” **Follow-up:** Can you emit after close? **Code:** `discover_cubit.dart`.
13. **What do the Discover states represent?** — **رد:** بداية، تحميل كامل، بيانات مع pagination metadata، أو خطأ. **Say:** “They model the UI lifecycle from initial and loading through loaded or error.” **Follow-up:** Where is empty state? **Code:** empty list داخل `DiscoverLoaded`, UI تعرضه.
14. **How does BlocBuilder differ from BlocListener?** — **رد:** الأول يرسم حسب state؛ الثاني side effects؛ BlocConsumer الاتنين. **Say:** “The builder renders state, while the listener handles one-off effects; Discover uses a consumer for both.” **Follow-up:** Is a SnackBar shown on every state? **Code:** `discover_screen.dart`.
15. **What is the lifecycle of this Cubit?** — **رد:** Provider ينشئه لما الشاشة تتبني ويغلقه عند إزالتها؛ root FavoritesCubit عمره التطبيق. **Say:** “Discover’s provider owns its Cubit, while FavoritesCubit is created and disposed by the app root.” **Follow-up:** Why use BlocProvider.value? **Code:** `main.dart`, Discover.
16. **Does this project use Equatable?** — **رد:** package متثبت لكن Discover states لا ترث منه؛ متستخدمش claim إنه بيساوي الحالات بالقيم هنا. **Say:** “Equatable is a direct dependency, but the inspected Discover state classes do not extend it.” **Follow-up:** What would it add? **Code:** `discover_state.dart`.

### المستوى 4 — Architecture / Design

17. **Why use a repository?** — **رد:** يخلي Cubit يطلب بيانات بعقد مستقل بدل يعرف Supabase؛ يسهل تبديل/fake source. **Say:** “The repository keeps data access behind an interface and makes the Cubit less dependent on Supabase.” **Follow-up:** Is that boundary consistent everywhere? **Code:** Discover repo.
18. **What is dependency injection?** — **رد:** تمرر dependencies للكلاس بدل ينشئها جواه. **Say:** “Dependencies are constructed centrally and passed into data and presentation components.” **Follow-up:** Is GetIt used? No. **Code:** `core/di/dependency_injection.dart`.
19. **Is this Clean Architecture?** — **رد:** في أجزاء قريبة من الطبقات، لكن خرقها direct Supabase من Cubit/screens؛ وصفها Clean بالكامل مبالغة. **Say:** “Some features follow layered boundaries, but the codebase is not consistently Clean Architecture.” **Follow-up:** What would you refactor? **Code:** Discover Cubit, HomeRepository, router.
20. **How does dependency direction work in Discover?** — **رد:** Cubit يعتمد interface؛ implementation يعتمد datasource؛ datasource يعرف Supabase. لكن realtime Cubit استثناء. **Say:** “The main fetch path points through an abstraction, although the availability stream still accesses Supabase from the Cubit.” **Follow-up:** How fix that? **Code:** `discover_cubit.dart`.
21. **How would you apply SOLID here?** — **رد:** أبدأ بإبعاد realtime من Cubit وحقن interface، وتوحيد composition. **Say:** “I would strengthen dependency inversion by injecting a realtime abstraction and keeping Supabase in the data layer.” **Follow-up:** What test gets easier? **Code:** Discover files.

### المستوى 5 — Networking / API

22. **Why Supabase instead of Dio?** — **رد:** التطبيق يستخدم Supabase BaaS عشان Postgres/Auth/realtime/RPC بعميل واحد؛ Dio مناسب REST custom لكنه مش مستخدم. **Say:** “Supabase provides the database, auth, RPC, and realtime features this app uses; Dio is not part of the current request path.” **Follow-up:** When introduce Dio? **Code:** `main.dart`, datasource.
23. **How is JSON mapped?** — **رد:** PostgREST map يتحول بـ`ToolModel.fromSupabase`; من غير codegen ظاهر. **Say:** “The remote source maps each Supabase row into a typed `ToolModel`.” **Follow-up:** What if type differs? **Code:** `home_tool_model.dart`.
24. **How are errors translated?** — **رد:** repository يميز Socket وPostgrest والباقي رسالة عامة؛ Cubit يصدر Error. **Say:** “The repository translates common data-layer exceptions into user-facing messages, and the Cubit emits an error state.” **Follow-up:** What debugging detail is lost? **Code:** `discover_repository_impl.dart`.
25. **Which HTTP status codes are handled specially?** — **رد:** Discover لا يوجد handling صريح لـ429؛ PostgrestException catch عام. **Say:** “I did not find a dedicated rate-limit policy in the Discover flow.” **Follow-up:** What would you add? **Code:** repo.
26. **Does the API provide pagination metadata?** — **رد:** لأ، العميل بيحسب range ويعتبر صفحة كاملة معناها فيه المزيد. **Say:** “Pagination is range-based, and `hasMore` is inferred from receiving a full page of 20.” **Follow-up:** What edge case? **Code:** Cubit/source.

### المستوى 6 — Features محددة

27. **How does Discover search work?** — **رد:** debounce 250ms وبعدين ilike على 3 columns بالbackend. **Say:** “Search is debounced in the screen and applied server-side across title, description, and category.” **Follow-up:** Are old requests canceled? No. **Code:** screen/source.
28. **How do filters combine?** — **رد:** Cubit يحتفظ DiscoverFilters؛ datasource يحولها إلى predicates؛ شروط الأعمدة المختلفة AND والمجموعات داخل inFilter OR. **Say:** “The selected filter object is translated into PostgREST predicates, with multiple values for a field handled by `inFilter`.” **Follow-up:** Does changing filters reset page? Yes. **Code:** `discover_cubit.dart`.
29. **How does infinite scrolling avoid duplicate calls?** — **رد:** loadingMore/hasMore guard، لكن مفيش dedup للصفوف أو إلغاء requests. **Say:** “The Cubit blocks another page call while one is loading and stops when `hasMore` is false.” **Follow-up:** What if same rows return twice? **Code:** `loadMore`.
30. **How does Excel export work?** — **رد:** مش موجود في النسخة محل المراجعة؛ `file_picker` مرفقات chat. **Say:** “I could not verify an Excel export flow; the file picker is used for chat attachments.” **Follow-up:** How would you design it? **Code:** pubspec, `chat_screen.dart`.
31. **How are favorites persisted?** — **رد:** قائمة IDs كـJSON في SharedPreferences بمفتاح حسب user id؛ مش Supabase. **Say:** “Favorites are stored locally as user-scoped IDs through SharedPreferences.” **Follow-up:** What if user changes devices? **Code:** favorites datasource.

### المستوى 7 — Debugging / Edge Cases

32. **What if the network fails during load more?** — **رد:** state تتحول Error وتختفي القائمة بدل error inline؛ retry يبدأ من الأول. **Say:** “The current catch emits a general error state, so pagination errors are not preserved separately from initial-load errors.” **Follow-up:** How improve? **Code:** Cubit/screen.
33. **Can stale search results overwrite current results?** — **رد:** آه؛ debounce مش cancellation ولا sequence guard. **Say:** “Yes, overlapping requests can complete out of order because the flow has no request token or cancellation.” **Follow-up:** Give a fix. **Code:** Cubit.
34. **What happens for no results?** — **رد:** Loaded بقائمة فاضية والواجهة تعرض EmptyState مع clear filters. **Say:** “An empty response is a successful loaded state, and the UI shows an empty state with a clear-filters action.” **Follow-up:** Is empty response an error? No. **Code:** screen.
35. **How do you prevent stream leaks?** — **رد:** `close` يلغي subscription، والscreen dispose تلغي timer/controllers. **Say:** “The Cubit cancels its realtime subscription on close, and the screen disposes its controllers and timer.” **Follow-up:** What about root auth listener? **Code:** Cubit/main.
36. **What happens if RPC release-expired fails?** — **رد:** الخطأ يتبلع عمدًا ويكمل listing query؛ maintenance ما يوقفش التصفح. **Say:** “That maintenance RPC is best effort; browsing continues if it is unavailable.” **Follow-up:** How observe failure? **Code:** datasource.

### المستوى 8 — تفكير نقدي

37. **What are the main limitations?** — **رد:** لا cancellation، pagination error مش مستقل، layers غير موحدة، test coverage ضعيف، export غير موجود. **Say:** “The biggest gaps are request-race handling, a dedicated pagination error state, architectural consistency, and broader automated tests.” **Follow-up:** Which first? **Code:** التقرير sections 6/12/13.
38. **How would you test the Cubit?** — **رد:** fake DiscoverRepository، assertions لترتيب Loading/Loaded/Error، pages/filters/guards، ووقت debounce باختبار widget/clock fake. **Say:** “I would inject a fake repository and assert emitted states for success, failure, filtering, and pagination guards.” **Follow-up:** How test race? **Code:** `discover_cubit.dart`.
39. **What if dataset grows significantly?** — **رد:** server-side filtering الحالي جيد كبداية، لكن أضيف cursor pagination/indexes وdedup/virtualized list، وأقيس query/performance. **Say:** “I would keep filtering server-side, review indexes and query plans, and consider cursor pagination with explicit deduplication.” **Follow-up:** What is current pagination? **Code:** datasource range.
40. **How would you handle API schema changes?** — **رد:** models/mapping واختبارات parsing وعقد واضح؛ errors observability؛ لا أغير UI لكل field مباشرة. **Say:** “I would isolate schema mapping in models and data sources, add contract-focused tests, and make compatibility failures observable.” **Follow-up:** Are there generated models now? No evidence. **Code:** `home_tool_model.dart`.

## 12. الاختبارات والاعتمادية

الاختبار المرئي الوحيد `test/db_audit_test.dart`: اختبار network فعلي لـSupabase OpenAPI endpoint، مش unit test؛ يتخطى نفسه لو `SUPABASE_URL` أو `SUPABASE_ANON_KEY` مش متوفرين. يطبع schema لبعض الجداول. ما شغلتش الاختبارات، لذلك لا أقول إنها نجحت. `flutter_test` موجود، لكن لا توجد اختبارات Cubit/widget/model واضحة في `test/` حسب الملفات المفهرسة.

اقتراحات اختبار (ليست اختبارات موجودة):

- Cubit: fake `DiscoverRepository`، assert Loading ثم Loaded، Error، update filters يرجع page صفر، `loadMore` يمنع duplicate call ويدمج الصفحة.
- race/debounce: widget test مع fake async أو timer abstraction، اكتب queries متتالية وتأكد المطلوب فقط يظهر؛ اختبر request token/cancel بعد إضافتها.
- repository/data source: mock/fake Supabase boundary أو wrap query API، والتحقق من predicates/range/error mapping.
- model: fixtures فيها حقول null وأنواع غير متوقعة، والتحقق من `fromSupabase` normalization.
- widget: loading, empty, error/retry, refresh، كتابة البحث، وتفاعل chips.
- export: لا يوجد الآن؛ لو أضيف، اختبر محتوى workbook، filters، أسماء الأعمدة، الملف الفارغ، ومشاركة/حفظ الملف على platform test منفصل.

## 13. أهم القيود وخطة تحسين عملية

| الأولوية | دليل المشكلة | ليه تهم؟ | إصلاح عملي | رد صريح بالمقابلة |
|---|---|---|---|---|
| High | Discover لا يلغي requests ولا يرفض stale responses (`discover_cubit.dart`) | بحث/فلترة سريعة قد تعرض نتيجة أقدم | request generation token أو cancelable request وإهمال response غير الحالي؛ اختبار race | “The current debounce reduces calls, but I would add stale-response protection.” |
| High | خطأ pagination يصدر `DiscoverError` ويخفي النتائج، page increment حصل قبل النجاح | تجربة retry سيئة وقد تفقد القائمة | احتفظ بـLoaded مع `paginationError` منفصل، وزر retry لنفس page مع عدم زيادة index إلا بنجاح | “Pagination errors currently share the full-screen error state; I’d model them separately.” |
| Medium | حدود Supabase مباشرة في Cubit/Home/router | صعوبة mock والاختبار واستبدال backend | inject realtime/data abstractions وخلّي composition root ينشئ كل dependencies | “Layering is partial; I’d make data access consistent behind injected interfaces.” |
| Medium | `test/` به اختبار network audit واحد فقط | تغييرات Cubit/model ممكن تكسر behavior بلا تنبيه | أضف unit tests للموديل/repository/Cubit ثم widget tests للتدفقات الرئيسية | “There is a conditional backend audit test, but feature-level automated coverage is limited.” |
| Medium | `MediaQuery` يثبت text scale على 1.0 (`main.dart`) | يقلل دعم تكبير الخط وإمكانية الوصول | احترم نظام المستخدم أو اختبر layout مع scale مختلف | “The root currently fixes text scaling; I would revisit that for accessibility.” |

تفاصيل إضافية قابلة للنقاش: لا يوجد dedup لنتائج الصفحات؛ `initialTools` في `DiscoverScreen` لا تستخدم؛ Catch-all errors تخفي cause؛ lock يدعم versions لا يمكن استنتاج Flutter SDK منه؛ API key الخاصة بالـAI يجب ألا تكون سرًا client-side في إصدار production، راجع `ApiKeys` وتهيئة `dart_openai` ولا تعرض قيمة المفتاح في المقابلة. هذا risk أمني إذا كان key حقيقيًا مضمّنًا في التطبيق؛ من الأفضل server proxy/secrets management.

## 14. ورقة المراجعة السريعة

### 30 ثانية

> “UniTool is a student marketplace for renting and buying academic tools. It uses Flutter with Supabase for auth, Postgres data, and realtime updates, and Cubit for UI state. Students can discover listings with search and filters, create listings, manage orders, save favorites, and communicate through chat.”

### دقيقة

> “UniTool helps university students access academic equipment by renting or buying from one another. The Flutter app uses Supabase for authentication, database queries, RPCs, and realtime streams, while Cubit manages feature state. A typical flow is to discover and filter an item, open its details, and proceed through a rental or purchase flow; the app also includes listing creation, order history, favorites, messaging, and a campus Share Hub. The architecture is feature-first with some repository and domain boundaries, but it is not consistently layered. I would next improve stale-request handling, isolate pagination errors, and expand unit and widget test coverage.”

### خمس اختيارات تقنية

1. Flutter: تطبيق واحد للمنصات المستهدفة.
2. Supabase: auth + Postgres/PostgREST + RPC + realtime ضمن backend واحد.
3. Cubit: state transitions واضحة ونداءات methods أبسط من event boilerplate في الميزات الحالية.
4. Repository abstraction: فصل query عن Cubit في Discover/Favorites.
5. SharedPreferences للمفضلة: IDs بسيطة محلية؛ لا تستخدمها لبيانات حساسة أو sync متعدد الأجهزة.

### أهم خمس ملفات

`lib/main.dart`; `lib/core/di/dependency_injection.dart`; `lib/config/routes/main_navigation_shell.dart`; `lib/features/discover/presentation/cubit/discover_cubit.dart`; `lib/features/discover/data/datasources/discover_remote_data_source.dart`.

### أكثر خمس أسئلة مرجحة

1. اشرح flow من البحث لحد Supabase والواجهة.
2. الفرق بين Cubit وBloc، وإزاي `emit` يسبب rebuild.
3. إزاي debounce والpagination شغالين؟ وإيه race condition المحتملة؟
4. هل Clean Architecture مطبقة بالكامل؟ ادّي مثال inconsistency.
5. إزاي تختبر Cubit/repository بدون backend حقيقي؟

### ثلاث صيغ صادقة للتحديات

- “The debounce is implemented, but it does not cancel in-flight requests; stale responses are an improvement area.”
- “The app has repository abstractions in some features, while a few Cubits still depend directly on Supabase.”
- “The visible test suite is small, so I would add fake-backed Cubit tests before making larger architectural changes.”

### Glossary

| المصطلح | بالمصري |
|---|---|
| State | snapshot بتوصف الشاشة في اللحظة دي |
| Cubit | كلاس يستقبل method calls ويطلع states |
| Repository | وسيط يخبي مصدر البيانات عن منطق الشاشة |
| Data source | الكود اللي يكلم Supabase أو التخزين مباشرة |
| Dependency Injection | تمرير الاعتماد للكلاس بدل إنشائه داخله |
| Debounce | استنى شوية بعد آخر كتابة قبل تنفيذ الطلب |
| Pagination | تحميل النتائج على صفحات بدل الكل مرة واحدة |
| Stale response | رد قديم وصل بعد رد أحدث |
| Realtime stream | تحديثات تفاعلية من backend من غير refresh يدوي |
| RPC | استدعاء دالة مخزنة في قاعدة البيانات |

### Checklist قبل المقابلة

- افتح الملفات الخمسة الأساسية وتتبع بحث Discover بنفسك.
- احفظ الفرق بين Home local filtering وDiscover server-side filtering.
- راجع حالات pagination failure وstale response واعترف بحدودها.
- لا تقل GetIt/Dio/Excel/Equatable state usage؛ غير موجودة في المسار الفعلي.
- افهم إزاي favorites تتخزن، وإزاي Supabase auth stream يعيد تحميلها.
- راجع checkout وحدود المسؤولية بين تطبيق Stripe وbackend.
- حضّر مثالين لتحسينات معقولة، واذكر أن الاختبارات الحالية محدودة ولم يتم ادعاء تشغيلها.

## نقاط تعذر التحقق منها من المستودع وحده

- النسخة المنشورة من Flutter SDK وإعدادات Supabase الفعلية/السياسات الحية؛ config يأتي من dart-defines، وmigrations لا تثبت تطبيقها.
- نتائج تشغيل الاختبارات أو التغطية: لم يتم تشغيل tests بناءً على طلب عدم إضافة/تشغيل اختبارات.
- أمان/اكتمال معالجة Stripe في backend، وحالة payment intent/webhook production.
- ما إذا كان اختبار `db_audit_test.dart` سينجح يتطلب credentials واتصالًا خارجيًا.
- Excel export غير موجود حسب dependencies والكود الذي تمت مراجعته؛ لا يمكن وصفه كميزة حالية.

