# Флеш-карточки, курсы, статистика

> **Когда читать:** правка раздела «Карточки» (папки, режимы изучения, импорт), курсов, статистики, главной и профиля.  
> **Версия:** v185 (2026-11-29).  
> **Связано:** [transfer.md](transfer.md) — перенос карточек, [rendering.md](rendering.md) — длинные списки, [input.md](input.md) — клавиши карточек · наверх: [CLAUDE.md](../CLAUDE.md), [ARCHITECTURE.md](../ARCHITECTURE.md)

## Флеш-карточки

Экраны и ключи `dev.open` — [screens.md](screens.md), «Флеш-карточки». Облик режима «Карточки» — [design.md](design.md), «Карточка на весь экран».

### Данные и отметки

- Данные: `flashcardFolders[].cards[]`. Пометки «сложная» (`attention`) и «суперсложная» (`superHard`, см. ниже) — единственное, что сохраняется от изучения. Ставится звёздочкой в «Просмотре» (`toggleFlashcardAttention`) и в режиме «Карточки» — кнопкой «☆ Сложная» и клавишей `S` (`toggleCurrentFlashcardAttention`).
- «Только сложные»: `startFlashcardStudy(shuffle, onlyHard)` → `startFlashcardMode('flashcards', shuffle, onlyHard)` → `getFlashcardOrder(folder, shuffle, onlyHard)` берёт только карточки с `attention`. Флаг живёт в `flashcardStudyState.onlyHard`, его подхватывает `restartFlashcardStudy`; если сложных не осталось, запуск возвращает к папке, а не подсовывает всю колоду. Отметки по ходу занятия порядок (`order`) не меняют.
- «Суперсложные» — подвид сложных: поле карточки `superHard` (только вместе с `attention`; `normalizeFlashcardCard` это гарантирует, снятие «Сложной» снимает и его). В режиме «Только сложные» (`onlyHard`) по центру под «Назад» стоит `.flashcard-superhard-btn` → `toggleCurrentFlashcardSuperHard` (ряд `.flashcard-nav-buttons` тогда — сетка `1fr 1fr 1.35fr`, кнопка во второй строке средней колонки). На экране папки — кнопка «Суперсложные (N)» → `startFlashcardStudy(false, 'super')`: `onlyHard === 'super'`, `getFlashcardOrder` берёт только `superHard`. В переносе — строка «Суперсложная: да».
- Место в «Изучать»: `folder.studyPosition` — индекс карточки в `cards[]` (его сохраняет `normalizeFlashcardFolder`, иначе `flushSaveData` выбросил бы поле). Пишет `rememberFlashcardStudyPosition` при каждом шаге, но только ставит `hasPendingSaveData` — на диск попадает при ближайшем сохранении или уходе в фон, не на каждый тап. Действует только для прохода по порядку (`isResumableFlashcardStudy`: не перемешан, не «Только сложные» и не «Суперсложные» — `onlyHard` ложно); `startFlashcardMode` начинает с `order.indexOf(studyPosition)`. «Завершить» удаляет поле, `deleteFlashcard` сдвигает его при удалении карточки выше.

### Папка

- Список «Карточки в папке» рисует `renderFlashcardListRows(folder)` по `getVisibleFlashcardIndexes` (порядок `W` + поиск). Поиск (`filterFlashcards`) пересобирает только `.flashcard-list`, не трогая поле. `W` и смена сторон — `renderRebuilt()`; смена сторон держит на месте верхнюю видимую карточку (`getFlashcardListAnchor` / `restoreFlashcardListAnchor`: после пересборки строки за экраном получают запасную высоту `contain-intrinsic-size`, и одна только прокрутка по числу сдвигала бы список). Выбор — `syncFlashcardSelectionDom()` без перерисовки.
- Порядок без перемешивания — как в списке «Карточки в папке»: `getFlashcardOrder` разворачивает индексы, если включён `cardSortReversed` (`W`).
- `swapFlashcardSides` (`E` в папке) меняет `front` и `back` у всех карточек папки прямо в данных и сохраняет — новая лицевая сторона действует во всех режимах и в переносе. `image` показывается на обеих сторонах, поэтому не трогается.
- Экран папки: панель `.flashcard-side-panel` «Сначала показывается» — пример `cards[0].front → back` и кнопка «⇅ Поменять» → `swapFlashcardSides()` (как `E`).
- Поиск в папке: `cardSearchQuery` (сброс в `openFlashcardFolder` и `goBackToFlashcardFolders`), `getVisibleFlashcardIndexes` — порядок `W` плюс фильтр по `front`/`back` (регистр и ё/е не важны). `filterFlashcards` перерисовывает только `.flashcard-list` через `renderFlashcardListRows`, не трогая поле, — иначе на iPhone терялись бы фокус и клавиатура. `selectAllFlashcards` и подпись «Выбрать все / Снять все» работают с видимыми карточками.
- Номер значения в окне `flashcardModal`: каждое поле стороны обёрнуто в `.card-field` с кнопками `.card-mark-chip` (2)(3)(4). `toggleFlashcardNumberMark(fieldId, n)` ставит, заменяет или снимает `(n)` в конце поля (`FLASHCARD_NUMBER_MARK_RE`), `updateFlashcardMarkChips` подсвечивает текущий номер — зовут при открытии окна и на `input`.
  - Кнопки не забирают фокус (`onmousedown` preventDefault), чтобы на iPhone не закрывалась клавиатура. Между полями — `.card-swap-row` (высота 0, круглая кнопка-иконка ⇅ без подписи висит на стыке полей) с `swapFlashcardModalSides()`: меняет значения полей и подсветку номеров, данные меняются только по «Сохранить». Окно материала (`textModal`) этого не имеет.
- Загрузка списка (`flashcardImportModal`): блоки «лицевая — первая строка, оборотная — остальные», между блоками пустая строка; без пустых строк — пары строк. Файлы: `.xlsx` и `.docx` распаковываются вручную (`readZipTextEntries` разбирает центральный каталог ZIP, `inflateZipEntry` — `DecompressionStream('deflate-raw')`), XML читает `DOMParser`; `.csv` — `csvToPlainText`. Строка-заголовок отбрасывается (`isFlashcardImportHeaderPair`).

### Режим «Карточки»

- Экран режима `flashcards`: переворот — тапом по карточке (`button.flashcard-study-card` → `flipFlashcard`) или кнопкой «Открыть»/«Скрыть» (`.flashcard-flip-btn`, добавлена по просьбе пользователя в v175).
  - На самой карточке только текст стороны и картинка — подписи `.flashcard-study-face-label` и подсказки `.flashcard-study-hint` в этом режиме убраны по просьбе пользователя (в «Строках», «Карточке» и «Вопросах» материалов они остались).
  - Под карточкой в одну строку `.flashcard-nav-buttons` (порядок задан пользователем): «Открыть» (`flipFlashcard`), «Назад» (`stepFlashcard(-1)`) и `.flashcard-next-btn` (`stepFlashcard(1)`, на 1.35 шире остальных; `nowrap`, все по 46 px высотой, подписи 0.95rem) — ряд отодвинут от карточки на 30 px вместо общих 16, чтобы палец, целясь в «Дальше», не задевал карточку и не переворачивал её, в строке над ней — «☆ Сложная» и «✎ Изменить» (`showEditFlashcardModal(order[current])`, как `E`).
  - «↺ Начать заново» — в шапке (`renderFlashcardModeToolbar`, только режим `flashcards`, не на экране завершения): `restartFlashcardFromStart` после `confirm` ставит `current = 0` в том же порядке и переносит `studyPosition` на первую карточку. В строку с «Сложная/Изменить» кнопка не влезает на 375–390 px — там она переносилась на вторую строку.
- «⏱ Автооткрытие» (v182, по просьбе пользователя): в шапке режима `flashcards` рядом с «↺ Начать заново» (обе в `.flashcard-toolbar-actions`) — `renderFlashcardAutoRevealControl()`: кнопка `.flashcard-auto-btn` → `toggleFlashcardAutoReveal()`, когда включено — подпись «⏱ Авто N с» и кнопки `.flashcard-auto-step` «−»/«+» → `changeFlashcardAutoRevealSeconds(±1)` (значения 0,5 → 0,7 → 1 с, дальше шаг 0,5 с до 5 с, потом 1 с; до 60 с; 0,7 с — v183, `normalizeFlashcardAutoRevealSeconds` сохраняет её отдельно от округления до полсекунды).
  - Настройка — `state.flashcardAutoReveal = { enabled, seconds }`, хранится в `localStorage` `flashcardAutoReveal` и действует, пока пользователь сам её не выключит. Включено — `stepFlashcard(1)` (кнопка «Дальше», `→`, `Enter`) на закрытой карточке ставит `flipped = true` и `startFlashcardAutoAdvance`: один `setTimeout` на заданные секунды, потом снова `stepFlashcard(1)` (на последней — «Завершить»).
  - Уже открытая вручную карточка листается сразу. Пока идёт ожидание (`study.autoAdvanceAt`, `flashcardAutoAdvanceTimer`): повторное «Дальше» переходит сразу, «Назад», «Открыть/Скрыть», тап по карточке, «Начать заново», «←» и выключение — `cancelFlashcardAutoAdvance()`; если по срабатыванию открыто окно (`.modal.show`, например «✎ Изменить»), переход отменяется.
  - Ожидание видно по полоске `.flashcard-study-card.is-auto-advancing::after` (4px внизу карточки, `@keyframes flashcard-auto-bar`): длительность и прошедшее время — переменные `--fc-auto-delay` / `--fc-auto-elapsed` в `style` карточки (`getFlashcardAutoAdvanceStyle`), поэтому при пересборке экрана полоска продолжается, а не начинается заново.
  - В альбомной левый блок верхней строки — `max-width: calc(100% - 300px)` (до номера и «Сложная/Изменить»), иначе название сжималось до одной буквы. В книжной на 375 px «⏱ Авто − +» переносится на вторую строку под «Начать заново».
- Альбомная ориентация (v180, по просьбе пользователя вместо раскладки v179 «карточка слева, кнопки столбиком»): экран режима `flashcards` получает класс `flashcard-flip-shell` (третий аргумент `renderShell`).
  - В альбомном блоке в конце стилей панель вкладок прячется (`body:has(.app-shell.flashcard-flip-shell) .tabbar`), оболочка — `position: fixed; inset: 0`, карточка — `position: absolute; inset: 0` без рамки и скруглений, то есть на весь экран.
  - Поверх неё: сверху строка — название и «↺ Начать заново» слева, номер, «☆ Сложная», «✎ Изменить» и «←» справа; «Дальше» — у правого края по центру высоты (132×112px); «Назад» — внизу посередине, «Открыть» — слева от него, «Суперсложные» — справа. Слой `.flashcard-nav-buttons` — с `pointer-events: none`, нажатия ловят только сами кнопки, мимо них — карточка.
  - Боковые отступы карточки оставляют место под «Дальше» (слева такой же отступ — текст ровно по центру экрана), нижний — под ряд кнопок. Высота карточки фиксирована, поэтому у текста класс по длине — `getFlashcardTextLengthClass` (`is-long` больше 40 знаков, `is-very-long` больше 110): в альбомной он мельче, остаток прокручивается внутри карточки; в книжной класс ни на что не влияет.
  - Остальные режимы ловятся селектором `.app-shell:has(.flashcard-study-layout)`: шапка в строку, подзаголовки скрыты, `.flashcard-session-*` ужаты, `.quiz-options` — две колонки.
- Книжная ориентация (v184, по просьбе пользователя — «как экран изучения терминов: карточка сплошная, ничего лишнего, кроме слова и ключевых кнопок»): блок `@media (orientation: portrait)` сразу после альбомного, тот же класс `flashcard-flip-shell`. Панель вкладок спрятана, оболочка `position: fixed; inset: 0`, карточка — `position: absolute; inset: 0` без рамки и скруглений.
  - Подписи кнопок «↺ Начать заново», «⏱ Автооткрытие / Авто», «☆ Сложная», «✎ Изменить» обёрнуты в `span.fc-label` (у кнопок есть `aria-label`): в книжной `.fc-label` скрыт, остаются значки, в альбомной и на компьютере подписи на месте.
  - Сверху ряд значков 40px на `var(--safe-top) + 6px`: «←» (через `order: -1`), «↺», «⏱» (включено — «⏱ N с − +») слева, «☆» и «✎» (`.flashcard-study-meta`) справа; второй строкой — название по центру (`.app-page-title`, мелко и приглушённо, подзаголовок скрыт) и номер справа.
  - Внизу на `var(--safe-bottom) + 12px` — ряд «Открыть · Назад · Дальше» по 54px (в «Только сложные» под ним «Суперсложные»; нижний отступ карточки тогда больше — `:has(.flashcard-superhard-btn)`). Слово крупнее, чем раньше (`clamp(2rem, 9vw, 3.2rem)`, классы длины `is-long` / `is-very-long` — мельче), длинный оборот прокручивается внутри карточки.

### Другие режимы

- Сеанс — `state.flashcardStudyState` (`getDefaultFlashcardStudyState`). `startFlashcardMode(mode)` выбирает режим: `flashcards`, `browse`, `learn`, `write`, `test`, `match`. Успехи по карточкам (`cardPerformance`: этап 0–3, верно и неверно) живут только в сеансе.
- `learn`: `prepareLearnPrompt` выбирает вид вопроса по этапу карточки — 0: выбор из вариантов, 1: «верно / неверно», 2–3: письменный ответ. Верный ответ поднимает этап (до 3 — «выучена»), ошибка опускает его и возвращает карточку в очередь второй по счёту.
- Таймер ответа: `armFlashcardTimer` / `syncFlashcardTimer` — `setTimeout` до границы следующей секунды; обновляет только сам счётчик. При сворачивании останавливается.

## Курсы

- `courseFolders[].lessons[].tasks[]`; урок открыт, если пройден предыдущий (`isCourseLessonUnlocked` по `doneLessonIds`).
- Прохождение: `openCourseLesson` → теория (`handleTheoryContinue`) → задания (`submitCourseQuizChoice`, `confirmCourseQuizMulti`, `selectCourseMatchTerm/Def`) → `completeCourseLesson` (дописывает `doneLessonIds`, статистику).
- Редактор: `course_lesson_edit`, окна `courseLessonModal` и `courseTaskModal`. `normalizeCourseTask` выбрасывает неполные задания: тест — меньше двух вариантов или ни одного верного, сопоставление — меньше двух пар.

## Статистика, главная, профиль

- `recordStudyStats(mode, total, correct)` вызывают только тест по папке (`nextFolderQuizQuestion`), занятия с карточками (`completeFlashcardStudy`) и уроки курсов (`completeCourseLesson`). Практика, «Вписать», тест по одному материалу и «Сопоставление» в статистику не попадают. `buildStatsSummary()` считает серию дней, точность и последние семь дней — из этого собираются достижения (`getAchievementItems`).
- Главная (`renderHomeView`): заголовок — «Добро пожаловать» / **«Знай больше»** (до v170 — «Знания Первых!»). Название приложения на iPhone (`manifest.json`, `<title>`) — по-прежнему «Запоминалка».
- Профиль — локальные поля без сервера. «Связать с сайтом» (`linkAccountWithSite`) только ставит флаг.
