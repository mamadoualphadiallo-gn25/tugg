using System;
using System.Collections.Generic;
using System.Linq;
using BulletinScolaire.Models;

namespace BulletinScolaire.Services;

public static class GradeCalculator
{
    public static double? GetAverage(SchoolData data, Guid studentId, string period)
    {
        if (string.Equals(period, "Note Finale", StringComparison.OrdinalIgnoreCase))
            return Mean(PeriodCatalog.Terms.Select(x => GetAverage(data, studentId, x)));

        var months = PeriodCatalog.MonthsInTerm(period);
        if (months.Length > 0)
            return Mean(months.Select(x => GetMonthlyAverage(data, studentId, x)));

        return GetMonthlyAverage(data, studentId, period);
    }

    public static double? GetMonthlyAverage(SchoolData data, Guid studentId, string month)
    {
        var records = data.Grades
            .Where(x => x.StudentId == studentId &&
                        string.Equals(x.Period, month, StringComparison.OrdinalIgnoreCase) &&
                        x.Score.HasValue)
            .ToList();

        var scored = records
            .Select(record => new
            {
                record.Score,
                Subject = data.Subjects.FirstOrDefault(s => s.Id == record.SubjectId)
            })
            .Where(x => x.Subject is not null && x.Subject.Coefficient > 0)
            .ToList();

        var totalWeight = scored.Sum(x => x.Subject!.Coefficient);
        if (totalWeight <= 0)
            return null;

        return scored.Sum(x => x.Score!.Value * x.Subject!.Coefficient) / totalWeight;
    }

    public static double? GetSubjectScore(SchoolData data, Guid studentId, Guid subjectId, string period)
    {
        if (string.Equals(period, "Note Finale", StringComparison.OrdinalIgnoreCase))
            return Mean(PeriodCatalog.Terms.Select(x => GetSubjectScore(data, studentId, subjectId, x)));

        var months = PeriodCatalog.MonthsInTerm(period);
        if (months.Length > 0)
            return Mean(months.Select(x => GetDirectScore(data, studentId, subjectId, x)));

        return GetDirectScore(data, studentId, subjectId, period);
    }

    public static double? GetDirectScore(SchoolData data, Guid studentId, Guid subjectId, string period) =>
        data.Grades.LastOrDefault(x => x.StudentId == studentId &&
                                       x.SubjectId == subjectId &&
                                       string.Equals(x.Period, period, StringComparison.OrdinalIgnoreCase))
            ?.Score;

    public static int? GetRank(SchoolData data, Guid studentId, string period)
    {
        var selectedAverage = GetAverage(data, studentId, period);
        if (!selectedAverage.HasValue)
            return null;

        var higher = data.Students
            .Select(student => GetAverage(data, student.Id, period))
            .Count(average => average.HasValue && average.Value > selectedAverage.Value);

        return higher + 1;
    }

    public static double? GetClassAverage(SchoolData data, string period) =>
        Mean(data.Students.Select(student => GetAverage(data, student.Id, period)));

    public static int CountBelowThreshold(SchoolData data, string period, double threshold = 10) =>
        data.Students.Count(student =>
        {
            var average = GetAverage(data, student.Id, period);
            return average.HasValue && average.Value < threshold;
        });

    public static double TotalCoefficient(SchoolData data, Guid studentId, string period)
    {
        var scoredSubjectIds = data.Grades
            .Where(x => x.StudentId == studentId &&
                        string.Equals(x.Period, period, StringComparison.OrdinalIgnoreCase) &&
                        x.Score.HasValue)
            .Select(x => x.SubjectId)
            .ToHashSet();

        return data.Subjects.Where(x => scoredSubjectIds.Contains(x.Id) && x.Coefficient > 0)
            .Sum(x => x.Coefficient);
    }

    public static string Mention(double? average)
    {
        if (!average.HasValue) return "Non classé";
        if (average.Value >= 18) return "Excellent";
        if (average.Value >= 16) return "Très bien";
        if (average.Value >= 14) return "Bien";
        if (average.Value >= 12) return "Assez bien";
        if (average.Value >= 10) return "Passable";
        return "Insuffisant";
    }

    public static string Appreciation(double? score) => Mention(score);

    private static double? Mean(IEnumerable<double?> values)
    {
        var present = values.Where(x => x.HasValue).Select(x => x!.Value).ToList();
        return present.Count == 0 ? null : present.Average();
    }
}
