# frozen_string_literal: true

# Convert a configured OpenSSL MinGW static-library graph to Ninja.
makefile = File.read('Makefile').gsub(/\\\n[ \t]*/, ' ')
variables = makefile.each_line.filter_map do |line|
  line.strip.match(/\A(\w+)\s*=\s*(.*)\z/)&.captures
end.to_h
abort 'Configure the MinGW static-library build first' unless variables['PLATFORM'] == 'mingw'

targets = {}
target = nil
makefile.each_line do |line|
  if (rule = line.match(/\A([\w.\/-]+):\s*([^\n]*)/))
    target = rule[1]
    targets[target] = [rule[2].split, []]
  elsif line.start_with?("\t") && target
    targets[target][1] << line.strip
  else
    target = nil
  end
end
def expand(value, vars)
  value.gsub(/\$\((\w+)\)/) { expand(vars.fetch(Regexp.last_match(1)), vars) }
end
def escape(value)
  value.gsub('$', '$$')
end

generated = variables.fetch('GENERATED_MANDATORY').split.select { |file| file.end_with?('.h', '.c') }
libraries = %w[libcrypto.a libssl.a]
objects = libraries.flat_map { |library| targets.fetch(library).first }.uniq
generated |= objects.flat_map { |object| targets.fetch(object).first }.select do |file|
  targets.key?(file)
end
File.open('build.ninja', 'w') do |out|
  out.puts <<~NINJA
    rule generate
      command = mkdir -p $dir && $recipe
    rule cc
      command = mkdir -p $dir && $recipe
      depfile = $out.d
      deps = gcc
    rule archive
      command = rm -f $out && #{expand(variables.fetch('AR'), variables)} rcs $out @$out.rsp
      rspfile = $out.rsp
      rspfile_content = $in
  NINJA
  generated.each do |file|
    prereqs, recipes = targets.fetch(file)
    abort "Unexpected generated recipe for #{file}: #{recipes}" unless recipes.size == 1
    command = expand(recipes.first.gsub('$@', file), variables)
    out.puts "build #{file}: generate #{prereqs.join(' ')}"
    out.puts "  dir = #{File.dirname(file)}"
    out.puts "  recipe = #{escape(command)}"
  end
  objects.each do |file|
    prereqs, recipes = targets.fetch(file)
    command = recipes.first
    abort "Unexpected object recipe for #{file}: #{command}" unless command.start_with?('$(CC)')
    command = expand(command.gsub('$@', file).sub(/-MF \S+/, "-MF #{file}.d"), variables)
    out.puts "build #{file}: cc #{prereqs.join(' ')} || #{generated.join(' ')}"
    out.puts "  dir = #{File.dirname(file)}"
    out.puts "  recipe = #{escape(command)}"
  end
  libraries.each do |file|
    out.puts "build #{file}: archive #{targets.fetch(file).first.join(' ')}"
  end
  out.puts 'default libssl.a libcrypto.a'
end
