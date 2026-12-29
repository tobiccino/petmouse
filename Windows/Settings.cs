using System.Text.Json;
using Microsoft.Win32;
namespace PetMouse;

record Preset(string name, Pet species, PetStyle style, double size)
{
    public static Preset Read(string path)
    {
        if (!path.EndsWith(".petmouse", StringComparison.OrdinalIgnoreCase) || new FileInfo(path).Length > 16384) throw new InvalidDataException();
        var p = JsonSerializer.Deserialize<Preset>(File.ReadAllBytes(path));
        if (p == null || string.IsNullOrWhiteSpace(p.name) || p.name.Length > 48 || !Enum.IsDefined(p.species)
          || p.size is < 44 or > 144 || p.style?.Valid() != true) throw new InvalidDataException();
        return p;
    }
}
enum Marker { Dot, Paw, Native }
class Settings
{
    public Pet Pet { get; set; } = Pet.cat;
    public int Size { get; set; } = 100;
    public Dictionary<Pet, PetStyle> Styles { get; set; } = [];
    public HashSet<Move> Disabled { get; set; } = [];
    public List<Preset> Presets { get; set; } = [];
    public Marker Pointer { get; set; }
    public int Color { get; set; }
    public int Diameter { get; set; } = 8;
    public bool Above { get; set; } = true;
    public bool OverText { get; set; }
    public bool Capture { get; set; }
    public bool Desktop { get; set; } = true;
    public bool Sound { get; set; } = true;
    public double Level { get; set; } = .32;
    public int Shortcut { get; set; }
    public PetStyle Style(Pet p) => Styles.GetValueOrDefault(p) ?? new();
    public bool Off(Move m) => Disabled.Contains(m.gesture);
    public void Apply(Preset p) { Pet = p.species; Size = (int)Round(p.size); Styles[Pet] = p.style; }
    static readonly string Dir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "PetMouse");
    static readonly string FileName = Path.Combine(Dir, "settings.json");
    public static Settings Load()
    {
        try
        {
            var s = JsonSerializer.Deserialize<Settings>(File.ReadAllBytes(FileName));
            if (s != null && Enum.IsDefined(s.Pet) && s.Size is >= 44 and <= 144 && s.Diameter is >= 5 and <= 30 && s.Shortcut is >= 0 and < 4 && s.Styles != null && s.Presets != null && s.Disabled != null) return s;
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or JsonException) { }
        return new();
    }
    public void Save()
    {
        try
        {
            Directory.CreateDirectory(Dir);
            File.WriteAllBytes(FileName + ".tmp", JsonSerializer.SerializeToUtf8Bytes(this));
            File.Move(FileName + ".tmp", FileName, true);
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException) { System.Diagnostics.Debug.WriteLine(e); }
    }
    const string Login = @"Software\Microsoft\Windows\CurrentVersion\Run";
    public static bool AutoStart
    {
        get { using var key = Registry.CurrentUser.OpenSubKey(Login); return key?.GetValue("PetMouse") is string; }
        set
        {
            using var key = Registry.CurrentUser.CreateSubKey(Login);
            if (value) key.SetValue("PetMouse", "\"" + Environment.ProcessPath + "\" --tray");
            else key.DeleteValue("PetMouse", false);
        }
    }
}
