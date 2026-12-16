using System;
using System.Linq;
using BulletinScolaire.Models;
using BulletinScolaire.Services;
using Xunit;

namespace BulletinScolaire.Tests;

public sealed class GradeCalculatorTests
{
    [Fact]
    public void MonthlyAverageUsesCoefficientsAndIgnoresUnmarkedSubjects()
    {
        var data = new SchoolData();
        var student = new Student { LastName = "Diallo" };
        var math = new Subject { Name = "Mathématique", Coefficient = 2 };
        var biology = new Subject { Name = "Biologie", Coefficient = 1 };
        var writing = new Subject { Name = "Rédaction", Coefficient = 1 };
        data.Students.Add(student);
        data.Subjects.AddRange([math, biology, writing]);
        data.Grades.AddRange([
            new GradeRecord { StudentId = student.Id, SubjectId = math.Id, Period = "Octobre", Score = 10 },
            new GradeRecord { StudentId = student.Id, SubjectId = biology.Id, Period = "Octobre", Score = 16 }
        ]);

        Assert.Equal(12d, GradeCalculator.GetAverage(data, student.Id, "Octobre")!.Value);
        Assert.Equal(3d, GradeCalculator.TotalCoefficient(data, student.Id, "Octobre"));
    }

    [Fact]
    public void TermAverageIsTheMeanOfAvailableMonthlyAverages()
    {
        var data = new SchoolData();
        var student = new Student { LastName = "Diallo" };
        var subject = new Subject { Name = "Histoire", Coefficient = 1 };
        data.Students.Add(student);
        data.Subjects.Add(subject);
        data.Grades.AddRange([
            new GradeRecord { StudentId = student.Id, SubjectId = subject.Id, Period = "Octobre", Score = 10 },
            new GradeRecord { StudentId = student.Id, SubjectId = subject.Id, Period = "Novembre", Score = 14 }
        ]);

        Assert.Equal(12d, GradeCalculator.GetAverage(data, student.Id, "Trimestre 1")!.Value);
    }

    [Fact]
    public void TiedStudentsShareRankAndTheNextRankIsSkipped()
    {
        var data = new SchoolData();
        var subject = new Subject { Name = "Mathématique", Coefficient = 1 };
        data.Subjects.Add(subject);
        var first = new Student { LastName = "A" };
        var tied = new Student { LastName = "B" };
        var third = new Student { LastName = "C" };
        data.Students.AddRange([first, tied, third]);
        data.Grades.AddRange([
            new GradeRecord { StudentId = first.Id, SubjectId = subject.Id, Period = "Octobre", Score = 15 },
            new GradeRecord { StudentId = tied.Id, SubjectId = subject.Id, Period = "Octobre", Score = 15 },
            new GradeRecord { StudentId = third.Id, SubjectId = subject.Id, Period = "Octobre", Score = 12 }
        ]);

        Assert.Equal(1, GradeCalculator.GetRank(data, first.Id, "Octobre")!.Value);
        Assert.Equal(1, GradeCalculator.GetRank(data, tied.Id, "Octobre")!.Value);
        Assert.Equal(3, GradeCalculator.GetRank(data, third.Id, "Octobre")!.Value);
    }

    [Fact]
    public void SubjectAndAverageCalculationsAreEmptyWhenNoScoresExist()
    {
        var data = new SchoolData();
        var student = new Student { LastName = "A" };
        data.Students.Add(student);

        Assert.Null(GradeCalculator.GetAverage(data, student.Id, "Octobre"));
        Assert.Equal("Non classé", GradeCalculator.Mention(null));
    }
}
