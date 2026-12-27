require 'xcpretty'
require 'tempfile'

module XCPretty
  describe JSONCompilationDatabase do
    before(:each) do
      @reporter_file = Tempfile.new('compilation_db')
      @reporter = JSONCompilationDatabase.new(path: @reporter_file.path)
    end

    after(:each) do
      @reporter_file.close!
    end

    def report_entries
      @reporter.finish
      JSON.parse(File.read(@reporter_file.path))
    end

    it 'uses the unescaped working directory for the compile command' do
      @reporter.format_compile('first.m', '/source/first.m')
      @reporter.handle('    cd /some/project\ directory')
      @reporter.format_compile_command('clang -c /source/first.m -o first.o', '/source/first.m')

      entry = report_entries.first
      entry['directory'].should == '/some/project directory'
      entry['file'].should == '/source/first.m'
    end

    it 'retains the existing fallback when a subsequent compile has no working directory' do
      @reporter.format_compile('first.m', '/source/first.m')
      @reporter.handle('    cd "/some/build directory"')
      @reporter.format_compile_command('clang -c /source/first.m -o first.o', '/source/first.m')
      @reporter.format_compile('second.m', '/source/second.m')
      @reporter.format_compile_command('clang -c /source/second.m -o second.o', '/source/second.m')

      report_entries.map { |entry| entry['directory'] }.should == ['/some/build directory', '/']
    end

    it 'retains the fallback when the working directory is malformed' do
      @reporter.format_compile('first.m', '/source/first.m')
      @reporter.handle('    cd "/unfinished')
      @reporter.format_compile_command('clang -c /source/first.m -o first.o', '/source/first.m')

      report_entries.first['directory'].should == '/'
    end
  end
end
