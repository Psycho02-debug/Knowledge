# Карта экранов

> **Когда читать:** первым делом при любой просьбе про то, что пользователь видит. Одна строка — один экран: как его называет пользователь, что это в коде, какая функция рисует, где стили, как открыть для проверки и где подробности.  
> **Версия:** v192 (2026-12-02).  
> **Связано:** [design.md](design.md) — общий облик и образцы экранов, [requests.md](requests.md) — что делать с типичными просьбами · наверх: [CLAUDE.md](../CLAUDE.md)

## Как пользоваться

- **Найти код.** Функция — `grep -n "function renderX(" index.html`. Метка стилей или области скрипта — `grep -n "§css-flashcards-study" index.html` (метки `§…` — комментарии в `index.html`, их список — ниже, «Все метки»).
- **Открыть для проверки.** `dev.open('ключ')` из [dev/fixtures.js](../dev/fixtures.js): засеет тестовые данные и откроет экран. Как подключить — [workflow.md](workflow.md), «Проверка в браузере».
- **Слова пользователя.** «Термин» и «материал» — одно и то же: запись в папке текстов. Не уверены, какой экран имеется в виду, — спросите.

## Вкладки и оболочка

Экраны вкладок рисуются в оболочку `renderShell(content, activeView, extraClass)`: `.app-shell` + шапка `.app-toolbar` + нижняя панель `.tabbar` (`renderBottomNav`). Образец — [design.md](design.md), «Оболочка вкладок».

| Пользователь говорит | `state.view` | Рисует | Стили | `dev.open` | Подробно |
|---|---|---|---|---|---|
| «главная» | `home` | `renderHomeView` | `§css-home`, `§css-app-shell` | `home` | [flashcards.md](flashcards.md), «Статистика, главная, профиль» |
| «обучение», выбор «Тексты / Карточки / Курсы» | `learning` | `renderLearningHubView` | `§css-learning-hub` | `learning` | там же |
| «прогресс», «статистика» | `stats` | `renderStatsView` | `§css-app-shell` (`.progress-*`) | `stats` | там же |
| «профиль» | `profile` | `renderProfileView` | `§css-app-shell` | `profile` | там же |
| «база знаний» (заготовка) | `shared` | `renderSharedView` | — | `shared` | — |
| «нижняя панель», «вкладки», «плюс внизу» | — | `renderBottomNav`, `handlePrimaryCreateAction` | `§css-tabbar` | любой экран вкладок | — |

## Тексты (материалы)

| Пользователь говорит | Код | Рисует | Стили | `dev.open` | Подробно |
|---|---|---|---|---|---|
| «папки», «список папок» | `view = 'folders'` | `renderFoldersView` | `§css-folders` | `folders` | [transfer.md](transfer.md) |
| «материалы», «список терминов», «папка» (внутри) | `view = 'texts'` | `renderTextsView` (не патчится — пересобирается) | `§css-texts-list`, `§css-term-card`, `§css-search` | `texts` | [transfer.md](transfer.md), «Список материалов» |
| «меню термина», «экран выбора режима» | `view = 'term_chooser'` | `renderChooserView` | `§css-chooser` | `chooser` | [ARCHITECTURE.md](../ARCHITECTURE.md), §4 |
| «выбор», «выделить слова» | `view = 'practice'`, `mode = 'edit'` | `renderPracticeView` | `§css-study-canvas`, `§css-words`, `§css-edit-landscape` | `edit` | [practice.md](practice.md), «Выбор и скрытие слов» |
| «практика», «скрытые слова» | `mode = 'practice'`, `practiceMode = 'default'` | `renderPracticeView` | `§css-study-canvas`, `§css-words`, `§css-practice` | `practice` | [practice.md](practice.md), «Практика» |
| «первая буква» | `practiceMode = 'firstletter'` | то же | то же | `firstletter` | то же |
| «вопросы к словам», «подсказки» | `practiceMode = 'hints'` | то же | + `§css-hints` | `hints` | то же |
| «строка по кругу», «изучение терминов по строкам», «изучение терминов» | `practiceMode = 'circle'` (`isPracticeCircleMode()`) | то же | `§css-study-canvas`, `§css-study-canvas-landscape` | `circle` | [practice.md](practice.md), «Строка по кругу» |
| «кнопки внизу», «нижняя панель» на практике или в выборе | док `.practice-dock.study-dock` | `renderPracticeView` | `§css-study-canvas`, `§css-practice` | `circle`, `edit` | [practice.md](practice.md), «Док практики» |
| «круг», «круг фокуса» на практике | `.practice-dot`, значок `.study-tool-dot` | `renderPracticeDot`, `§js-practice-dot` | `§css-study-canvas` | `practice`, `circle` | [practice.md](practice.md), «Круг фокуса» |
| «значки сверху» на практике | `.study-canvas-header`, ряд `.study-tools` | то же | `§css-study-canvas` | `circle` | [practice.md](practice.md), «Полотно изучения» |
| «вписать» | `view = 'type'` | `renderTypeView` | `§css-type-copy` (побеждает) и `§css-type` | `type` | [modes.md](modes.md), «Вписать» |
| «номера», «только номера строк» | `mode = 'numbers'` | `renderNumbersView` | `§css-numbers` | `numbers` | [modes.md](modes.md) |
| «тест» (по одному материалу) | `mode = 'quiz'` | `renderQuizView` | `§css-quiz` | `quiz` | [modes.md](modes.md) |
| «карточка», «карточка термина» (не флеш-карточки!) | `mode = 'termcard'` | `renderTermCardView` | `§css-termcard` | `termcard` | [modes.md](modes.md) |
| «карточка по строкам», «строки» на панели (не «строка по кругу») | `mode = 'linecards'` | `renderLineCardsView` | `§css-linecards` | `linecards` | [modes.md](modes.md) |
| «вопросы к термину» | `mode = 'questions'` | `renderQuestionsView` | `§css-linecards` | `questions` | [modes.md](modes.md) |
| «игра», «собери текст по словам / по строкам» | `mode = 'game'`, `state.gameByLines` | `renderGameView` | `§css-game` | `game-words`, `game-lines` | [modes.md](modes.md) |
| «пример» | `mode = 'example'` | `renderExampleView` | — | `example` | [modes.md](modes.md) |
| «озвучка», «плеер» | окно `audioPlayerModal` | `openAudioPlayer`, `renderAudioPlayer` | `§css-audio` | `audio` | [audio.md](audio.md) |
| «тест по папке» | `view = 'texts'`, `folderQuizMode` | `renderFolderQuizView` | `§css-quiz` | `folder-quiz` | [modes.md](modes.md) |
| «сопоставление» | `view = 'texts'`, `matchingMode` | `renderMatchingView` | `§css-matching` | `matching` | [modes.md](modes.md) |
| «панель режимов» (Выбор · Практика · Игра …) | `.mode-toggle` — **скопирована девять раз** | в каждом `render…View` | `§css-mode-toggle` | `edit`, `quiz` | [ARCHITECTURE.md](../ARCHITECTURE.md), §4 |
| «шапка термина», «стрелки между терминами» | `getTermNavHeader(text)` | общая для режимов, кроме практики | `§css-term-header` | `quiz`, `numbers` | [ARCHITECTURE.md](../ARCHITECTURE.md), §4 |

Карточки экрана выбора режима и их `onclick` — `grep -n "chooser-card-title" index.html`. Режим открывается `openTermInMode(i, mode, practiceMode)`; `i` — индекс в папке (`state.currentText`), не в видимом списке.

## Флеш-карточки

«Карточки» без уточнения — почти всегда флеш-карточки, а не «Карточка термина» (`mode = 'termcard'`). Изучение — `view = 'card_study'`, вид занятия — `state.flashcardStudyState.mode`.

| Пользователь говорит | Код | Рисует | Стили | `dev.open` | Подробно |
|---|---|---|---|---|---|
| «папки карточек» | `view = 'card_folders'` | `renderFlashcardFoldersView` | `§css-learning-hub` | `card-folders` | [flashcards.md](flashcards.md) |
| «папка карточек», «список карточек» | `view = 'card_folder'` | `renderFlashcardFolderView` | `§css-flashcards` | `card-folder` | [flashcards.md](flashcards.md), «Папка» |
| «карточки», «изучение карточек», «переворот», «автооткрытие», «двойной тап» | `mode = 'flashcards'` | `renderFlashcardStudyView` | `§css-flashcards-study`, в книжной `§css-flashcards-portrait`, на боку `§css-flashcards-landscape` | `cards` | [flashcards.md](flashcards.md), «Режим «Карточки»» |
| «только сложные», «суперсложные» | то же, `onlyHard = true / 'super'` | то же | то же | `cards-hard`, `cards-super` | там же |
| «просмотр» | `mode = 'browse'` | `renderFlashcardBrowseBody` | `§css-flashcards-study` | `cards-browse` | [flashcards.md](flashcards.md), «Другие режимы» |
| «заучивание» | `mode = 'learn'` | `renderFlashcardLearnBody` | то же | `cards-learn` | там же |
| «письмо» | `mode = 'write'` | `renderFlashcardWriteBody` | то же | `cards-write` | там же |
| «тест» (по карточкам) | `mode = 'test'` | `renderFlashcardTestBody` | то же | `cards-test` | там же |
| «подбор» | `mode = 'match'` | `renderFlashcardMatchBody` | `§css-matching` | `cards-match` | там же |
| экран «завершено» | `study.completed` | `renderFlashcardModeComplete` | `§css-flashcards-study` | `cards` → пролистать до конца | там же |

## Курсы

| Пользователь говорит | `state.view` | Рисует | Стили | `dev.open` | Подробно |
|---|---|---|---|---|---|
| «курсы» | `course_folders` | `renderCourseFoldersView` | `§css-courses` | `course-folders` | [flashcards.md](flashcards.md), «Курсы» |
| «курс», «дорожка уроков» | `course_folder` | `renderCourseFolderView` | `§css-courses` | `course-folder` | там же |
| «урок» | `course_lesson` | `renderCourseLessonView` | `§css-courses` | `course-lesson` | там же |
| «правка урока» | `course_lesson_edit` | `renderCourseLessonEditView` | `§css-courses` | `course-lesson-edit` | там же |

## Окна (14)

Лежат статичной разметкой вне `#app`, открытое — `.modal.show`, закрывает `closeModal(id)`. Стили — `§css-buttons-modals`, поля карточки — `§css-card-fields`. Подробно — [input.md](input.md), «Модальные окна».

| Окно | Что это | Открывает |
|---|---|---|
| `folderModal` | папка, модуль, папка карточек, курс | `showFolderModal`, `showSubfolderModal`, `showCourseFolderModal` |
| `textModal` | материал: название и текст | `showTextModal`, `showEditTextModal`, `editTerm` |
| `bulkImportModal` | загрузка списка материалов | `showBulkImportModal` |
| `questionModal` | вопрос к термину | `showQuestionModal`, `showEditQuestionModal` |
| `learningCreateModal` | «+» внизу: что создать | `showLearningCreateModal` |
| `flashcardModal` | карточка: стороны, (2)(3)(4), ⇅ | `showFlashcardModal`, `showEditFlashcardModal` |
| `flashcardImportModal` | загрузка списка карточек (.xlsx, .docx, .csv, текст) | `showFlashcardImportModal` |
| `courseLessonModal`, `courseTaskModal` | урок, задание курса | `showCourseLessonModal`, `showCourseTaskModal` (и `showEdit…`) |
| `gameSetupModal` | запуск игр по папке | `openGameSetup` |
| `transferTermsModal` | перенос материалов в модуль | `showTransferTermsModal` |
| `audioPlayerModal` | плеер озвучки (содержимое рисует `renderAudioPlayer`) | `openAudioPlayer` |
| `hintModal`, `batchHintModal` | подсказка к слову, вопросы к выбранным словам | из «Выбора»; `showBatchHintModal` |

## Все метки

Стили (`/* §css-… */`) — сверху вниз:
`§css-theme` палитры и `--safe-*` · `§css-base` body, `.header`, `.container` · `§css-term-header` · `§css-reduced-motion` · `§css-no-entry-anim` · `§css-folders` · `§css-search` · `§css-texts-list` · `§css-term-card` · `§css-mode-toggle` · `§css-narrow-560` · `§css-practice` · `§css-practice-landscape` · `§css-study-canvas` · `§css-study-canvas-landscape` · `§css-words` · `§css-edit-landscape` · `§css-hints` · `§css-buttons-modals` · `§css-card-fields` · `§css-game` · `§css-quiz` · `§css-type` · `§css-type-copy` · `§css-matching` · `§css-chooser` · `§css-app-shell` · `§css-home` · `§css-learning-hub` · `§css-flashcards` · `§css-flashcards-study` · `§css-termcard` · `§css-linecards` · `§css-audio` · `§css-numbers` · `§css-tabbar` · `§css-narrow` · `§css-courses` · `§css-landscape` (общий альбомный блок) · `§css-flashcards-landscape` · `§css-flashcards-portrait` · `§css-landscape-narrow`.

Скрипт (`// §js-…`) — области по порядку, с ключевыми функциями — [ARCHITECTURE.md](../ARCHITECTURE.md), §3.

Метка стоит **в начале** области; конец — следующая метка. Новая крупная область стилей или скрипта — новая метка `§css-имя — описание` / `§js-имя — описание` и строка здесь или в ARCHITECTURE §3. Повторы меток ловит `dev/check.sh`.
