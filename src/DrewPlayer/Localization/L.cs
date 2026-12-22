using System.ComponentModel;
using System.Globalization;
using System.Windows.Data;
using System.Windows.Markup;

namespace DrewPlayer;

/// <summary>
/// UI language. The English text itself is the key: anything missing from a translation is shown in English.
/// To add a language: copy ZhCn.cs, translate the values, then add it to <see cref="Languages"/> and <see cref="MapFor"/>.
/// </summary>
internal static class L
{
    public static readonly (string id, string label)[] Languages =
        [("auto", "Automatic (Windows language)"), ("en", "English"), ("zh-CN", "简体中文")];

    private static IReadOnlyDictionary<string, string>? _map; // null = English

    /// <summary>Language in use ("en", "zh-CN"), after resolving "auto".</summary>
    public static string Current { get; private set; } = "en";

    /// <summary>On the UI thread, when the language really changes.</summary>
    public static event Action? Changed;

    /// <summary>Applies the "language" setting.</summary>
    public static void Use(string? setting)
    {
        var id = Resolve(setting);
        if (id == Current) return;
        Current = id;
        _map = MapFor(id);
        Source.Instance.Refresh();
        Changed?.Invoke();
    }

    private static IReadOnlyDictionary<string, string>? MapFor(string id) => id switch
    {
        "zh-CN" => ZhCn.Map,
        _ => null,
    };

    private static string Resolve(string? setting)
    {
        var known = Languages.FirstOrDefault(l => string.Equals(l.id, setting?.Trim(), StringComparison.OrdinalIgnoreCase)).id;
        if (known is not (null or "auto")) return known;
        // zh-CN, zh-SG and zh-Hans all descend from "zh-Hans"; Traditional Chinese does not
        for (var c = CultureInfo.CurrentUICulture; c.Name.Length > 0; c = c.Parent)
            if (c.Name == "zh-Hans") return "zh-CN";
        return "en";
    }

    /// <summary>Translates a fixed text.</summary>
    public static string T(string en) => _map != null && _map.TryGetValue(en, out var s) ? s : en;

    /// <summary>Translates a text with {0}, {1}... placeholders, then fills them in.</summary>
    public static string F(string en, params object?[] args) => string.Format(CultureInfo.CurrentCulture, T(en), args);

    /// <summary>Tells the XAML bindings to translate again.</summary>
    internal sealed class Source : INotifyPropertyChanged
    {
        public static readonly Source Instance = new();
        public string Language => Current;
        public event PropertyChangedEventHandler? PropertyChanged;
        public void Refresh() => PropertyChanged?.Invoke(this, new(nameof(Language)));
    }
}

/// <summary>XAML: ToolTip="{local:T Open file}". Follows language changes while the app is running.</summary>
[MarkupExtensionReturnType(typeof(object))]
public sealed class TExtension(string text) : MarkupExtension, IValueConverter
{
    public override object? ProvideValue(IServiceProvider sp) =>
        new Binding(nameof(L.Source.Language)) { Source = L.Source.Instance, Converter = this, Mode = BindingMode.OneWay }.ProvideValue(sp);

    public object Convert(object value, Type targetType, object parameter, CultureInfo culture) => L.T(text);
    public object ConvertBack(object value, Type targetType, object parameter, CultureInfo culture) => throw new NotSupportedException();
}
