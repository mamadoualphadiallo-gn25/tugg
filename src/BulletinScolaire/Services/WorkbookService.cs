using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using BulletinScolaire.Models;
using ClosedXML.Excel;

namespace BulletinScolaire.Services;

public sealed record WorkbookImportResult(SchoolData Data, int StudentCount, int SubjectCount, int GradeCount);

public static class WorkbookService
{
    private static readonly CultureInfo FrenchCulture = CultureInfo.GetCultureInfo("fr-FR");

    public static WorkbookImportResult Import(string path)
    {
        using var workbook = new XLWorkbook(path);
        var imported = new SchoolData();
        imported.Students.Clear();
        imported.Subjects.Clear();
        imported.Grades.Clear();

        var settingsSheet = workbook.Worksheets.FirstOrDefault(x => Normalize(x.Name) == "parametre");
        var rosterSheet = workbook.Worksheets.FirstOrDefault(x => Normalize(x.Name) == "inscription")
                          ?? FindRosterSheet(workbook);
        if (rosterSheet is null)
            throw new InvalidOperationException("Aucun onglet d'inscription avec les colonnes Matricule, Nom et Prénom n'a été trouvé.");

        ReadProfile(imported.Profile, settingsSheet, rosterSheet);
        var rosterByRow = new Dictionary<int, Student>();
        var studentsByNumber = new Dictionary<string, Student>(StringComparer.OrdinalIgnoreCase);
        var lastRosterRow = rosterSheet.LastRowUsed()?.RowNumber() ?? 0;

        for (var row = 6; row <= lastRosterRow; row++)
        {
            var registration = CellText(rosterSheet.Cell(row, 2));
            var lastName = CellText(rosterSheet.Cell(row, 3));
            var firstName = CellText(rosterSheet.Cell(row, 4));
            if (string.IsNullOrWhiteSpace(lastName) && string.IsNullOrWhiteSpace(firstName))
                continue;

            var student = new Student
            {
                RegistrationNumber = registration,
                LastName = lastName,
                FirstName = firstName,
                Sex = CellText(rosterSheet.Cell(row, 5)),
                BirthDate = ReadDate(rosterSheet.Cell(row, 6)),
                BirthPlace = CellText(rosterSheet.Cell(row, 7))
            };

            imported.Students.Add(student);
            rosterByRow[row] = student;
            if (!string.IsNullOrWhiteSpace(registration))
                studentsByNumber[registration] = student;
        }

        if (imported.Students.Count == 0)
            throw new InvalidOperationException("L'onglet d'inscription a été trouvé, mais aucun élève n'y est renseigné.");

        if (settingsSheet is not null)
        {
            for (var row = 10; row <= 21; row++)
            {
                var name = CellText(settingsSheet.Cell(row, 1));
                if (string.IsNullOrWhiteSpace(name))
                    continue;

                var coefficient = ReadNumber(settingsSheet.Cell(row, 2)) ?? 1;
                imported.Subjects.Add(new Subject
                {
                    Name = name,
                    Coefficient = coefficient > 0 ? coefficient : 1,
                    Order = imported.Subjects.Count + 1
                });
            }
        }

        if (imported.Subjects.Count == 0)
            ReadSubjectsFromMonthSheets(workbook, imported);

        var subjectByName = imported.Subjects.ToDictionary(x => Normalize(x.Name), StringComparer.OrdinalIgnoreCase);
        foreach (var sheet in workbook.Worksheets.Where(x => PeriodCatalog.IsMonth(x.Name)))
        {
            var lastRow = sheet.LastRowUsed()?.RowNumber() ?? 0;
            var subjectsByColumn = new Dictionary<int, Subject>();

            for (var column = 6; column <= 17; column++)
            {
                var name = CellText(sheet.Cell(5, column));
                if (string.IsNullOrWhiteSpace(name) && column - 6 < imported.Subjects.Count)
                    name = imported.Subjects[column - 6].Name;
                if (string.IsNullOrWhiteSpace(name))
                    continue;

                var key = Normalize(name);
                if (!subjectByName.TryGetValue(key, out var subject))
                {
                    subject = new Subject { Name = name, Coefficient = 1, Order = imported.Subjects.Count + 1 };
                    imported.Subjects.Add(subject);
                    subjectByName[key] = subject;
                }

                var sheetCoefficient = ReadNumber(sheet.Cell(4, column));
                if (sheetCoefficient.HasValue && sheetCoefficient.Value > 0)
                    subject.Coefficient = sheetCoefficient.Value;
                subjectsByColumn[column] = subject;
            }

            for (var row = 6; row <= lastRow; row++)
            {
                var registration = CellText(sheet.Cell(row, 2));
                Student? student = null;
                if (!string.IsNullOrWhiteSpace(registration))
                    studentsByNumber.TryGetValue(registration, out student);
                if (student is null)
                    rosterByRow.TryGetValue(row, out student);
                if (student is null)
                    continue;

                foreach (var (column, subject) in subjectsByColumn)
                {
                    var score = ReadNumber(sheet.Cell(row, column));
                    if (!score.HasValue || score.Value < 0 || score.Value > 20)
                        continue;

                    imported.Grades.Add(new GradeRecord
                    {
                        StudentId = student.Id,
                        SubjectId = subject.Id,
                        Period = sheet.Name.Trim(),
                        Score = score
                    });
                }
            }
        }

        return new WorkbookImportResult(imported, imported.Students.Count, imported.Subjects.Count, imported.Grades.Count);
    }

    public static void MergeInto(SchoolData target, SchoolData source)
    {
        if (target.Students.Count == 0)
            target.Profile = source.Profile;
        else
        {
            if (string.IsNullOrWhiteSpace(target.Profile.SchoolYear)) target.Profile.SchoolYear = source.Profile.SchoolYear;
            if (string.IsNullOrWhiteSpace(target.Profile.ClassName)) target.Profile.ClassName = source.Profile.ClassName;
        }

        var subjectMap = new Dictionary<Guid, Guid>();
        foreach (var sourceSubject in source.Subjects)
        {
            var existing = target.Subjects.FirstOrDefault(x => Normalize(x.Name) == Normalize(sourceSubject.Name));
            if (existing is null)
            {
                existing = new Subject
                {
                    Name = sourceSubject.Name,
                    Coefficient = sourceSubject.Coefficient,
                    Order = sourceSubject.Order
                };
                target.Subjects.Add(existing);
            }
            else
            {
                existing.Coefficient = sourceSubject.Coefficient;
                existing.Order = sourceSubject.Order;
            }
            subjectMap[sourceSubject.Id] = existing.Id;
        }

        var studentMap = new Dictionary<Guid, Guid>();
        foreach (var sourceStudent in source.Students)
        {
            Student? existing = null;
            if (!string.IsNullOrWhiteSpace(sourceStudent.RegistrationNumber))
            {
                existing = target.Students.FirstOrDefault(x =>
                    string.Equals(x.RegistrationNumber.Trim(), sourceStudent.RegistrationNumber.Trim(),
                        StringComparison.OrdinalIgnoreCase));
            }

            existing ??= target.Students.FirstOrDefault(x =>
                Normalize(x.LastName) == Normalize(sourceStudent.LastName) &&
                Normalize(x.FirstName) == Normalize(sourceStudent.FirstName));

            if (existing is null)
            {
                existing = new Student
                {
                    RegistrationNumber = sourceStudent.RegistrationNumber,
                    LastName = sourceStudent.LastName,
                    FirstName = sourceStudent.FirstName,
                    Sex = sourceStudent.Sex,
                    BirthDate = sourceStudent.BirthDate,
                    BirthPlace = sourceStudent.BirthPlace
                };
                target.Students.Add(existing);
            }
            else
            {
                existing.RegistrationNumber = sourceStudent.RegistrationNumber;
                existing.LastName = sourceStudent.LastName;
                existing.FirstName = sourceStudent.FirstName;
                existing.Sex = sourceStudent.Sex;
                existing.BirthDate = sourceStudent.BirthDate;
                existing.BirthPlace = sourceStudent.BirthPlace;
            }

            studentMap[sourceStudent.Id] = existing.Id;
        }

        foreach (var sourceGrade in source.Grades)
        {
            if (!studentMap.TryGetValue(sourceGrade.StudentId, out var studentId) ||
                !subjectMap.TryGetValue(sourceGrade.SubjectId, out var subjectId))
                continue;

            target.Grades.RemoveAll(x => x.StudentId == studentId &&
                                         x.SubjectId == subjectId &&
                                         string.Equals(x.Period, sourceGrade.Period, StringComparison.OrdinalIgnoreCase));
            target.Grades.Add(new GradeRecord
            {
                StudentId = studentId,
                SubjectId = subjectId,
                Period = sourceGrade.Period,
                Score = sourceGrade.Score
            });
        }
    }

    public static void Export(SchoolData data, string path)
    {
        using var workbook = new XLWorkbook();
        var students = workbook.Worksheets.Add("Élèves");
        var headers = new[] { "Matricule", "Nom", "Prénom", "Sexe", "Date de naissance", "Lieu de naissance" };
        for (var column = 0; column < headers.Length; column++)
            students.Cell(1, column + 1).Value = headers[column];

        var row = 2;
        foreach (var student in data.Students.OrderBy(x => x.LastName).ThenBy(x => x.FirstName))
        {
            students.Cell(row, 1).Value = student.RegistrationNumber;
            students.Cell(row, 2).Value = student.LastName;
            students.Cell(row, 3).Value = student.FirstName;
            students.Cell(row, 4).Value = student.Sex;
            if (student.BirthDate.HasValue)
                students.Cell(row, 5).Value = student.BirthDate.Value;
            students.Cell(row, 6).Value = student.BirthPlace;
            row++;
        }
        FormatHeader(students, headers.Length);

        var notes = workbook.Worksheets.Add("Notes");
        var noteHeaders = new[] { "Matricule", "Élève", "Matière", "Coefficient", "Période", "Note /20" };
        for (var column = 0; column < noteHeaders.Length; column++)
            notes.Cell(1, column + 1).Value = noteHeaders[column];

        row = 2;
        foreach (var grade in data.Grades.OrderBy(x => x.Period).ThenBy(x => x.StudentId))
        {
            var student = data.Students.FirstOrDefault(x => x.Id == grade.StudentId);
            var subject = data.Subjects.FirstOrDefault(x => x.Id == grade.SubjectId);
            if (student is null || subject is null || !grade.Score.HasValue)
                continue;

            notes.Cell(row, 1).Value = student.RegistrationNumber;
            notes.Cell(row, 2).Value = student.FullName;
            notes.Cell(row, 3).Value = subject.Name;
            notes.Cell(row, 4).Value = subject.Coefficient;
            notes.Cell(row, 5).Value = grade.Period;
            notes.Cell(row, 6).Value = grade.Score.Value;
            row++;
        }
        FormatHeader(notes, noteHeaders.Length);
        workbook.SaveAs(path);
    }

    private static void FormatHeader(IXLWorksheet sheet, int columnCount)
    {
        var header = sheet.Range(1, 1, 1, columnCount);
        header.Style.Font.Bold = true;
        header.Style.Font.FontColor = XLColor.White;
        header.Style.Fill.BackgroundColor = XLColor.FromHtml("#263B67");
        sheet.SheetView.FreezeRows(1);
        sheet.Columns().AdjustToContents();
    }

    private static IXLWorksheet? FindRosterSheet(XLWorkbook workbook) =>
        workbook.Worksheets.FirstOrDefault(sheet =>
            Enumerable.Range(1, 10).Any(row =>
                Enumerable.Range(1, 12).Any(column => Normalize(CellText(sheet.Cell(row, column))).Contains("matricule"))));

    private static void ReadSubjectsFromMonthSheets(XLWorkbook workbook, SchoolData data)
    {
        var sheet = workbook.Worksheets.FirstOrDefault(x => PeriodCatalog.IsMonth(x.Name));
        if (sheet is null)
            return;

        for (var column = 6; column <= 17; column++)
        {
            var name = CellText(sheet.Cell(5, column));
            if (string.IsNullOrWhiteSpace(name))
                continue;

            data.Subjects.Add(new Subject
            {
                Name = name,
                Coefficient = ReadNumber(sheet.Cell(4, column)) ?? 1,
                Order = data.Subjects.Count + 1
            });
        }
    }

    private static void ReadProfile(SchoolProfile profile, IXLWorksheet? settings, IXLWorksheet roster)
    {
        if (settings is not null)
        {
            var className = CellText(settings.Cell(4, 2));
            var teacher = CellText(settings.Cell(6, 2));
            if (!string.IsNullOrWhiteSpace(className)) profile.ClassName = className;
            if (!string.IsNullOrWhiteSpace(teacher)) profile.ClassTeacher = teacher;
        }

        var heading = CellText(roster.Cell(2, 1));
        var match = Regex.Match(heading,
            @"École\s*:\s*(?<school>.*?)\s*\|\s*Classe\s*:\s*(?<class>.*?)\s*\|\s*Année scolaire\s*:\s*(?<year>.*)",
            RegexOptions.IgnoreCase);
        if (match.Success)
        {
            profile.SchoolName = match.Groups["school"].Value.Trim();
            profile.ClassName = match.Groups["class"].Value.Trim();
            profile.SchoolYear = match.Groups["year"].Value.Trim();
        }
    }

    private static DateTime? ReadDate(IXLCell cell)
    {
        if (cell.TryGetValue<DateTime>(out var value))
            return value;
        return DateTime.TryParse(CellText(cell), FrenchCulture, DateTimeStyles.None, out var parsed) ? parsed : null;
    }

    private static double? ReadNumber(IXLCell cell)
    {
        if (cell.IsEmpty())
            return null;
        if (cell.TryGetValue<double>(out var value))
            return value;
        var text = CellText(cell);
        if (double.TryParse(text, NumberStyles.Any, FrenchCulture, out value) ||
            double.TryParse(text, NumberStyles.Any, CultureInfo.InvariantCulture, out value))
            return value;
        return null;
    }

    private static string CellText(IXLCell cell)
    {
        try { return cell.GetFormattedString().Trim(); }
        catch { return cell.GetString().Trim(); }
    }

    private static string Normalize(string? value)
    {
        if (string.IsNullOrWhiteSpace(value)) return "";
        var decomposed = value.Trim().Normalize(NormalizationForm.FormD);
        return new string(decomposed.Where(ch => CharUnicodeInfo.GetUnicodeCategory(ch) != UnicodeCategory.NonSpacingMark).ToArray())
            .ToLowerInvariant();
    }
}
