import json, sys
d = json.load(sys.stdin)
c = d.get("capabilities", {})
st = "ok" if d.get("status") == "ok" and not d.get("loading_model") else ("loading: " + str(d.get("loading_model")) if d.get("loading_model") else d.get("status", "?"))
extra = (" | slots: " + str(c.get("multi_slot_slots"))) if c.get("mode") == "multi-slot" else ""
print("health:", st, "| model:", d.get("model"), "| mode:", c.get("mode") + extra)
