using Godot;
using Lab;
using System;
using System.Diagnostics;
using Surface = MapSynth.Material;

public partial class Baker : Node
{
    private Recipe plan;
    private Surface material;
    private int operation, row, channel;
    private readonly float[][] masks = new float[Recipe.MaxMasks][];
    private long started, check, growth, generation, packing, staging;
    private Node ui;

    public void Generate(string script, int seed, int size)
    {
        if (plan != null) return;
        ui = GetParent();
        started = Stopwatch.GetTimestamp();
        try
        {
            plan = Recipe.Compile(script, seed, size);
            check = Stopwatch.GetTimestamp() - started;
            packing = staging = 0;
            operation = row = channel = 0;
            ui.Call("progress", "Growing " + plan.Name.Replace('_', ' '), 12);
        }
        catch (Exception e) { Reject(e); }
    }

    private void ClearJob()
    {
        material = null;
        Array.Clear(masks);
        plan = null;
    }

    private void Reject(Exception e)
    {
        ClearJob();
        GD.Print("LAB rejected ", e.Message);
        ui.Call("rejected", e.Message);
    }

    private static int Millis(long ticks) => (int)(ticks * 1000 / Stopwatch.Frequency);

    public override void _Process(double delta)
    {
        if (plan == null) return;
        try { Step(); }
        catch (Exception e) { Reject(e); }
    }

    private void Step()
    {
        long before = Stopwatch.GetTimestamp();
        if (material == null)
        {
            // Synchronous core calls are indivisible on the no-threads target.
            material = Grow(plan);
            growth = Stopwatch.GetTimestamp() - before;
            generation = growth;
            ui.Call("progress", "Finishing surface", 54);
            return;
        }

        if (operation < plan.Count)
        {
            var layer = plan.Layers[operation];
            var mask = layer.Cells > 0 ? masks[layer.MaskIndex] : null;
            if (layer.Cells > 0 && mask == null)
            {
                // A joint often drives color, height and gloss. Sample it once per bake.
                masks[layer.MaskIndex] = MakeMask(layer, plan.Size, (uint)plan.Seed);
            }
            else
            {
                int end = Math.Min(row + 262144 / plan.Size, plan.Size);
                Filter(material, layer, mask, row * plan.Size, end * plan.Size);
                row = end;
                if (row == plan.Size)
                {
                    row = 0;
                    operation++;
                    if (mask != null && !UsedAgain(layer.MaskIndex))
                        masks[layer.MaskIndex] = null;
                }
            }
            generation += Stopwatch.GetTimestamp() - before;
            ui.Call("progress", layer.Action.Replace('_', ' '), 54 + 22 * operation / plan.Count);
            return;
        }

        if (channel < 4)
        {
            byte[] rgba = channel switch
            {
                0 => material.GetAlbedoRgba8(),
                1 => material.GetNormalRgba8(),
                2 => material.GetRoughnessRgba8(),
                _ => material.GetHeightRgba8()
            };
            long packed = Stopwatch.GetTimestamp();
            packing += packed - before;
            ui.Call("stage_map", channel, plan.Size, rgba);
            staging += Stopwatch.GetTimestamp() - packed;
            channel++;
            ui.Call("progress", "Packing maps", 76 + 5 * channel);
            return;
        }

        // Release the 5 float planes before making mipmaps and thumbnails.
        material = null;
        int ms = Millis(before - started);
        int compute = Millis(check + generation + packing);
        ui.Call("finished", plan.Name, plan.Seed, plan.Size, compute, ms, plan.ExportSource);
        // CPU-side texture setup, thumbnails and UI only. Presentation is asynchronous.
        int display = Millis(Stopwatch.GetTimestamp() - before);
        GD.Print("LAB baked ", plan.Name, " seed=", plan.Seed, " size=", plan.Size,
            " grow_ms=", Millis(growth), " generation_ms=", Millis(generation),
            " pack_ms=", Millis(packing), " stage_ms=", Millis(staging), " display_ms=", display,
            " compute_ms=", compute, " elapsed_ms=", ms);
        ClearJob();
    }

    private bool UsedAgain(int index)
    {
        for (int i = operation; i < plan.Count; i++)
            if (plan.Layers[i].Cells > 0 && plan.Layers[i].MaskIndex == index) return true;
        return false;
    }

    private static Surface Grow(Recipe p)
    {
        if (!p.Customized) return MapSynth.Synth.Grow(p.Name, p.Size, (ulong)p.Seed);
        var preset = MapSynth.Synth.GetPreset(p.Name);
        if (preset is MapSynth.BarkPreset bark)
        {
            if (p.Years >= 0) bark.Years = p.Years;
            if (p.Knots >= 0) bark.Knots = p.Knots;
            if (p.Moss >= 0) bark.Moss = p.Moss;
            if (p.Width >= 0) bark.CriticalWidth = p.Width;
            if (p.Length >= 0) bark.MeanLength = p.Length;
            if (p.Opening >= 0) bark.MaxOpening = p.Opening;
            if (p.Lean >= 0) bark.Lean = p.Lean;
            if (p.Flakes >= 0) bark.FlakeDensity = p.Flakes;
            if (p.Shards >= 0) bark.Shards = p.Shards;
            if (p.Ridge >= 0) bark.Ridge = p.Ridge / 1000;
        }
        if (preset is MapSynth.RockPreset stone)
        {
            if (p.Facets >= 0) stone.Facets = p.Facets;
            if (p.Chips >= 0) stone.ChipsPerSquareMeter = p.Chips;
            if (p.Step >= 0) stone.BlockStep = p.Step / 1000;
            if (p.Joints >= 0) stone.JointDepth = p.Joints / 1000;
            if (p.Erosion >= 0) stone.RoughAmplitude = p.Erosion / 1000;
            if (p.Rounding >= 0) stone.RoundRadius = p.Rounding;
        }
        if (preset is MapSynth.GroundPreset ground)
        {
            if (p.Density >= 0) ground.Density = p.Density;
            if (p.Bed >= 0) ground.BedRelief = p.Bed / 1000;
            if (p.SoilRoughness >= 0) ground.SoilRoughness = p.SoilRoughness;
            if (p.Soil.Specified) ground.Soil = new MapSynth.Rgb(p.Soil.R, p.Soil.G, p.Soil.B);
            if (p.Damp.Specified) ground.DampSoil = new MapSynth.Rgb(p.Damp.R, p.Damp.G, p.Damp.B);
        }
        if (p.Grit >= 0) preset.Finish.Grit = p.Grit;
        return preset.Grow(p.Size, (ulong)p.Seed);
    }

    private static float[] MakeMask(Recipe.Layer layer, int size, uint seed)
    {
        int cells = layer.Cells;
        if (layer.EdgeWidth == 0)
        {
            var noise = MapSynth.Noise.Fbm(size, cells, layer.CellsY, layer.Octaves, 0.65f, seed ^ 0xAC17u).Data;
            for (int i = 0; i < noise.Length; i++) noise[i] = MapSynth.Noise.Smooth(-0.11f, 0.24f, noise[i]);
            return noise;
        }

        // The two nearest Worley sites are equidistant along a cell boundary.
        // Offset each axis with periodic noise so even warped cracks tile.
        var edges = new float[size * size];
        var warp = layer.Warp == 0 ? null : MapSynth.Noise.Fbm(size, cells, cells, 4, 0.65f, seed).Data;
        float step = (float)cells / size;
        float width = Math.Max(step, layer.EdgeWidth);
        for (int y = 0; y < size; y++)
        for (int x = 0; x < size; x++)
        {
            int i = y * size + x;
            float u = x * step, v = y * step;
            if (warp != null)
            {
                u += layer.Warp * warp[i];
                v += layer.Warp * warp[(i + warp.Length / 2) % warp.Length];
            }
            var cell = MapSynth.Noise.Worley(u, v, cells, cells, 1, 1, 0.95f, seed);
            edges[i] = MapSynth.Noise.Smooth(width, 0, cell.F2 - cell.F1);
        }
        return edges;
    }

    private static unsafe void Filter(Surface m, Recipe.Layer layer, float[] mask, int begin, int end)
    {
        float k = layer.Amount;
        fixed (float* albedo = m.Albedo, rough = m.Roughness, height = m.Height, field = mask)
        {
            if (layer.Action == "relief")
            {
                for (int i = begin; i < end; i++) height[i] *= k;
                return;
            }
            if (layer.Action == "roughness")
            {
                for (int i = begin; i < end; i++)
                    rough[i] += (k - rough[i]) * layer.Weight * (field == null ? 1 : field[i]);
                return;
            }
            if (layer.Action == "deposit")
            {
                for (int i = begin; i < end; i++) height[i] += k / 1000 * field[i];
                return;
            }
            if (layer.Action == "weather")
            {
                for (int i = begin; i < end; i++)
                {
                    float* c = albedo + i * 3;
                    float gray = (0.213f * c[0] + 0.715f * c[1] + 0.072f * c[2]) * 1.18f;
                    c[0] += (gray - c[0]) * k;
                    c[1] += (gray - c[1]) * k;
                    c[2] += (gray - c[2]) * k;
                    rough[i] += (0.92f - rough[i]) * k;
                }
                return;
            }
            for (int i = begin; i < end; i++)
            {
                float w = field == null ? k : k * field[i];
                float* c = albedo + i * 3;
                float value = 0.30f + 1.9f * (0.213f * c[0] + 0.715f * c[1] + 0.072f * c[2]);
                c[0] += (value * layer.R - c[0]) * w;
                c[1] += (value * layer.G - c[1]) * w;
                c[2] += (value * layer.B - c[2]) * w;
            }
        }
    }
}
