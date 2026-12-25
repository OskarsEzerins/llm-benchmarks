require 'optparse'
require_relative 'implementations/model_catalog_service'

# Parses the command line of bin/bench.
class BenchOptions
  USAGE = <<~TEXT.freeze
    Usage: bin/bench COMMAND [options]

      models [FILTER]   List the newest OpenRouter models that are not benchmarked yet
      add MODEL...      Generate implementations for new model variants, then benchmark them
      run [SLUG...]     Benchmark implementations that have no results yet

    Options:
  TEXT

  TYPES = %w[program_fixer performance all].freeze
  EFFORTS = Implementations::ModelCatalogService.valid_efforts.freeze

  SWITCHES = {
    dry_run: ['--dry-run', 'add, run: show what would happen and stop'],
    again: ['--again', 'add: include variants benchmarked in an earlier month'],
    rerun: ['--rerun', 'run: rerun the given slugs even if they have results'],
    known: ['--known', 'models: include already benchmarked models'],
    help: ['-h', '--help', 'Show this help']
  }.freeze

  attr_reader :command, :arguments, :type, :efforts, :limit, :help

  def initialize(argv)
    @type = 'program_fixer'
    @efforts = Implementations::ModelCatalogService::DEFAULT_EFFORTS
    @limit = 20
    @switches = Set.new
    @parser = build_parser
    @help = @parser.help
    @command, *@arguments = @parser.parse(argv)
    @command = 'help' if @command.nil? || on?(:help)
  end

  def on?(switch)
    @switches.include?(switch)
  end

  private

  def build_parser
    OptionParser.new(USAGE) do |parser|
      parser.on('--type TYPE', TYPES, "#{TYPES.join(', ')} (default: #{@type})") { |value| @type = value }
      parser.on('--effort LIST', Array, "add: any of #{EFFORTS.join(',')} (default: #{@efforts.join(',')})") do |list|
        raise OptionParser::InvalidArgument, list.join(',') unless (list - EFFORTS).empty?

        @efforts = list
      end
      parser.on('--limit N', Integer, "models: rows to show (default: #{@limit})") { |value| @limit = value }
      SWITCHES.each { |name, definition| parser.on(*definition) { @switches << name } }
    end
  end
end
