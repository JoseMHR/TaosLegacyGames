class_name TranslationLoader
extends RefCounted

func load_translations():
	var file = FileAccess.open("res://translations.csv", FileAccess.READ)
	if not file:
		push_error("Failed to open translations.csv")
		return

	var header = file.get_csv_line()
	if header.size() < 3:
		push_error("Invalid CSV header")
		return

	# header[0] is "keys", header[1] is "en", header[2] is "es"
	var translation_en = Translation.new()
	translation_en.locale = "en"
	
	var translation_es = Translation.new()
	translation_es.locale = "es"

	while not file.eof_reached():
		var line = file.get_csv_line()
		if line.size() < 3:
			continue
			
		var key = line[0]
		var en_text = line[1]
		var es_text = line[2]
		
		if key.strip_edges() == "":
			continue

		translation_en.add_message(key, en_text)
		translation_es.add_message(key, es_text)

	TranslationServer.add_translation(translation_en)
	TranslationServer.add_translation(translation_es)
	print("Translations loaded manually.")
