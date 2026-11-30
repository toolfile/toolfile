# frozen_string_literal: true

# Reads the .toolfile settings that apply to a directory, as SPEC.md in
# https://github.com/toolfile/toolfile defines them.

require 'tomlrb'

module Toolfile
  FILE = '.toolfile'

  # A toolfile that could not be parsed, or that holds a value SPEC.md refuses.
  class Error < StandardError; end

  # The settings for dir: every .toolfile from dir up to the home directory (or
  # the root), over ~/.toolfile, merged so that the nearest file wins.
  def self.load(dir = Dir.pwd)
    home = begin
      File.realpath(Dir.home)
    rescue ArgumentError, SystemCallError
      nil
    end
    dirs = []
    current = File.realpath(dir)
    until current == home
      dirs << current
      parent = File.dirname(current)
      break if parent == current

      current = parent
    end
    files = (home ? [File.join(home, FILE)] : []) + dirs.reverse.map { |each| File.join(each, FILE) }

    files.each_with_index.reduce({}) do |merged, (file, index)|
      next merged unless File.exist?(file)

      table = parse(file)
      table.delete('issue_tracker') if home && index.zero? # SPEC.md rule 17: it belongs to a repository
      merge(merged, table)
    end
  end

  def self.parse(file)
    table = Tomlrb.parse(File.read(file, encoding: 'UTF-8'))
    check(table, file)
    table
  rescue Tomlrb::ParseError => e
    raise Error, "#{file}: #{e.message}"
  end

  def self.check(value, file)
    case value
    when Hash then value.each_value { |each| check(each, file) }
    when Array then value.each { |each| check(each, file) }
    when String, Integer, true, false then nil
    else raise Error, "#{file}: a #{value.class} value is not allowed; use a string"
    end
  end

  def self.merge(base, over)
    base.merge(over) { |_key, below, above| below.is_a?(Hash) && above.is_a?(Hash) ? merge(below, above) : above }
  end

  private_class_method :parse, :check, :merge
end
