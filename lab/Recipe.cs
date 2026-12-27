using System;
using System.Diagnostics;
using System.Globalization;
using System.Threading;
using System.Threading.Tasks;
using Lua;
using Lua.Runtime;

namespace Lab;

// Lua only builds a bounded command list. No maps or pixel buffers enter the VM.
internal sealed class Recipe
{
    private const string Header = "local seed, size = ";
    internal string Name, ExportSource;
    internal int Seed, Size, Count;
    internal int Years = -1, Facets = -1;
    internal float Knots = -1, Moss = -1, Chips = -1, Density = -1, Grit = -1;
    internal float Step = -1, Joints = -1, Erosion = -1, Rounding = -1;
    internal float Width = -1, Length = -1, Opening = -1, Lean = -1, Flakes = -1, Shards = -1, Ridge = -1;
    internal float Bed = -1, SoilRoughness = -1;
    internal Rgb Soil, Damp;
    internal struct Rgb
    {
        public bool Specified;
        public float R, G, B;
    }
    internal bool Customized;
    internal readonly Layer[] Layers = new Layer[8];
    internal struct Layer
    {
        public string Action;
        public float Amount, R, G, B, Weight;
        public int MaskIndex, Cells, CellsY, Octaves;
        public float EdgeWidth, Warp;
    }

    private readonly LuaTable surface = new();
    private readonly LuaTable baked = new();
    internal const int MaxMasks = 3;
    private readonly LuaTable[] masks = new LuaTable[MaxMasks];
    private readonly Layer[] noise = new Layer[MaxMasks];
    private int maskCount, instructions;
    private bool finished;
    private long start;

    public static Recipe Compile(string text, int seed, int size)
    {
        // The first line of a download records *inputs*. A recipe may derive a
        // different seed/size from them, or omit either argument altogether.
        if (text.Length > 4096 + 64) throw new ArgumentException("Use at most 4096 characters.");
        bool saved = text.StartsWith(Header, StringComparison.Ordinal);
        if (saved)
        {
            int end = text.IndexOf('\n');
            if (end < 0 || end > 64)
                throw new ArgumentException("Expected a saved first line like local seed, size = 73, 256.");
            var fields = text.Substring(Header.Length, end - Header.Length).TrimEnd('\r').Split(',');
            if (fields.Length != 2 ||
                !int.TryParse(fields[0].Trim(), NumberStyles.None, CultureInfo.InvariantCulture, out seed) ||
                !int.TryParse(fields[1].Trim(), NumberStyles.None, CultureInfo.InvariantCulture, out size))
                throw new ArgumentException("Use literal integers in the saved seed and size line, or remove it.");
            text = text.Substring(end + 1);
        }
        if (seed < 0 || seed > 999999999) throw new ArgumentException("Seed must be 0 to 999999999.");
        CheckSize(size);
        // Bound parser work before the first VM instruction, including malformed input.
        if (text.Length > 4096) throw new ArgumentException("Use at most 4096 characters.");
        int tokens = 0, open = 0;
        bool word = false;
        foreach (char ch in text)
        {
            if (ch < ' ' && ch != '\n' && ch != '\r' && ch != '\t')
                throw new ArgumentException("Use plain Lua source text.");
            bool letter = char.IsLetterOrDigit(ch) || ch == '_';
            if (!char.IsWhiteSpace(ch) && (!word || !letter)) tokens++;
            word = letter;
            if (ch == '(' || ch == '[' || ch == '{' || ch == '^' || ch == '#') open++;
        }
        if (tokens > 384 || open > 48) throw new ArgumentException("Simplify this recipe. It exceeds the syntax budget.");

        var r = new Recipe { Seed = seed, Size = size, ExportSource = Header + seed + ", " + size + "\n" + text };
        using var state = LuaState.Create();
        state.MaxCallDepth = 24;
        var api = new LuaTable();
        foreach (string id in new[] { "rock_face", "rock", "bark", "forest_floor", "mud_leaves",
            "gravel", "grass", "sand", "leaves" })
            api[id] = new LuaFunction(id, (ctx, _) => r.Grow(ctx, id));
        api["fbm"] = new LuaFunction("fbm", r.Noise);
        api["edges"] = new LuaFunction("edges", r.Edges);
        foreach (string id in new[] { "tint", "weather", "blend_color", "roughness", "relief", "deposit", "bake" })
            r.surface[id] = new LuaFunction(id, (ctx, _) => r.Apply(ctx, id));
        state.Environment["mapsynth"] = api;
        state.Environment["seed"] = seed;
        state.Environment["size"] = size;
        // Keep diagnostics aligned with the editor without shadowing the Lua globals.
        var chunk = state.Load((saved ? "\n" + text : text).AsSpan(), "recipe.lua");
        Inspect(chunk.Proto);
        state.SetHook(new LuaFunction("limit", r.Limit), "", 32);
        r.start = Stopwatch.GetTimestamp();
        var run = state.ExecuteAsync(chunk);
        if (!run.IsCompleted) throw new InvalidOperationException("Asynchronous Lua is disabled.");
        var result = run.GetAwaiter().GetResult();
        if (result.Length != 1 || result[0].Type != LuaValueType.Table || result[0].Read<LuaTable>() != r.baked)
            throw new ArgumentException("End with return material:bake(size).");
        // A script may have assigned closures or scratch tables to these handles.
        r.surface.Clear();
        r.baked.Clear();
        Array.Clear(r.masks);
        return r;
    }

    // Inspect before executing a single instruction. SetList fills a dense
    // constructor. SetTable and SetTabUp can resize an array at an arbitrary
    // index, even in a keyed constructor or via a captured table.
    private static void Inspect(Prototype proto)
    {
        if (proto.MaxStackSize > 64) throw new ArgumentException("Use fewer local variables or arguments.");
        foreach (var op in proto.Code)
        {
            if (op.OpCode == OpCode.Concat || op.OpCode == OpCode.VarArg)
                throw new ArgumentException("Concatenation and varargs are disabled in recipes.");
            if (op.OpCode != OpCode.SetTable && op.OpCode != OpCode.SetTabUp) continue;
            if (Instruction.IsConstant(op.B))
            {
                var key = proto.Constants[Instruction.ConstantIndex(op.B)];
                if (key.Type == LuaValueType.String) continue;
                if (key.Type == LuaValueType.Number)
                {
                    double index = key.Read<double>();
                    if (index >= 1 && index <= 16 && index == (int)index) continue;
                }
            }
            throw new ArgumentException("Table writes need a literal field name or constant index 1 to 16. Use {r, g, b} for colors.");
        }
        foreach (var child in proto.ChildPrototypes) Inspect(child);
    }

    private ValueTask<int> Limit(LuaFunctionExecutionContext ctx, CancellationToken _)
    {
        instructions += 32;
        if (instructions >= 8192 || Stopwatch.GetTimestamp() - start > Stopwatch.Frequency / 4)
            throw new InvalidOperationException("Lua budget reached (8192 instructions or 250 ms). Check for a loop.");
        return new ValueTask<int>(ctx.Return());
    }

    private static int CheckSize(double size)
    {
        if (size != 256 && size != 512 && size != 1024 && size != 2048)
            throw new ArgumentException("Choose a size of 256, 512, 1024 or 2048.");
        return (int)size;
    }

    private static float Number(LuaValue v, string label, float min = 0, float max = 1)
    {
        if (v.Type == LuaValueType.Number)
        {
            double n = v.Read<double>();
            if (n >= min && n <= max) return (float)n;
        }
        throw new ArgumentException(label + " must be a number from " + min + " to " + max + ".");
    }

    private static int Integer(LuaValue v, string label, int min, int max)
    {
        if (v.Type == LuaValueType.Number)
        {
            double n = v.Read<double>();
            if (n >= min && n <= max && n == (int)n) return (int)n;
        }
        throw new ArgumentException(label + " must be an integer from " + min + " to " + max + ".");
    }

    private static LuaTable Table(LuaValue value, string hint)
    {
        if (value.Type != LuaValueType.Table) throw new ArgumentException(hint);
        return value.Read<LuaTable>();
    }

    private static Rgb Color(LuaValue value)
    {
        var rgb = Table(value, "Use a linear RGB table, e.g. {0.4, 0.2, 0.1}.");
        return new Rgb { R = Number(rgb[1], "Red"), G = Number(rgb[2], "Green"),
            B = Number(rgb[3], "Blue"), Specified = true };
    }

    private ValueTask<int> Grow(LuaFunctionExecutionContext ctx, string id)
    {
        if (Name != null) throw new ArgumentException("Use one base material per recipe.");
        if (ctx.ArgumentCount > 1) throw new ArgumentException("Pass one options table, e.g. { seed = 42 }.");
        Name = id == "rock" ? "rock_face" : id;
        bool ground = Name != "bark" && Name != "rock_face";
        if (ctx.ArgumentCount == 1)
        {
            var options = Table(ctx.GetArgument(0), "Pass options as { seed = 42 }.");
            foreach (var entry in options)
            {
                if (entry.Key.Type != LuaValueType.String)
                    throw new ArgumentException("Use named options, e.g. { seed = 42 }.");
                string key = entry.Key.Read<string>();
                LuaValue v = entry.Value;
                if (key != "seed") Customized = true;
                switch (key)
                {
                    case "seed": Seed = Integer(v, key, 0, 999999999); break;
                    case "grit": Grit = Number(v, key); break;
                    case "years" when Name == "bark": Years = Integer(v, key, 1, 80); break;
                    case "knots" when Name == "bark": Knots = Number(v, key, 0, 12); break;
                    case "moss" when Name == "bark": Moss = Number(v, key); break;
                    case "width" when Name == "bark": Width = Number(v, key, 40, 600); break;
                    case "length" when Name == "bark": Length = Number(v, key, 100, 2500); break;
                    case "opening" when Name == "bark": Opening = Number(v, key, 4, 80); break;
                    case "lean" when Name == "bark": Lean = Number(v, key, 0, 1.2f); break;
                    case "flakes" when Name == "bark": Flakes = Number(v, key, 0, 8); break;
                    case "shards" when Name == "bark": Shards = Number(v, key, 0, 8); break;
                    case "ridge" when Name == "bark": Ridge = Number(v, key, 0, 20); break;
                    case "facets" when Name == "rock_face": Facets = Integer(v, key, 1, 32); break;
                    case "chips" when Name == "rock_face": Chips = Number(v, key, 0, 3000); break;
                    case "step" when Name == "rock_face": Step = Number(v, key, 0, 100); break;
                    case "joints" when Name == "rock_face": Joints = Number(v, key, 0, 30); break;
                    case "erosion" when Name == "rock_face": Erosion = Number(v, key, 0, 80); break;
                    case "rounding" when Name == "rock_face": Rounding = Number(v, key, 1, 48); break;
                    case "density" when ground: Density = Number(v, key, 0, 1.5f); break;
                    case "bed" when ground: Bed = Number(v, key, 1, 80); break;
                    case "soil" when ground: Soil = Color(v); break;
                    case "damp" when ground: Damp = Color(v); break;
                    case "soil_roughness" when ground: SoilRoughness = Number(v, key, 0.25f, 1); break;
                    default: throw new ArgumentException("Unknown " + Name + " option '" + key + "'. See the API guide.");
                }
            }
        }
        return new ValueTask<int>(ctx.Return(surface));
    }

    private ValueTask<int> Noise(LuaFunctionExecutionContext ctx, CancellationToken _)
    {
        if (ctx.ArgumentCount < 2 || ctx.ArgumentCount > 3)
            throw new ArgumentException("Use mapsynth.fbm(cells, octaves) or add a third argument for vertical cells.");
        int cells = Integer(ctx.GetArgument(0), "Cells", 1, 32);
        return AddMask(ctx, new Layer {
            Cells = cells,
            CellsY = ctx.ArgumentCount == 3 ? Integer(ctx.GetArgument(2), "Cells", 1, 32) : cells,
            Octaves = Integer(ctx.GetArgument(1), "Octaves", 1, 6)
        });
    }

    private ValueTask<int> Edges(LuaFunctionExecutionContext ctx, CancellationToken _)
    {
        if (ctx.ArgumentCount < 2 || ctx.ArgumentCount > 3)
            throw new ArgumentException("Use mapsynth.edges(cells, width) with optional warp.");
        return AddMask(ctx, new Layer {
            Cells = Integer(ctx.GetArgument(0), "Cells", 2, 32),
            EdgeWidth = Number(ctx.GetArgument(1), "Edge width", 0.01f, 0.25f),
            Warp = ctx.ArgumentCount == 3 ? Number(ctx.GetArgument(2), "Warp") : 0
        });
    }

    private ValueTask<int> AddMask(LuaFunctionExecutionContext ctx, Layer layer)
    {
        if (maskCount == masks.Length) throw new ArgumentException("Use up to three masks.");
        layer.MaskIndex = maskCount;
        noise[maskCount] = layer;
        var handle = new LuaTable();
        masks[maskCount++] = handle;
        return new ValueTask<int>(ctx.Return(handle));
    }

    private Layer Mask(LuaValue value)
    {
        var mask = Table(value, "Create a mask with mapsynth.fbm or mapsynth.edges first.");
        for (int i = 0; i < maskCount; i++)
            if (masks[i] == mask) return noise[i];
        throw new ArgumentException("Expected a mask from mapsynth.fbm or mapsynth.edges.");
    }

    private ValueTask<int> Apply(LuaFunctionExecutionContext ctx, string id)
    {
        if (ctx.ArgumentCount == 0 || Table(ctx.GetArgument(0), "Use material:" + id + "(...)") != surface)
            throw new ArgumentException("Call " + id + " on the base material with a colon.");
        if (finished) throw new ArgumentException("Bake once, at the end of the recipe.");
        if (id == "bake")
        {
            if (ctx.ArgumentCount > 2) throw new ArgumentException("Use material:bake(size).");
            if (ctx.ArgumentCount == 2)
            {
                var edge = ctx.GetArgument(1);
                Size = CheckSize(edge.Type == LuaValueType.Number ? edge.Read<double>() : 0);
            }
            finished = true;
            return new ValueTask<int>(ctx.Return(baked));
        }
        if (Count == Layers.Length) throw new ArgumentException("Use at most eight surface operations.");
        var layer = new Layer();
        int index = 1;
        if (id == "blend_color")
        {
            if (ctx.ArgumentCount < 3) throw new ArgumentException("Use blend_color(mask, {r,g,b}, strength).");
            layer = Mask(ctx.GetArgument(index++));
        }
        if (id == "tint" || id == "blend_color")
        {
            if (ctx.ArgumentCount <= index || ctx.ArgumentCount > index + 2)
                throw new ArgumentException("Pass {r,g,b} and an optional strength.");
            var rgb = Color(ctx.GetArgument(index++));
            layer.R = rgb.R;
            layer.G = rgb.G;
            layer.B = rgb.B;
            layer.Amount = ctx.ArgumentCount > index ? Number(ctx.GetArgument(index), "Strength") : 1;
        }
        else if (id == "roughness")
        {
            if (ctx.ArgumentCount < 2 || ctx.ArgumentCount > 4)
                throw new ArgumentException("Pass a roughness, optional weight and optional mask.");
            if (ctx.ArgumentCount == 4) layer = Mask(ctx.GetArgument(3));
            layer.Amount = Number(ctx.GetArgument(1), id);
            layer.Weight = ctx.ArgumentCount >= 3 ? Number(ctx.GetArgument(2), "Weight") : 1;
        }
        else if (id == "deposit")
        {
            if (ctx.ArgumentCount != 3) throw new ArgumentException("Use deposit(mask, millimeters).");
            layer = Mask(ctx.GetArgument(1));
            layer.Amount = Number(ctx.GetArgument(2), id, -30, 30);
        }
        else
        {
            if (ctx.ArgumentCount != 2) throw new ArgumentException("Pass one number to " + id + ".");
            layer.Amount = Number(ctx.GetArgument(1), id, 0, id == "relief" ? 3 : 1);
        }
        layer.Action = id;
        Layers[Count++] = layer;
        return new ValueTask<int>(ctx.Return(surface));
    }
}
