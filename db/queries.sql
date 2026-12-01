-- TravelAssist: схема деректер қоры (SQLite; PostgreSQL-ға көшіру: AUTOINCREMENT -> GENERATED ALWAYS AS IDENTITY)
PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS notifications;
DROP TABLE IF EXISTS checklist_items;
DROP TABLE IF EXISTS checklists;
DROP TABLE IF EXISTS documents;
DROP TABLE IF EXISTS validation_results;
DROP TABLE IF EXISTS form_fields;
DROP TABLE IF EXISTS visa_forms;
DROP TABLE IF EXISTS applications;
DROP TABLE IF EXISTS tours;
DROP TABLE IF EXISTS document_requirements;
DROP TABLE IF EXISTS visa_types;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS countries;

CREATE TABLE countries (
    id        INTEGER PRIMARY KEY AUTOINCREMENT,
    name      TEXT NOT NULL UNIQUE,
    iso_code  TEXT NOT NULL UNIQUE
);

CREATE TABLE users (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name           TEXT NOT NULL,
    email               TEXT NOT NULL UNIQUE,
    password_hash       TEXT NOT NULL,
    role                TEXT NOT NULL CHECK (role IN ('client', 'manager', 'admin')),
    phone               TEXT,
    citizenship_id      INTEGER REFERENCES countries(id),
    birth_date          TEXT,
    employment_status   TEXT CHECK (employment_status IN ('employed', 'student', 'other')),
    has_children        INTEGER NOT NULL DEFAULT 0 CHECK (has_children IN (0, 1))
);

CREATE TABLE visa_types (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    country_id  INTEGER NOT NULL REFERENCES countries(id),
    name        TEXT NOT NULL,
    purpose     TEXT NOT NULL,
    UNIQUE (country_id, name)
);

-- condition_code: always | employed | student | has_children | age_under_18
CREATE TABLE document_requirements (
    id             INTEGER PRIMARY KEY AUTOINCREMENT,
    visa_type_id   INTEGER NOT NULL REFERENCES visa_types(id),
    name           TEXT NOT NULL,
    description    TEXT,
    condition_code TEXT NOT NULL DEFAULT 'always'
        CHECK (condition_code IN ('always', 'employed', 'student', 'has_children', 'age_under_18'))
);

CREATE TABLE tours (
    id             INTEGER PRIMARY KEY AUTOINCREMENT,
    country_id     INTEGER NOT NULL REFERENCES countries(id),
    title          TEXT NOT NULL,
    description    TEXT,
    price_kzt      INTEGER NOT NULL CHECK (price_kzt > 0),
    duration_days  INTEGER NOT NULL CHECK (duration_days > 0)
);

CREATE TABLE applications (
    id                INTEGER PRIMARY KEY AUTOINCREMENT,
    client_id         INTEGER NOT NULL REFERENCES users(id),
    tour_id           INTEGER NOT NULL REFERENCES tours(id),
    manager_id        INTEGER REFERENCES users(id),
    status            TEXT NOT NULL DEFAULT 'new'
        CHECK (status IN ('new', 'processing', 'approved', 'rejected')),
    suspicious_reason TEXT,
    created_at        TEXT NOT NULL
);

CREATE TABLE visa_forms (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    application_id  INTEGER NOT NULL UNIQUE REFERENCES applications(id) ON DELETE CASCADE,
    filled_at       TEXT
);

CREATE TABLE form_fields (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    visa_form_id  INTEGER NOT NULL REFERENCES visa_forms(id) ON DELETE CASCADE,
    field_name    TEXT NOT NULL,
    field_value   TEXT NOT NULL DEFAULT '',
    is_required   INTEGER NOT NULL DEFAULT 1 CHECK (is_required IN (0, 1))
);

CREATE TABLE validation_results (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    visa_form_id  INTEGER NOT NULL REFERENCES visa_forms(id) ON DELETE CASCADE,
    field_name    TEXT NOT NULL,
    message       TEXT NOT NULL,
    created_at    TEXT NOT NULL
);

CREATE TABLE documents (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    application_id  INTEGER NOT NULL REFERENCES applications(id) ON DELETE CASCADE,
    file_name       TEXT NOT NULL,
    file_type       TEXT NOT NULL CHECK (file_type IN ('pdf', 'jpg')),
    uploaded_at     TEXT NOT NULL
);

CREATE TABLE checklists (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    client_id     INTEGER NOT NULL REFERENCES users(id),
    visa_type_id  INTEGER NOT NULL REFERENCES visa_types(id),
    created_at    TEXT NOT NULL
);

CREATE TABLE checklist_items (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    checklist_id    INTEGER NOT NULL REFERENCES checklists(id) ON DELETE CASCADE,
    requirement_id  INTEGER NOT NULL REFERENCES document_requirements(id),
    is_done         INTEGER NOT NULL DEFAULT 0 CHECK (is_done IN (0, 1)),
    UNIQUE (checklist_id, requirement_id)
);

CREATE TABLE notifications (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    application_id  INTEGER NOT NULL REFERENCES applications(id) ON DELETE CASCADE,
    message         TEXT NOT NULL,
    sent_at         TEXT NOT NULL
);

CREATE INDEX idx_applications_client ON applications(client_id);
CREATE INDEX idx_applications_status ON applications(status);
CREATE INDEX idx_tours_country ON tours(country_id);
CREATE INDEX idx_requirements_visa ON document_requirements(visa_type_id);

-- ===================== ТЕСТ ДЕРЕКТЕРІ =====================
INSERT INTO countries (name, iso_code) VALUES
 ('Қазақстан','KZ'), ('Италия','IT'), ('Франция','FR'), ('Германия','DE'),
 ('Испания','ES'), ('Түркия','TR'), ('БАӘ','AE');

INSERT INTO users (full_name, email, password_hash, role, phone, citizenship_id, birth_date, employment_status, has_children) VALUES
 ('Аружан Нұрланқызы',   'aruzhan@example.kz', 'hash_01', 'client',  '+77010000001', 1, '2002-03-14', 'employed', 0),
 ('Динара Сәкенқызы',    'dinara@example.kz',  'hash_02', 'client',  '+77010000002', 1, '1995-07-21', 'employed', 1),
 ('Арман Бекұлы',        'arman@example.kz',   'hash_03', 'client',  '+77010000003', 1, '2004-11-02', 'student',  0),
 ('Мадина Төлегенқызы',  'madina@example.kz',  'hash_04', 'client',  '+77010000004', 1, '1988-01-30', 'employed', 1),
 ('Нұрсұлтан Асылұлы',   'nursultan@example.kz','hash_05','client',  '+77010000005', 1, '2009-05-17', 'student',  0),
 ('Ерлан Серікұлы',      'erlan@travelassist.kz','hash_06','manager','+77010000006', 1, '1994-09-09', 'employed', 0),
 ('Гүлнәр Қасымқызы',    'gulnar@travelassist.kz','hash_07','manager','+77010000007',1, '1991-12-12', 'employed', 0),
 ('Бекзат Мұратұлы',    'admin@travelassist.kz','hash_08','admin',  '+77010000008', 1, '1999-06-01', 'employed', 0);

INSERT INTO visa_types (country_id, name, purpose) VALUES
 (2, 'Туристік шенген', 'tourism'),
 (3, 'Туристік шенген', 'tourism'),
 (4, 'Туристік шенген', 'tourism'),
 (5, 'Туристік шенген', 'tourism'),
 (4, 'Студенттік',      'study'),
 (7, 'Туристік',        'tourism');

INSERT INTO document_requirements (visa_type_id, name, description, condition_code) VALUES
 (1, 'Төлқұжат',                    'Қолданылу мерзімі сапардан кейін кемінде 3 ай',     'always'),
 (1, 'Виза анкетасы',               'Барлық міндетті өрістер толтырылған',               'always'),
 (1, 'Фотосурет 3.5x4.5',           'Соңғы 6 айдағы түрлі-түсті фото',                   'always'),
 (1, 'Банк шотының көшірмесі',      'Соңғы 3 айдағы қозғалыс',                           'always'),
 (1, 'Жұмыс орнынан анықтама',      'Лауазымы мен жалақысы көрсетілген',                 'employed'),
 (1, 'Оқу орнынан анықтама',        'Студент екенін растайтын құжат',                    'student'),
 (1, 'Баланың туу туралы куәлігі',  'Балалармен бірге сапарлағанда',                     'has_children'),
 (1, 'Қонақүй брондау растамасы',   'Бүкіл сапар кезеңіне',                              'always'),
 (1, 'Медициналық сақтандыру',      'Шенген аймағында жарамды полис',                    'always'),
 (1, 'Ата-ананың нотариалдық келісімі', '18 жасқа толмағандар үшін',                     'age_under_18');

INSERT INTO tours (country_id, title, description, price_kzt, duration_days) VALUES
 (2, 'Рим – Венеция',        'Классикалық Италия: қалалар мен мұражайлар',  650000, 7),
 (2, 'Тоскана',              'Шарап жолы және ауылдық демалыс',             780000, 8),
 (3, 'Париж романтикасы',    'Париж және Версаль',                          720000, 6),
 (4, 'Берлин және Дрезден',  'Тарих пен сәулет',                            540000, 5),
 (5, 'Барселона',            'Гауди сәулеті және жағажай',                  680000, 7),
 (6, 'Стамбул',              'Босфор және ескі қала',                       310000, 5),
 (7, 'Дубай',                'Қала туры және шөл сафарилері',               450000, 6),
 (1, 'Алматы – Шарын шатқалы','Ішкі туризм',                                 90000, 3);

INSERT INTO applications (client_id, tour_id, manager_id, status, suspicious_reason, created_at) VALUES
 (1, 1, NULL, 'new',        NULL,                                       '2026-11-02 10:15'),
 (2, 3, 6,    'processing', 'Ереже табылмады: балалармен виза түрі',     '2026-11-03 12:40'),
 (3, 4, 6,    'approved',   NULL,                                       '2026-11-04 09:05'),
 (4, 2, 7,    'processing', 'Анкетада сәйкессіздік: жұмыс орны',         '2026-11-05 16:20'),
 (5, 5, 7,    'rejected',   'Ата-ананың келісімі жоқ',                  '2026-11-06 11:00'),
 (1, 6, NULL, 'new',        NULL,                                       '2026-11-10 14:30'),
 (3, 7, 6,    'approved',   NULL,                                       '2026-11-12 08:45'),
 (2, 8, NULL, 'new',        NULL,                                       '2026-11-15 17:10');

INSERT INTO visa_forms (application_id, filled_at) VALUES
 (1, '2026-11-02 10:40'), (2, '2026-11-03 13:00'), (3, '2026-11-04 09:30'),
 (4, '2026-11-05 16:50'), (5, '2026-11-06 11:25'), (7, '2026-11-12 09:10');

INSERT INTO form_fields (visa_form_id, field_name, field_value, is_required) VALUES
 (1, 'Тегі, аты',          'Нұрланқызы Аружан', 1),
 (1, 'Туған күні',         '2002-03-14',        1),
 (1, 'Жұмыс орны',         '',                  1),
 (2, 'Тегі, аты',          'Сәкенқызы Динара',  1),
 (2, 'Балалар саны',       '1',                 1),
 (3, 'Оқу орны',           'Алматы университеті',1),
 (4, 'Жұмыс орны',         '',                  1),
 (4, 'Телефон',            '+77010000004',      1),
 (5, 'Заңды өкілдің аты',  '',                  1),
 (6, 'Тегі, аты',          'Бекұлы Арман',      1);

INSERT INTO validation_results (visa_form_id, field_name, message, created_at) VALUES
 (1, 'Жұмыс орны',        'Міндетті өріс бос',                         '2026-11-02 10:41'),
 (2, 'Виза түрі',         'Балалармен сапар үшін ереже табылмады',      '2026-11-03 13:01'),
 (4, 'Жұмыс орны',        'Міндетті өріс бос',                         '2026-11-05 16:51'),
 (5, 'Заңды өкілдің аты', 'Кәмелетке толмағандар үшін міндетті',       '2026-11-06 11:26'),
 (5, 'Келісім',           'Ата-ананың нотариалдық келісімі жүктелмеген','2026-11-06 11:27'),
 (3, 'Телефон',           'Формат дұрыс',                              '2026-11-04 09:31');

INSERT INTO documents (application_id, file_name, file_type, uploaded_at) VALUES
 (1, 'passport_aruzhan.pdf',  'pdf', '2026-11-02 10:30'),
 (1, 'photo_aruzhan.jpg',     'jpg', '2026-11-02 10:32'),
 (2, 'passport_dinara.pdf',   'pdf', '2026-11-03 12:55'),
 (3, 'passport_arman.pdf',    'pdf', '2026-11-04 09:20'),
 (3, 'student_cert_arman.pdf','pdf', '2026-11-04 09:22'),
 (4, 'passport_madina.pdf',   'pdf', '2026-11-05 16:40'),
 (7, 'passport_arman2.pdf',   'pdf', '2026-11-12 09:00');

INSERT INTO checklists (client_id, visa_type_id, created_at) VALUES
 (1, 1, '2026-11-02 10:10'),
 (2, 1, '2026-11-03 12:35'),
 (3, 1, '2026-11-04 09:00'),
 (4, 1, '2026-11-05 16:15'),
 (5, 1, '2026-11-06 10:55');

-- Аружан (жұмыс істейді): төлқұжат, анкета, фото, банк, жұмыс анықтамасы
INSERT INTO checklist_items (checklist_id, requirement_id, is_done) VALUES
 (1, 1, 1), (1, 2, 0), (1, 3, 1), (1, 4, 0), (1, 5, 0),
 -- Арман (студент): оқу анықтамасы
 (3, 1, 1), (3, 2, 1), (3, 6, 1),
 -- Динара (жұмыс + бала): жұмыс анықтамасы + туу куәлігі
 (2, 5, 0), (2, 7, 0);

INSERT INTO notifications (application_id, message, sent_at) VALUES
 (1, 'Өтінімңіз қабылданды',                    '2026-11-02 10:16'),
 (2, 'Өтінім менеджерге тексеруге жіберілді',   '2026-11-03 12:41'),
 (3, 'Өтінім расталды',                         '2026-11-04 10:00'),
 (4, 'Өтінім менеджерге тексеруге жіберілді',   '2026-11-05 16:21'),
 (5, 'Өтінім қабылданбады: келісім жоқ',        '2026-11-06 12:00'),
 (6, 'Өтінімңіз қабылданды',                    '2026-11-10 14:31'),
 (7, 'Өтінім расталды',                         '2026-11-12 09:30');
