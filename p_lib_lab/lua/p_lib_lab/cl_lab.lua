local A = PLib.Get("p_lib_lab")

A.received = A.received or {}

A.Net.Receive("codecs", function(data)
    A.received.codecs = data
end)

A.Net.Receive("uploaded", function(data)
    A.received.uploaded = data
end)

A.Net.ReceiveStream("big", function(payload)
    A.received.big = payload
end)
