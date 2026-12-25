require 'json'
require_relative 'bench_options'
require_relative 'benchmark_runner_service'
require_relative 'format_name_service'
require_relative 'implementation_selector_service'
require_relative 'results_service'
require_relative 'implementations/code_saver_service'
require_relative 'implementations/model_catalog_service'
require_relative 'implementations/prompt_processor_service'

# Prompt-free counterpart of bin/main, meant for agents and scripts.
class BenchCli
  include FormatNameService

  class UsageError < StandardError; end

  def initialize(argv)
    @argv = argv
  end

  # Returns the process exit status.
  def run
    @options = BenchOptions.new(@argv)

    case @options.command
    when 'models' then list_models
    when 'add' then add_models
    when 'run' then run_benchmarks
    when 'help' then report(@options.help)
    else raise UsageError, "Unknown command '#{@options.command}'."
    end
  rescue UsageError, OptionParser::ParseError, Implementations::ModelCatalogService::LookupError => e
    warn "Error: #{e.message}\nSee `bin/bench help`."
    1
  end

  private

  def list_models
    models = matching_models(@options.arguments.first.to_s)
    return report('No matching models.') if models.empty?

    rows = models.first(@options.limit).map { |model| model_row(model) }
    puts Terminal::Table.new(headings: ['Model', 'Released', '$/M in / out', 'Benchmarked'], rows: rows)
    report("Showing #{rows.size} of #{models.size}.")
  end

  def matching_models(filter)
    models = catalog.models.select { |model| model.id.include?(filter) }
    @options.on?(:known) ? models : models.reject { |model| catalog.benchmarked_model?(model) }
  end

  def model_row(model)
    [model.id, model.created_at&.strftime('%Y-%m-%d'), price(model), catalog.benchmarked_model?(model) ? 'yes' : '']
  end

  def add_models
    raise UsageError, 'Name at least one model.' if @options.arguments.empty?

    models = @options.arguments.map { |query| catalog.find(query) }.uniq(&:id)
    variants = models.flat_map { |model| select_variants(model) }
    return report('Nothing new to generate.') if variants.empty?
    return report('Dry run, nothing generated.') if @options.on?(:dry_run)

    generate_and_benchmark(variants)
  end

  def select_variants(model)
    skipped, selected = catalog.variants(model, @options.efforts).partition do |variant|
      !@options.on?(:again) && catalog.benchmarked_variant?(variant)
    end

    puts "#{model.id} (#{price(model)} $/M in / out)"
    puts "  new:     #{labels(selected)}" if selected.any?
    puts "  skipped: #{labels(skipped)} - already benchmarked, use --again to redo" if skipped.any?
    selected
  end

  def generate_and_benchmark(variants)
    raise UsageError, 'OPENROUTER_API_KEY is not set (see .env.sample).' if ENV['OPENROUTER_API_KEY'].to_s.empty?

    added = Implementations::PromptProcessorService.new(variants, @options.type.to_sym).process_prompts
    benchmarked = benchmark(added.reject { |_, entries| entries.empty? })
    failed = variants.reject { |variant| generated?(variant) }
    return benchmarked ? 0 : 1 if failed.empty?

    puts "\nGeneration failed for: #{failed.map { |variant| variant['display_name'] }.join(', ')}"
    1
  end

  def generated?(variant)
    saver = Implementations::CodeSaverService.new(variant)
    benchmark_ids.all? { |benchmark_id| saver.implementation_exists?(benchmark_id) }
  end

  def run_benchmarks
    validate_slugs!
    pending = benchmark_ids.to_h { |benchmark_id| [benchmark_id, pending_implementations(benchmark_id)] }
                           .reject { |_, entries| entries.empty? }
    return report('No missing results.') if pending.empty?

    pending.each { |id, entries| puts "#{format_name(id)}: #{entries.map { |entry| entry[:name] }.join(', ')}" }
    return report('Dry run, nothing benchmarked.') if @options.on?(:dry_run)

    benchmark(pending) ? 0 : 1
  end

  def pending_implementations(benchmark_id)
    selector = ImplementationSelectorService.new(Config.implementations_dir(benchmark_id))
    entries = @options.on?(:rerun) ? selector.list_all : selector.list_missing_results(benchmark_id)
    slugs = @options.arguments
    slugs.empty? ? entries : entries.select { |entry| slugs.include?(entry[:name]) }
  end

  def validate_slugs!
    slugs = @options.arguments
    raise UsageError, '--rerun needs at least one implementation slug.' if @options.on?(:rerun) && slugs.empty?

    unknown = slugs.reject do |slug|
      benchmark_ids.any? { |id| File.exist?("#{Config.implementations_dir(id)}/#{slug}.rb") }
    end
    raise UsageError, "No implementation named: #{unknown.join(', ')}." if unknown.any?
  end

  # Runs { benchmark_id => entries } and returns whether every implementation got a result.
  def benchmark(entries_by_benchmark)
    outcomes = entries_by_benchmark.flat_map do |benchmark_id, entries|
      puts "\nRunning #{format_name(benchmark_id)}..."
      outcome = BenchmarkRunnerService.new(benchmark_id, entries, display_results: false).run
      outcome.map { |name, succeeded| [name, benchmark_id, succeeded] }
    end
    print_summary(outcomes) if outcomes.any?
    outcomes.all?(&:last)
  end

  def print_summary(outcomes)
    rows = outcomes.sort_by { |outcome| outcome.first(2) }.map do |name, benchmark_id, succeeded|
      metrics = succeeded ? latest_metrics(name, benchmark_id) : {}
      [name, format_name(benchmark_id), succeeded ? score(metrics) : 'FAILED', metrics['rubocop_offenses']]
    end
    puts
    puts Terminal::Table.new(headings: ['Implementation', 'Benchmark', 'Result', 'RuboCop offenses'], rows: rows)
  end

  def latest_metrics(name, benchmark_id)
    JSON.parse(File.read(Config.implementation_results_file(name))).dig(benchmark_id, 'results').last['metrics']
  end

  def score(metrics)
    return "#{metrics['tests_passed']}/#{metrics['total_tests']} tests" if metrics.key?('tests_passed')

    "#{metrics['execution_time']&.round(4)} s"
  end

  def benchmark_ids
    @benchmark_ids ||= @options.type == 'all' ? Config.benchmarks : Config.benchmarks_by_type(@options.type.to_sym)
  end

  def catalog
    @catalog ||= Implementations::ModelCatalogService.new(benchmark_ids)
  end

  def labels(variants)
    variants.map { |variant| variant['variant_label'] }.join(', ')
  end

  def price(model)
    [model.input_price_per_million, model.output_price_per_million].map { |value| value&.round(3) || '?' }.join(' / ')
  end

  def report(message)
    puts message
    0
  end
end
