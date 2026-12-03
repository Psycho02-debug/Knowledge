# Запоминалка слов — основной контекст

Офлайн-PWA для запоминания: тексты со скрытыми словами, флеш-карточки, мини-курсы. Русскоязычное, для одного пользователя, ставится на iPhone с домашнего экрана. Сайт — https://psycho02-debug.github.io/Knowledge/, репозиторий `Psycho02-debug/Knowledge`, ветка `main`.

Файл загружается в каждую сессию: здесь только маршрут и обязательное. Остальное — в документах; **читайте только нужный раздел** и не открывайте весь `index.html` — ищите по метке или имени.

## С чего начать любую просьбу

0. **Где код?** `dev/map.sh` — живая карта `index.html` (метки, строки, описания, ≈9 КБ); `dev/map.sh имяФункции` — где она; `dev/map.sh js-область` — функции области с комментариями; `dev/map.sh -s` — поля `state`. Всегда совпадает с кодом — быстрее и точнее, чем листать документы.
1. **Какой экран?** Слова пользователя → экран, функция, стили, ключ для проверки — [docs/screens.md](docs/screens.md). Не уверены — спросите.
2. **Что за просьба?** Порядок действий для типичных («как на экране X», «не попадаю пальцем», «в книжной», «добавь настройку», «не появилось») — [docs/requests.md](docs/requests.md).
3. **Про вид и удобство** — образцы экранов, размеры, кнопки, ориентации — [docs/design.md](docs/design.md).
4. **Устройство темы** — документ из таблицы ниже, раздел «Правила» в нём.

Частые путаницы: «термин» = «материал» (запись в папке текстов). «Карточки» — почти всегда флеш-карточки (`view = 'card_study'`), а не «Карточка термина» (`mode = 'termcard'`). «Строки» (`linecards`) ≠ «Строка по кругу» (`practiceMode = 'circle'`). «Экран изучения терминов» — полотно практики, образец чистого экрана.

**Сантиметры.** На iPhone 1 см ≈ 60 CSS px (1,5 см ≈ 90 px, 5 мм ≈ 30 px). В ответе — и пиксели, и сантиметры.

## Код в пяти фактах

1. Всё приложение — `index.html` (~23 500 строк, 1,2 МБ): `<style>`, 14 окон статичной разметкой, основной `<script>`. Рядом `sw.js`, `manifest.json`, иконки, `fonts.css` и `fonts/` (не трогать: имя файла и есть содержимое), `dev/` — инструменты проверки. Ни сборки, ни библиотек, ни сети.
2. **Метки вместо номеров строк**: области стилей и скрипта начинаются комментариями `/* §css-… — … */` и `// §js-… — …`. Карта файла — `dev/map.sh`; функции — `grep -n -E "^        (async )?function " index.html`. Номеров строк в документах нет и не пишите их.
3. Скрипт классический, не модуль: функции глобальные, обработчики — строки `onclick="fn()"` в шаблонах. Переименовывая функцию, ищите имя и в шаблонах; модуль или IIFE сломает все `onclick`.
4. Одно состояние `state` (`let`, в `window` его нет). Действие меняет `state` → `render()` → `renderScreen()` → `render*View()` собирает HTML-строку → `setAppHtml()` переносит только отличия (`patchChildNodes`) или пересобирает экран.
5. Данные — в `localStorage` (`wordMemorizer` и ещё одиннадцать маленьких ключей — список в [data.md](docs/data.md)), звук — в IndexedDB; запись отложенная (`saveData()`). Язык интерфейса, комментариев, коммитов и документации — русский.

## Скелет программы за минуту

- **Данные** (`localStorage['wordMemorizer']`, схема — [data.md](docs/data.md)) — три ветки: `folders` — папки → модули (`subfolders`) → материалы `Text` (`title`, `content`, скрытые слова — индексы в `content.split(/(\s+)/)`); `flashcardFolders` — папки → `cards` `{front, back, image, attention, superHard}`; `courseFolders` — курсы → `lessons` → `tasks` (`quiz` / `match`).
- **Экран** — `state.view`: вкладки `home`, `learning`, `stats`, `profile`; тексты `folders` → `texts` («Материалы») → `term_chooser` (меню материала) → `practice` / `type`; карточки `card_folders` → `card_folder` → `card_study`; курсы `course_folders` → `course_folder` → `course_lesson`(`_edit`). Внутри `practice` режим — `state.mode` (`edit` «Выбор», `practice`, `game`, `quiz`, `numbers`, `termcard`, `linecards`, `questions`, `example`), у практики ещё `state.practiceMode` (`default`, `firstletter`, `hints`, `circle`). Ветвление — `renderScreen()` (`§js-render`).
- **Путь материала**: `openText(vi)` → `term_chooser` → `openTermInMode(i, mode, practiceMode)` → `renderPracticeView` (или свой `render…View`). **Путь карточек**: `openFlashcardFolder` → `startFlashcardStudy` → `card_study`, листание `stepFlashcard`, переворот `flipFlashcard`.
- **Что пишется на диск, а что нет**: данные выше — через `saveData()` (отложенно); состояние экрана (`revealedWords`, `flashcardStudyState`, открытые панели) — нет; маленькие настройки — своими ключами `localStorage` (`flashcardAutoReveal`, `flashcardFrontTimer`, … — [data.md](docs/data.md)).

graphify разбирает только документацию (`.md`, `sw.js`, `manifest.json`): им удобно искать по документам, код — `grep` по меткам и именам.

## Какой документ читать

| Задача | Документ |
|---|---|
| Экран по словам пользователя: `view`/`mode`, функция, метки стилей, `dev.open`, окна | [docs/screens.md](docs/screens.md) |
| Типичная просьба → порядок действий; что обновить после правки | [docs/requests.md](docs/requests.md) |
| Облик: палитра, размеры, образцы экранов, кнопки, ориентации | [docs/design.md](docs/design.md) |
| Карта `index.html` по меткам, `sw.js`, зависимости, риски, журнал версий (§8) | [ARCHITECTURE.md](ARCHITECTURE.md) |
| `state`, поля материала, `localStorage`, индексы слов, запись, запуск | [docs/data.md](docs/data.md) |
| Отрисовка и патч DOM, чипы слов, «текст не скачет», анимации, длинные списки | [docs/rendering.md](docs/rendering.md) |
| Клавиши, глобальные слушатели, окна, фокус в поле | [docs/input.md](docs/input.md) |
| «Выбор», практика, фокус, подсказка, сложные слова, «Строка по кругу», полотно и док | [docs/practice.md](docs/practice.md) |
| «Вписать», «Собери текст», «Тест», «Строки», «Номера», «Вопросы», «Карточка», «Пример» | [docs/modes.md](docs/modes.md) |
| Озвучка, плеер, IndexedDB | [docs/audio.md](docs/audio.md) |
| Экран «Материалы», перенос через буфер, загрузка списка | [docs/transfer.md](docs/transfer.md) |
| Флеш-карточки, курсы, статистика, главная, профиль | [docs/flashcards.md](docs/flashcards.md) |
| Батарея, скорость, замеры, сравнение с прошлой версией | [docs/performance.md](docs/performance.md) |
| Команды `dev/` (`map.sh`, `doc-check.sh`, проверка в браузере), стиль кода, рецепты, мёртвый код | [docs/workflow.md](docs/workflow.md) |
| Как функция выглядит для пользователя, таблица клавиш | [README.md](README.md) |

## Обязательное при каждой правке

1. **Проверка до браузера** — `dev/check.sh` (синтаксис скрипта, комментарии стилей, повторы меток).
2. **Проверка в браузере** — `dev/serve.sh <scratchpad>/site [порт]` → `preview_start {name: "pwa-dev"}` → адрес с новым `?v=N` → в странице `dev/fixtures.js`, `dev.safe(…)`, `dev.open('ключ')`, `await dev.check()`, скриншот. Подробно — [workflow.md](docs/workflow.md), «Проверка в браузере». Повторять `serve.sh` после каждой правки.
3. **Изменили `index.html` — `dev/bump.sh`** (версия `CACHE` в `sw.js`). Service worker работает «сначала кэш»: без новой версии телефон покажет старую копию — причина номер один жалоб «правка не появилась». `cache: 'no-cache'` при установке в `sw.js` не убирать. Правка одних `.md` и `dev/` версию не меняет.
4. **Документация** по-русски — по таблице «Что обновить после правки» в [requests.md](docs/requests.md): README для пользователя, документ темы, [screens.md](docs/screens.md) / [design.md](docs/design.md), строка в журнал ARCHITECTURE §8, `Версия:` в шапке изменённого документа. Новая область кода — метка `§…` и строка в ARCHITECTURE §3. Затем **`dev/doc-check.sh`** — должен сказать «Документы сходятся с кодом».
5. **`graphify update .`** в `pwa/`.
6. **Коммит и пуш — без вопросов** (постоянное разрешение для этого репозитория, SSH-ключ `claude-deploy-igra`):
   - автор — только скрытая почта `277745190+Psycho02-debug@users.noreply.github.com` (стоит в `.git/config`; в свежем клоне проверьте `git config user.email`). Репозиторий публичный, личную почту не светить; старую историю без решения пользователя не переписывать;
   - без `--force`; сообщение по-русски — что изменилось для пользователя, в конце строка соавторства, которую задаёт среда;
   - временные файлы (`_baseline.html`, `_test_*`, замеры, звуки) удалить; `graphify-out/` в git не идёт;
   - материалы пользователя живут только в его браузере. Попало в коммит что-то кроме кода, документации и `dev/` (данные, ключи) — остановиться и спросить.
7. **После пуша — `dev/deploy-check.sh`**: ждёт сборку Pages и сверяет версию на сайте. Упало — пустой коммит «Повторная публикация vN», пуш, снова проверка; висит в очереди — https://www.githubstatus.com. Пользователю напомнить: новая версия появится на iPhone после полного закрытия приложения.

Честность: проверки идут во встроенном браузере Claude, на настоящем iPhone ничего не проверялось, пока пользователь не сказал обратного, — так и сообщайте.

## Правила, которые уже нарушали

По строке на правило; почему и как — по ссылке.

- **Индексы слов** — позиции в `content.split(/(\s+)/)` вместе с пробелами; любой код токенизирует ровно так. Новое поле с индексами учите переносу в `remapProcessedTextState`, `repairWordIndexAlignment`, `applyPunctuationSplitToText`. → [data.md](docs/data.md)
- **Индекс материала двух видов**: `state.currentText` — в папке, `openText(vi)` и экран «Материалы» — в видимом списке (`getTextLocationFromListIndex`). → [data.md](docs/data.md)
- **Открытые слова и буквы подсказки** (`revealedWords`, `halfRevealedWords`, `hintLetters`) — состояние экрана, на диск не пишутся. → [data.md](docs/data.md)
- **Форма материала** задаётся только в `ensureTextStudyData()`; поля карточки и папки — в `normalizeFlashcardCard/Folder`, иначе запись их выбросит. → [workflow.md](docs/workflow.md)
- **Не навешивайте слушатели после `render()`** — инлайновый атрибут или один делегированный слушатель при старте; экран «Материалы» поэтому не патчится. → [rendering.md](docs/rendering.md)
- **Рядом с полями ввода условные блоки не вставлять и не убирать** — рисовать всегда и прятать классом, иначе на iPhone закрывается клавиатура. → [rendering.md](docs/rendering.md)
- **Обработчик чипа слова зависит от состояния — меняйте и класс чипа**: патч не сверяет `onclick`. → [rendering.md](docs/rendering.md)
- **Не пишите `el.style` на элемент из разметки экрана** — патч снимает его на каждой перерисовке; значение — в разметку; переменную, которую пишете из кода на контейнер текста, объявляйте ненаследуемой (`@property` в `§css-base`), иначе её запись пересчитывает стили всех потомков. Скорость меряйте в `iframe`: во вкладке встроенного браузера раскладка завышена в разы. → [rendering.md](docs/rendering.md), [performance.md](docs/performance.md)
- **Чипы и строки текста (`.text-line`) вне `render()` не трогать** — неизменённые строки отрисовка не сверяет; текст по строкам собирается только через `withTextLines`. → [rendering.md](docs/rendering.md)
- **`render…View` не меняют `hiddenWords` и `hiddenWordGroups`** (память `renderGroupsMemo`). → [rendering.md](docs/rendering.md)
- **Новый `transition` оживает при патче** — проверьте, не играет ли он на каждое действие. → [rendering.md](docs/rendering.md)
- **Новая анимация появления — класс в правило `#app.no-entry-anim`**: звёздочку туда не возвращать (пересчёт стилей всего экрана на первое касание). → [rendering.md](docs/rendering.md)
- **Кегль полотна — минимум из потолков** (`--size-max × Aa`, `--fit-c` — 28 букв в ряду, `--fit-w`, `--fit-h`); новый потолок — в тот же `min()`, проверка всех пяти масштабов «Aa» и открытого текста. → [practice.md](docs/practice.md)
- **Текст практики не скачет**: кнопки дока гасить `disabled`, а не прятать; плашка 1.7em при шаге строки не меньше 2.0em (на полотне — 1.6em и 1.95em); центрирование текста на каждой отрисовке не возвращать; прокрутка к слову — только если оно ушло за шапку или под док, ровно до края, сразу, без `smooth` и без `requestAnimationFrame` (`keepFocusedSpanInView`); слово под фокусом не делать жирнее и шире. → [rendering.md](docs/rendering.md)
- **Пользовательский текст — через `escapeHtml()`, в атрибуты — `escapeHtmlAttr()`.** → [rendering.md](docs/rendering.md)
- **Каскад появления — только первые 16 элементов и около секунды**: дольше — iPhone теряет нажатия. → [rendering.md](docs/rendering.md)
- **`focus()` поля, `play()` звука, `input.click()` — синхронно внутри жеста**, иначе iOS их не выполнит. → [input.md](docs/input.md), [audio.md](docs/audio.md)
- **Новая клавиша — по порядку проверок диспетчера и в обеих раскладках.** → [input.md](docs/input.md)
- **«Строка по кругу» берёт скрытые слова только из `getRenderableHiddenIndices` и `computePracticeFocusTargets`**; скрывают слова только в «Выборе», своих отметок у режима нет. → [practice.md](docs/practice.md)
- **Число — не обязательно номер пункта**: где важна позиция — `isLineStartListMarker`, скрытое слово фокус не пропускает никогда. → [practice.md](docs/practice.md)
- **Ничего тяжёлого в `localStorage`**: звук — IndexedDB через `saveAudioClip`; удаляя материал, модуль или папку — `forgetTextAudio` / `forgetFolderAudio`. Автоматической озвучки нет (убрана в v138) — возвращать только по просьбе. → [audio.md](docs/audio.md)
- **Безопасные зоны — только `var(--safe-*)`**, не `env(safe-area-inset-*)`; закреплённое у края — с отступом от них, сверху — `var(--safe-top)` и в книжной (v181). Правила на боку — в общий блок `§css-landscape`, только книжные — `@media (orientation: portrait)`. Проверка — `dev.safe()` и `dev.check()`. → [design.md](docs/design.md)
- **Общие классы задевают несколько экранов**: `.flashcard-study-card` — у пяти режимов, `.mode-toggle` скопирован девять раз, 19 селекторов стилей объявлены дважды (побеждает последнее). Раскладку одного экрана — под классом его оболочки. → [design.md](docs/design.md), [ARCHITECTURE.md](ARCHITECTURE.md), §3–4
- **Батарея**: ни `setInterval`, ни бесконечных анимаций, ни `backdrop-filter`, ни `filter` на массовых элементах, ни анимаций `width`/`height`/`top`; `touchmove`, `scroll`, `pointermove` — только на время жеста; в простое — ни одного таймера. → [performance.md](docs/performance.md)
- **Оптимизация обязана давать тот же результат** — сравнение с прошлой версией (`_baseline.html`). → [performance.md](docs/performance.md)
- **Переносимый текст приходит испорченным** — разбор строить на `normalizeImportLineBreaks` и `parseImportTitleLine`. → [transfer.md](docs/transfer.md)
- **Комментарии в коде местами устарели** — сверяйтесь с кодом и правьте устаревший комментарий в месте правки. → [workflow.md](docs/workflow.md)
