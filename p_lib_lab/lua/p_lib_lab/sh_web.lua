local A = PLib.Get("p_lib_lab")

A.WebColors = { "blue", "green", "orange", "violet" }

A.Net.RegisterRequest("web_profile", {
    privilege = "use",
    rate = { 5, 1 },
    fields = {
        { "name", "str", 24 },
        { "age", "u8" },
        { "color", "str", 16 },
        { "news", "bool" },
    },
    reply = { { "saved", "u32" } },
})

if SERVER then
    local saved = 0

    A.Net.Answer("web_profile", function(ply, data)
        local name = PLib.Util.Trim(data.name)
        if PLib.Util.Utf8Length(name) < 3 then return false, "p_lib_lab.web.error_name" end
        if string.find(name, "%d") then return false, "p_lib_lab.web.error_digits" end
        if data.age < 13 or data.age > 99 then return false, "p_lib_lab.web.error_age" end
        if not table.HasValue(A.WebColors, data.color) then return false, "p_lib_lab.web.error_color" end
        saved = saved + 1
        A.Log.Info("%s saved a web profile: %s, %d, %s", ply:Nick(), name, data.age, data.color)
        return true, { saved = saved }
    end)
end
