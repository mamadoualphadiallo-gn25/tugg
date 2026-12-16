using System;
using System.Collections.Generic;
using System.Linq;

namespace BulletinScolaire.Models;

public sealed class SchoolData
{
    public SchoolProfile Profile { get; set; } = new();
    public List<Student> Students { get; set; } = [];
    public List<Subject> Subjects { get; set; } = DefaultSubjects();
    public List<GradeRecord> Grades { get; set; } = [];

    public static List<Subject> DefaultSubjects() =>
    [
        new() { Name = "Géographie", Coefficient = 1, Order = 1 },
        new() { Name = "Mathématique", Coefficient = 2, Order = 2 },
        new() { Name = "Biologie", Coefficient = 1, Order = 3 },
        new() { Name = "Rédaction", Coefficient = 1, Order = 4 },
        new() { Name = "Histoire", Coefficient = 1, Order = 5 },
        new() { Name = "Physique", Coefficient = 1, Order = 6 },
        new() { Name = "ECM", Coefficient = 1, Order = 7 },
        new() { Name = "Chimie", Coefficient = 1, Order = 8 },
        new() { Name = "Dictée et Questions", Coefficient = 2, Order = 9 }
    ];
}

public sealed class SchoolProfile
{
    public string Ministry { get; set; } = "MEPU-A";
    public string Region { get; set; } = "IRE : CONAKRY";
    public string District { get; set; } = "DEP/DCE : TOMBOLIA";
    public string SchoolName { get; set; } = "COMPLEXE SCOLAIRE NIALY INTERNATIONAL DE GUINEE";
    public string Slogan { get; set; } = "Excellence – Rigueur – Qualité";
    public string SchoolYear { get; set; } = "2025-2026";
    public string ClassName { get; set; } = "6ème";
    public string City { get; set; } = "CONAKRY";
    public string ClassTeacher { get; set; } = "";
    public string Director { get; set; } = "";
}

public sealed class Student
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string RegistrationNumber { get; set; } = "";
    public string LastName { get; set; } = "";
    public string FirstName { get; set; } = "";
    public string Sex { get; set; } = "";
    public DateTime? BirthDate { get; set; }
    public string BirthPlace { get; set; } = "";
    public string FullName => string.Join(" ", new[] { LastName, FirstName }.Where(x => !string.IsNullOrWhiteSpace(x)));
}

public sealed class Subject
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string Name { get; set; } = "";
    public double Coefficient { get; set; } = 1;
    public int Order { get; set; }
}

public sealed class GradeRecord
{
    public Guid StudentId { get; set; }
    public Guid SubjectId { get; set; }
    public string Period { get; set; } = "";
    public double? Score { get; set; }
}

public static class PeriodCatalog
{
    public static readonly string[] Months =
    [
        "Septembre", "Octobre", "Novembre", "Décembre", "Janvier",
        "Février", "Mars", "Avril", "Mai", "Juin"
    ];

    public static readonly string[] Terms = ["Trimestre 1", "Trimestre 2", "Trimestre 3"];
    public static readonly string[] All = [.. Months, .. Terms, "Note Finale"];

    public static bool IsMonth(string period) =>
        Months.Any(x => string.Equals(x, period?.Trim(), StringComparison.OrdinalIgnoreCase));

    public static string[] MonthsInTerm(string term) => term switch
    {
        "Trimestre 1" => ["Octobre", "Novembre", "Décembre"],
        "Trimestre 2" => ["Janvier", "Février", "Mars"],
        "Trimestre 3" => ["Avril", "Mai", "Juin"],
        _ => []
    };
}
