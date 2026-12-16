using System;
using System.IO;
using System.Text.Json;
using BulletinScolaire.Models;

namespace BulletinScolaire.Services;

public sealed class DataStore
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        WriteIndented = true,
        PropertyNameCaseInsensitive = true
    };

    public string DataDirectory { get; } = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
        "BulletinScolaire");

    public string DataFilePath => Path.Combine(DataDirectory, "school-data.json");

    public SchoolData Load()
    {
        if (!File.Exists(DataFilePath))
            return new SchoolData();

        return LoadFromFile(DataFilePath);
    }

    public static SchoolData LoadFromFile(string path)
    {
        var json = File.ReadAllText(path);
        return JsonSerializer.Deserialize<SchoolData>(json, JsonOptions)
               ?? throw new InvalidDataException("Le fichier de sauvegarde ne contient pas de données lisibles.");
    }

    public void Save(SchoolData data)
    {
        Directory.CreateDirectory(DataDirectory);
        SaveToFile(data, DataFilePath);
    }

    public static void SaveToFile(SchoolData data, string path)
    {
        var directory = Path.GetDirectoryName(path);
        if (!string.IsNullOrWhiteSpace(directory))
            Directory.CreateDirectory(directory);

        var temporaryPath = path + ".tmp";
        var json = JsonSerializer.Serialize(data, JsonOptions);
        File.WriteAllText(temporaryPath, json);
        File.Move(temporaryPath, path, true);
    }
}
