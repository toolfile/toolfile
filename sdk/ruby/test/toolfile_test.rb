# frozen_string_literal: true

require 'fileutils'
require 'json'
require 'minitest/autorun'
require 'tmpdir'
require_relative '../lib/toolfile'

class ToolfileTest < Minitest::Test
  CASES = JSON.parse(File.read(File.expand_path('../../../tests/cases.json', __dir__)))

  def test_cases
    CASES.each do |each|
      Dir.mktmpdir do |root|
        each['files'].each do |name, text|
          FileUtils.mkdir_p(File.dirname(File.join(root, name)))
          File.write(File.join(root, name), text)
        end
        FileUtils.mkdir_p([File.join(root, 'home'), File.join(root, each['dir'])])
        home = ENV.fetch('HOME')
        begin
          ENV['HOME'] = File.join(root, 'home')
          dir = File.join(root, each['dir'])
          if each['error']
            assert_raises(Toolfile::Error, each['name']) { Toolfile.load(dir) }
          else
            assert_equal each['expected'], Toolfile.load(dir), each['name']
          end
        ensure
          ENV['HOME'] = home
        end
      end
    end
  end
end
