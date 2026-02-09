/* ===========================================================
   WORKING DATABASE SCRIPT (MS SQL Server) — SchoolDB
   DB name: English
   Tables/columns/data: Russian (in [brackets])
   Includes: constraints, indexes, triggers, views, stored procedures, demo data
   =========================================================== */

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

/* 0) Recreate database */
IF DB_ID(N'SchoolDB') IS NOT NULL
BEGIN
    ALTER DATABASE [SchoolDB] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE [SchoolDB];
END
GO

CREATE DATABASE [SchoolDB];
GO
USE [SchoolDB];
GO

/* 1) Dictionaries */
CREATE TABLE [СправочникПола](
    [КодПола] TINYINT NOT NULL CONSTRAINT [PK_СправочникПола] PRIMARY KEY,
    [Название] NVARCHAR(10) NOT NULL CONSTRAINT [UQ_СправочникПола_Название] UNIQUE
);
GO

CREATE TABLE [СправочникТиповОценок](
    [КодТипаОценки] TINYINT NOT NULL CONSTRAINT [PK_СправочникТиповОценок] PRIMARY KEY,
    [Название] NVARCHAR(20) NOT NULL CONSTRAINT [UQ_СправочникТиповОценок_Название] UNIQUE
);
GO

CREATE TABLE [СправочникСтатусовПосещаемости](
    [КодСтатуса] TINYINT NOT NULL CONSTRAINT [PK_СправочникСтатусовПосещаемости] PRIMARY KEY,
    [Название] NVARCHAR(20) NOT NULL CONSTRAINT [UQ_СправочникСтатусовПосещаемости_Название] UNIQUE
);
GO

/* 2) Core entities */
CREATE TABLE [Учителя](
    [КодУчителя] INT IDENTITY(1,1) NOT NULL CONSTRAINT [PK_Учителя] PRIMARY KEY,
    [Фамилия] NVARCHAR(50) NOT NULL,
    [Имя] NVARCHAR(50) NOT NULL,
    [Отчество] NVARCHAR(50) NULL,
    [Телефон] NVARCHAR(20) NULL,
    [Почта] NVARCHAR(100) NULL,
    [ДатаПриема] DATE NOT NULL,
    CONSTRAINT [UQ_Учителя_Почта] UNIQUE ([Почта])
);
GO

CREATE TABLE [Предметы](
    [КодПредмета] INT IDENTITY(1,1) NOT NULL CONSTRAINT [PK_Предметы] PRIMARY KEY,
    [Название] NVARCHAR(80) NOT NULL CONSTRAINT [UQ_Предметы_Название] UNIQUE
);
GO

CREATE TABLE [УчебныеГоды](
    [КодУчебногоГода] INT IDENTITY(1,1) NOT NULL CONSTRAINT [PK_УчебныеГоды] PRIMARY KEY,
    [НачалоГода] SMALLINT NOT NULL,
    [КонецГода] SMALLINT NOT NULL,
    [ДатаНачала] DATE NOT NULL,
    [ДатаКонца] DATE NOT NULL,
    CONSTRAINT [CK_УчебныеГоды_Годы] CHECK ([КонецГода] = [НачалоГода] + 1),
    CONSTRAINT [CK_УчебныеГоды_Даты] CHECK ([ДатаКонца] >= [ДатаНачала]),
    CONSTRAINT [UQ_УчебныеГоды_Годы] UNIQUE ([НачалоГода],[КонецГода])
);
GO

CREATE TABLE [Классы](
    [КодКласса] INT IDENTITY(1,1) NOT NULL CONSTRAINT [PK_Классы] PRIMARY KEY,
    [КодУчебногоГода] INT NOT NULL,
    [Параллель] TINYINT NOT NULL,
    [Буква] NCHAR(1) NOT NULL,
    [КлассныйРуководитель] INT NULL,
    CONSTRAINT [CK_Классы_Параллель] CHECK ([Параллель] BETWEEN 1 AND 11),
    CONSTRAINT [FK_Классы_УчебныеГоды] FOREIGN KEY ([КодУчебногоГода])
        REFERENCES [УчебныеГоды]([КодУчебногоГода]) ON DELETE CASCADE,
    CONSTRAINT [FK_Классы_Учителя] FOREIGN KEY ([КлассныйРуководитель])
        REFERENCES [Учителя]([КодУчителя]) ON DELETE SET NULL,
    CONSTRAINT [UQ_Классы_Уникальность] UNIQUE ([КодУчебногоГода],[Параллель],[Буква])
);
GO

CREATE TABLE [Ученики](
    [КодУченика] INT IDENTITY(1,1) NOT NULL CONSTRAINT [PK_Ученики] PRIMARY KEY,
    [Фамилия] NVARCHAR(50) NOT NULL,
    [Имя] NVARCHAR(50) NOT NULL,
    [Отчество] NVARCHAR(50) NULL,
    [ДатаРождения] DATE NOT NULL,
    [КодПола] TINYINT NOT NULL,
    [Телефон] NVARCHAR(20) NULL,
    [Почта] NVARCHAR(100) NULL,
    CONSTRAINT [FK_Ученики_СправочникПола] FOREIGN KEY ([КодПола])
        REFERENCES [СправочникПола]([КодПола]),
    CONSTRAINT [UQ_Ученики_Почта] UNIQUE ([Почта])
);
GO

/* 3) Enrollment history */
CREATE TABLE [Зачисления](
    [КодЗачисления] INT IDENTITY(1,1) NOT NULL CONSTRAINT [PK_Зачисления] PRIMARY KEY,
    [КодУченика] INT NOT NULL,
    [КодКласса] INT NOT NULL,
    [ДатаЗачисления] DATE NOT NULL,
    [ДатаВыбытия] DATE NULL,
    CONSTRAINT [FK_Зачисления_Ученики] FOREIGN KEY ([КодУченика])
        REFERENCES [Ученики]([КодУченика]) ON DELETE CASCADE,
    CONSTRAINT [FK_Зачисления_Классы] FOREIGN KEY ([КодКласса])
        REFERENCES [Классы]([КодКласса]) ON DELETE CASCADE,
    CONSTRAINT [CK_Зачисления_Даты] CHECK ([ДатаВыбытия] IS NULL OR [ДатаВыбытия] >= [ДатаЗачисления])
);
GO

CREATE INDEX [IX_Зачисления_Ученик_Период] ON [Зачисления]([КодУченика],[ДатаЗачисления],[ДатаВыбытия]);
CREATE INDEX [IX_Зачисления_Класс] ON [Зачисления]([КодКласса]);
GO

/* 4) Teaching plan + lessons */
CREATE TABLE [ПредметыВКлассе](
    [КодПредметаВКлассе] INT IDENTITY(1,1) NOT NULL CONSTRAINT [PK_ПредметыВКлассе] PRIMARY KEY,
    [КодКласса] INT NOT NULL,
    [КодПредмета] INT NOT NULL,
    [КодУчителя] INT NOT NULL,
    [ЧасовВНеделю] TINYINT NOT NULL CONSTRAINT [DF_ПредметыВКлассе_Часы] DEFAULT(2),
    CONSTRAINT [FK_ПВК_Классы] FOREIGN KEY ([КодКласса])
        REFERENCES [Классы]([КодКласса]) ON DELETE CASCADE,
    CONSTRAINT [FK_ПВК_Предметы] FOREIGN KEY ([КодПредмета])
        REFERENCES [Предметы]([КодПредмета]),
    CONSTRAINT [FK_ПВК_Учителя] FOREIGN KEY ([КодУчителя])
        REFERENCES [Учителя]([КодУчителя]),
    CONSTRAINT [UQ_ПВК_КлассПредмет] UNIQUE ([КодКласса],[КодПредмета]),
    CONSTRAINT [CK_ПВК_Часы] CHECK ([ЧасовВНеделю] BETWEEN 1 AND 10)
);
GO

CREATE TABLE [Уроки](
    [КодУрока] INT IDENTITY(1,1) NOT NULL CONSTRAINT [PK_Уроки] PRIMARY KEY,
    [КодПредметаВКлассе] INT NOT NULL,
    [Дата] DATE NOT NULL,
    [Тема] NVARCHAR(120) NULL,
    [Кабинет] NVARCHAR(20) NULL,
    CONSTRAINT [FK_Уроки_ПВК] FOREIGN KEY ([КодПредметаВКлассе])
        REFERENCES [ПредметыВКлассе]([КодПредметаВКлассе]) ON DELETE CASCADE,
    CONSTRAINT [UQ_Уроки_Уникальность] UNIQUE ([КодПредметаВКлассе],[Дата])
);
GO

CREATE INDEX [IX_Уроки_Дата] ON [Уроки]([Дата]);
GO

/* 5) Attendance + grades */
CREATE TABLE [Посещаемость](
    [КодПосещаемости] INT IDENTITY(1,1) NOT NULL CONSTRAINT [PK_Посещаемость] PRIMARY KEY,
    [КодУрока] INT NOT NULL,
    [КодУченика] INT NOT NULL,
    [КодСтатуса] TINYINT NOT NULL,
    [Примечание] NVARCHAR(200) NULL,
    CONSTRAINT [FK_Посещаемость_Уроки] FOREIGN KEY ([КодУрока])
        REFERENCES [Уроки]([КодУрока]) ON DELETE CASCADE,
    CONSTRAINT [FK_Посещаемость_Ученики] FOREIGN KEY ([КодУченика])
        REFERENCES [Ученики]([КодУченика]) ON DELETE CASCADE,
    CONSTRAINT [FK_Посещаемость_Статусы] FOREIGN KEY ([КодСтатуса])
        REFERENCES [СправочникСтатусовПосещаемости]([КодСтатуса]),
    CONSTRAINT [UQ_Посещаемость_Уникальность] UNIQUE ([КодУрока],[КодУченика])
);
GO

CREATE INDEX [IX_Посещаемость_Урок] ON [Посещаемость]([КодУрока]);
CREATE INDEX [IX_Посещаемость_Ученик] ON [Посещаемость]([КодУченика]);
GO

CREATE TABLE [Оценки](
    [КодОценки] INT IDENTITY(1,1) NOT NULL CONSTRAINT [PK_Оценки] PRIMARY KEY,
    [КодУрока] INT NOT NULL,
    [КодУченика] INT NOT NULL,
    [КодТипаОценки] TINYINT NOT NULL,
    [Значение] TINYINT NOT NULL,
    [Комментарий] NVARCHAR(200) NULL,
    CONSTRAINT [FK_Оценки_Уроки] FOREIGN KEY ([КодУрока])
        REFERENCES [Уроки]([КодУрока]) ON DELETE CASCADE,
    CONSTRAINT [FK_Оценки_Ученики] FOREIGN KEY ([КодУченика])
        REFERENCES [Ученики]([КодУченика]) ON DELETE CASCADE,
    CONSTRAINT [FK_Оценки_Типы] FOREIGN KEY ([КодТипаОценки])
        REFERENCES [СправочникТиповОценок]([КодТипаОценки]),
    CONSTRAINT [CK_Оценки_Диапазон] CHECK ([Значение] BETWEEN 2 AND 5),
    CONSTRAINT [UQ_Оценки_Уникальность] UNIQUE ([КодУрока],[КодУченика],[КодТипаОценки])
);
GO

CREATE INDEX [IX_Оценки_Ученик] ON [Оценки]([КодУченика]);
CREATE INDEX [IX_Оценки_Урок] ON [Оценки]([КодУрока]);
GO

/* ===========================================================
   6) Triggers (strict data integrity)
   =========================================================== */

-- 6.1 No overlapping enrollments for the same student within the same academic year
CREATE OR ALTER TRIGGER [TR_Зачисления_НетПересечений]
ON [Зачисления]
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN [Классы] kc_i ON kc_i.[КодКласса] = i.[КодКласса]
        JOIN [Зачисления] z ON z.[КодУченика] = i.[КодУченика]
                           AND z.[КодЗачисления] <> i.[КодЗачисления]
        JOIN [Классы] kc_z ON kc_z.[КодКласса] = z.[КодКласса]
                          AND kc_z.[КодУчебногоГода] = kc_i.[КодУчебногоГода]
        WHERE
            i.[ДатаЗачисления] <= ISNULL(z.[ДатаВыбытия], '99991231')
            AND z.[ДатаЗачисления] <= ISNULL(i.[ДатаВыбытия], '99991231')
    )
    BEGIN
        RAISERROR(N'Ошибка: ученик не может быть одновременно в двух классах в одном учебном году (пересечение периодов зачисления).', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END
END
GO

-- 6.2 Lesson date must be within academic year dates of the class
CREATE OR ALTER TRIGGER [TR_Уроки_ДатаВУчГоде]
ON [Уроки]
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN [ПредметыВКлассе] pvk ON pvk.[КодПредметаВКлассе] = i.[КодПредметаВКлассе]
        JOIN [Классы] k ON k.[КодКласса] = pvk.[КодКласса]
        JOIN [УчебныеГоды] ug ON ug.[КодУчебногоГода] = k.[КодУчебногоГода]
        WHERE i.[Дата] < ug.[ДатаНачала] OR i.[Дата] > ug.[ДатаКонца]
    )
    BEGIN
        RAISERROR(N'Ошибка: дата урока должна быть в пределах учебного года класса.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END
END
GO

-- 6.3 Grade only if student is enrolled in that class on that lesson date
CREATE OR ALTER TRIGGER [TR_Оценки_ТолькоЗачисленным]
ON [Оценки]
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN [Уроки] ur ON ur.[КодУрока] = i.[КодУрока]
        JOIN [ПредметыВКлассе] pvk ON pvk.[КодПредметаВКлассе] = ur.[КодПредметаВКлассе]
        WHERE NOT EXISTS (
            SELECT 1
            FROM [Зачисления] z
            WHERE z.[КодУченика] = i.[КодУченика]
              AND z.[КодКласса] = pvk.[КодКласса]
              AND z.[ДатаЗачисления] <= ur.[Дата]
              AND (z.[ДатаВыбытия] IS NULL OR z.[ДатаВыбытия] >= ur.[Дата])
        )
    )
    BEGIN
        RAISERROR(N'Ошибка: нельзя поставить оценку ученику, который не зачислен в данный класс на дату урока.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END
END
GO

-- 6.4 Attendance only if student is enrolled in that class on that lesson date
CREATE OR ALTER TRIGGER [TR_Посещаемость_ТолькоЗачисленным]
ON [Посещаемость]
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN [Уроки] ur ON ur.[КодУрока] = i.[КодУрока]
        JOIN [ПредметыВКлассе] pvk ON pvk.[КодПредметаВКлассе] = ur.[КодПредметаВКлассе]
        WHERE NOT EXISTS (
            SELECT 1
            FROM [Зачисления] z
            WHERE z.[КодУченика] = i.[КодУченика]
              AND z.[КодКласса] = pvk.[КодКласса]
              AND z.[ДатаЗачисления] <= ur.[Дата]
              AND (z.[ДатаВыбытия] IS NULL OR z.[ДатаВыбытия] >= ur.[Дата])
        )
    )
    BEGIN
        RAISERROR(N'Ошибка: нельзя отметить посещаемость ученику, который не зачислен в данный класс на дату урока.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END
END
GO

/* ===========================================================
   7) Views (reports)
   =========================================================== */

CREATE OR ALTER VIEW [v_ТекущиеЗачисления]
AS
SELECT
    u.[КодУченика],
    u.[Фамилия], u.[Имя], u.[Отчество],
    k.[КодКласса],
    k.[Параллель] AS [Класс],
    k.[Буква],
    CAST(ug.[НачалоГода] AS NVARCHAR(4)) + N'/' + CAST(ug.[КонецГода] AS NVARCHAR(4)) AS [УчебныйГод],
    z.[ДатаЗачисления]
FROM [Зачисления] z
JOIN [Ученики] u ON u.[КодУченика] = z.[КодУченика]
JOIN [Классы] k ON k.[КодКласса] = z.[КодКласса]
JOIN [УчебныеГоды] ug ON ug.[КодУчебногоГода] = k.[КодУчебногоГода]
WHERE z.[ДатаВыбытия] IS NULL;
GO

CREATE OR ALTER VIEW [v_ЖурналОценок]
AS
SELECT
    o.[КодОценки],
    ur.[Дата] AS [ДатаУрока],
    p.[Название] AS [Предмет],
    k.[Параллель] AS [Класс],
    k.[Буква],
    t.[Фамилия] + N' ' + t.[Имя] AS [Учитель],
    u.[КодУченика],
    u.[Фамилия] + N' ' + u.[Имя] AS [Ученик],
    sto.[Название] AS [ТипОценки],
    o.[Значение] AS [Оценка],
    o.[Комментарий]
FROM [Оценки] o
JOIN [Уроки] ur ON ur.[КодУрока] = o.[КодУрока]
JOIN [ПредметыВКлассе] pvk ON pvk.[КодПредметаВКлассе] = ur.[КодПредметаВКлассе]
JOIN [Предметы] p ON p.[КодПредмета] = pvk.[КодПредмета]
JOIN [Классы] k ON k.[КодКласса] = pvk.[КодКласса]
JOIN [Учителя] t ON t.[КодУчителя] = pvk.[КодУчителя]
JOIN [Ученики] u ON u.[КодУченика] = o.[КодУченика]
JOIN [СправочникТиповОценок] sto ON sto.[КодТипаОценки] = o.[КодТипаОценки];
GO

/* ===========================================================
   8) Stored procedures (clean API)
   =========================================================== */

CREATE OR ALTER PROCEDURE [sp_ЗачислитьВКласс]
    @КодУченика INT,
    @КодКласса INT,
    @ДатаЗачисления DATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO [Зачисления]([КодУченика],[КодКласса],[ДатаЗачисления],[ДатаВыбытия])
    VALUES (@КодУченика,@КодКласса,@ДатаЗачисления,NULL);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS [КодЗачисления];
END
GO

CREATE OR ALTER PROCEDURE [sp_СоздатьУрок]
    @КодПредметаВКлассе INT,
    @Дата DATE,
    @Тема NVARCHAR(120) = NULL,
    @Кабинет NVARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO [Уроки]([КодПредметаВКлассе],[Дата],[Тема],[Кабинет])
    VALUES (@КодПредметаВКлассе,@Дата,@Тема,@Кабинет);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS [КодУрока];
END
GO

CREATE OR ALTER PROCEDURE [sp_ПоставитьОценку]
    @КодУрока INT,
    @КодУченика INT,
    @КодТипаОценки TINYINT,
    @Значение TINYINT,
    @Комментарий NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO [Оценки]([КодУрока],[КодУченика],[КодТипаОценки],[Значение],[Комментарий])
    VALUES (@КодУрока,@КодУченика,@КодТипаОценки,@Значение,@Комментарий);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS [КодОценки];
END
GO

CREATE OR ALTER PROCEDURE [sp_ОтметитьПосещаемость]
    @КодУрока INT,
    @КодУченика INT,
    @КодСтатуса TINYINT,
    @Примечание NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO [Посещаемость]([КодУрока],[КодУченика],[КодСтатуса],[Примечание])
    VALUES (@КодУрока,@КодУченика,@КодСтатуса,@Примечание);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS [КодПосещаемости];
END
GO

/* ===========================================================
   9) Demo data (Russian)
   =========================================================== */

-- Dictionaries
INSERT INTO [СправочникПола]([КодПола],[Название]) VALUES (1,N'М'),(2,N'Ж');
INSERT INTO [СправочникТиповОценок]([КодТипаОценки],[Название]) VALUES
(1,N'К/Р'),(2,N'С/Р'),(3,N'Д/З'),(4,N'ОТВЕТ'),(5,N'ПРОЕКТ'),(6,N'ЧЕТВЕРТЬ'),(7,N'ГОД');
INSERT INTO [СправочникСтатусовПосещаемости]([КодСтатуса],[Название]) VALUES
(1,N'ПРИСУТСТВ'),(2,N'ОТСУТСТВ'),(3,N'БОЛЕЛ'),(4,N'ОПОЗДАЛ');

-- Academic year
INSERT INTO [УчебныеГоды]([НачалоГода],[КонецГода],[ДатаНачала],[ДатаКонца])
VALUES (2025,2026,'2025-09-01','2026-05-31');

-- Teachers
INSERT INTO [Учителя]([Фамилия],[Имя],[Отчество],[Телефон],[Почта],[ДатаПриема]) VALUES
(N'Иванова',N'Мария',N'Сергеевна',N'+7-900-111-22-33',N'ivanova.ms@school.ru','2018-09-01'),
(N'Петров',N'Андрей',N'Викторович',N'+7-900-222-33-44',N'petrov.av@school.ru','2017-08-15'),
(N'Сидорова',N'Ольга',N'Игоревна',N'+7-900-333-44-55',N'sidorova.oi@school.ru','2019-10-10'),
(N'Кузнецов',N'Дмитрий',N'Алексеевич',N'+7-900-444-55-66',N'kuznetsov.da@school.ru','2020-01-20'),
(N'Николаева',N'Елена',N'Павловна',N'+7-900-555-66-77',N'nikolaeva.ep@school.ru','2016-03-12');

-- Subjects
INSERT INTO [Предметы]([Название]) VALUES
(N'Математика'),(N'Русский язык'),(N'История'),(N'Информатика'),(N'Физика'),(N'Английский язык');

-- Classes
INSERT INTO [Классы]([КодУчебногоГода],[Параллель],[Буква],[КлассныйРуководитель]) VALUES
(1,9,N'А',1),
(1,9,N'Б',2),
(1,10,N'А',3);

-- Students
INSERT INTO [Ученики]([Фамилия],[Имя],[Отчество],[ДатаРождения],[КодПола],[Телефон],[Почта]) VALUES
(N'Смирнов',N'Кирилл',N'Олегович','2010-04-12',1,N'+7-901-000-01-01',N'smirnov.ko@mail.ru'),
(N'Волкова',N'Алина',N'Денисовна','2010-11-02',2,N'+7-901-000-01-02',N'volkova.ad@mail.ru'),
(N'Фёдоров',N'Максим',N'Ильич','2010-07-25',1,N'+7-901-000-01-03',N'fedorov.mi@mail.ru'),
(N'Морозова',N'Софья',N'Артёмовна','2010-02-18',2,N'+7-901-000-01-04',N'morozova.sa@mail.ru'),
(N'Павлов',N'Егор',N'Сергеевич','2009-09-30',1,N'+7-901-000-01-05',N'pavlov.es@mail.ru'),
(N'Романова',N'Дарья',N'Никитична','2009-12-14',2,N'+7-901-000-01-06',N'romanova.dn@mail.ru'),
(N'Крылов',N'Илья',N'Петрович','2009-05-05',1,N'+7-901-000-01-07',N'krylov.ip@mail.ru'),
(N'Орлова',N'Полина',N'Михайловна','2009-08-22',2,N'+7-901-000-01-08',N'orlova.pm@mail.ru');

-- Enrollments
EXEC [sp_ЗачислитьВКласс] 1, 1, '2025-09-01';
EXEC [sp_ЗачислитьВКласс] 2, 1, '2025-09-01';
EXEC [sp_ЗачислитьВКласс] 3, 1, '2025-09-01';
EXEC [sp_ЗачислитьВКласс] 4, 1, '2025-09-01';
EXEC [sp_ЗачислитьВКласс] 5, 2, '2025-09-01';
EXEC [sp_ЗачислитьВКласс] 6, 2, '2025-09-01';
EXEC [sp_ЗачислитьВКласс] 7, 3, '2025-09-01';
EXEC [sp_ЗачислитьВКласс] 8, 3, '2025-09-01';

-- Teaching plan
INSERT INTO [ПредметыВКлассе]([КодКласса],[КодПредмета],[КодУчителя],[ЧасовВНеделю]) VALUES
(1,1,2,5),(1,2,1,4),(1,4,4,2),(1,3,3,2),(1,6,5,3);   -- 9А
INSERT INTO [ПредметыВКлассе]([КодКласса],[КодПредмета],[КодУчителя],[ЧасовВНеделю]) VALUES
(2,1,2,5),(2,2,1,4),(2,3,3,2),(2,6,5,3);             -- 9Б
INSERT INTO [ПредметыВКлассе]([КодКласса],[КодПредмета],[КодУчителя],[ЧасовВНеделю]) VALUES
(3,1,2,6),(3,5,3,4),(3,4,4,3),(3,2,1,3),(3,6,5,3);   -- 10А

-- Lessons (for 9А: first 5 rows inserted into [ПредметыВКлассе] -> IDs 1..5)
DECLARE @Урок1 INT, @Урок2 INT, @Урок3 INT;

EXEC (N'DECLARE @t TABLE(id INT);'); -- no-op to keep script compatible if run in parts
-- Create lessons using INSERT + SCOPE_IDENTITY (simple & robust)
INSERT INTO [Уроки]([КодПредметаВКлассе],[Дата],[Тема],[Кабинет])
VALUES (1,'2025-09-10',N'Линейные уравнения',N'210');
SET @Урок1 = CAST(SCOPE_IDENTITY() AS INT);

INSERT INTO [Уроки]([КодПредметаВКлассе],[Дата],[Тема],[Кабинет])
VALUES (2,'2025-09-12',N'Орфография: безударные гласные',N'105');
SET @Урок2 = CAST(SCOPE_IDENTITY() AS INT);

INSERT INTO [Уроки]([КодПредметаВКлассе],[Дата],[Тема],[Кабинет])
VALUES (5,'2025-09-15',N'Диалог. Практика',N'302');
SET @Урок3 = CAST(SCOPE_IDENTITY() AS INT);

-- Attendance
EXEC [sp_ОтметитьПосещаемость] @Урок1, 1, 1, NULL;
EXEC [sp_ОтметитьПосещаемость] @Урок1, 2, 1, NULL;
EXEC [sp_ОтметитьПосещаемость] @Урок1, 3, 4, N'10 минут';
EXEC [sp_ОтметитьПосещаемость] @Урок1, 4, 1, NULL;

EXEC [sp_ОтметитьПосещаемость] @Урок2, 1, 1, NULL;
EXEC [sp_ОтметитьПосещаемость] @Урок2, 2, 3, N'Справка';
EXEC [sp_ОтметитьПосещаемость] @Урок2, 3, 1, NULL;
EXEC [sp_ОтметитьПосещаемость] @Урок2, 4, 1, NULL;

-- Grades
EXEC [sp_ПоставитьОценку] @Урок1, 1, 1, 5, N'Отлично';
EXEC [sp_ПоставитьОценку] @Урок1, 2, 1, 4, N'Хорошо';
EXEC [sp_ПоставитьОценку] @Урок1, 3, 1, 3, N'Нужно повторить';
EXEC [sp_ПоставитьОценку] @Урок1, 4, 1, 5, NULL;

EXEC [sp_ПоставитьОценку] @Урок2, 1, 2, 4, N'Орфография';
EXEC [sp_ПоставитьОценку] @Урок2, 2, 2, 5, NULL;
EXEC [sp_ПоставитьОценку] @Урок2, 3, 2, 4, NULL;
EXEC [sp_ПоставитьОценку] @Урок2, 4, 2, 3, N'Тренироваться';

EXEC [sp_ПоставитьОценку] @Урок3, 1, 4, 5, N'Диалог';
EXEC [sp_ПоставитьОценку] @Урок3, 2, 4, 4, NULL;
GO

/* ===========================================================
   10) Ready-to-run verification queries
   =========================================================== */

-- 1) Current students -> class
-- SELECT * FROM [v_ТекущиеЗачисления] ORDER BY [Класс],[Буква],[Фамилия];

-- 2) Grade journal
-- SELECT * FROM [v_ЖурналОценок] ORDER BY [ДатаУрока] DESC, [Класс],[Буква], [Ученик];

-- 3) Avg grade per student
-- SELECT u.[Фамилия],u.[Имя],
--        CAST(AVG(CAST(o.[Значение] AS DECIMAL(10,2))) AS DECIMAL(10,2)) AS [СреднийБалл]
-- FROM [Ученики] u
-- LEFT JOIN [Оценки] o ON o.[КодУченика]=u.[КодУченика]
-- GROUP BY u.[Фамилия],u.[Имя]
-- ORDER BY [СреднийБалл] DESC;

