using System;
using System.IO;
using System.Windows;
using System.Windows.Threading;

namespace BulletinScolaire;

public partial class App : Application
{
    private void Application_DispatcherUnhandledException(object sender, DispatcherUnhandledExceptionEventArgs e)
    {
        try
        {
            var directory = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "BulletinScolaire", "logs");
            Directory.CreateDirectory(directory);
            File.AppendAllText(Path.Combine(directory, "application.log"),
                $"{DateTimeOffset.Now:O} | {e.Exception.GetType().Name} | {e.Exception.Message}{Environment.NewLine}");
        }
        catch
        {
            // A logging failure must not hide the original application error.
        }

        MessageBox.Show(
            "Une erreur inattendue est survenue. Les informations de diagnostic non sensibles ont été enregistrées dans le dossier local de l'application. Fermez puis relancez le logiciel.\n\n" + e.Exception.Message,
            "Erreur de l'application", MessageBoxButton.OK, MessageBoxImage.Error);
        e.Handled = false;
    }
}
