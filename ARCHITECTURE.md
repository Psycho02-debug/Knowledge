# Архитектура «Запоминалки» — обзор и карта кода

Обзор для того, кто открывает проект без истории переписки: из чего он состоит, где что лежит в `index.html`, какие есть экраны и режимы, как устроены офлайн и зависимости, какие известны риски. Подсистемы подробно — в [docs/](docs/) (список — §2), правила и маршрут «задача → документ» — в [CLAUDE.md](CLAUDE.md), поведение для пользователя — в [README.md](README.md).

**Версия:** v200 (2026-12-04), `index.html` — около 23 500 строк, 1,2 МБ (по сети около 230 КБ: GitHub Pages отдаёт его сжатым gzip). **Самая быстрая и всегда точная карта кода — `dev/map.sh`** (все метки со строками и размерами; `dev/map.sh js-имя` — функции области с комментариями; `dev/map.sh имяФункции` — где она; `dev/map.sh -s` — поля `state`). Таблица §3 ниже объясняет области словами. Номеров строк в документах нет: место в коде задаётся **меткой** `§…` (комментарий в `index.html`, `grep -n "§css-flashcards-study" index.html`) или именем функции (`grep -n "function имя(" index.html`). Карта экранов — [docs/screens.md](docs/screens.md), общий облик — [docs/design.md](docs/design.md), типичные просьбы — [docs/requests.md](docs/requests.md).

---

## 1. Общая картина

```
 GitHub (Psycho02-debug/Knowledge, ветка main)
        │  git push → GitHub Pages за 1–2 минуты
        ▼
 https://psycho02-debug.github.io/Knowledge/
        │  первый визит: sw.js кладёт файлы в Cache Storage
        ▼
 ┌──────────────── iPhone (Safari, ярлык на домашнем экране) ────────────────┐
 │  sw.js — «сначала кэш»: index.html, fonts.css, fonts/*.woff2, иконки       │
 │     │                                                                      │
 │     ▼                                                                      │
 │  index.html ── <style> 8 тыс. строк ── статичная разметка окон ──          │
 │     <script> 15 тыс. строк:                                               │
 │                                                                            │
 │   касание / клавиша                                                        │
 │        │ onclick="fn()" в разметке, или один из глобальных слушателей      │
 │        ▼                                                                   │
 │   обработчик действия ──► меняет state и данные материала                  │
 │        │                      │                                            │
 │        │                      └──► saveData() ─ таймер 180 мс + простой ─► │
 │        ▼                                    localStorage['wordMemorizer']  │
 │   render() ─► renderScreen() ─► renderXxxView() → HTML-строка              │
 │        │                                                                   │
 │        ▼                                                                   │
 │   setAppHtml(#app): новый экран — innerHTML; тот же экран — точечный патч  │
 └────────────────────────────────────────────────────────────────────────────┘
```

Ключевые свойства:

- **Нет сервера, сборки и внешних библиотек.** Ни одного сетевого запроса из приложения: `fetch` вызывает только service worker, когда файла нет в кэше.
- **Нет модулей.** Весь JavaScript — классический `<script>`, все функции объявлены на верхнем уровне и потому глобальны. На этом держится разметка: обработчики пишутся строкой — `onclick="openText(3)"`. **Переименовали функцию — ищите её имя и внутри шаблонных строк.** Обернуть код в модуль или IIFE нельзя: все `onclick` разом перестанут работать.
- **Почему один файл.** Приложение открывается офлайн мгновенно и обновляется заменой одного файла. Цена — нет модульности, поэтому ориентироваться помогает поиск по именам функций (карта — §3).
- **Одно глобальное состояние** `state`. Отрисовка — функция от `state` и данных; после любого действия вызывается `render()`.
- **Разметка собирается строками.** Шаблонные литералы `` `...${}...` ``, а пользовательский текст пропускается через `escapeHtml()`.

---

## 2. Файлы

| Файл | Роль | Когда меняется |
|---|---|---|
| `index.html` | Всё приложение: стили, разметка окон, логика | Почти в каждой правке; **после неё обязательно поднять версию в `sw.js`** |
| `sw.js` | Service worker: офлайн-кэш и обновление (§5) | Номер версии — при каждой правке `index.html`. Список файлов — при добавлении нового файла приложения |
| `fonts.css` | 41 `@font-face`: Inter 400/500/600/700/800 и Space Grotesk 500/700, разбитые по `unicode-range` | Никогда |
| `fonts/*.woff2` | Сами начертания, 1.2 МБ на всё; имя файла и есть версия содержимого, поэтому service worker переносит их из старого кэша | Никогда. Новое начертание — новый файл с новым именем |
| `manifest.json` | Установка на домашний экран: `start_url: ./index.html`, `display: standalone`, `orientation: any` (с v179; до того — только книжная), цвет `#1f1f1f` | Редко |
| `icon-192.png`, `icon-512.png`, `apple-touch-icon.png` | Иконки | Редко |
| `CLAUDE.md` | Основной контекст: правила каждой правки, маршрут «задача → документ», ключевые инварианты. Загружается в каждую сессию — держать коротким | Новая общая ловушка, новый документ |
| `ARCHITECTURE.md` | Этот файл: обзор, карта `index.html`, экраны и режимы, service worker, зависимости, риски | При изменении структуры |
| `docs/screens.md` | **Карта экранов**: слова пользователя → `view`/`mode` → функция → метки стилей → ключ `dev.open` → документ; окна; все метки `§` | Новый экран, режим, окно, метка |
| `docs/design.md` | Общий облик: палитра, размеры, образцы экранов (оболочка вкладок, полотно, карточка на весь экран…), кнопки, где писать правила ориентации | Новый образец или общее правило вида |
| `docs/requests.md` | Типичные просьбы пользователя → порядок действий; таблица «что поменялось → какой документ обновить» | Новый вид просьбы |
| `docs/data.md` | `state`, переменные вне него, ключи `localStorage`, схема данных и материала, индексы слов, запись на диск, запуск | Новое поле, ключ, переменная |
| `docs/rendering.md` | Конвейер отрисовки и патч DOM, анатомия чипа слова, «текст не скачет», длинные списки, экранирование | Правка отрисовки, стилей практики, анимаций |
| `docs/input.md` | Глобальные слушатели, порядок проверок диспетчера клавиатуры, модальные окна, фокус поля | Новая клавиша, слушатель, окно |
| `docs/practice.md` | «Выбор», практика: раскрытие, фокус, подсказка, сложные слова, «Строка по кругу» | Правка этих режимов |
| `docs/modes.md` | «Вписать», «Собери текст», «Тест», «Строки», «Номера», «Вопросы», «Карточка», «Пример» | Правка этих режимов |
| `docs/audio.md` | Озвучка: запись, загрузка, IndexedDB, плеер, границы блоков | Правка звука |
| `docs/transfer.md` | Экран «Материалы», форматы переноса через буфер, загрузка списка | Правка списка или переноса |
| `docs/flashcards.md` | Флеш-карточки, курсы, статистика, главная, профиль | Правка этих разделов |
| `docs/performance.md` | Требования к батарее и скорости, как мерить, история оптимизаций с замерами | Новая оптимизация или замер |
| `docs/workflow.md` | Проверка правок, стиль кода, рецепты изменений, мёртвый код, команды для ориентирования | Новый приём проверки или рецепт |
| `dev/` | Инструменты, не часть приложения (service worker их не кэширует): `map.sh` (карта кода), `doc-check.sh` (документы ↔ код), `check.sh`, `serve.sh`, `fixtures.js`, `bump.sh`, `deploy-check.sh` — [docs/workflow.md](docs/workflow.md) | Новый экран — ключ в `fixtures.js` |
| `README.md` | Возможности и клавиши — для пользователя | Новая функция или клавиша |
| `.gitignore` | `.DS_Store` и `graphify-out/` | — |
| `graphify-out/` | Не в git. Граф graphify, обновляется `graphify update .`. Разбирает только `.md`, `sw.js` и `manifest.json`, но не `index.html` — для кода нужен `grep` | Сам |

Документация в кэш service worker не попадает: правка `.md` не требует поднимать версию.

Вне репозитория, в родительской папке: `Стек приложения Запоминалка.docx` — снимок 27 июля 2026 (v9: 11 866 строк, шрифты внутри файла, четыре ключа хранения) — **устарел**, опираться на него нельзя; `Образцы нейроголосов/` — образцы голосов автоматической озвучки, убранной в v138; пустая папка `МОбилка для запоминания`.

---

## 3. Внутреннее устройство `index.html`

| Часть | Что там |
|---|---|
| `<head>` | viewport без масштабирования, manifest, мета-теги для iOS, `fonts.css` |
| `<style>`, от `§css-theme` до `§css-landscape-narrow` | все стили, около 8 тысяч строк; метки областей — «Стили» ниже и [docs/screens.md](docs/screens.md), «Все метки» |
| `<div id="app"></div>` | пустой: экран целиком рисует `render()` при запуске. Раньше здесь лежал устаревший снимок экрана папок — его убрали, он лишь разбирался, начинал анимацию и тут же стирался |
| 14 модальных окон | статичная разметка сразу после `#app` (список — [docs/screens.md](docs/screens.md), «Окна») |
| основной `<script>`, от `§js-globals` до `§js-startup` | весь код; в конце (`§js-startup`) — `loadTheme()`, главный диспетчер клавиатуры и `loadData()` |
| второй `<script>` | регистрация service worker по событию `load` |

### Стили

- `:root` (`§css-theme`) — палитра «тёмная оливковая», переменные `--bg-*`, `--text-*`, `--accent-*`, `--gradient-*`, `--shadow-*`.
- `body.dark-theme` (`§css-theme`) — вторая палитра, ещё глубже. Светлой темы нет: обе тёмные.
- `@property … inherits: false` (начало `§css-base`, v199) — ненаследуемые переменные `--text-anchor-top`, `--dock-space`, `--type-keyboard-inset`, `--type-text-max-height`: код пишет их на контейнер текста, а читает только сам контейнер, поэтому запись не пересчитывает стили тысяч потомков. Новую такую переменную — туда же ([performance.md](docs/performance.md)).
- `@media (prefers-reduced-motion: reduce)` (`§css-reduced-motion`) — гасит анимации.
- `#app.no-entry-anim` (`§css-no-entry-anim`) — выключает анимации появления при обновлении того же экрана; с v168 перечисляет 15 классов с анимацией, новый класс с анимацией появления — туда же ([rendering.md](docs/rendering.md)).
- Чипы слов: `.word`, `.word.hidden-word`, `.has-letters`, `.has-custom-hint`, `.hard-word`, `.practice-focus-active` и затухание соседей в режиме фокуса — `§css-words`.
- Безопасные зоны iPhone (v179): переменные `--safe-top/right/bottom/left` в `:root` (`§css-theme`) = `env(safe-area-inset-*, 0px)`; в правилах везде `var(--safe-*)`, а не `env()` — при проверке в браузере их подменяют на `<html>` ([workflow.md](docs/workflow.md)). `viewport-fit=cover` в `<meta name="viewport">` — страница на весь экран, иначе iOS в альбомной оставляет пустые поля по бокам.
  - Из-за неё же страница и в книжной заходит под строку состояния: всё, что стоит у верхнего края, обязано прибавлять `var(--safe-top)` — `.header` (`calc(16px + safe-top)`, на узких 14px), `.app-shell` и `.compact-shell`, `.modal`, шапка полотна, `.termcard-fs-top` (v181: в v179–v180 шапка папки и других экранов пряталась под часами).
  - У `body` под градиентом — сплошной `background-color`: его iOS показывает над страницей при оттягивании, без него там была белая полоса.
- Альбомная ориентация: `@media (orientation: landscape) and (max-height: 560px)` — старые правила практики (`§css-practice-landscape`), полотна изучения (`§css-study-canvas-landscape`), «Выбора» (`§css-edit-landscape`) и **общий блок v179 в конце стилей** (`§css-landscape`): безопасные зоны у шапок, контейнеров и закреплённых панелей, вертикальная панель вкладок `.tabbar` слева (`--rail-w`, `--rail-x`, `--rail-space`), ширина `.container` 880px, сетки выбора режима, окна с прокруткой, док практики в один ряд, раскладка режима «Карточки» (`§css-flashcards-landscape`, v180: карточка на весь экран, панель вкладок скрыта, кнопки поверх карточки), компактные шапки остальных режимов карточек, варианты ответа в две колонки.
  - Сразу за ним — книжная раскладка «Карточек» `@media (orientation: portrait)` (`§css-flashcards-portrait`, v184) и узкий телефон на боку `and (max-width: 840px)` (`§css-landscape-narrow`): док практики в два ряда. Блок стоит последним намеренно и перекрывает правила выше; новые альбомные правки — туда же.
- Режим «Вписать» — `§css-type` и его копия `§css-type-copy` (побеждает), карточка термина — `§css-termcard` (`.termcard-*`), режим «Номера» — `§css-numbers` (`.numbers-*`), курсы — `§css-courses`. Остальные области — [docs/screens.md](docs/screens.md), «Все метки».
- Узкие экраны — `@media (max-width: 860px)` и `(max-width: 480px)` (`§css-narrow`), `(max-width: 560px)` (`§css-narrow-560`).

> **Ловушка: селекторы повторяются.** Девятнадцать селекторов верхнего уровня объявлены дважды. Например, блок `/* Type mode styles */` скопирован целиком (`§css-type` и `§css-type-copy`): `.type-input-wrap`, `.type-input-field` и соседние. При одинаковой специфичности побеждает последнее объявление. Перед правкой стиля найдите **все** вхождения селектора.

### Основной скрипт по областям

Порядок в файле — исторический, а не логический. Живой список областей с номерами строк и функциями — `dev/map.sh` (таблица ниже может отстать, `dev/doc-check.sh` это ловит). Таблица идёт сверху вниз; каждая строка — метка `// §js-…` в начале области (`grep -n "§js-" index.html`), область тянется до следующей метки. Внутри областей крупные разделы помечены заголовками `// ——— Название ———` (`grep -n "^        // ——— " index.html`).

| Метка | Область | Ключевые функции |
|---|---|---|
| `§js-globals` | Глобальные переменные списка, тема, размер текста | `toggleTheme`, `loadTheme`, настройка «⏱ Автооткрытия» (`normalizeFlashcardAutoRevealSeconds`, `loadFlashcardAutoReveal`, `saveFlashcardAutoReveal`), `loadPracticeTextScale`, `getTermCountText` |
| `§js-material-shape` | Форма материала, группы скрытых слов | `ensureTextStudyData`, `getHiddenWordGroups`, `computeHiddenWordGroups`, `getHiddenWordGroupByIndex`, `renderGroupsMemo` |
| `§js-tokens` | Классификация токенов, отделение знаков препинания, ремонт индексов (`// ——— Починка съехавшей разметки`) | `isPunctuationToken`, `isNumericListMarkerToken`, `isSlashSeparatorToken`, `splitEdgePunctuation`, `splitEdgeToken`, `repairWordIndexAlignment`, `applyPunctuationSplitToText`, `normalizeAllMaterialsPunctuation` |
| `§js-remap` | Перенос разметки при правке текста, объединение слов в вопросах | `buildContentWordIndexMap`, `remapProcessedTextState`, `updateMaterialContentPreservingProcessing`, `getRenderableHiddenIndices`, `buildBatchHintUnits`, `mergeBatchHintWithNext` |
| `§js-search` | Поиск, сортировка, склонения | `filterTerms`, `clearSearch`, `toggleSort`, `getAllMaterialEntries`, `getCardCountText` |
| `§js-normalize` | Нормализация карточек и курсов, встроенный набор карточек | `normalizeFlashcardCard/Folder/FoldersTree`, `normalizeCourseTask/Lesson/Folder/FoldersTree`, `getDefaultCourseStudyState`, `getBuiltInFlashcardFolders`, `ensureBuiltInFlashcardFolders` |
| `§js-defaults` | Значения по умолчанию, иконки, профиль | `getDefaultFlashcardStudyState`, `getDefaultProfile`, `getLocalProfile`, `saveProfile`, `linkAccountWithSite` |
| `§js-study-queue` | Очередь изучения: порядок перехода между материалами | `setStudyQueueFromVisibleEntries`, `getStudyNavigationMeta`, `getStudyNavigationTarget`, `applyStudyNavigationTarget` |
| `§js-state` | **`state`** и переменные отложенной записи | `state`, `lastSavedData`, `renderQueuedWhileHidden`, `lastRenderSignature`, `HAS_TOUCH_INPUT` |
| `§js-storage` | Хранение и запуск, слушатели жизненного цикла, папка при запуске | `scheduleIdleTask`, `flushSaveData`, `flushLocalStats`, `flushPendingPersistence`, `getLocalData`, `loadData`, `openStartupFolder`, `saveData` |
| `§js-folder-tree` | Дерево папок, записи списка материалов | `ensureFolderShape`, `normalizeFoldersTree`, `getTopFolder`, `getCurrentFolder`, `getCurrentFolderTitle`, `buildTextsViewEntries`, `getTextLocationFromListIndex`, `shuffleVisibleTexts` |
| `§js-stats-prep` | Статистика, мелкие помощники, подготовка «Игры» (в том числе `// ——— «Собери текст по строкам»`) и «Теста» | `getLocalStats`, `saveLocalStats`, `buildStatsSummary`, `getFirstLettersOnly`, `getMaxHintLetters`, `shuffleArray`, `initGame`, `initQuiz` |
| `§js-render` | **Конвейер отрисовки** | `syncElementAttributes`, `patchChildNodes`, `setAppHtml` (с пропуском неизменённых строк текста: `buildKeptLinesHtml`, `restoreKeptLines`), `render`, `renderScreen`, `syncDockSpacing` и `getDockSpaceStyle` (отступ под доком в разметке контейнера, v199); строки текста собирает `withTextLines` (`§js-tokens`) |
| `§js-type` | Режим «Вписать», раскладка клавиатуры, каскад появления карточек | `renderTypeView`, `normalizeTypeWord`, `convertKeyboardLayout`, `typeWordMatches`, `getTypeSequenceTokens`, `evaluateTypedWords`, `checkTypeWord`, `focusTypeField`, `syncTypeTextClamp` (ограничение текста при открытой клавиатуре; с v199 оно и в разметке — `getTypeShellClamp`, `getTypeDisplayClamp`, `isTypeKeyboardOpenNow`, `emulateTypeClampScroll`), `toggleTypeFocusLine`, `compactMarkup`, `getTermCardEntryDelay` |
| `§js-set-mode` | Смена режима, свайп и перетаскивание карточек, пометка сложных материалов | `setMode`, `initTermCardSwipe`, `initDragReorder`, `toggleAttention`, `resetAllAttention`, `toggleDifficultFilter` |
| `§js-nav` | Главная навигация и нижняя панель вкладок | `setPrimaryView`, `handlePrimaryCreateAction`, `openLearningBranch`, `renderBottomNav`, `renderShell` |
| `§js-home-hub` | Главная, «База знаний», хаб обучения, папки карточек | `renderHomeView`, `renderSharedView`, `renderLearningHubView`, `renderFlashcardFoldersView`, `renderFlashcardFolderView` |
| `§js-courses` | Курсы: действия, экраны, окна | `openCourseLesson`, `submitCourseQuizChoice`, `selectCourseMatchTerm`, `renderCourseFoldersView`, `renderCourseFolderView`, `renderCourseLessonEditView`, `renderCourseLessonView`, `saveCourseLesson`, `saveCourseTask` |
| `§js-flashcards-study-view` | Экран изучения карточек (с v195 один режим — «Карточки») | `renderFlashcardModeToolbar` (шапка: «↺ Начать заново», «⏱ Автооткрытие», «2×», «⏳» и его панель), `getFlashcardTextLengthClass` (мельче длинный текст в альбомной), `renderFlashcardModeComplete` («Карточки пройдены»), `renderFlashcardStudyView` |
| `§js-stats-profile` | Статистика, экспорт папки в JSON, список папок, профиль | `renderStatsView`, `shareFolder`, `renderFoldersView`, `renderProfileView` |
| `§js-texts-view` | **Экран «Материалы»** (список материалов папки) | `renderTextsView` |
| `§js-chooser` | Экран материала (выбор режима), шапка термина | `renderChooserView`, `navigateChooser`, `getTermNavHeader` |
| `§js-practice-focus` | Фокус в практике | `getPracticeFocusTargets`, `getPracticeFocusSpan`, `advancePracticeFocus`, `focusNextPracticeWord` |
| `§js-practice-dot` | Круг фокуса на полотне практики (v192) | `togglePracticeDot`, `renderPracticeDot`, `renderPracticeDotSizeRow`, `setPracticeDotSize`, `commitPracticeDotSize`, `practiceDotPointerDown/Move/Up`, `loadPracticeDot` |
| `§js-dock-drag` | Кнопки дока практики тянутся зажатием (v200) | `practiceDockPointerDown/Move/Up`, `liftPracticeDockButton`, `getDockButtonAttrs`, `getPracticeDockLayoutKey`, `getPracticeDockSafeRect`, `practiceDockClickCapture`, `renderPracticeDockResetRow`, `resetPracticeDockOffsets`, `loadPracticeDockOffsets` |
| `§js-flashcard-dot` | Круглая «Дальше» «Карточек» тянется (v194) | `renderFlashcardDot`, `flashcardDotPointerDown`, `finishFlashcardDotGesture`, `flashcardDotClick`, `loadFlashcardDot`, `saveFlashcardDot` |
| `§js-practice-lines` | Строка на экране, «Строка по кругу», выделение слов в круге | `getPracticeLines`, `getPracticeLineRange`, `stepPracticeLine`, `practiceCircleStep`, `togglePracticeCircleLine`, `toggleCirclePicking`, `clearCirclePicks` |
| `§js-practice-anchor` | Чтобы текст в практике не скакал | `syncPracticeTextAnchor`, `capturePracticeScrollAnchor`, `restorePracticeScrollAnchor`, `keepFocusedSpanInView` (v174) |
| `§js-hard-words` | Отметка «сложное слово», чип скрытого слова | `toggleHardWord`, `startHardPress`, `renderPracticeHiddenWord` |
| `§js-practice-view` | **Практика и выбор слов** | `renderPracticeView`: режимы `edit` и `practice`, а для остальных — диспетчер |
| `§js-example-linecards` | Пример, карточки по строкам | `renderExampleView`, `buildLineCards`, `renderLineCardsView` |
| `§js-numbers` | Режим «Номера» | `buildNumbersLines`, `renderNumbersView` |
| `§js-audio` | **Озвучка**: хранение, запись, загрузка файла, воспроизведение, плеер (окно, управление, скорость, обновление во время игры, границы блоков, поиск пауз, дорожка под пальцем) | `openAudioDb`, `saveAudioClip`, `startAudioRecording`, `chooseAudioFile`, `getAudioPlayer`, `openAudioPlayer`, `renderAudioPlayer`, `setAudioRateMenu`, `findAudioPauses`, `onAudioTrackPointerDown` |
| `§js-termcard` | Карточка «термин ↔ текст» (размер текста, полноэкранный режим), вопросы к термину | `formatContentForReading`, `setTermCardTextScale`, `enterTermCardFullscreen`, `renderTermCardView`, `saveQuestionEntry`, `renderQuestionsView` |
| `§js-game-quiz` | «Собери текст», тест по материалу, тест по папке | `renderGameView`, `renderQuizView`, `selectQuizOption`, `renderFolderQuizView` |
| `§js-game-setup` | Окно запуска игр, перенос материалов в модуль, логика теста по папке | `openGameSetup`, `startGameWithSelected`, `showTransferTermsModal`, `transferSelectedTermsToSubfolder`, `startFolderQuiz` |
| `§js-matching` | Запись статистики, «Сопоставление», правка и удаление материала из списка, ход в «Собери текст» | `recordStudyStats`, `startMatchingGame`, `renderMatchingView`, `editTerm`, `deleteTerm`, `selectWord` |
| `§js-flashcards` | Открытие папок, карточки: действия, перенос и движок изучения | `openFolder`, `openFlashcardFolder`, `startFlashcardMode`, `flipFlashcard`, `restartFlashcardFromStart`, «⏱ Автооткрытие» (`startFlashcardAutoAdvance`, `cancelFlashcardAutoAdvance`, `changeFlashcardAutoRevealSeconds`), «2×» (`toggleFlashcardDoubleTap`), `stepFlashcard` |
| `§js-flashcard-front-timer` | «⏳ Таймер карточек»: лицо (v196) и оборот, потом следующая карточка до финиша (v198) | `syncFlashcardFrontTimer` (заводит и гасит таймер видимой стороны; вызывает его `renderFlashcardStudyView` из `§js-flashcards-study-view`), `renderFlashcardFrontTimerButton`, `renderFlashcardFrontTimerPop`, `toggleFlashcardFrontTimer`, `setFlashcardFrontTimerSeconds`, `setFlashcardBackTimerSeconds` |
| `§js-text-nav` | Навигация по текстам | `openSubfolder`, `openText`, `openTermInMode`, `switchStudyModeByHotkey`, `goBack`, `goBackToTexts`, `goBackToChooser` |
| `§js-escape` | Экранирование, переход между материалами | `escapeHtml`, `escapeHtmlAttr`, `navigateToTerm` |
| `§js-description` | Поле описания: автонумерация списков | `handleDescriptionFocus`, `insertNextListNumber`, `renumberListBelow`, `handleDescriptionBeforeInput` |
| `§js-transfer` | Форматы переноса, выбор материалов, копирование | `buildProcessedDescriptionExport`, `buildProcessedFolderExport`, `parseProcessedFolderImport`, `parseProcessedDescriptionImport`, `parseCombinedMaterialImport`, `copyPlainTextToClipboard`, `toggleTextSelection`, `copySelectedMaterials` |
| `§js-modals-open` | Вставка в поля, открытие окон, картинки | `handleTitleFieldPaste`, `handleDescriptionPaste`, `handleFolderNamePaste`, `showFolderModal`, `showTextModal`, `handleImageUpload` |
| `§js-flashcard-import` | Загрузка списка карточек: текст, .xlsx, .docx, .csv; перенос карточек | `FLASHCARD_IMPORT_TEMPLATE`, `parseFlashcardBulkImport`, `readZipTextEntries`, `inflateZipEntry`, `xlsxToPlainText`, `docxToPlainText`, `csvToPlainText`, `applyFlashcardImport` |
| `§js-modals-close` | Закрытие окон, Escape, Cmd+Shift в окне материала | `closeModal`, `handleEscapeAction`, `saveTextAndSelectWords`, `runModalShortcut` |
| `§js-save` | Сохранение из окон, загрузка списка материалов, порядок и удаление папок | `saveFolder`, `saveFlashcard`, `saveText`, `processBulkImport`, `moveFolder`, `deleteFolder` |
| `§js-edit-words` | Выбор слов: отметка, скрытие, вопросы к словам | `toggleMark`, `applyBatchHide`, `selectAllPendingWords`, `showBatchHintModal`, `saveCurrentWordHint`, `finishBatchHint`, `saveHint` |
| `§js-reveal` | Практика: раскрытие и подсказки | `getActivePracticeTargetIndex`, `revealNextHintLetter`, `revealWord`, `toggleAllWordsReveal`, `resetReveal`, `setPracticeTextScale`, `clearMarks` |
| `§js-startup` | Запуск: тема и масштаб, **диспетчер клавиатуры**, `loadData()` | безымянный обработчик `keydown` ([docs/input.md](docs/input.md)) |

---

## 4. Экраны и режимы

`state.view` выбирает функцию отрисовки в `renderScreen()` (`§js-render`). Полная карта — экран, слова пользователя, функция, стили, `dev.open` — [docs/screens.md](docs/screens.md):

| `view` | Функция | Что это |
|---|---|---|
| `home` | `renderHomeView` | Главная: приветствие, достижения, быстрый доступ |
| `learning` | `renderLearningHubView` | «Обучение»: выбор ветки — тексты, карточки, курсы |
| `stats` | `renderStatsView` | «Прогресс» |
| `profile` | `renderProfileView` | Профиль, тема |
| `shared` | `renderSharedView` | «База знаний» — заготовка; сюда ведёт одна карточка на главной |
| `folders` | `renderFoldersView` | Папки текстов |
| `texts` | `renderTextsView` | Материалы папки или модуля; при `folderQuizMode` или `matchingMode` — игра по папке |
| `term_chooser` | `renderChooserView` | Экран материала: выбор режима изучения |
| `practice` | `renderPracticeView` | Все режимы материала, кроме «Вписать» |
| `type` | `renderTypeView` | «Вписать» |
| `card_folders` / `card_folder` / `card_study` | `renderFlashcardFoldersView` / `renderFlashcardFolderView` / `renderFlashcardStudyView` | Карточки |
| `course_folders` / `course_folder` / `course_lesson` / `course_lesson_edit` | `renderCourseFoldersView` / `renderCourseFolderView` / `renderCourseLessonView` / `renderCourseLessonEditView` | Курсы |
| `keys`, `keys_edit` | — | Устаревшие значения; `renderScreen` переводит их на `term_chooser` |

### Ветка текстов

```
 home ──setPrimaryView('learning')──► learning ──openLearningBranch('texts')──► folders
   ▲                                                                              │ openFolder(i)
   │ (при запуске сразу — openStartupFolder)                                      ▼
   │                                              ┌─────────────────────────── texts ◄── goBack() из модуля
   │                                              │  openSubfolder(j)           │  ▲
   │                                              ▼                             │  │ goBackToTexts()
   │                                      texts (модуль) ──────openText(vi)─────┤  │
   │                                                                            ▼  │
   │                                                                     term_chooser
   │                                         openTermInMode(i, mode) / клавиши 1–7 │ ▲ goBackToChooser()
   │                                                                               ▼ │
   │                                     practice (mode: edit | practice | game | quiz |
   │                                               linecards | numbers | questions | termcard | example)
   │                                     type     (mode: type)
   │                                     внутри: setMode(m) — панель режимов; ← → — navigateToTerm(±1)
```

- `openText(vi)` принимает индекс **в видимом списке** и переводит его в место хранения через `getTextLocationFromListIndex()`, а заодно запоминает очередь `studyQueue`.
- `openTermInMode(index, mode, practiceSubMode)` — главный вход в режим. Он сбрасывает `revealedWords` и `halfRevealedWords`, фокус и выделение, а также запускает `initGame`, `initQuiz` или `initTypeMode`.
- `setMode(mode)` — смена режима с панели внутри материала. Её нет в `edit` и `practice`: туда и обратно переключают клавиши `1`–`7` и «Назад».
- `navigateToTerm(±1)` — соседний материал в **том же** режиме, по очереди `studyQueue`.
- `setPrimaryView(view)` — вкладки нижней панели. Переход в `learning` или `folders` сбрасывает всю навигацию.

### Режимы материала (`state.mode`)

| `mode` | Название в интерфейсе | Рисует | Подготовка |
|---|---|---|---|
| `edit` | «Выбор» (выделить слова) | `renderPracticeView`, ветка `edit` | — |
| `practice` | «Практика»: полностью скрытые, первая буква, вопросы, «Строка по кругу» — по `practiceMode` (`default`, `firstletter`, `hints`, `circle`) | `renderPracticeView` | — |
| `type` | «Вписать» (`view = 'type'`) | `renderTypeView` | `initTypeMode` → `resetTypeState` |
| `game` | «Собери текст по словам» (на панели — «Игра») | `renderGameView` | `initGame` |
| `quiz` | «Тест»: выбрать верное определение среди других материалов | `renderQuizView` | `initQuiz` |
| `linecards` | «Строки»: первые буквы или слова каждой строки | `renderLineCardsView` | `lineCardFlipped = false` |
| `numbers` | «Номера»: только номера строк, текст открывается по порядку | `renderNumbersView` | `resetNumbersReveal()` |
| `questions` | «Вопросы к термину» | `renderQuestionsView` | `questionsCardFlipped = false` |
| `termcard` | «Карточка»: название ↔ весь текст | `renderTermCardView` | `termCardFlipped = false` |
| `example` | «Пример» | `renderExampleView` | — |

**Панель режимов скопирована девять раз** — в `renderTypeView`, `renderExampleView`, `renderLineCardsView`, `renderNumbersView`, `renderTermCardView`, `renderQuestionsView`, `renderQuizView` и дважды в `renderGameView`: в игре и на экране её завершения. У самой практики (`mode = 'practice'`) панели нет. У каждой копии свой `active`. Кнопки — `.mode-btn` с `onclick="setMode('…')"`; подписи: Выбор, Практика, Вписать, Игра, Тест, Строки, Номера, Вопросы, Карточка, Пример. Найти все копии: `grep -n 'class="mode-toggle"' index.html`.

Копии уже разошлись: в панели `renderExampleView` нет «Вписать» и «Вопросов», в обеих панелях `renderGameView` нет «Вписать». Это не задумано — так получилось при добавлении режимов по одному. В `edit` и `practice` панели нет вовсе.

**Полотно изучения (v163).** `edit` и `practice` (все четыре `practiceMode`) рисуются одним шаблоном в конце `renderPracticeView`: шапка `.study-canvas-header` (вместо `getTermNavHeader`) — ряд значков и название (значки в шапке с v164), текст без карточки в `.container.study-canvas`, кнопки действий — в доке `.practice-dock.study-dock` (что где в доке по режимам и какие числа править — [docs/practice.md](docs/practice.md), «Док практики — что где»). Остальные режимы по-прежнему с `getTermNavHeader` и своей разметкой. Подробно — [docs/practice.md](docs/practice.md), «Полотно изучения».

Подробно о режимах: «Выбор» и практика — [docs/practice.md](docs/practice.md), остальные — [docs/modes.md](docs/modes.md).

---

## 5. Service worker (`sw.js`)

```
install:  caches.open(CACHE) → fillCache
            copyFontsFromOldCache — шрифты переносятся из любого старого кэша
            cache.addAll(APP_ASSETS, cache: 'no-cache') — index.html, fonts.css, manifest, иконки;
                                       всё обязательно, каждый файл сверяется с сервером
            Promise.allSettled(недостающие шрифты) — каждый по отдельности, ошибки не фатальны
          self.skipWaiting()
activate: удалить все кэши ≠ CACHE (в том числе 'zapominalka-voices' — нейроголоса до v138); clients.claim()
fetch:    caches.match(request) || fetch(request)        — «сначала кэш», без обновления в фоне
```

- **Обновление на телефоне.** Браузер сравнивает `sw.js` с прежним; изменился номер — ставится новый кэш, старый удаляется. Новая версия видна после **полного закрытия** приложения: запросы уже открытой страницы продолжают идти из старого кэша.
- **Без смены `CACHE` обновления нет вовсе** — главная причина жалоб «правка не появилась».
- Адрес с параметром (`index.html?v=3`) в кэше не найдётся и пойдёт в сеть — этим пользуются при проверке. Корень `./` тоже не в кэше: ярлык открывает `./index.html` (`start_url`), а адрес папки без интернета не откроется.
- **Файлы приложения при установке запрашиваются с `cache: 'no-cache'`.** GitHub Pages отдаёт их с `Cache-Control: max-age=600`, и обычный запрос в эти десять минут брал копию из HTTP-кэша браузера. Если две версии выходили подряд, новый кэш получал прошлый `index.html`, и правка не появлялась до следующей версии — это воспроизведено на копии приложения. Теперь каждый файл сверяется с сервером; неизменившийся сервер подтверждает ответом 304 без тела. Шрифты по-прежнему берутся обычным запросом: их содержимое не меняется никогда. **Не убирайте `cache: 'no-cache'`** при правке `fillCache`.
- Добавляете файл, без которого приложение не работает, — впишите его в `APP_ASSETS`.
- **Кэш `zapominalka-voices` удаляется.** До v138 в нём жили скачанные нейроголоса (по 60 МБ), и `activate` его не трогал. Теперь он удаляется вместе со старыми кэшами — место на телефоне освобождается при первом обновлении.

---

## 6. Зависимости

### Внешние

**Нет ни одной**: ни npm, ни CDN, ни шрифтов Google — шрифты лежат рядом. Работает в Safari на iOS (основная цель) и в настольных браузерах.

### Используемые возможности браузера

| API | Где и зачем | Если нет |
|---|---|---|
| `localStorage` | Все данные | Без него приложение не работает |
| Service Worker, Cache Storage | Офлайн | Работает онлайн как обычная страница |
| `requestIdleCallback` | Отложенная запись | `setTimeout(0)` (`scheduleIdleTask`) |
| `visualViewport` | Высота экранной клавиатуры в «Вписать» | Ограничения высоты нет |
| `DecompressionStream('deflate-raw')` | Распаковка .xlsx и .docx | Сообщение об ошибке чтения файла |
| `DOMParser` | XML внутри .xlsx и .docx | — |
| `FileReader` | Картинки в base64, текстовые файлы | — |
| `navigator.clipboard.writeText` | Копирование материалов | Запасной путь через `document.execCommand('copy')` в `copyPlainTextToClipboard` |
| `matchMedia` | Системная тема, `pointer: coarse` (`HAS_TOUCH_INPUT`) | — |
| `Blob`, `URL.createObjectURL` | Экспорт папки в JSON | — |
| `confirm`, `alert`, `prompt` | Подтверждение удаления, сообщения | — |
| `navigator.mediaDevices.getUserMedia`, `MediaRecorder` | Запись своего голоса ко всему тексту (`startAudioRecording`) | Плеер сообщает, что браузер не умеет записывать звук (на iPhone нужна iOS 14.3+) |
| IndexedDB | Хранение голосовых записей (`openAudioDb`) | Запись не сохранится — окно покажет ошибку |
| `HTMLAudioElement` | Воспроизведение, пауза, перемотка (`currentTime`) и скорость (`playbackRate`) в `audioPlayerEl`; пробник длительности | — |
| `OfflineAudioContext.decodeAudioData` | Поиск пауз для границ блоков (`findAudioPauses`) | Плеер сообщает, что разобрать звук не вышло; границы ставятся вручную или на слух |
| Pointer Events, `setPointerCapture` | Перемотка и перетаскивание границ на дорожке плеера | Остаются нажатие на блок, кнопки ±5 с, ±0,5 с и «Сюда» |
| `navigator.storage.persist` | Просьба не вычищать базу звука | Звук живёт по обычным правилам браузера |
| `<input type="file">`, `File.arrayBuffer` | Загрузка готового аудиофайла (`chooseAudioFile`, `onAudioFileChosen`) | Звук можно только записать с микрофона |

### Внутренние: на чём держится всё остальное

```
ensureTextStudyData ◄── почти любое обращение к материалу
getCurrentFolder ◄── getTopFolder ◄── state.currentFolder / currentSubfolder
content.split(/(\s+)/) ◄── все индексы: отрисовка, выбор, практика, «Вписать», перенос, ремонт
saveData ──► flushSaveData ──► normalize*Tree ──► localStorage
render ──► renderScreen ──► render*View ──► setAppHtml ──► patchChildNodes
getHiddenWordGroups / getHiddenWordGroupByIndex ◄── renderGroupsMemo (только внутри render)
escapeHtml / escapeHtmlAttr ◄── вся пользовательская строка в разметке
getStudyNavigationMeta / navigateToTerm ◄── studyQueue ◄── openText ◄── textsViewEntriesCache ◄── renderTextsView
```

Цепочки, которые проще всего порвать:

- `renderTextsView` → `textsViewEntriesCache` → `openText(vi)`, свайп, перетаскивание, `toggleAttention(vi)`, выбор материалов. Индекс `vi` относится к **видимому** списку, а не к массиву папки.
- `getRenderableHiddenIndices` зависит от `state.view`, `state.mode` и `state.practiceMode` (в «Строке по кругу» — только строку на экране): в режиме вопросов участники группы скрыты за ведущим словом.
- `typeWordMatches` ← `normalizeTypeWord` ← `convertKeyboardLayout`: меняя нормализацию, проверьте обе раскладки.

---

## 7. Известные риски и долги

- **Не везде экранирование.** `${text.title}` вставляется в разметку как есть в `renderTextsView`, `renderChooserView` и `getTermNavHeader`, `${t.title}` — в окне запуска игр (`openGameSetup`) и в `renderMatchingView`, `${text.example}` — в `renderExampleView`. Данные свои, но угловая скобка в названии сломает вёрстку. Кроме того, `escapeHtml` не экранирует кавычки — для атрибутов есть `escapeHtmlAttr`.
- **Картинки в `localStorage`.** Около 5 МБ на всё; если станет тесно — переносить картинки в IndexedDB.
- **Дублирование стилей** — 19 селекторов объявлены дважды (§3).
- **Анимация появления и `position: fixed` внутри (исправлено в v187).** Заливка `animation-fill-mode: both` оставляет на блоке `transform` (даже `transform: none` в кадре Chrome хранит как `matrix(1, 0, 0, 1, 0, 0)`), и блок становится опорой для `fixed`-потомков: так стрелки ‹ › «Теста» (`.term-nav-inline` внутри `.quiz-area`) стояли по низу блока, под полоской «домой». У `.quiz-area` теперь заливка `backwards`. Правило: если внутри анимированного блока есть `fixed`-элемент — заливка `backwards`, не `both`/`forwards`. Проверка — `dev.open('quiz')`, `await dev.check()`.
- **Панель режимов в девяти копиях**, и они уже разошлись (§4).
- **Устаревшие комментарии.** Например, у `getTokenLineNumbers` написано «те же номера», хотя номеров на чипах больше нет. Комментарий — подсказка, а не истина; сверяйтесь с кодом.
- **Плеер озвучки на настоящем iPhone не проверялся.** В браузере Claude (ширина 390 и 375) проверены: игра, пауза, ±5 с, блоки вперёд-назад, перемотка нажатием и ведением по дорожке, переход по блоку из списка, продолжение с запомненного места, конец звука, закрытие при игре и на паузе, v141: окна «Озвучка» и кнопок «🔊 N» нет, карточка «Озвучка» и кнопка в шапке открывают плеер;
  - без звука — загрузка файла (и «не звук» — сообщение, звук не тронут), запись с подменённым микрофоном (панель записи, «Стоп» сохраняет, закрытие плеера посреди записи сохраняет и выключает микрофон, отказ в микрофоне — сообщение), замена и удаление звука, звук к пунктам — «Пункты по порядку» и удаление;
  - скорость (v140: список открывается, выбор меняет скорость и посреди игры — на 0,75× за 2 с проходит 1,5 с записи, нажатие мимо закрывает список и срабатывает само, `Escape` сперва закрывает список, слушатель на документе снимается при любом закрытии, список целиком виден в окне), перетаскивание границ и отмена жеста, ±0,5 с, «Сюда», разметка на слух и её отмена, поиск пауз (на озвучке «Милены» с паузами 0,9 с — границы за 0,15–0,2 с до первого слова), сохранение после перезагрузки, клавиши, материал из одной строки, звук только к пунктам.
  - Не проверены: перетаскивание пальцем на iOS (`touch-action: pan-y`, `pointercancel`), перемотка до первого `play()` в Safari, `decodeAudioData` и память на длинном MP3 на iPhone, звук после закрытия плеера при выключенном экране.
- **Загрузка аудиофайла на настоящем iPhone не проверялась.** В браузере Claude проверены выбор файла (подменой `input.files`), отказ на «не звук», звук ко всему тексту и к пунктам, «Слушать весь текст», «Номера», удаление вместе с материалом. Не проверены: какой выбор показывает iPhone на `accept="audio/*,…"` (ожидаются «Файлы»), читает ли Safari длительность до нажатия «Слушать» (если нет — файл примется без длительности) и как ведут себя большие файлы.
- **Тестов нет.** Проверка — в браузере ([docs/workflow.md](docs/workflow.md), [docs/performance.md](docs/performance.md)).
- **Ничего не проверено на настоящем iPhone**, кроме того, что пользователь видел сам: все проверки — во встроенном браузере Claude на ширине 320–1280 px, включая альбомную.
- **Выкладка GitHub Pages может сорваться** на стороне GitHub (v159: тайм-аут шага Deploy, затем очередь из-за сбоя Actions). Порядок проверки — CLAUDE.md, «Обязательное при каждой правке».

---

## 8. Последние версии

Что менялось недавно — чтобы сразу понимать, откуда взялись свежие куски кода и где они описаны. Полная история — `git log`; версия — первая строка `sw.js` в коммите.

| Версия | Дата | Что изменилось | Где описано |
|---|---|---|---|
| v200 | 2026-12-04 | Практика: любую кнопку нижней панели («Показать все слова», «Открыть слово», «Фокус на следующем слове», ‹ ›) зажимают на 0,45 с и перетаскивают в любое место экрана, по просьбе пользователя; сдвиг `translate` в разметке, по раскладке, `localStorage 'practiceDockOffsets'`, сброс «↺ На место» в «Aa» | [docs/practice.md](docs/practice.md), [docs/data.md](docs/data.md) |
| v199 | 2026-12-03 | Скорость: вход в длинный текст на треть дешевле, «Вписать» с открытой клавиатурой — 1 мс на слово вместо 9: `@property … inherits: false` для `--dock-space`, `--text-anchor-top`, `--type-*` (`§css-base`); `--dock-space` — в разметке контейнера (`getDockSpaceStyle`), ограничение «Вписать» — в разметке (`getTypeShellClamp`, `getTypeDisplayClamp`, `emulateTypeClampScroll`); поведение то же — сверено на 4 000 шагов | [docs/performance.md](docs/performance.md), [docs/rendering.md](docs/rendering.md) |
| v186 | 2026-11-29 | Нижняя панель вкладок и круглая «+» в «Материалах» — над полоской «домой» (`--safe-bottom`); на компьютере отступы прежние. `dev.check`: проверка ориентации окна, ряды с прокруткой вбок | [docs/design.md](docs/design.md), [docs/workflow.md](docs/workflow.md) |
| v191 | 2026-12-02 | Практика: прокрутка за фокусом сразу и в том же кадре (`keepFocusedSpanInView` без `smooth`, `scrollToFocusedWord` без `requestAnimationFrame`) — на iPhone экран больше не уезжает к концу текста; во всём термине кнопки как в круге: главная — `focusPrimaryButton` «Фокус на следующем слове», «Показать все слова» — в ряду помощи (`revealAllRowButton`) | [docs/practice.md](docs/practice.md), [docs/rendering.md](docs/rendering.md) |
| v198 | 2026-12-02 | «Карточки»: «⏳ Таймер» листает сам до финиша — после лица оборот виден заданные 2/3/5/7/10 с, потом следующая карточка; «Выкл» в панели останавливает в любой момент; на кнопке «⏳N+M»; ключ `flashcardFrontTimer` получил `backSeconds` | [docs/flashcards.md](docs/flashcards.md), [docs/data.md](docs/data.md) |
| v197 | 2026-12-02 | Документация для быстрого входа: `dev/map.sh` — живая карта кода (метки, функции области, где функция, поля `state`), `dev/doc-check.sh` — сверка документов с кодом; «Скелет программы за минуту» в CLAUDE.md; исправлены устаревшие строки (режимы карточек, убранные в v195, число строк и ключей); в коде — возвращена метка `§js-defaults`, блок `§js-flashcard-front-timer` вынесен из середины `§js-flashcards` (поведение не менялось) | [CLAUDE.md](CLAUDE.md), [docs/workflow.md](docs/workflow.md) |
| v196 | 2026-12-02 | «Карточки»: «⏳ Таймер лицевой стороны» в верхнем ряду — панель «Вкл/Выкл» и 1–5 с; лицо видно N с, потом карточка переворачивается сама; ключ `flashcardFrontTimer` | [docs/flashcards.md](docs/flashcards.md), [docs/data.md](docs/data.md) |
| v195 | 2026-12-02 | Флеш-карточки: по просьбе пользователя остались только «Карточки» — убраны таймер ответа и «Форматы» в папке («Заучивание», «Письмо», «Тест», «Подбор», «Просмотр карточек») вместе с экранами, движком, стилями и `flashcardSessionConfig`; чужой `mode` в `renderFlashcardStudyView` — назад в папку; конец занятия — «Карточки пройдены» | [docs/flashcards.md](docs/flashcards.md) |
| v194 | 2026-12-02 | «Карточки» в книжной: круглую «Дальше» можно перетащить в любое место экрана, по просьбе пользователя (`§js-flashcard-dot`, общий жест с кругом фокуса, `state.flashcardDot`, `localStorage 'flashcardDot'`); нажатие — по-прежнему `stepFlashcard(1)`; кружок выше рядов кнопок (`z-index: 3`) | [docs/flashcards.md](docs/flashcards.md), [docs/data.md](docs/data.md) |
| v193 | 2026-12-02 | Круг фокуса: размер — вторым ползунком в панели «Aa» шапки (`renderPracticeDotSizeRow`, подпись в см), по просьбе пользователя; ручка на краю круга и щипок убраны, жест — только нажатие и перенос; `.study-size-pop` — обёртка над рядами ползунков | [docs/practice.md](docs/practice.md) |
| v192 | 2026-12-02 | Круг фокуса в практике (по просьбе пользователя, образец — круглая «Дальше» «Карточек»): значок ◎ в шапке, зелёный круг `.practice-dot` = «Фокус на следующем слове»; перетаскивание, размер ручкой или щипком, `localStorage 'practiceDot'`; восемь значков шапки в книжной — по 36px | [docs/practice.md](docs/practice.md), [docs/data.md](docs/data.md) |
| v190 | 2026-12-02 | «Карточки» в книжной: круглая зелёная «Дальше» по центру под словом (`.flashcard-center-next-btn` → `stepFlashcard(1)`, с «2×» и «⏱»); длинный текст держится выше неё | [docs/flashcards.md](docs/flashcards.md), [docs/design.md](docs/design.md) |
| v189 | 2026-12-01 | «Карточки» в книжной: верх экрана не «размыт» — под рядом значков убраны зелёные свечения фона тёмной темы (`body:has(.flashcard-flip-shell)` — ровный `--bg-secondary`), значки ярче (`--text-secondary`) | [docs/flashcards.md](docs/flashcards.md) |
| v188 | 2026-12-01 | «Карточки»: режим «2× Двойной тап» рядом с «⏱» — «Дальше» сначала открывает оборот, второе «Дальше» листает; с автооткрытием взаимоисключающие | [docs/flashcards.md](docs/flashcards.md), [docs/data.md](docs/data.md) |
| v187 | 2026-11-29 | Стрелки ‹ › «Теста» — над полоской «домой»: у `.quiz-area` заливка анимации `backwards`, без остаточного `transform` | ARCHITECTURE §7, [docs/design.md](docs/design.md) |
| v185 | 2026-11-29 | Документация для быстрой ориентации: метки `§css-…` / `§js-…` в `index.html` вместо номеров строк, карта экранов, общий облик, типичные просьбы; папка `dev/` (сервер, тестовые данные, проверки, версия, выкладка) | [docs/screens.md](docs/screens.md), [docs/design.md](docs/design.md), [docs/requests.md](docs/requests.md), [docs/workflow.md](docs/workflow.md) |
| v184 | 2026-11-29 | «Карточки» в книжной: карточка сплошная на весь экран, без панели вкладок; сверху значки ← ↺ ⏱ ☆ ✎ без подписей, под ними название и номер, внизу «Открыть · Назад · Дальше» | [flashcards.md](docs/flashcards.md) |
| v183 | 2026-11-29 | «⏱ Автооткрытие»: значение 0,7 с (0,5 → 0,7 → 1 …) | [flashcards.md](docs/flashcards.md) |
| v182 | 2026-11-29 | «⏱ Автооткрытие» в режиме «Карточки»: «Дальше» открывает оборот и через N секунд листает; ключ `flashcardAutoReveal` | [flashcards.md](docs/flashcards.md), [data.md](docs/data.md) |
| v181 | 2026-11-29 | Шапки экранов снова ниже часов в книжной: всё у верхнего края — с `var(--safe-top)` | §3 «Стили», [workflow.md](docs/workflow.md) |
| v180 | 2026-11-29 | Карточки в альбомной: карточка на весь экран, кнопки поверх неё (`.flashcard-flip-shell`, `getFlashcardTextLengthClass`) | [flashcards.md](docs/flashcards.md) |
| v179 | 2026-11-29 | Альбомная ориентация: `viewport-fit=cover`, `--safe-*`, `manifest` `orientation: any`, общий альбомный блок в конце стилей, панель вкладок слева | §3 «Стили», [practice.md](docs/practice.md) |
| v175–v178 | 2026-11-26…27 | Карточки: «Открыть · Назад · Дальше» в одну строку; подвид «Суперсложные» | [flashcards.md](docs/flashcards.md) |
| v174 | 2026-11-23 | Слово под фокусом не уходит за край экрана (`keepFocusedSpanInView`) | [rendering.md](docs/rendering.md) |
| v169–v173 | 2026-11-22 | Док практики и «Строка по кругу»: зазоры, стрелки ‹ ›, без подписи между стрелками; текст при фокусе не скачет (v172) | [practice.md](docs/practice.md), «Док практики» |
| v168 | 2026-11-22 | Первое касание после входа в режим в 4–5 раз дешевле (`#app.no-entry-anim` перечисляет классы) | [performance.md](docs/performance.md) |
| v163–v167 | 2026-11-21…22 | Полотно изучения: текст во весь экран, значки в шапке, док `.study-dock`; в круге фокус — главная кнопка | [practice.md](docs/practice.md), «Полотно изучения» |
