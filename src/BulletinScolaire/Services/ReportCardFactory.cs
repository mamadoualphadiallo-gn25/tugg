using System;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Documents;
using System.Windows.Media;
using BulletinScolaire.Models;
using BulletinScolaire.Services;

namespace BulletinScolaire;

public static class ReportCardFactory
{
    private static readonly Brush Ink = Brush("#253044");
    private static readonly Brush Muted = Brush("#667085");
    private static readonly Brush Border = Brush("#374151");
    private static readonly Brush HeaderPink = Brush("#C54291");

    public static FlowDocument Build(SchoolData data, Student student, string period)
    {
        var document = new FlowDocument
        {
            FontFamily = new FontFamily("Arial"),
            FontSize = 10.5,
            Foreground = Ink,
            PageWidth = 793.7,
            PageHeight = 1122.5,
            PagePadding = new Thickness(38, 32, 38, 32),
            ColumnWidth = 717
        };

        var government = CreateTable(2.1, 6.4, 1.2);
        government.RowGroups[0].Rows.Add(new TableRow
        {
            Cells =
            {
                Cell($"{data.Profile.Ministry}\n{data.Profile.Region}\n{data.Profile.District}", FontSize: 9, Bold: true, Align: TextAlignment.Left, Padding: new Thickness(4)),
                Cell("RÉPUBLIQUE DE GUINÉE\nTravail – Justice – Solidarité", FontSize: 15, Bold: true, Align: TextAlignment.Center, Padding: new Thickness(4)),
                Cell("✦\nÉCOLE", FontSize: 9, Bold: true, Align: TextAlignment.Center, Padding: new Thickness(4))
            }
        });
        document.Blocks.Add(government);

        var school = CreateTable(0.35, 0.35, 0.35, 8.95);
        var flagRow = new TableRow();
        flagRow.Cells.Add(ColorCell("#C43D50"));
        flagRow.Cells.Add(ColorCell("#E2BD42"));
        flagRow.Cells.Add(ColorCell("#2E9366"));
        flagRow.Cells.Add(Cell(data.Profile.SchoolName.ToUpperInvariant() + "\n" + data.Profile.Slogan,
            FontSize: 13, Bold: true, Align: TextAlignment.Center, Padding: new Thickness(8, 6, 8, 6)));
        school.RowGroups[0].Rows.Add(flagRow);
        document.Blocks.Add(new Paragraph(new Run(" ")) { Margin = new Thickness(0, 0, 0, 1) });
        document.Blocks.Add(school);
        document.Blocks.Add(new BlockUIContainer(new Border { Height = 5, Background = Brush("#2C3038"), Margin = new Thickness(0, 8, 0, 7) }));

        var title = new Paragraph(new Run($"BULLETIN DE NOTES — {period.ToUpperInvariant()}"))
        {
            FontSize = 20,
            FontWeight = FontWeights.Bold,
            TextAlignment = TextAlignment.Center,
            TextDecorations = TextDecorations.Underline,
            Margin = new Thickness(0, 8, 0, 20)
        };
        document.Blocks.Add(title);

        var studentInfo = CreateTable(5, 5);
        studentInfo.RowGroups[0].Rows.Add(new TableRow
        {
            Cells =
            {
                Cell($"Matricule :  {Value(student.RegistrationNumber)}\nNom :  {Value(student.LastName)}\nPrénom :  {Value(student.FirstName)}\nNé(e) le :  {student.BirthDate?.ToString("dd/MM/yyyy") ?? "—"}",
                    FontSize: 11, Align: TextAlignment.Left, Padding: new Thickness(12, 8, 8, 8)),
                Cell($"Évaluation :  {period}\nAnnée scolaire :  {data.Profile.SchoolYear}\nClasse :  {data.Profile.ClassName}",
                    FontSize: 11, Align: TextAlignment.Left, Padding: new Thickness(12, 8, 8, 8))
            }
        });
        document.Blocks.Add(studentInfo);
        document.Blocks.Add(new Paragraph(new Run(" ")) { Margin = new Thickness(0, 0, 0, 10) });

        var subjects = data.Subjects.OrderBy(x => x.Order).ToList();
        var table = CreateTable(0.45, 3.3, 1.25, 1.15, 2.75);
        var header = new TableRow();
        foreach (var label in new[] { "N", "MATIÈRES", "COEFFICIENT", "NOTES", "APPRÉCIATION" })
            header.Cells.Add(Cell(label, HeaderPink, Brushes.White, 10, true, TextAlignment.Center, new Thickness(5, 7, 5, 7)));
        table.RowGroups[0].Rows.Add(header);

        var coefficientTotal = 0d;
        for (var i = 0; i < subjects.Count; i++)
        {
            var subject = subjects[i];
            var score = GradeCalculator.GetSubjectScore(data, student.Id, subject.Id, period);
            if (score.HasValue)
                coefficientTotal += subject.Coefficient;

            var background = i % 2 == 0 ? Brushes.White : Brush("#F7F7F9");
            var row = new TableRow();
            row.Cells.Add(Cell((i + 1).ToString(), background, Ink, 10, false, TextAlignment.Center, new Thickness(5, 4, 5, 4)));
            row.Cells.Add(Cell(subject.Name, background, Ink, 10, true, TextAlignment.Left, new Thickness(7, 4, 5, 4)));
            row.Cells.Add(Cell(subject.Coefficient.ToString("0.##"), background, Ink, 10, false, TextAlignment.Center, new Thickness(5, 4, 5, 4)));
            row.Cells.Add(Cell(score?.ToString("0.##") ?? "", background, Ink, 10, false, TextAlignment.Center, new Thickness(5, 4, 5, 4)));
            row.Cells.Add(Cell(score.HasValue ? GradeCalculator.Appreciation(score) : "", background, Ink, 9, false, TextAlignment.Center, new Thickness(5, 4, 5, 4)));
            table.RowGroups[0].Rows.Add(row);
        }

        var totalRow = new TableRow();
        totalRow.Cells.Add(Cell("TOTAL", Brush("#F0ECF0"), Ink, 9, true, TextAlignment.Center, new Thickness(5, 5, 5, 5)));
        totalRow.Cells.Add(Cell("", Brush("#F0ECF0"), Ink, 9, true, TextAlignment.Left, new Thickness(5)));
        totalRow.Cells.Add(Cell(coefficientTotal.ToString("0.##"), Brush("#F0ECF0"), Ink, 9, true, TextAlignment.Center, new Thickness(5)));
        totalRow.Cells.Add(Cell("", Brush("#F0ECF0"), Ink, 9, true, TextAlignment.Center, new Thickness(5)));
        totalRow.Cells.Add(Cell("", Brush("#F0ECF0"), Ink, 9, true, TextAlignment.Center, new Thickness(5)));
        table.RowGroups[0].Rows.Add(totalRow);
        document.Blocks.Add(table);

        var average = GradeCalculator.GetAverage(data, student.Id, period);
        var rank = GradeCalculator.GetRank(data, student.Id, period);
        var summary = CreateTable(1, 1);
        summary.RowGroups[0].Rows.Add(new TableRow
        {
            Cells =
            {
                Cell($"MOYENNE GÉNÉRALE :  {FormatAverage(average)}\n\nAPPRÉCIATION :  {GradeCalculator.Mention(average)}",
                    FontSize: 12, Bold: true, Align: TextAlignment.Left, Padding: new Thickness(10, 9, 10, 9)),
                Cell($"RANG :  {rank?.ToString() ?? "—"}\n\nMENTION :  {GradeCalculator.Mention(average)}",
                    FontSize: 12, Bold: true, Align: TextAlignment.Left, Padding: new Thickness(10, 9, 10, 9))
            }
        });
        document.Blocks.Add(new Paragraph(new Run(" ")) { Margin = new Thickness(0, 0, 0, 4) });
        document.Blocks.Add(summary);

        document.Blocks.Add(new Paragraph(new Run($"{data.Profile.City.ToUpperInvariant()}, le {DateTime.Now:dd/MM/yyyy}"))
        {
            TextAlignment = TextAlignment.Right,
            FontSize = 11,
            Margin = new Thickness(0, 15, 0, 4)
        });

        var signature = CreateTable(1, 1, 1);
        signature.RowGroups[0].Rows.Add(new TableRow
        {
            Cells =
            {
                Cell("PARENT / TUTEUR(RICE)\n\n\nSignature", FontSize: 9, Bold: true, Align: TextAlignment.Center, Padding: new Thickness(5)),
                Cell("CACHET DE L'ÉTABLISSEMENT\n\n\n", FontSize: 9, Bold: true, Align: TextAlignment.Center, Padding: new Thickness(5)),
                Cell($"DIRECTEUR\n{Value(data.Profile.Director)}\n\nSignature", FontSize: 9, Bold: true, Align: TextAlignment.Center, Padding: new Thickness(5))
            }
        });
        document.Blocks.Add(signature);
        document.Blocks.Add(new Paragraph(new Run("Document généré par Bulletin Scolaire"))
        {
            FontSize = 8,
            Foreground = Muted,
            TextAlignment = TextAlignment.Center,
            Margin = new Thickness(0, 12, 0, 0)
        });

        return document;
    }

    private static Table CreateTable(params double[] widths)
    {
        var table = new Table { CellSpacing = 0 };
        foreach (var width in widths)
            table.Columns.Add(new TableColumn { Width = new GridLength(width, GridUnitType.Star) });
        table.RowGroups.Add(new TableRowGroup());
        return table;
    }

    private static TableCell Cell(
        string text,
        Brush? background = null,
        Brush? foreground = null,
        double FontSize = 10,
        bool Bold = false,
        TextAlignment Align = TextAlignment.Left,
        Thickness? Padding = null)
    {
        var paragraph = new Paragraph(new Run(text))
        {
            Margin = new Thickness(0),
            FontSize = FontSize,
            FontWeight = Bold ? FontWeights.Bold : FontWeights.Normal,
            Foreground = foreground ?? Ink,
            TextAlignment = Align
        };

        return new TableCell(paragraph)
        {
            Background = background ?? Brushes.White,
            BorderBrush = Border,
            BorderThickness = new Thickness(0.55),
            Padding = Padding ?? new Thickness(5, 4, 5, 4)
        };
    }

    private static TableCell ColorCell(string color) =>
        new(new Paragraph(new Run("\u00A0")) { Margin = new Thickness(0), FontSize = 8 })
        {
            Background = Brush(color),
            BorderThickness = new Thickness(0),
            Padding = new Thickness(0)
        };

    private static Brush Brush(string color) => new SolidColorBrush((Color)ColorConverter.ConvertFromString(color));
    private static string Value(string? value) => string.IsNullOrWhiteSpace(value) ? "—" : value.Trim();
    private static string FormatAverage(double? value) => value.HasValue ? $"{value.Value:0.00} / 20" : "—";
}

internal sealed class ReportPreviewWindow : Window
{
    private readonly FlowDocument _document;

    public ReportPreviewWindow(FlowDocument document)
    {
        _document = document;
        Title = "Aperçu du bulletin";
        Width = 1060;
        Height = 820;
        MinWidth = 820;
        MinHeight = 640;
        WindowStartupLocation = WindowStartupLocation.CenterOwner;
        Background = new SolidColorBrush(Color.FromRgb(242, 244, 248));

        var layout = new DockPanel();
        var toolbar = new Border
        {
            Background = Brushes.White,
            Padding = new Thickness(18, 12, 18, 12),
            BorderBrush = new SolidColorBrush(Color.FromRgb(224, 229, 238)),
            BorderThickness = new Thickness(0, 0, 0, 1)
        };
        var buttons = new StackPanel { Orientation = Orientation.Horizontal, HorizontalAlignment = HorizontalAlignment.Right };
        var hint = new TextBlock
        {
            Text = "Pour créer un PDF, choisissez « Microsoft Print to PDF » dans la fenêtre d'impression.",
            VerticalAlignment = VerticalAlignment.Center,
            Foreground = new SolidColorBrush(Color.FromRgb(102, 112, 133)),
            FontSize = 12
        };
        DockPanel.SetDock(hint, Dock.Left);
        buttons.Children.Add(hint);

        var print = new Button
        {
            Content = "Imprimer / PDF",
            Padding = new Thickness(16, 9, 16, 9),
            Margin = new Thickness(18, 0, 8, 0),
            Background = new SolidColorBrush(Color.FromRgb(66, 88, 232)),
            Foreground = Brushes.White,
            BorderThickness = new Thickness(0),
            FontWeight = FontWeights.SemiBold
        };
        print.Click += Print_Click;
        buttons.Children.Add(print);

        var close = new Button { Content = "Fermer", Padding = new Thickness(14, 9, 14, 9) };
        close.Click += (_, _) => Close();
        buttons.Children.Add(close);
        toolbar.Child = buttons;
        DockPanel.SetDock(toolbar, Dock.Top);
        layout.Children.Add(toolbar);

        var viewer = new FlowDocumentScrollViewer
        {
            Document = _document,
            VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
            HorizontalScrollBarVisibility = ScrollBarVisibility.Auto,
            IsToolBarVisible = false,
            Zoom = 90,
            Background = new SolidColorBrush(Color.FromRgb(242, 244, 248)),
            Padding = new Thickness(18)
        };
        layout.Children.Add(viewer);
        Content = layout;
    }

    private void Print_Click(object sender, RoutedEventArgs e)
    {
        var dialog = new PrintDialog();
        if (dialog.ShowDialog() != true)
            return;

        var paginator = ((IDocumentPaginatorSource)_document).DocumentPaginator;
        paginator.PageSize = new Size(dialog.PrintableAreaWidth, dialog.PrintableAreaHeight);
        dialog.PrintDocument(paginator, "Bulletin de notes");
    }
}
