extends SceneTree

const Store = preload("res://collection_store.gd")

func corrupt(path):
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string("{truncated")
	file.close()

func _initialize():
	var folder := "user://journal_test_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	var original := Store.new()
	original.folder = folder
	original.record(4)
	assert(original.dirty and original.status != "")
	assert(DirAccess.make_dir_recursive_absolute(folder) == OK)
	assert(original.sync() and not original.dirty)
	original.record(4)
	assert(original.items.size()==1)
	var main := folder.path_join(Store.COPIES[0])
	var backup := folder.path_join(Store.COPIES[1])
	corrupt(main)
	var restored := Store.new()
	restored.folder = folder
	assert(restored.sync() and restored.items.has(4))
	assert(FileAccess.get_file_as_string(main)==FileAccess.get_file_as_string(backup))
	restored.record(10)
	original.record(23)
	assert(original.items.size()==3)
	corrupt(backup)
	assert(restored.sync() and restored.items.size()==3)
	corrupt(main)
	corrupt(backup)
	original.record(2)
	assert(original.dirty and not original.sync())
	assert(FileAccess.get_file_as_string(main)=="{truncated")
	assert(FileAccess.get_file_as_string(backup)=="{truncated")
	for path in [main,backup,folder]:
		DirAccess.remove_absolute(path)
	print("PASS collection")
	quit()
