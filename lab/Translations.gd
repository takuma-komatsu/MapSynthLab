extends RefCounted

var locales: Dictionary

func _init(catalog: Array):
    locales = JSON.parse_string(FileAccess.get_file_as_string("res://locales.json"))
    var data := {}
    for id in locales:
        var path := "res://i18n/%s.json" % id
        data[id] = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
    for id in locales:
        var locale: Dictionary = locales[id]
        locale.strings = data[id].get("strings", {})
        locale.guide = data.en.guide.duplicate(true)
        var translated: Array = data[id].get("guide", [])
        for i in mini(translated.size(), locale.guide.size()):
            if translated[i] is String and translated[i] and locale.guide[i][0] != "code":
                locale.guide[i][1] = translated[i]
    # Both the native tree and Web gallery use the same search index.
    for category in catalog:
        var category_terms := _names(category, data, "categories")
        for group in category.groups:
            var terms := category_terms + _names(group, data, "groups")
            for item in group.items:
                item.terms = terms + _names(item, data, "recipes") + item.id.to_lower()

func _names(entry: Dictionary, data: Dictionary, section: String) -> String:
    entry.names = {}
    var terms := ""
    for id in locales:
        var label = data[id].get(section, {}).get(entry.get("id", entry.en))
        entry.names[id] = label if label else entry.en
        terms += entry.names[id].to_lower() + " "
    return terms

func resolve(value: String) -> String:
    for id in locales:
        if id.nocasecmp_to(value.strip_edges()) == 0:
            return id
    return "en"

func text(id: String, key: String) -> String:
    var translation = locales[id].strings.get(key)
    return translation if translation else key

# Keep the original Lua diagnostic for English and unknown messages.
func diagnostic(id: String, message: String) -> String:
    if locales[id].strings.has(message):
        return text(id, message)
    for kind in ["an integer", "a number"]:
        var divider: String = " must be " + kind + " from "
        if message.contains(divider):
            var name := message.get_slice(divider, 0)
            var bounds := message.get_slice(divider, 1).trim_suffix(".")
            return text(id, "{name}" + divider + "{min} to {max}.").format({
                "name": text(id, name), "min": bounds.get_slice(" to ", 0), "max": bounds.get_slice(" to ", 1)})
    if message.begins_with("Unknown ") and message.contains(" option '"):
        return text(id, "Unknown {material} option '{option}'. See the API guide.").format({
            "material": message.get_slice(" ", 1), "option": message.get_slice("'", 1)})
    if message.begins_with("Call "):
        return text(id, "Call {method} on the base material with a colon.").format({"method": message.get_slice(" ", 1)})
    if message.begins_with("Use material:") and message.ends_with("(...)"):
        return text(id, "Use material:{method}(...)").format({"method": message.trim_prefix("Use material:").trim_suffix("(...)")})
    if message.begins_with("Pass one number to "):
        return text(id, "Pass one number to {method}.").format({"method": message.trim_prefix("Pass one number to ").trim_suffix(".")})
    if not message.begins_with("Lua-CSharp: ") and not message.contains('recipe.lua"]:'):
        return message
    var reason := message.trim_prefix("Lua-CSharp: ")
    var line := ""
    if reason.contains('recipe.lua"]:'):
        line = reason.get_slice('recipe.lua"]:', 1).get_slice(":", 0)
        reason = reason.substr(reason.find(": ") + 2)
    if id != "en":
        var near := reason.get_slice(" near ", 1).replace("<eof>", text(id, "<eof>"))
        if reason.contains("nil value"):
            var field := reason.get_slice("'", 1)
            if field:
                reason = text(id, "'{field}' is nil. Check function and variable names.").format({"field": field})
            else:
                reason = text(id, "The value is nil. Check function and variable names.")
        elif reason.contains("expected near "):
            reason = text(id, "{expected} expected near {near}").format({"near": near, "expected": reason.get_slice(" expected", 0)})
        elif near:
            reason = text(id, "Syntax error near {near}. Check brackets and separators.").format({"near": near})
        elif line:
            reason = text(id, "Cannot evaluate the Lua expression. Check types, operators and syntax.")
        else:
            reason = text(id, "Cannot process the recipe. Check Lua code and arguments.")
    return text(id, "Line {line} · {reason}").format({"line": line, "reason": reason}) if line else reason
