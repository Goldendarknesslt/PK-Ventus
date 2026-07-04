scripts = File.open("Data/Scripts.rxdata", 'rb') { |f| Marshal.load(f) }
names = scripts.map { |s| s[1] }
File.open("scripts_names.txt", "w") { |f| f.write(names.join("\n")) }
exit
