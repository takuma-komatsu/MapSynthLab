using Lab;
using System;
using System.Globalization;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.Json;

CultureInfo.CurrentCulture = CultureInfo.InvariantCulture;
var ids = new HashSet<string>();
var unique = new HashSet<string>();
using var catalog = JsonDocument.Parse(File.ReadAllText("lab/catalog.json"));
foreach (var category in catalog.RootElement.EnumerateArray())
foreach (var group in category.GetProperty("groups").EnumerateArray())
foreach (var item in group.GetProperty("items").EnumerateArray())
{
    string id = item.GetProperty("id").GetString();
    if (!ids.Add(id)) throw new Exception("Duplicate recipe " + id);
    foreach (var node in new[] { category, group, item })
        if (string.IsNullOrWhiteSpace(node.GetProperty("en").GetString())) throw new Exception(id);
    string script = File.ReadAllText("lab/recipes/" + id + ".lua");
    if (!unique.Add(script)) throw new Exception("Duplicate Lua " + id);
    foreach (int size in new[] { 256, 512, 1024, 2048 })
    {
        var recipe = Recipe.Compile(script, 42, size);
        var restored = Recipe.Compile(recipe.ExportSource, 100, 512);
        if (recipe.Size != size || recipe.Seed != 42 || recipe.Count == 0 ||
            restored.Name != recipe.Name || restored.Seed != 42 || restored.Size != size ||
            restored.ExportSource != recipe.ExportSource) throw new Exception("Recipe inputs " + id);
    }
}
if (ids.Count != 100 || !ids.SetEquals(Directory.GetFiles("lab/recipes", "*.lua").Select(Path.GetFileNameWithoutExtension)))
    throw new Exception("Catalog and shipped recipes differ");
Console.WriteLine($"PASS {ids.Count} recipes compiled and replayed at 256, 512, 1024 and 2048");
foreach (var code in new[] { "return mapsynth.bark():bake(size * 2)", "return mapsynth.bark():bake(2048)" })
{
    var large = Recipe.Compile(code, 73, 1024);
    var restored = Recipe.Compile(large.ExportSource, 42, 512);
    if (large.Size != 2048 || large.ExportSource != "local seed, size = 73, 1024\n" + code ||
        restored.Size != 2048 || restored.ExportSource != large.ExportSource)
        throw new Exception("Saved input resolution and explicit bake resolution");
}
Reject("local seed, size = 73, 3072\nreturn mapsynth.bark():bake(512)", "256, 512, 1024 or 2048");
Reject("return mapsynth.bark():bake(2048.5)", "256, 512, 1024 or 2048");
Console.WriteLine("PASS derived and explicit 2048 output, saved input and size validation");
var layered = Recipe.Compile("""
    local m = mapsynth.gravel({bed=14, soil={0.3,0.2,0.1}, damp={0.1,0.2,0.3}, soil_roughness=0.4})
    local wash = mapsynth.fbm(2,4,17)
    return m:deposit(wash,-12):roughness(0.2,0.85,wash):bake(size)
    """, 87, 256);
if (!layered.Soil.Specified || layered.Soil.R != 0.3f || layered.Damp.B != 0.3f ||
    layered.SoilRoughness != 0.4f || layered.Bed != 14 || layered.Layers[0].Amount != -12 ||
    layered.Layers[1].Weight != 0.85f || layered.Layers[1].CellsY != 17 || layered.Layers[0].Cells != 2)
    throw new Exception("Ground and masked finish options");
Console.WriteLine("PASS soil colors, relief, directional mask and masked roughness");
var cracked = Recipe.Compile("""
    local m = mapsynth.sand()
    local joint = mapsynth.edges(6, 0.1, 0.15)
    local dirt = mapsynth.fbm(3, 2)
    m:deposit(joint, -9)
    m:blend_color(dirt, {0.4,0.2,0.1})
    return m:roughness(0.9, 1, joint):bake(size)
    """, 42, 256);
if (cracked.Layers[0].EdgeWidth != 0.1f || cracked.Layers[2].Warp != 0.15f ||
    cracked.Layers[0].MaskIndex != cracked.Layers[2].MaskIndex ||
    cracked.Layers[1].MaskIndex == cracked.Layers[2].MaskIndex)
    throw new Exception("Distinct masks or reused joint parameters");
Console.WriteLine("PASS periodic edges and fBm masks shared across layers");
if (args.Contains("--normal")) return;
var plan = Recipe.Compile("""
    local rock = mapsynth.rock({seed=42})
    local moss = mapsynth.fbm(8,4)
    for i = 1, 2 do rock:weather(i * 0.3) end
    rock:blend_color(moss, {0.2,0.4,0.1})
    rock:roughness(0.8)
    return rock:bake(1024)
    """, 88, 512);
if (plan.Name != "rock_face" || plan.Seed != 42 || plan.Size != 1024 ||
    plan.Count != 4 || plan.Layers[2].Octaves != 4 || plan.Layers[1].Amount != 0.6f)
    throw new Exception("Unexpected recipe");
long Reject(string text, string reason)
{
    long before = GC.GetAllocatedBytesForCurrentThread();
    try { Recipe.Compile(text, 42, 512); }
    catch (Exception e)
    {
        long allocated = GC.GetAllocatedBytesForCurrentThread() - before;
        Console.WriteLine(e.GetType().Name + " " + e.Message);
        if (!e.ToString().Contains(reason, StringComparison.OrdinalIgnoreCase)) throw;
        return allocated;
    }
    throw new Exception("Accepted invalid input");
}
Reject("while true do end", "budget");
Reject("local function f() return f() end return f()", "budget");
Reject("local a = 'x' while true do a = a .. a end", "Concatenation");
Reject("return mapsynth.bark():bake(12000)", "Size");
Reject("return mapsynth.rock({years=3}):bake()", "Unknown");
Reject("return mapsynth.grass({density=2}):bake()", "density");
Reject("return mapsynth.bark({grit=1/0}):bake()", "grit");
Reject("return mapsynth.bark({seed=2.2}):bake()", "seed");
Reject("return mapsynth.rock({chips=3001}):bake()", "chips");
Reject("return mapsynth.rock({facets=0}):bake()", "facets");
Reject("return mapsynth.rock({[1]=42}):bake()", "named");
Reject("for i=1,4 do mapsynth.fbm(4, 4) end", "three");
Reject("return mapsynth.rock():bake(511)", "size");
Reject("return mapsynth.rock():bake(512):bake(512)", "nil");
Reject("return mapsynth.bark():roughness(0.8,1.1)", "Weight");
Reject("return function(...) return ... end", "varargs");
Reject("return " + new string('(', 80), "syntax budget");
Reject(new string(' ', 4097), "4096");
Reject("mapsynth.bark():weather(0/0)", "weather");
Reject("return mapsynth.bark():tint({1, 1, -1})", "Blue");
Reject("return mapsynth.bark():blend_color({}, {})", "mask");
Reject("local x = mapsynth.bark() for i=1, 9 do x:weather(1) end", "eight");
Reject("local x = ", "recipe.lua");
Reject("return os.execute('never')", "nil");

// Measure cumulative allocation, including compilation and VM setup. Do not
// infer it from the live heap after the state and its tables are discarded.
long control = Reject("return nil", "End with");
long sparse = Reject("local samples={} for i=1,20 do samples[2^i+1]=i end return nil", "Table writes");
Console.WriteLine($"Lua allocation bytes: return nil={control}, sparse 20 writes={sparse}");
if (sparse >= 1024 * 1024) throw new Exception("Sparse allocation exceeded 1 MiB");
foreach (string source in new[] {
    "local data = {[seed] = 1} return nil",
    "local t = {[2^19+1] = 0} return nil",
    "local t = {} t[17] = true",
    "local t = {} t[1.5] = 1",
    "local t = {} local function put(n) t[n] = 1 end put(123)",
    "local t = {} local function put() t[65537] = 1 end",
    // Even an uncalled descendant is checked before a preceding loop can run.
    "while true do end local function f() return function(t,k) t[k]=1 end end"
}) Reject(source, "Table writes");

const string bark = "return mapsynth.bark():weather(0.8):bake()";
var saved = Recipe.Compile(bark, 73, 256).ExportSource;
if (saved != "local seed, size = 73, 256\n" + bark) throw new Exception("Missing defaults");
var replay = Recipe.Compile(saved.Replace("\n", "\r\n"), 42, 512);
if (replay.Name != "bark" || replay.Seed != 73 || replay.Size != 256 || replay.ExportSource != saved)
    throw new Exception("Cross-control replay or duplicate metadata");
const string derived = "return mapsynth.bark({seed=seed+7}):bake(size*2)";
var edited = Recipe.Compile(derived, 73, 256);
var again = Recipe.Compile(edited.ExportSource, 2, 1024);
if (again.Seed != 80 || again.Size != 512 || again.ExportSource != edited.ExportSource)
    throw new Exception("Expected input globals, not derived output values");
var full = Recipe.Compile(bark.PadRight(4096), 999999999, 1024);
if (Recipe.Compile(full.ExportSource, 0, 256).ExportSource != full.ExportSource)
    throw new Exception("Metadata consumed recipe budget");
Reject(full.ExportSource + " ", "4096");
Reject("local seed, size = 1000000000, 512\n" + bark, "Seed");
Reject("local seed, size = 0, 768\n" + bark, "size");
Reject("local seed, size = 73, 256*2\n" + bark, "literal");
Console.WriteLine("PASS replay 73/256 over 42/512, derived inputs, metadata validation and full-size source");

var tables = Recipe.Compile("""
    local opt = { ["seed"] = seed, years = 22 * 2 }
    local function set_moss(v) opt.moss = v end
    set_moss(0.3)
    local m = mapsynth.bark(opt)
    local colors = {0.1, 0.2, 0.3}
    colors[3] = 0.7
    local function channels() return colors[1], colors[2], colors[3] end
    m:tint({channels()}):roughness(0.4)
    for i=1,4 do
        if i == 3 then break end
        m:weather(colors[i])
    end
    return m:bake()
    """, 9, 256);
if (tables.Seed != 9 || tables.Years != 44 || tables.Moss != 0.3f || tables.Count != 4 ||
    tables.Layers[0].B != 0.7f || tables.Layers[0].Amount != 1 ||
    tables.Layers[1].Weight != 1 || tables.Layers[3].Amount != 0.2f)
    throw new Exception("Valid table constructors, optional parameters or loop control");
Reject("leaked=1 mapsynth.bark=nil seed=9 return nil", "End with");
var ok = Recipe.Compile("""
    if leaked or os or io or debug or package or require or load or string or pcall or coroutine or _G then return nil end
    return mapsynth.bark({seed = seed}):bake(size)
    """, 15, 256);
if (ok.Seed != 15 || ok.Size != 256) throw new Exception("Environment");
Console.WriteLine("PASS recipe limits, environment, operations and recovery");
