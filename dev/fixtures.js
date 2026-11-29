// Тестовые данные и помощники для проверки во встроенном браузере Claude.
// В приложение не подключается и service worker его не кэширует.
// Подключение в javascript_tool (вкладка открыта на localhost):
//   await new Promise(r => { const s = document.createElement('script'); s.src = 'dev/fixtures.js?' + Date.now(); s.onload = r; document.head.append(s); });
//   dev.open('cards');            // любой экран из dev.screens, данные засеются сами
//   dev.safe('portrait');         // безопасные зоны iPhone 15: 'portrait' | 'landscape' | 'off'
//   await dev.check();            // что ушло под вырез / часы и какие надписи обрезаны
//   dev.rect('.flashcard-nav-buttons', '.app-toolbar');   // положение элементов
// Данные пишутся в localStorage вкладки на localhost — в git они не попадают.
(function () {
    const TEXT = [
        '1. Первая строка текста для проверки режимов',
        '2. Вторая строка с несколькими словами подряд',
        '3. Третья строка ещё немного слов для фокуса',
        '4. Четвёртая строка, чтобы был круг и прокрутка'
    ].join('\n');

    // Скрыть каждое n-е слово. Индексы — как везде в приложении: позиции
    // в content.split(/(\s+)/) вместе с пробелами.
    function hiddenEvery(content, n) {
        const tokens = content.split(/(\s+)/);
        let words = 0;
        return tokens.map((t, i) => (/\S/.test(t) && !/^\d+\.$/.test(t) && (words++ % n === 1)) ? i : -1).filter(i => i >= 0);
    }

    function makeText(title, content, extra) {
        return Object.assign({ title, content, hiddenWords: hiddenEvery(content, 3), questions: [] }, extra || {});
    }

    function seed() {
        state.folders = [{
            name: 'Тест',
            subfolders: [],
            texts: [
                makeText('Проверка', TEXT, { questions: ['Что во второй строке?', 'Сколько всего строк?'] }),
                makeText('Апперцепция', 'Зависимость восприятия от прошлого опыта и общего содержания психической деятельности'),
                makeText('Катарсис', 'Очищение и облегчение через сильное переживание'),
                makeText('Эмпатия', 'Осознанное сопереживание эмоциональному состоянию другого человека')
            ]
        }];
        state.currentFolder = 0;
        state.currentSubfolder = null;

        state.flashcardFolders = [normalizeFlashcardFolder({
            name: 'Тест карточки',
            cards: [
                { front: 'Апперцепция', back: 'Зависимость восприятия от прошлого опыта', attention: true },
                { front: 'Катарсис', back: 'Очищение через переживание', attention: true, superHard: true },
                { front: 'Эмпатия', back: 'Сопереживание' },
                { front: 'Фрустрация', back: 'Состояние при невозможности достичь цели', attention: true },
                { front: 'Рефлексия', back: 'Обращение внимания на собственные мысли, переживания и поступки; анализ своего опыта и состояния, позволяющий человеку понять себя и изменить поведение' },
                { front: 'Интроверсия', back: 'Обращённость к внутреннему миру' }
            ]
        })];
        state.currentFlashcardFolder = 0;

        state.courseFolders = [normalizeCourseFolder({
            name: 'Тест курс',
            lessons: [
                {
                    emoji: '📘', title: 'Первый урок', sub: 'Теория и задания',
                    theory: 'Короткая теория урока.\nВторая строка теории.',
                    tasks: [
                        { type: 'quiz', q: 'Что такое эмпатия?', options: ['Сопереживание', 'Очищение', 'Восприятие'], correct: [0], explain: 'Эмпатия — сопереживание.' },
                        { type: 'quiz', q: 'Выберите два верных', options: ['А', 'Б', 'В'], correct: [0, 2] },
                        { type: 'match', q: 'Сопоставьте', pairs: [['Катарсис', 'Очищение'], ['Эмпатия', 'Сопереживание'], ['Фрустрация', 'Неудача']] }
                    ]
                },
                { emoji: '📗', title: 'Второй урок', sub: '', theory: '', tasks: [{ type: 'quiz', q: 'Да?', options: ['Да', 'Нет'], correct: [0] }] }
            ]
        })];
        state.currentCourseFolder = 0;
        saveData();
        dev.seeded = true;
    }

    function term(mode, sub) {
        return () => { state.currentFolder = 0; state.currentSubfolder = null; openTermInMode(0, mode, sub); };
    }
    function cards(mode, onlyHard) {
        return () => { openFlashcardFolder(0); startFlashcardMode(mode, false, onlyHard); render(); };
    }

    // Ключ → как открыть. Значения view/mode и функции — в docs/screens.md.
    const screens = {
        home: () => setPrimaryView('home'),
        learning: () => setPrimaryView('learning'),
        stats: () => setPrimaryView('stats'),
        profile: () => setPrimaryView('profile'),
        shared: () => { state.view = 'shared'; render(); },
        folders: () => openLearningBranch('texts'),
        texts: () => openFolder(0),
        chooser: () => { openFolder(0); openText(0); },
        edit: term('edit'),
        practice: term('practice', 'default'),
        firstletter: term('practice', 'firstletter'),
        hints: term('practice', 'hints'),
        circle: term('practice', 'circle'),
        type: term('type'),
        numbers: term('numbers'),
        quiz: term('quiz'),
        termcard: term('termcard'),
        linecards: term('linecards'),
        questions: term('questions'),
        example: term('example'),
        'game-words': () => { state.currentFolder = 0; state.currentSubfolder = null; openGameMode(0, false); },
        'game-lines': () => { state.currentFolder = 0; state.currentSubfolder = null; openGameMode(0, true); },
        audio: () => { openFolder(0); openText(0); openAudioPlayer(); },
        'folder-quiz': () => { openFolder(0); startFolderQuiz(); },
        matching: () => { openFolder(0); startMatchingGame(); },
        'card-folders': () => openLearningBranch('cards'),
        'card-folder': () => openFlashcardFolder(0),
        cards: cards('flashcards', false),
        'cards-hard': cards('flashcards', true),
        'cards-super': cards('flashcards', 'super'),
        'cards-browse': cards('browse'),
        'cards-learn': cards('learn'),
        'cards-write': cards('write'),
        'cards-test': cards('test'),
        'cards-match': cards('match'),
        'course-folders': () => openLearningBranch('courses'),
        'course-folder': () => openCourseFolder(0),
        'course-lesson': () => { openCourseFolder(0); openCourseLesson(0); },
        'course-lesson-edit': () => { openCourseFolder(0); openCourseLessonEdit(0); }
    };

    function open(key) {
        if (!screens[key]) throw new Error('Нет экрана «' + key + '». Есть: ' + Object.keys(screens).join(', '));
        if (!dev.seeded) seed();
        document.querySelectorAll('.modal.show').forEach(m => m.classList.remove('show'));
        screens[key]();
        return { view: state.view, mode: state.mode, practiceMode: state.practiceMode };
    }

    // Безопасные зоны iPhone 15 (в браузере они всегда 0).
    const SAFE = {
        portrait: { top: 59, right: 0, bottom: 34, left: 0 },
        landscape: { top: 0, right: 59, bottom: 21, left: 59 },
        off: { top: 0, right: 0, bottom: 0, left: 0 }
    };
    function safe(kind) {
        const z = SAFE[kind || 'portrait'];
        const h = document.documentElement.style;
        Object.keys(z).forEach(k => kind === 'off' ? h.removeProperty('--safe-' + k) : h.setProperty('--safe-' + k, z[k] + 'px'));
        dev.zones = z;
        return z;
    }

    function rect(...selectors) {
        const out = {};
        selectors.forEach(sel => {
            const list = [...document.querySelectorAll(sel)].map(el => {
                const r = el.getBoundingClientRect();
                return [Math.round(r.left), Math.round(r.top), Math.round(r.right), Math.round(r.bottom)];
            });
            out[sel] = list.length === 1 ? list[0] : list;
        });
        return out;
    }

    function isPinned(el) {
        for (let e = el; e && e !== document.body; e = e.parentElement) {
            const p = getComputedStyle(e).position;
            if (p === 'fixed' || p === 'sticky') return true;
        }
        return false;
    }

    function isClipped(el, r) {
        for (let e = el.parentElement; e && e !== document.body; e = e.parentElement) {
            if (getComputedStyle(e).overflowX === 'visible') continue;
            const a = e.getBoundingClientRect();
            if (r.right > a.right + 1 || r.left < a.left - 1) return true;
        }
        return false;
    }

    // Ждёт конца анимации появления (~1,5 с) и ищет нарушения у видимых кнопок.
    async function check(waitMs) {
        await new Promise(r => setTimeout(r, waitMs === undefined ? 1500 : waitMs));
        const z = dev.zones || SAFE.off;
        const W = innerWidth, H = innerHeight;
        if (z === SAFE.landscape && W < H) return 'зоны «landscape», а окно книжное — сначала resize_window 852×393';
        if (z === SAFE.portrait && W > H) return 'зоны «portrait», а окно альбомное — сначала resize_window preset mobile';
        const issues = [];
        const name = el => (el.className && typeof el.className === 'string' ? '.' + el.className.trim().split(/\s+/).join('.') : el.tagName) + ' «' + (el.textContent || el.getAttribute('aria-label') || '').trim().slice(0, 24) + '»';
        document.querySelectorAll('#app button, #app [onclick], .modal.show button').forEach(el => {
            const r = el.getBoundingClientRect();
            if (!r.width || !r.height || r.bottom < 0 || r.top > H) return;
            if (getComputedStyle(el).visibility === 'hidden') return;
            // Полотно на весь экран (карточка-кнопка) заходит под зоны намеренно.
            if (r.height > H / 2 && r.width > W / 2) return;
            // Кнопка за краем прокручиваемого вбок ряда (панель режимов) не видна — не нарушение.
            if (isClipped(el, r)) return;
            if (r.top < z.top && (isPinned(el) || scrollY === 0)) issues.push('под часами: ' + name(el));
            if (r.left < z.left - 1) issues.push('слева под вырезом: ' + name(el));
            if (r.right > W - z.right + 1) issues.push('справа под вырезом: ' + name(el));
            if (isPinned(el) && r.bottom > H - z.bottom + 1) issues.push('под полоской «домой»: ' + name(el));
            if (el.scrollWidth > el.clientWidth + 1 && getComputedStyle(el).textOverflow === 'ellipsis') issues.push('надпись обрезана: ' + name(el));
        });
        return issues.length ? issues : 'ок';
    }

    window.dev = { seed, open, safe, rect, check, screens: Object.keys(screens), seeded: false, zones: null };
})();
