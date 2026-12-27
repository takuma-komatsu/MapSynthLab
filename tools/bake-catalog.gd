extends SceneTree

# Run with the .NET editor after building the Debug assembly. Exercise the
# scene's real C# baker at the three smaller sizes, including packing all four maps.
func _initialize():
    _run.call_deferred()

func _run():
    var lab = load("res://Lab.tscn").instantiate()
    root.add_child(lab)
    while lab.busy:
        await process_frame
    if lab.recipes.size() != 100 or lab.maps.size() != 4:
        return _fail("Initial bake or recipe count")
    for edge in [256, 512, 1024]:
        var distinct := {}
        for id in lab.recipes:
            var source: String = lab.recipes[id].source
            var previous = lab.maps[0]
            await lab.generate(source, 42, edge)
            while lab.busy:
                await process_frame
            if lab.maps.size() != 4 or lab.maps[0] == previous or not lab.last_source.ends_with(source):
                return _fail("Bake or Lua mismatch for " + id)
            for image in lab.maps:
                if image.get_size() != Vector2i(edge, edge) or image.get_format() != Image.FORMAT_RGBA8:
                    return _fail("Wrong map dimensions or format for " + id)
            var digest := HashingContext.new()
            digest.start(HashingContext.HASH_SHA256)
            digest.update(lab.maps[0].get_data())
            var albedo := digest.finish().hex_encode()
            if distinct.has(albedo):
                return _fail("Duplicate albedo for %s and %s" % [id, distinct[albedo]])
            distinct[albedo] = id
            print("MAPS ", id, " ", edge, " albedo_rgba_sha256=", albedo)
        print("PASS ", distinct.size(), " managed bakes at ", edge, ", distinct albedos and four RGBA8 maps each")
    quit()

func _fail(message: String):
    push_error(message)
    quit(1)
