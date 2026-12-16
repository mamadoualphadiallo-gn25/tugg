using System;
using System.Globalization;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using Microsoft.Win32;
using BulletinScolaire.Models;
using BulletinScolaire.Services;

namespace BulletinScolaire;

public partial class MainWindow : Window
{
    private readonly DataStore _store = new();
    private SchoolData _data = new();

    public MainWindow()
    {
        InitializeComponent();
    }

    private void Window_Loaded(object sender, RoutedEventArgs e)
    {
        try
        {
            _data = _store.Load();
        }
        catch (Exception ex)
        {
            MessageBox.Show(this,
                "Le fichier de données local ne peut pas être lu. Il n'a pas été remplacé. Vérifiez la sauvegarde ou restaurez un fichier JSON valide.\n\n" + ex.Message,
                "Données à vérifier", MessageBoxButton.OK, MessageBoxImage.Warning);
            _data = new SchoolData();
        }

        RefreshAll();
    }

    private void RefreshAll()
    {
        StudentsGrid.ItemsSource = null;
        StudentsGrid.ItemsSource = _data.Students.OrderBy(x => x.LastName).ThenBy(x => x.FirstName).ToList();

        SubjectsGrid.ItemsSource = null;
        SubjectsGrid.ItemsSource = _data.Subjects.OrderBy(x => x.Order).ToList();

        var currentPeriod = PeriodComboBox.SelectedItem as string;
        PeriodComboBox.SelectionChanged -= GradeSelection_Changed;
        PeriodComboBox.ItemsSource = PeriodCatalog.Months;
        PeriodComboBox.SelectedItem = PeriodCatalog.IsMonth(currentPeriod ?? "") ? currentPeriod : "Octobre";
        PeriodComboBox.SelectionChanged += GradeSelection_Changed;

        var dashboardPeriod = DashboardPeriodComboBox.SelectedItem as string;
        DashboardPeriodComboBox.SelectionChanged -= DashboardPeriod_SelectionChanged;
        DashboardPeriodComboBox.ItemsSource = PeriodCatalog.All;
        DashboardPeriodComboBox.SelectedItem = PeriodCatalog.All.Contains(dashboardPeriod ?? "") ? dashboardPeriod : "Octobre";
        DashboardPeriodComboBox.SelectionChanged += DashboardPeriod_SelectionChanged;

        SubjectComboBox.SelectionChanged -= GradeSelection_Changed;
        SubjectComboBox.ItemsSource = _data.Subjects.OrderBy(x => x.Order).ToList();
        SubjectComboBox.SelectedItem = _data.Subjects.FirstOrDefault();
        SubjectComboBox.SelectionChanged += GradeSelection_Changed;

        RefreshGradeRows();
        RefreshDashboard();
        LoadSettings();
    }

    private void RefreshDashboard()
    {
        StudentCountText.Text = _data.Students.Count.ToString(CultureInfo.CurrentCulture);
        SubjectCountText.Text = _data.Subjects.Count.ToString(CultureInfo.CurrentCulture);
        var period = DashboardPeriodComboBox.SelectedItem as string ?? "Octobre";
        var classAverage = GradeCalculator.GetClassAverage(_data, period);
        ClassAverageText.Text = classAverage.HasValue ? classAverage.Value.ToString("0.00", CultureInfo.CurrentCulture) : "—";
        BelowThresholdText.Text = GradeCalculator.CountBelowThreshold(_data, period).ToString(CultureInfo.CurrentCulture);

        TopStudentsGrid.ItemsSource = _data.Students
            .Select(student => new StudentSummary
            {
                StudentId = student.Id,
                RegistrationNumber = student.RegistrationNumber,
                FullName = student.FullName,
                Average = GradeCalculator.GetAverage(_data, student.Id, period),
                Rank = GradeCalculator.GetRank(_data, student.Id, period)
            })
            .Where(x => x.Average.HasValue)
            .OrderBy(x => x.Rank)
            .ThenBy(x => x.FullName)
            .Take(10)
            .Select(x => new StudentSummary
            {
                StudentId = x.StudentId,
                RegistrationNumber = x.RegistrationNumber,
                FullName = x.FullName,
                Average = x.Average,
                Rank = x.Rank,
                AverageText = x.Average!.Value.ToString("0.00", CultureInfo.CurrentCulture),
                Mention = GradeCalculator.Mention(x.Average)
            })
            .ToList();
    }

    private void RefreshGradeRows()
    {
        if (GradesGrid is null)
            return;

        var subject = SubjectComboBox.SelectedItem as Subject;
        var period = PeriodComboBox.SelectedItem as string;
        if (subject is null || string.IsNullOrWhiteSpace(period))
        {
            GradesGrid.ItemsSource = null;
            return;
        }

        GradesGrid.ItemsSource = _data.Students
            .OrderBy(x => x.LastName).ThenBy(x => x.FirstName)
            .Select(student => new GradeGridRow
            {
                StudentId = student.Id,
                RegistrationNumber = student.RegistrationNumber,
                LastName = student.LastName,
                FirstName = student.FirstName,
                ScoreText = GradeCalculator.GetDirectScore(_data, student.Id, subject.Id, period)
                    ?.ToString("0.##", CultureInfo.CurrentCulture) ?? ""
            })
            .ToList();
    }

    private void LoadSettings()
    {
        MinistryTextBox.Text = _data.Profile.Ministry;
        RegionTextBox.Text = _data.Profile.Region;
        DistrictTextBox.Text = _data.Profile.District;
        SchoolNameTextBox.Text = _data.Profile.SchoolName;
        SloganTextBox.Text = _data.Profile.Slogan;
        SchoolYearTextBox.Text = _data.Profile.SchoolYear;
        ClassNameTextBox.Text = _data.Profile.ClassName;
        CityTextBox.Text = _data.Profile.City;
        TeacherTextBox.Text = _data.Profile.ClassTeacher;
        DirectorTextBox.Text = _data.Profile.Director;
    }

    private void ShowPage(string page)
    {
        DashboardPage.Visibility = page == "dashboard" ? Visibility.Visible : Visibility.Collapsed;
        StudentsPage.Visibility = page == "students" ? Visibility.Visible : Visibility.Collapsed;
        GradesPage.Visibility = page == "grades" ? Visibility.Visible : Visibility.Collapsed;
        SubjectsPage.Visibility = page == "subjects" ? Visibility.Visible : Visibility.Collapsed;
        SettingsPage.Visibility = page == "settings" ? Visibility.Visible : Visibility.Collapsed;

        PageTitle.Text = page switch
        {
            "students" => "Élèves",
            "grades" => "Saisie des notes",
            "subjects" => "Matières",
            "settings" => "Établissement",
            _ => "Tableau de bord"
        };
        PageSubtitle.Text = page switch
        {
            "students" => "Gérez l'effectif et les informations des élèves.",
            "grades" => "Saisissez et enregistrez les notes par matière et par période.",
            "subjects" => "Configurez les matières et leurs coefficients.",
            "settings" => "Personnalisez l'en-tête imprimé sur vos bulletins.",
            _ => "Suivez les résultats et préparez les bulletins."
        };

        NavDashboard.Background = page == "dashboard" ? (System.Windows.Media.Brush)FindResource("Ink") : System.Windows.Media.Brushes.Transparent;
        NavStudents.Background = page == "students" ? (System.Windows.Media.Brush)FindResource("Ink") : System.Windows.Media.Brushes.Transparent;
        NavGrades.Background = page == "grades" ? (System.Windows.Media.Brush)FindResource("Ink") : System.Windows.Media.Brushes.Transparent;
        NavSubjects.Background = page == "subjects" ? (System.Windows.Media.Brush)FindResource("Ink") : System.Windows.Media.Brushes.Transparent;
        NavSettings.Background = page == "settings" ? (System.Windows.Media.Brush)FindResource("Ink") : System.Windows.Media.Brushes.Transparent;

        NavDashboard.Foreground = page == "dashboard" ? System.Windows.Media.Brushes.White : System.Windows.Media.Brushes.LightGray;
        NavStudents.Foreground = page == "students" ? System.Windows.Media.Brushes.White : System.Windows.Media.Brushes.LightGray;
        NavGrades.Foreground = page == "grades" ? System.Windows.Media.Brushes.White : System.Windows.Media.Brushes.LightGray;
        NavSubjects.Foreground = page == "subjects" ? System.Windows.Media.Brushes.White : System.Windows.Media.Brushes.LightGray;
        NavSettings.Foreground = page == "settings" ? System.Windows.Media.Brushes.White : System.Windows.Media.Brushes.LightGray;
    }

    private void NavDashboard_Click(object sender, RoutedEventArgs e) => ShowPage("dashboard");
    private void NavStudents_Click(object sender, RoutedEventArgs e) => ShowPage("students");
    private void NavGrades_Click(object sender, RoutedEventArgs e) => ShowPage("grades");
    private void NavSubjects_Click(object sender, RoutedEventArgs e) => ShowPage("subjects");
    private void NavSettings_Click(object sender, RoutedEventArgs e) => ShowPage("settings");

    private void DashboardPeriod_SelectionChanged(object sender, SelectionChangedEventArgs e)
    {
        if (IsLoaded)
            RefreshDashboard();
    }

    private void GradeSelection_Changed(object sender, SelectionChangedEventArgs e)
    {
        if (IsLoaded)
            RefreshGradeRows();
    }

    private void AddStudent_Click(object sender, RoutedEventArgs e)
    {
        var dialog = new StudentEditorWindow { Owner = this };
        if (dialog.ShowDialog() != true || dialog.Result is null)
            return;

        var candidate = dialog.Result;
        if (!string.IsNullOrWhiteSpace(candidate.RegistrationNumber) &&
            _data.Students.Any(x => string.Equals(x.RegistrationNumber.Trim(), candidate.RegistrationNumber.Trim(), StringComparison.OrdinalIgnoreCase)))
        {
            MessageBox.Show(this, "Ce matricule est déjà utilisé dans cette classe.", "Matricule déjà présent", MessageBoxButton.OK, MessageBoxImage.Information);
            return;
        }

        _data.Students.Add(candidate);
        PersistAndRefresh("Élève ajouté.");
    }

    private void DeleteStudent_Click(object sender, RoutedEventArgs e)
    {
        if (StudentsGrid.SelectedItem is not Student student)
        {
            MessageBox.Show(this, "Sélectionnez d'abord un élève.", "Aucun élève sélectionné", MessageBoxButton.OK, MessageBoxImage.Information);
            return;
        }

        var answer = MessageBox.Show(this,
            $"Supprimer {student.FullName} et toutes ses notes ?",
            "Confirmer la suppression", MessageBoxButton.YesNo, MessageBoxImage.Warning);
        if (answer != MessageBoxResult.Yes)
            return;

        _data.Students.RemoveAll(x => x.Id == student.Id);
        _data.Grades.RemoveAll(x => x.StudentId == student.Id);
        PersistAndRefresh("Élève et notes associées supprimés.");
    }

    private void SaveGrades_Click(object sender, RoutedEventArgs e)
    {
        GradesGrid.CommitEdit(DataGridEditingUnit.Cell, true);
        GradesGrid.CommitEdit(DataGridEditingUnit.Row, true);

        if (SubjectComboBox.SelectedItem is not Subject subject ||
            PeriodComboBox.SelectedItem is not string period)
            return;

        var rows = GradesGrid.ItemsSource?.Cast<GradeGridRow>().ToList() ?? [];
        foreach (var row in rows)
        {
            if (string.IsNullOrWhiteSpace(row.ScoreText))
                continue;

            if (!TryParseScore(row.ScoreText, out var score) || score < 0 || score > 20)
            {
                MessageBox.Show(this, $"La note de {row.LastName} {row.FirstName} doit être comprise entre 0 et 20.",
                    "Note invalide", MessageBoxButton.OK, MessageBoxImage.Warning);
                return;
            }
        }

        foreach (var row in rows)
        {
            var existing = _data.Grades.FirstOrDefault(x => x.StudentId == row.StudentId &&
                x.SubjectId == subject.Id &&
                string.Equals(x.Period, period, StringComparison.OrdinalIgnoreCase));

            if (string.IsNullOrWhiteSpace(row.ScoreText))
            {
                if (existing is not null) _data.Grades.Remove(existing);
                continue;
            }

            TryParseScore(row.ScoreText, out var score);
            if (existing is null)
            {
                _data.Grades.Add(new GradeRecord
                {
                    StudentId = row.StudentId,
                    SubjectId = subject.Id,
                    Period = period,
                    Score = score
                });
            }
            else
            {
                existing.Score = score;
            }
        }

        PersistAndRefresh("Notes enregistrées.");
    }

    private static bool TryParseScore(string text, out double score) =>
        double.TryParse(text, NumberStyles.Number, CultureInfo.CurrentCulture, out score) ||
        double.TryParse(text, NumberStyles.Number, CultureInfo.InvariantCulture, out score);

    private void AddSubject_Click(object sender, RoutedEventArgs e)
    {
        _data.Subjects.Add(new Subject { Name = "Nouvelle matière", Coefficient = 1, Order = _data.Subjects.Count + 1 });
        SubjectsGrid.ItemsSource = null;
        SubjectsGrid.ItemsSource = _data.Subjects.OrderBy(x => x.Order).ToList();
        SubjectsGrid.SelectedIndex = SubjectsGrid.Items.Count - 1;
        SubjectsGrid.ScrollIntoView(SubjectsGrid.SelectedItem);
    }

    private void RemoveSubject_Click(object sender, RoutedEventArgs e)
    {
        if (SubjectsGrid.SelectedItem is not Subject subject)
        {
            MessageBox.Show(this, "Sélectionnez d'abord une matière.", "Aucune matière sélectionnée", MessageBoxButton.OK, MessageBoxImage.Information);
            return;
        }

        if (MessageBox.Show(this, $"Supprimer « {subject.Name} » et les notes associées ?",
                "Confirmer la suppression", MessageBoxButton.YesNo, MessageBoxImage.Warning) != MessageBoxResult.Yes)
            return;

        _data.Subjects.RemoveAll(x => x.Id == subject.Id);
        _data.Grades.RemoveAll(x => x.SubjectId == subject.Id);
        PersistAndRefresh("Matière supprimée.");
    }

    private void SaveSubjects_Click(object sender, RoutedEventArgs e)
    {
        SubjectsGrid.CommitEdit(DataGridEditingUnit.Cell, true);
        SubjectsGrid.CommitEdit(DataGridEditingUnit.Row, true);

        if (_data.Subjects.Any(x => string.IsNullOrWhiteSpace(x.Name) || x.Coefficient <= 0))
        {
            MessageBox.Show(this, "Chaque matière doit avoir un nom et un coefficient supérieur à zéro.",
                "Matière invalide", MessageBoxButton.OK, MessageBoxImage.Warning);
            return;
        }

        if (_data.Subjects.GroupBy(x => x.Name.Trim(), StringComparer.OrdinalIgnoreCase).Any(x => x.Count() > 1))
        {
            MessageBox.Show(this, "Deux matières ne peuvent pas porter le même nom.", "Nom en double",
                MessageBoxButton.OK, MessageBoxImage.Warning);
            return;
        }

        for (var i = 0; i < _data.Subjects.Count; i++)
            _data.Subjects[i].Order = i + 1;
        PersistAndRefresh("Matières enregistrées.");
    }

    private void SaveSettings_Click(object sender, RoutedEventArgs e)
    {
        if (string.IsNullOrWhiteSpace(SchoolNameTextBox.Text) ||
            string.IsNullOrWhiteSpace(SchoolYearTextBox.Text) ||
            string.IsNullOrWhiteSpace(ClassNameTextBox.Text))
        {
            MessageBox.Show(this, "Le nom de l'établissement, l'année et la classe sont obligatoires.",
                "Informations manquantes", MessageBoxButton.OK, MessageBoxImage.Warning);
            return;
        }

        _data.Profile.Ministry = MinistryTextBox.Text.Trim();
        _data.Profile.Region = RegionTextBox.Text.Trim();
        _data.Profile.District = DistrictTextBox.Text.Trim();
        _data.Profile.SchoolName = SchoolNameTextBox.Text.Trim();
        _data.Profile.Slogan = SloganTextBox.Text.Trim();
        _data.Profile.SchoolYear = SchoolYearTextBox.Text.Trim();
        _data.Profile.ClassName = ClassNameTextBox.Text.Trim();
        _data.Profile.City = CityTextBox.Text.Trim();
        _data.Profile.ClassTeacher = TeacherTextBox.Text.Trim();
        _data.Profile.Director = DirectorTextBox.Text.Trim();
        PersistAndRefresh("En-tête du bulletin enregistré.");
    }

    private void ImportExcel_Click(object sender, RoutedEventArgs e)
    {
        var dialog = new OpenFileDialog
        {
            Title = "Importer un classeur de notes",
            Filter = "Classeur Excel (*.xlsx)|*.xlsx",
            CheckFileExists = true
        };
        if (dialog.ShowDialog(this) != true)
            return;

        try
        {
            var result = WorkbookService.Import(dialog.FileName);
            WorkbookService.MergeInto(_data, result.Data);
            _store.Save(_data);
            RefreshAll();
            StatusText.Text = $"{result.StudentCount} élèves, {result.SubjectCount} matières et {result.GradeCount} notes importés.";
            MessageBox.Show(this,
                $"Import terminé.\n\nÉlèves détectés : {result.StudentCount}\nMatières détectées : {result.SubjectCount}\nNotes mensuelles importées : {result.GradeCount}\n\nLes données ont été fusionnées avec les données locales.",
                "Import Excel terminé", MessageBoxButton.OK, MessageBoxImage.Information);
        }
        catch (Exception ex)
        {
            MessageBox.Show(this, "Le classeur n'a pas pu être importé. Vérifiez qu'il s'agit d'un fichier .xlsx avec un onglet d'inscription et des onglets mensuels.\n\n" + ex.Message,
                "Import impossible", MessageBoxButton.OK, MessageBoxImage.Error);
        }
    }

    private void ExportExcel_Click(object sender, RoutedEventArgs e)
    {
        var dialog = new SaveFileDialog
        {
            Title = "Exporter les élèves et les notes",
            Filter = "Classeur Excel (*.xlsx)|*.xlsx",
            FileName = "BulletinScolaire-Export.xlsx",
            DefaultExt = ".xlsx",
            AddExtension = true
        };
        if (dialog.ShowDialog(this) != true)
            return;

        try
        {
            WorkbookService.Export(_data, dialog.FileName);
            StatusText.Text = "Classeur Excel exporté.";
        }
        catch (Exception ex)
        {
            MessageBox.Show(this, "L'export Excel a échoué.\n\n" + ex.Message, "Export impossible",
                MessageBoxButton.OK, MessageBoxImage.Error);
        }
    }

    private void Backup_Click(object sender, RoutedEventArgs e)
    {
        var dialog = new SaveFileDialog
        {
            Title = "Enregistrer une copie de sauvegarde",
            Filter = "Sauvegarde JSON (*.json)|*.json",
            FileName = "BulletinScolaire-Sauvegarde.json",
            DefaultExt = ".json",
            AddExtension = true
        };
        if (dialog.ShowDialog(this) != true)
            return;

        try
        {
            DataStore.SaveToFile(_data, dialog.FileName);
            StatusText.Text = "Copie de sauvegarde créée.";
        }
        catch (Exception ex)
        {
            MessageBox.Show(this, "La sauvegarde n'a pas pu être créée.\n\n" + ex.Message,
                "Sauvegarde impossible", MessageBoxButton.OK, MessageBoxImage.Error);
        }
    }

    private void Restore_Click(object sender, RoutedEventArgs e)
    {
        var dialog = new OpenFileDialog
        {
            Title = "Restaurer une sauvegarde",
            Filter = "Sauvegarde JSON (*.json)|*.json",
            CheckFileExists = true
        };
        if (dialog.ShowDialog(this) != true)
            return;

        if (MessageBox.Show(this, "Les données locales actuelles seront remplacées. Créez une sauvegarde avant de continuer. Restaurer ce fichier ?",
                "Confirmer la restauration", MessageBoxButton.YesNo, MessageBoxImage.Warning) != MessageBoxResult.Yes)
            return;

        try
        {
            var restored = DataStore.LoadFromFile(dialog.FileName);
            _data = restored;
            _store.Save(_data);
            RefreshAll();
            StatusText.Text = "Sauvegarde restaurée.";
        }
        catch (Exception ex)
        {
            MessageBox.Show(this, "La sauvegarde n'a pas pu être restaurée. Les données locales actuelles sont conservées.\n\n" + ex.Message,
                "Restauration impossible", MessageBoxButton.OK, MessageBoxImage.Error);
        }
    }

    private void PrintReport_Click(object sender, RoutedEventArgs e)
    {
        var student = StudentsGrid.SelectedItem as Student;
        if (student is null && GradesGrid.SelectedItem is GradeGridRow gradeRow)
            student = _data.Students.FirstOrDefault(x => x.Id == gradeRow.StudentId);
        if (student is null && TopStudentsGrid.SelectedItem is StudentSummary summary)
            student = _data.Students.FirstOrDefault(x => x.Id == summary.StudentId);
        if (student is null)
        {
            var picker = new StudentPickerWindow(_data.Students, PeriodComboBox.SelectedItem as string ?? "Octobre")
            {
                Owner = this
            };
            if (picker.ShowDialog() != true)
                return;
            student = picker.SelectedStudent;
            if (picker.SelectedPeriod is not null)
                DashboardPeriodComboBox.SelectedItem = picker.SelectedPeriod;
        }

        if (student is null)
        {
            MessageBox.Show(this, "Ajoutez ou importez d'abord les élèves de la classe.", "Aucun élève",
                MessageBoxButton.OK, MessageBoxImage.Information);
            return;
        }

        var period = DashboardPeriodComboBox.SelectedItem as string ??
                     PeriodComboBox.SelectedItem as string ?? "Octobre";
        var document = ReportCardFactory.Build(_data, student, period);
        new ReportPreviewWindow(document) { Owner = this }.ShowDialog();
    }

    private void PersistAndRefresh(string message)
    {
        try
        {
            _store.Save(_data);
            RefreshAll();
            StatusText.Text = message;
        }
        catch (Exception ex)
        {
            MessageBox.Show(this, "Les changements n'ont pas pu être enregistrés. Vérifiez l'espace disque et les droits d'accès.\n\n" + ex.Message,
                "Enregistrement impossible", MessageBoxButton.OK, MessageBoxImage.Error);
        }
    }

    private sealed class GradeGridRow
    {
        public Guid StudentId { get; init; }
        public string RegistrationNumber { get; init; } = "";
        public string LastName { get; init; } = "";
        public string FirstName { get; init; } = "";
        public string ScoreText { get; set; } = "";
    }

    private sealed class StudentSummary
    {
        public Guid StudentId { get; init; }
        public int? Rank { get; init; }
        public string RegistrationNumber { get; init; } = "";
        public string FullName { get; init; } = "";
        public double? Average { get; init; }
        public string AverageText { get; init; } = "";
        public string Mention { get; init; } = "";
    }
}

internal sealed class StudentPickerWindow : Window
{
    private readonly ComboBox _students = new();
    private readonly ComboBox _periods = new();

    public StudentPickerWindow(System.Collections.Generic.IEnumerable<Student> students, string period)
    {
        Title = "Choisir un bulletin";
        Width = 460;
        Height = 250;
        ResizeMode = ResizeMode.NoResize;
        WindowStartupLocation = WindowStartupLocation.CenterOwner;
        Background = System.Windows.Media.Brushes.White;

        var panel = new StackPanel { Margin = new Thickness(26) };
        panel.Children.Add(new TextBlock { Text = "Sélectionnez l'élève et la période à imprimer.", FontSize = 16, FontWeight = FontWeights.Bold, Margin = new Thickness(0, 0, 0, 18) });
        panel.Children.Add(new TextBlock { Text = "Élève", Margin = new Thickness(0, 0, 0, 5), Foreground = System.Windows.Media.Brushes.Gray });
        _students.ItemsSource = students.OrderBy(x => x.LastName).ThenBy(x => x.FirstName).ToList();
        _students.DisplayMemberPath = "FullName";
        _students.SelectedIndex = 0;
        panel.Children.Add(_students);
        panel.Children.Add(new TextBlock { Text = "Période", Margin = new Thickness(0, 14, 0, 5), Foreground = System.Windows.Media.Brushes.Gray });
        _periods.ItemsSource = PeriodCatalog.All;
        _periods.SelectedItem = period;
        panel.Children.Add(_periods);

        var actions = new StackPanel { Orientation = Orientation.Horizontal, HorizontalAlignment = HorizontalAlignment.Right, Margin = new Thickness(0, 20, 0, 0) };
        var cancel = new Button { Content = "Annuler", Padding = new Thickness(14, 8, 14, 8), Margin = new Thickness(0, 0, 8, 0) };
        cancel.Click += (_, _) => { DialogResult = false; };
        var accept = new Button { Content = "Afficher le bulletin", Padding = new Thickness(14, 8, 14, 8), Background = System.Windows.Media.Brushes.SlateBlue, Foreground = System.Windows.Media.Brushes.White };
        accept.Click += (_, _) => { DialogResult = true; };
        actions.Children.Add(cancel);
        actions.Children.Add(accept);
        panel.Children.Add(actions);
        Content = panel;
    }

    public Student? SelectedStudent => _students.SelectedItem as Student;
    public string? SelectedPeriod => _periods.SelectedItem as string;
}

internal sealed class StudentEditorWindow : Window
{
    private readonly TextBox _registration = new();
    private readonly TextBox _lastName = new();
    private readonly TextBox _firstName = new();
    private readonly ComboBox _sex = new();
    private readonly DatePicker _birthDate = new();
    private readonly TextBox _birthPlace = new();

    public StudentEditorWindow()
    {
        Title = "Ajouter un élève";
        Width = 470;
        Height = 550;
        ResizeMode = ResizeMode.NoResize;
        WindowStartupLocation = WindowStartupLocation.CenterOwner;
        Background = System.Windows.Media.Brushes.White;

        var panel = new StackPanel { Margin = new Thickness(28) };
        panel.Children.Add(new TextBlock { Text = "Nouvel élève", FontSize = 20, FontWeight = FontWeights.Bold, Foreground = System.Windows.Media.Brushes.DarkSlateBlue });
        panel.Children.Add(new TextBlock { Text = "Les informations sont enregistrées uniquement sur cet ordinateur.", FontSize = 12, Foreground = System.Windows.Media.Brushes.Gray, Margin = new Thickness(0, 5, 0, 18) });
        AddField(panel, "Matricule", _registration);
        AddField(panel, "Nom", _lastName);
        AddField(panel, "Prénom", _firstName);
        _sex.ItemsSource = new[] { "", "F", "M" };
        AddField(panel, "Sexe", _sex);
        AddField(panel, "Date de naissance", _birthDate);
        AddField(panel, "Lieu de naissance", _birthPlace);

        var actions = new StackPanel { Orientation = Orientation.Horizontal, HorizontalAlignment = HorizontalAlignment.Right, Margin = new Thickness(0, 15, 0, 0) };
        var cancel = new Button { Content = "Annuler", Padding = new Thickness(14, 8, 14, 8), Margin = new Thickness(0, 0, 8, 0) };
        cancel.Click += (_, _) => { DialogResult = false; };
        var save = new Button { Content = "Ajouter", Padding = new Thickness(14, 8, 14, 8), Background = System.Windows.Media.Brushes.SlateBlue, Foreground = System.Windows.Media.Brushes.White };
        save.Click += Save_Click;
        actions.Children.Add(cancel);
        actions.Children.Add(save);
        panel.Children.Add(actions);
        Content = panel;
    }

    public Student? Result { get; private set; }

    private static void AddField(Panel panel, string label, Control control)
    {
        panel.Children.Add(new TextBlock { Text = label, FontSize = 12, Foreground = System.Windows.Media.Brushes.Gray, Margin = new Thickness(0, 0, 0, 4) });
        control.Margin = new Thickness(0, 0, 0, 11);
        panel.Children.Add(control);
    }

    private void Save_Click(object sender, RoutedEventArgs e)
    {
        if (string.IsNullOrWhiteSpace(_lastName.Text) && string.IsNullOrWhiteSpace(_firstName.Text))
        {
            MessageBox.Show(this, "Saisissez au moins un nom ou un prénom.", "Information manquante", MessageBoxButton.OK, MessageBoxImage.Warning);
            return;
        }

        Result = new Student
        {
            RegistrationNumber = _registration.Text.Trim(),
            LastName = _lastName.Text.Trim(),
            FirstName = _firstName.Text.Trim(),
            Sex = _sex.SelectedItem as string ?? "",
            BirthDate = _birthDate.SelectedDate,
            BirthPlace = _birthPlace.Text.Trim()
        };
        DialogResult = true;
    }
}
